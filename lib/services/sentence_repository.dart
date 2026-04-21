import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import '../models/sentence.dart';
import 'database_service.dart';

class SentenceRepository {
  final DatabaseService _dbService;
  final Uuid _uuid = const Uuid();

  SentenceRepository(this._dbService);

  Future<void> initialize() async {
    // 每次都检查，确保句子数据已加载
    // 即使之前初始化过，如果句子为空也重新加载
    final categories = await _dbService.getAllCategories();
    final totalCount = await _dbService.countSentences();
    if (categories.isEmpty || totalCount == 0) {
      // ignore: avoid_print
      print('No sentences found in DB, loading from assets...');
      await _loadInitialSentences();
      final afterCount = await _dbService.countSentences();
      // ignore: avoid_print
      print('Loaded $afterCount sentences from assets');
    }
  }

  Future<void> _loadInitialSentences() async {
    try {
      final jsonString = await rootBundle.loadString('assets/data/sentences.json');
      final jsonData = json.decode(jsonString) as Map<String, dynamic>;

      final sentencesJson = jsonData['sentences'] as List<dynamic>;
      final sentences = sentencesJson.map((sentenceJson) {
        return Sentence.fromJson(sentenceJson as Map<String, dynamic>);
      }).toList();

      await _dbService.insertSentences(sentences);
      // ignore: avoid_print
      print('Loaded ${sentences.length} initial sentences');
    } catch (e) {
      // ignore: avoid_print
      print('Error loading initial sentences: $e');
      rethrow;
    }
  }

  Future<List<Sentence>> getSentencesByCategory(String category) async {
    await initialize();
    return _dbService.getSentencesByCategory(category);
  }

  Future<List<Sentence>> getSentencesByCategoryAndDifficulty(
    String category,
    int difficulty,
  ) async {
    await initialize();
    final allSentences = await getSentencesByCategory(category);
    return allSentences.where((s) => s.difficulty == difficulty).toList();
  }

  Future<List<String>> getAllCategories() async {
    await initialize();
    return _dbService.getAllCategories();
  }

  Future<Map<String, List<Sentence>>> getSentencesGroupedByCategory() async {
    await initialize();
    final categories = await getAllCategories();
    final result = <String, List<Sentence>>{};

    for (final category in categories) {
      final sentences = await getSentencesByCategory(category);
      result[category] = sentences;
    }

    return result;
  }

  Future<List<Sentence>> searchSentences(String query) async {
    await initialize();
    final allCategories = await getAllCategories();
    final results = <Sentence>[];

    for (final category in allCategories) {
      final sentences = await getSentencesByCategory(category);
      final matched = sentences.where((sentence) {
        final lowerQuery = query.toLowerCase();
        return sentence.text.toLowerCase().contains(lowerQuery) ||
            sentence.keywords.any((keyword) => keyword.toLowerCase().contains(lowerQuery));
      }).toList();

      results.addAll(matched);
    }

    return results;
  }

  Future<Sentence> addCustomSentence({
    required String text,
    required String category,
    int difficulty = 2,
    List<String> keywords = const [],
    String? audioPath,
  }) async {
    await initialize();

    final sentence = Sentence(
      id: _uuid.v4(),
      text: text,
      audioPath: audioPath ?? '', // 如果没有音频路径，后续需要生成TTS
      category: category,
      difficulty: difficulty,
      keywords: keywords,
      createdAt: DateTime.now(),
    );

    await _dbService.insertSentences([sentence]);
    return sentence;
  }

  Future<List<Sentence>> getRecommendedSentences({
    required String userId,
    int limit = 5,
  }) async {
    await initialize();

    // 简单推荐算法：随机选择未练习或练习次数少的句子
    final categories = await getAllCategories();
    final allSentences = <Sentence>[];

    for (final category in categories) {
      final sentences = await getSentencesByCategory(category);
      allSentences.addAll(sentences);
    }

    // 随机排序
    allSentences.shuffle();

    return allSentences.take(limit).toList();
  }

  Future<Sentence?> getSentenceById(String sentenceId) async {
    await initialize();

    // 由于数据库服务没有直接按ID查询的方法，这里通过所有分类查找
    final categories = await getAllCategories();

    for (final category in categories) {
      final sentences = await getSentencesByCategory(category);
      final matchingSentences = sentences.where((s) => s.id == sentenceId);
      if (matchingSentences.isNotEmpty) {
        return matchingSentences.first;
      }
    }

    return null;
  }

  Future<void> updateSentenceDifficulty(String sentenceId, int newDifficulty) async {
    // 注意：需要扩展数据库服务以支持更新句子
    // 目前实现为占位符
    // ignore: avoid_print
    print('TODO: Implement updateSentenceDifficulty');
  }
}