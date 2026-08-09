import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/services/speech_assessment_service.dart';

class TencentAssessmentService implements SpeechAssessmentService {
  static const _methodChannel = MethodChannel('com_tencent_soe_evaluation');
  static const _eventChannel = EventChannel('com_tencent_soe_evaluation/events');
  static final _voiceIdRegex = RegExp(r'"voice_id"\s*:\s*"([^"]+)"');

  StreamSubscription<dynamic>? _eventSubscription;
  Completer<Map<String, dynamic>>? _resultCompleter;
  int _currentEvalId = 0; // 用于过滤过期评测的事件
  String? _currentVoiceId; // 当前评测的 voice_id，用于 onFinish 验证

  // 评测参数
  final int _evalMode; // 0=单词, 1=句子, 2=段落, 3=自由说
  final String _serverType; // 16k_en=英文, 16k_zh=中文
  final double _scoreCoeff; // 苛刻指数

  TencentAssessmentService({
    int evalMode = 1,
    String serverType = '16k_en',
    double scoreCoeff = 1.0,
  })  : _evalMode = evalMode,
        _serverType = serverType,
        _scoreCoeff = scoreCoeff;

  @override
  Future<AssessmentResult> assessPronunciation({
    required String referenceText,
    required String audioFilePath,
    String language = 'en-US',
    Map<String, dynamic>? additionalParams,
  }) async {
    // 取消之前的任何待处理的评测，避免竞态条件
    try {
      await _methodChannel.invokeMethod('cancelEvaluation');
    } catch (_) {}

_resultCompleter = Completer<Map<String, dynamic>>();
    _currentVoiceId = null; // 重置 voice_id
    final evalId = ++_currentEvalId; // 新的评测 ID，用于过滤过期事件

    // 取消旧的事件订阅，避免收到旧评测的结果
    await _eventSubscription?.cancel();
    _eventSubscription = null;

    // 监听事件通道
    _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
      (event) => _handleEvent(event, evalId),
      onError: (error) => _handleError(error, evalId),
    );

    try {
      // 先读取音频文件（必须在启动评测前读取，因为评测启动后需要立即发送音频）
      final audioFile = File(audioFilePath);
      if (!await audioFile.exists()) {
        return _buildErrorResult('音频文件不存在: $audioFilePath');
      }
      final audioBytes = await audioFile.readAsBytes();

      // 启动评测（同时传递音频数据）
      final startResult = await _methodChannel.invokeMethod<Map<dynamic, dynamic>>(
        'startEvaluation',
        {
          'referenceText': referenceText,
          'evalMode': _evalMode,
          'serverType': _serverType,
          'scoreCoefficient': _scoreCoeff,
          'audioData': audioBytes,
          'appId': int.tryParse(const String.fromEnvironment('TENCENT_APP_ID', defaultValue: '0')) ?? 0,
          'secretId': const String.fromEnvironment('TENCENT_SECRET_ID', defaultValue: ''),
          'secretKey': const String.fromEnvironment('TENCENT_SECRET_KEY', defaultValue: ''),
          'token': const String.fromEnvironment('TENCENT_TOKEN', defaultValue: ''),
        },
      );

      if (startResult == null) {
        return _buildErrorResult('评测启动失败');
      }

      final event = startResult['event'] as String?;
      if (event == 'started') {
        // 音频已随评测启动传递，等待评测完成
        final evalResult = await _resultCompleter!.future;
        return _parseEvaluationResult(evalResult);
      } else {
        return _buildErrorResult('未知响应: $event');
      }
    } catch (e) {
      return _buildErrorResult('评测异常: $e');
    } finally {
      await _eventSubscription?.cancel();
      _eventSubscription = null;
    }
  }

  void _handleEvent(dynamic event, int evalId) {
    if (evalId != _currentEvalId) return; // 忽略过期事件
    if (event is! Map) return;
    final eventType = event['event'] as String?;
    switch (eventType) {
      case 'onMessage':
        // 只记录 voice_id，不要完成 future（让它等 onFinish 的完整数据）
        final data = event['data'];
        if (data is String && data.contains('SuggestedScore')) {
          final voiceIdMatch = _voiceIdRegex.firstMatch(data);
          if (voiceIdMatch != null && _currentVoiceId == null) {
            _currentVoiceId = voiceIdMatch.group(1);
          }
          debugPrint('TAI onMessage: voice_id=$_currentVoiceId (partial result, waiting for onFinish)');
        }
        break;
      case 'onVad':
        break;
      case 'onVolume':
        // 音量回调，可用于未来可视化
        break;
      case 'onFinish':
        final data = event['data'] as Map<dynamic, dynamic>?;
        // 通过 rawJson 中的 voice_id 验证是否是当前评测的结果
        final rawJson = data?['rawJson'] as String? ?? '';
        final voiceIdMatch = RegExp(r'"voice_id"\s*:\s*"([^"]+)"').firstMatch(rawJson);
        final eventVoiceId = voiceIdMatch?.group(1);
        if (eventVoiceId != null && eventVoiceId != _currentVoiceId) {
          debugPrint('TAI onFinish: ignored old event, voiceId=$eventVoiceId, _currentVoiceId=$_currentVoiceId');
          return;
        }
        if (data != null && _resultCompleter != null && !_resultCompleter!.isCompleted) {
          _resultCompleter!.complete(Map<String, dynamic>.from(data));
        }
        break;
    }
  }

  void _handleError(dynamic error, int evalId) {
    // 忽略过期评测的错误
    if (evalId != _currentEvalId) return;
    // 如果已经收到结果被标记为完成，忽略 SDK 的取消错误
    if (_resultCompleter != null && _resultCompleter!.isCompleted) {
      debugPrint('Ignoring duplicate cancel error - result already received');
      return;
    }
    if (_resultCompleter != null && !_resultCompleter!.isCompleted) {
      _resultCompleter!.completeError(error);
    }
  }

  AssessmentResult _parseEvaluationResult(Map<String, dynamic> result) {
    final rawJson = result['rawJson'] as String? ?? '';

    debugPrint('TAI _parseEvaluationResult: result=$result');

    // 从 Kotlin 端已解析的字段获取
    final score = result['score'] as double? ??
                  _parseJsonField(rawJson, 'SuggestedScore') ?? 0;
    final accuracy = result['accuracy'] as double? ??
                     _parseJsonField(rawJson, 'PronAccuracy') ?? score;
    final fluency = result['fluency'] as double? ??
                    _parseJsonField(rawJson, 'PronFluency') ?? score;
    final completeness = result['completeness'] as double? ??
                         _parseJsonField(rawJson, 'PronCompletion') ?? score;

    // 如果所有分数都是0或无效值，可能是录音问题
    if (score == 0 && accuracy == 0 && completeness == 0) {
      return AssessmentResult(
        overallScore: 0,
        pronunciationGrade: 'D',
        tips: [
          const PronunciationTip(
            description: '没有检测到发音，请确保对着麦克风说话',
            type: TipType.pronunciation,
          ),
        ],
        detailedScores: {
          'accuracy': accuracy,
          'pronunciation': accuracy,
          'completeness': completeness >= 0 ? (completeness * 100) : 0,
          'fluency': fluency >= 0 ? (fluency * 100) : 0,
        },
      );
    }

    // 提取单词级数据
    final wordsRaw = result['words'] as List<dynamic>?;
    final words = wordsRaw?.map((w) => Map<String, dynamic>.from(w as Map)).toList();

    debugPrint('TAI: words=$words, score=$score, accuracy=$accuracy, fluency=$fluency');

    return AssessmentResult(
      overallScore: score,
      pronunciationGrade: _scoreToGrade(score),
      tips: _generateTips(score, words: words, fluency: fluency),
      detailedScores: {
        'accuracy': accuracy,
        'pronunciation': accuracy,
        'completeness': completeness >= 0 ? (completeness * 100) : 0,
        'fluency': fluency >= 0 ? (fluency * 100) : 0,
      },
    );
  }

  double? _parseJsonField(String json, String field) {
    final regex = RegExp('"$field"\\s*:\\s*([\\d.]+)');
    final match = regex.firstMatch(json);
    final group = match?.group(1);
    return group != null ? double.tryParse(group) : null;
  }

  String _scoreToGrade(double score) {
    if (score >= 90) return 'A';
    if (score >= 80) return 'B';
    if (score >= 70) return 'C';
    return 'D';
  }

  List<PronunciationTip> _generateTips(double score, {List<Map<String, dynamic>>? words, double? fluency}) {
    final tips = <PronunciationTip>[];

    // 如果有单词级数据
    if (words != null && words.isNotEmpty) {
      // 找到得分最低的单词
      double lowestScore = 100;
      String? lowestWord;
      for (final word in words) {
        final accuracy = (word['accuracy'] as double?) ?? 0;
        final wordStr = word['word'] as String? ?? '';
        if (accuracy < lowestScore && wordStr.isNotEmpty) {
          lowestScore = accuracy;
          lowestWord = wordStr;
        }
      }

      // 根据整体分数给出不同反馈
      if (score >= 90 && lowestScore >= 90) {
        // 高分：给出积极反馈
        tips.add(const PronunciationTip(
          description: '太棒了！所有单词发音都很准确！',
          type: TipType.pronunciation,
        ));
        if (words.length > 1) {
          final wordNames = words.map<String>((w) => w['word'] as String).join(', ');
          tips.add(PronunciationTip(
            description: '已掌握: $wordNames',
            type: TipType.pronunciation,
          ));
        }
      } else if (score >= 80 && lowestScore >= 80) {
        // 良好：肯定并指出小问题
        tips.add(PronunciationTip(
          description: '整体不错！${lowestWord != null ? '单词 "$lowestWord" 可以再练习一下' : '继续加油！'}',
          type: TipType.pronunciation,
          targetWord: lowestWord,
          wordScore: lowestScore,
        ));
      } else if (lowestWord != null) {
        // 有明显问题：指出具体单词
        tips.add(PronunciationTip(
          description: '注意单词 "$lowestWord" 的发音，得分 ${lowestScore.toStringAsFixed(0)}',
          type: TipType.pronunciation,
          targetWord: lowestWord,
          wordScore: lowestScore,
          example: _getWordPronunciationTip(lowestWord),
        ));
      }

      // 检查流利度问题
      if (fluency != null && fluency < 0.8) {
        tips.add(const PronunciationTip(
          description: '注意语速，保持流畅，避免停顿',
          type: TipType.fluency,
        ));
      }
    } else {
      // 没有单词级数据，使用通用建议
      if (score >= 85) {
        tips.add(const PronunciationTip(
          description: '太棒了！发音很准确！',
          type: TipType.pronunciation,
        ));
      } else if (score >= 70) {
        tips.add(const PronunciationTip(
          description: '不错，继续加油！',
          type: TipType.pronunciation,
        ));
      } else {
        tips.add(const PronunciationTip(
          description: '再来一次，注意每个单词的发音',
          type: TipType.pronunciation,
        ));
      }
    }

    return tips;
  }

  String? _getWordPronunciationTip(String word) {
    // 根据常见英语单词提供具体发音提示
    final tips = <String, String>{
      'th': '舌尖放在上下齿之间，轻触气流',
      'the': '咬住舌尖，轻轻发出 /θ/ 音',
      's': '牙齿靠近但不接触，发出 /s/ 音',
      'z': '牙齿靠近，发出 /z/ 音（有声）',
      'r': '舌尖卷起，不要碰到上颚',
      'l': '舌尖抵住上齿龈',
      'v': '下唇轻轻接触上齿',
      'w': '双唇圆并撅起',
      'sh': '舌尖靠近但不接触硬腭',
      'ch': '气流阻塞后释放',
      'j': '气流阻塞后释放，发 /dʒ/ 音',
      'ng': '舌后部抵住软腭',
      'ai': '下巴下降，嘴张大',
      'ee': '嘴角向后，嘴微开',
      'oo': '双唇撅起呈圆形',
    };

    final lowerWord = word.toLowerCase();
    for (final entry in tips.entries) {
      if (lowerWord.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  AssessmentResult _buildErrorResult(String message) {
    return AssessmentResult(
      overallScore: 0,
      pronunciationGrade: 'D',
      tips: [
        PronunciationTip(
          description: '评测暂时不可用: $message',
          type: TipType.pronunciation,
        ),
      ],
      detailedScores: const {
        'accuracy': 0,
        'pronunciation': 0,
        'completeness': 0,
        'fluency': 0,
      },
    );
  }

  @override
  Future<void> dispose() async {
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    try {
      await _methodChannel.invokeMethod('cancelEvaluation');
    } catch (_) {}
  }
}
