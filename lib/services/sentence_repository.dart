import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/services/database_service.dart';

class SentenceRepository {
  final DatabaseService _databaseService;
  final Uuid _uuid = const Uuid();
  bool _isInitialized = false;

  SentenceRepository(this._databaseService);

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      debugPrint('Initializing SentenceRepository with database...');
      final isEmpty = await _databaseService.isEmpty();

      if (isEmpty) {
        debugPrint('Database is empty, importing initial sentences from assets...');
        await _importInitialSentences();
        debugPrint('Import completed');
      } else {
        final count = await _databaseService.countSentences();
        debugPrint('Database already has $count sentences, skipping import');
      }

      _isInitialized = true;
    } catch (e) {
      debugPrint('Error initializing SentenceRepository: $e');
      rethrow;
    }
  }

  Future<void> _importInitialSentences() async {
    await _databaseService.insertSentences(await _loadInitialSentences());
  }

  /// 从 assets 加载内置句子到内存（不触碰数据库）
  Future<List<Sentence>> _loadInitialSentences() async {
    final jsonString = await rootBundle.loadString('assets/data/sentences.json');
    final jsonData = json.decode(jsonString) as Map<String, dynamic>;
    final sentencesJson = jsonData['sentences'] as List<dynamic>;
    return sentencesJson.map((sentenceJson) {
      return Sentence.fromJson(sentenceJson as Map<String, dynamic>);
    }).toList();
  }

  /// 从 JSON 字符串批量导入句子（用于用户导入自己的数据）
  Future<int> importFromJsonString(String jsonString) async {
    await initialize();
    final jsonData = json.decode(jsonString) as Map<String, dynamic>;
    final sentencesJson = jsonData['sentences'] as List<dynamic>;

    final sentences = sentencesJson.map((sentenceJson) {
      return Sentence.fromJson(sentenceJson as Map<String, dynamic>);
    }).toList();

    await _databaseService.insertSentences(sentences);
    return sentences.length;
  }

  /// 清空所有句子并重新导入（用于更新内置数据；先加载成功再清空，避免空库）
  Future<int> reimportAllFromAssets() async {
    await initialize();
    final sentences = await _loadInitialSentences();
    await _databaseService.deleteAllSentences();
    await _databaseService.insertSentences(sentences);
    return _databaseService.countSentences();
  }

  Future<List<Sentence>> getSentencesByCategory(String category) async {
    await initialize();
    return _databaseService.getSentencesByCategory(category);
  }

  Future<List<Sentence>> getSentencesByCategoryAndDifficulty(
    String category,
    int difficulty,
  ) async {
    await initialize();
    return _databaseService.getSentencesByCategoryAndDifficulty(category, difficulty);
  }

  Future<List<String>> getAllCategories() async {
    await initialize();
    return _databaseService.getAllCategories();
  }

  Future<Map<String, List<Sentence>>> getSentencesGroupedByCategory() async {
    await initialize();
    final allSentences = await _databaseService.getAllSentences();
    final result = <String, List<Sentence>>{};

    for (final sentence in allSentences) {
      result.putIfAbsent(sentence.category, () => []).add(sentence);
    }

    // 对每个分类的句子按难度排序
    result.forEach((category, sentences) {
      sentences.sort((a, b) => a.difficulty.compareTo(b.difficulty));
    });

    return result;
  }

  /// 获取所有句子（内容管理页列表用）
  Future<List<Sentence>> getAllSentences() async {
    await initialize();
    return _databaseService.getAllSentences();
  }

  /// 更新已有句子（校验规则与 addCustomSentence 一致）
  Future<void> updateSentence({
    required String id,
    required String text,
    String? translationZh,
    required String category,
    int difficulty = 2,
    List<String> keywords = const [],
    String? audioPath,
  }) async {
    await initialize();

    if (text.trim().isEmpty) {
      throw ArgumentError('句子文本不能为空');
    }
    if (text.length > 500) {
      throw ArgumentError('句子文本不能超过 500 字符');
    }
    if (category.trim().isEmpty) {
      throw ArgumentError('分类名称不能为空');
    }
    if (category.length > 50) {
      throw ArgumentError('分类名称不能超过 50 字符');
    }
    if (keywords.length > 20) {
      throw ArgumentError('关键词不能超过 20 个');
    }

    await _databaseService.updateSentence(
      id: id,
      text: text.trim(),
      translationZh: translationZh,
      category: category.trim(),
      difficulty: difficulty,
      keywords: keywords,
      audioPath: audioPath,
    );
  }

  /// 删除单个句子
  Future<void> deleteSentence(String sentenceId) async {
    await initialize();
    await _databaseService.deleteSentence(sentenceId);
  }

  Future<List<Sentence>> searchSentences(String query) async {
    await initialize();
    return _databaseService.searchSentences(query);
  }

  Future<Sentence> addCustomSentence({
    required String text,
    String? translationZh,
    required String category,
    int difficulty = 2,
    List<String> keywords = const [],
    String? audioPath,
  }) async {
    await initialize();

    // 输入验证
    if (text.trim().isEmpty) {
      throw ArgumentError('句子文本不能为空');
    }
    if (text.length > 500) {
      throw ArgumentError('句子文本不能超过 500 字符');
    }
    if (category.trim().isEmpty) {
      throw ArgumentError('分类名称不能为空');
    }
    if (category.length > 50) {
      throw ArgumentError('分类名称不能超过 50 字符');
    }
    if (keywords.length > 20) {
      throw ArgumentError('关键词不能超过 20 个');
    }

    final sentence = Sentence(
      id: _uuid.v4(),
      text: text.trim(),
      translationZh: translationZh,
      audioPath: audioPath ?? '',
      category: category.trim(),
      difficulty: difficulty,
      keywords: keywords,
      createdAt: DateTime.now(),
    );

    await _databaseService.insertSentences([sentence]);
    return sentence;
  }

  Future<List<Sentence>> getRecommendedSentences({
    required String userId,
    int limit = 5,
  }) async {
    await initialize();
    return _databaseService.getRecommendedSentences(limit);
  }

  Future<Sentence?> getSentenceById(String sentenceId) async {
    await initialize();
    return _databaseService.getSentenceById(sentenceId);
  }

  /// 按分类获取句子数量
  Future<int> getSentenceCountByCategory(String category) async {
    await initialize();
    return _databaseService.getSentenceCountByCategory(category);
  }

  /// 获取所有分类的句子数量
  Future<Map<String, int>> getSentenceCountAllCategories() async {
    await initialize();
    return _databaseService.getSentenceCountAllCategories();
  }

  Future<void> updateSentenceDifficulty(String sentenceId, int newDifficulty) async {
    await initialize();
    await _databaseService.updateSentenceDifficulty(sentenceId, newDifficulty);
  }

  /// 获取句子总数（用于调试）
  Future<int> get totalSentences async {
    await initialize();
    return _databaseService.countSentences();
  }

  /// 随机获取指定数量的句子
  /// [categoryFilter] 可选：按分类筛选
  Future<List<Sentence>> getRandomSentences(
    int count, {
    String? categoryFilter,
  }) async {
    await initialize();
    return _databaseService.getRandomSentences(
      count,
      categoryFilter: categoryFilter,
    );
  }
}
