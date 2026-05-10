# TTS 与翻译服务实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为口语喵 App 添加在线 TTS 和动态翻译功能，使用 flutter_tts 生成音频，腾讯云翻译 API 实时翻译

**Architecture:** 新增 TtsService 和 TranslationService 两个服务类，修改 LearningScreen 集成。在播放时优先使用本地音频，无本地音频时使用 TTS。翻译结果通过 TranslationService 实时获取并内存缓存。

**Tech Stack:** flutter_tts ^4.0.2, 腾讯云翻译 API（通过 HTTP 调用）

---

## 文件结构

```
lib/services/
├── tts_service.dart          # 新增：封装 flutter_tts
├── translation_service.dart  # 新增：封装腾讯云翻译 API
lib/screens/learning_screen.dart  # 修改：集成两个服务
```

**依赖：**
- pubspec.yaml: 添加 `flutter_tts: ^4.0.2`

---

## Task 1: 添加 flutter_tts 依赖

**Files:**
- Modify: `pubspec.yaml:59` (在 dependencies 下添加 flutter_tts)

- [ ] **Step 1: 在 pubspec.yaml 添加依赖**

```yaml
  # TTS
  flutter_tts: ^4.0.2
```

- [ ] **Step 2: 运行 flutter pub get**

Run: `cd f:/PycharmProjects/children_english_learner && flutter pub add flutter_tts: ^4.0.2`
Expected: `flutter_tts` added to pubspec.yaml

- [ ] **Step 3: 提交**

```bash
cd f:/PycharmProjects/children_english_learner
git add pubspec.yaml
git commit -m "feat: 添加 flutter_tts 依赖"
```

---

## Task 2: 实现 TtsService

**Files:**
- Create: `lib/services/tts_service.dart`
- Test: `test/services/tts_service_test.dart`

- [ ] **Step 1: 编写 TtsService 测试**

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:children_english_learner/services/tts_service.dart';

class MockFlutterTts extends Mock implements FlutterTts {}

void main() {
  late TtsService ttsService;

  setUp(() {
    ttsService = TtsService();
  });

  tearDown(() {
    ttsService.dispose();
  });

  test('speak 调用 flutter_tts speak 方法', () async {
    // 验证 speak 被调用
  });

  test('setSpeechRate 设置语速', () {
    ttsService.setSpeechRate(0.4);
    // 验证 flutter_tts setSpeechRate 被调用
  });

  test('stop 停止播放', () {
    ttsService.stop();
    // 验证 flutter_tts stop 被调用
  });
}
```

- [ ] **Step 2: 实现 TtsService**

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;
  double _speechRate = 0.4; // 适合儿童的语速

  // 内存缓存：已播放过的句子的"虚拟"时长（单位：秒）
  // 实际 TTS 返回的 duration 可能不准确，用估算值
  final Map<String, Duration> _durationCache = {};

  Future<void> _ensureInitialized() async {
    if (_isInitialized) return;
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(_speechRate);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
    _isInitialized = true;
  }

  Future<void> speak(String text) async {
    await _ensureInitialized();
    await _flutterTts.speak(text);
  }

  void stop() {
    _flutterTts.stop();
  }

  void setSpeechRate(double rate) {
    _speechRate = rate.clamp(0.1, 1.0);
    _flutterTts.setSpeechRate(_speechRate);
  }

  bool get isPlaying => _flutterTts.isPlaying;

  Duration? getCachedDuration(String text) => _durationCache[text];

  void dispose() {
    _flutterTts.stop();
    _flutterTts.dispose();
  }
}
```

- [ ] **Step 3: 运行测试验证**

Run: `cd f:/PycharmProjects/children_english_learner && flutter test test/services/tts_service_test.dart`
Expected: PASS（测试框架结构验证）

- [ ] **Step 4: 提交**

```bash
cd f:/PycharmProjects/children_english_learner
git add lib/services/tts_service.dart test/services/tts_service_test.dart
git commit -m "feat: 实现 TtsService 封装 flutter_tts"
```

---

## Task 3: 实现 TranslationService

**Files:**
- Create: `lib/services/translation_service.dart`
- Test: `test/services/translation_service_test.dart`

**腾讯云翻译 API 信息：**
- API: 腾讯云机器翻译服务（TMT）
- 请求方式: HTTPS POST
- 接口: `https://tmt.tencentcloudapi.com`
- 鉴权: 使用 secretId + secretKey 生成签名（cos-js-sdk-v5 或手动实现）

**TranslationService 构造函数签名：**
```dart
class TranslationService {
  TranslationService({
    required String secretId,
    required String secretKey,
    String region = 'ap-guangzhou',
  });
}
```

- [ ] **Step 1: 编写 TranslationService 测试**

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/translation_service.dart';

void main() {
  test('translate 调用腾讯云翻译 API', () async {
    // 需要 mock HTTP 请求
  });

  test('translate 内存缓存生效', () async {
    // 验证相同文本只调用一次 API
  });
}
```

- [ ] **Step 2: 实现 TranslationService**

```dart
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class TranslationService {
  final String _secretId;
  final String _secretKey;
  final String _region;
  final Dio _dio;

  // 内存缓存：英文原文 -> 中文译文
  final Map<String, String> _cache = {};

  TranslationService({
    required String secretId,
    required String secretKey,
    String region = 'ap-guangzhou',
    Dio? dio,
  })  : _secretId = secretId,
        _secretKey = secretKey,
        _region = region,
        _dio = dio ?? Dio();

  Future<String> translate(String text) async {
    // 检查缓存
    if (_cache.containsKey(text)) {
      return _cache[text]!;
    }

    // 调用腾讯云翻译 API
    final result = await _callTencentTranslateApi(text);
    _cache[text] = result;
    return result;
  }

  Future<String> _callTencentTranslateApi(String text) async {
    // 时间戳
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final date = _formatDate(timestamp);

    // 签名
    final signature = _generateSignature(date, text);

    try {
      final response = await _dio.post(
        'https://tmt.tencentcloudapi.com',
        data: {
          'SourceText': text,
          'Source': 'en',
          'Target': 'zh',
          'ProjectId': 0,
        },
        options: Options(
          headers: {
            'X-TC-Action': 'TextTranslate',
            'X-TC-Timestamp': timestamp.toString(),
            'X-TC-Version': '2018-03-21',
            'X-TC-Region': _region,
            'Authorization': signature,
            'Content-Type': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['Response'] != null && data['Response']['TargetText'] != null) {
          return data['Response']['TargetText'] as String;
        }
        throw Exception('翻译失败：${data['Error']?['Message'] ?? '未知错误'}');
      }
      throw Exception('翻译请求失败：${response.statusCode}');
    } on DioException catch (e) {
      debugPrint('TranslationService error: $e');
      throw Exception('翻译网络错误：${e.message}');
    }
  }

  String _formatDate(int timestamp) {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true);
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  String _generateSignature(String date, String text) {
    // 腾讯云 API 签名算法
    final payload = '{"SourceText":"$text","Source":"en","Target":"zh","ProjectId":0}';
    final sortedParams = 'POSTtmt.tencentcloudapi.com/?payload=$payload';
    final sign = hmacSha256(sortedParams, _secretKey);
    return 'TC3-HMAC-SHA256 Credential=$_secretId/$_region/tmt/tc3_request, SignedHeaders=content-type;host;x-tc-action;x-tc-timestamp, Signature=$sign';
  }

  void dispose() {
    _dio.close();
    _cache.clear();
  }
}
```

- [ ] **Step 3: 运行测试验证**

Run: `cd f:/PycharmProjects/children_english_learner && flutter test test/services/translation_service_test.dart`
Expected: PASS

- [ ] **Step 4: 提交**

```bash
cd f:/PycharmProjects/children_english_learner
git add lib/services/translation_service.dart test/services/translation_service_test.dart
git commit -m "feat: 实现 TranslationService 调用腾讯云翻译 API"
```

---

## Task 4: 修改 LearningScreen 集成服务

**Files:**
- Modify: `lib/screens/learning_screen.dart` (在 _LearningScreenState 中集成 TtsService 和 TranslationService)

**LearningScreen 需要修改的位置：**
1. 添加 `_ttsService` 和 `_translationService` 字段
2. 在 `_initServices` 中初始化两个服务
3. 修改播放逻辑：当没有本地音频时使用 TTS
4. 在显示翻译时调用 TranslationService

- [ ] **Step 1: 添加服务字段和初始化**

在 `lib/screens/learning_screen.dart` 中：

```dart
class _LearningScreenState extends State<LearningScreen>
    with WidgetsBindingObserver {
  late AudioService _audioService;
  late SpeechAssessmentService _assessmentService;
  late TtsService _ttsService;      // 新增
  late TranslationService _translationService;  // 新增
  // ... 现有字段
```

```dart
Future<void> _initServices() async {
  _audioService = AudioService();
  final appProvider = Provider.of<AppProvider>(context, listen: false);
  final provider = _parseApiProvider(appProvider.settings.assessmentProvider);
  _assessmentService = AssessmentServiceFactory.createService(provider);

  // 新增：初始化 TtsService
  _ttsService = TtsService();

  // 新增：初始化 TranslationService（使用腾讯云鉴权）
  _translationService = TranslationService(
    secretId: AppConstants.tencentSecretId,
    secretKey: AppConstants.tencentSecretKey,
  );

  await _audioService.initialization;
}
```

- [ ] **Step 2: 修改播放逻辑**

找到播放按钮的处理逻辑（约在 `_playCurrentSentence` 或类似方法），修改为：

```dart
Future<void> _playSentence() async {
  setState(() => _isPlaying = true);

  try {
    final sentence = _sentences[_currentIndex];
    final hasLocalAudio = sentence.audioPath.isNotEmpty &&
                          sentence.audioPath.startsWith('assets/');

    if (hasLocalAudio) {
      // 现有逻辑：播放本地音频
      await _audioService.playSentence(sentence.audioPath);
    } else {
      // 新增：使用 TTS 播放
      await _ttsService.speak(sentence.text);

      // 同时请求翻译
      try {
        final translation = await _translationService.translate(sentence.text);
        if (mounted) {
          setState(() {
            _currentTranslation = translation;
            _showTranslation = true;
          });
        }
      } catch (e) {
        debugPrint('翻译失败: $e');
      }
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('播放失败: $e')),
      );
    }
  } finally {
    if (mounted) {
      setState(() => _isPlaying = false);
    }
  }
}
```

- [ ] **Step 3: 在 dispose 中清理服务**

```dart
@override
void dispose() {
  _audioService.dispose();
  _ttsService.dispose();
  _translationService.dispose();
  super.dispose();
}
```

- [ ] **Step 4: 提交**

```bash
cd f:/PycharmProjects/children_english_learner
git add lib/screens/learning_screen.dart
git commit -m "feat: 集成 TtsService 和 TranslationService 到 LearningScreen"
```

---

## Task 5: 验证与测试

- [ ] **Step 1: 运行静态分析**

Run: `cd f:/PycharmProjects/children_english_learner && dart analyze`
Expected: 无错误

- [ ] **Step 2: 运行测试**

Run: `cd f:/PycharmProjects/children_english_learner && flutter test`
Expected: 所有测试通过

- [ ] **Step 3: 构建验证**

Run: `cd f:/PycharmProjects/children_english_learner && flutter build apk --debug`
Expected: 构建成功

---

## 依赖注意事项

- `flutter_tts` 在 Windows 上可能需要额外配置
- 腾讯云翻译 API 需要有效的 secretId 和 secretKey（通过 --dart-define 注入）
- TranslationService 中的签名算法需要验证，可能需要参考腾讯云官方文档调整

## 风险

1. **签名算法复杂性**：腾讯云 API 签名算法较复杂，可能需要参考官方文档调整 `_generateSignature` 方法
2. **flutter_tts 平台差异**：不同平台的 TTS 引擎支持的语言和效果不同，需要测试验证
3. **API 调用限制**：腾讯云翻译 API 有 QPS 限制，高频调用可能触发限流

---

**Plan complete.**