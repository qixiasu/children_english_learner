import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import '../models/sentence.dart';

class SentenceRepository {
  final Uuid _uuid = const Uuid();
  List<Sentence> _allSentences = [];
  bool _isInitialized = false;

  SentenceRepository();

  Future<void> initialize() async {
    if (_isInitialized && _allSentences.isNotEmpty) return;

    try {
      // ignore: avoid_print
      print('Loading sentences from assets...');
      final jsonString = await rootBundle.loadString('assets/data/sentences.json');
      final jsonData = json.decode(jsonString) as Map<String, dynamic>;

      final sentencesJson = jsonData['sentences'] as List<dynamic>;
      _allSentences = sentencesJson.map((sentenceJson) {
        return Sentence.fromJson(sentenceJson as Map<String, dynamic>);
      }).toList();

      _isInitialized = true;
      // ignore: avoid_print
      print('Loaded ${_allSentences.length} sentences from assets');
    } catch (e) {
      // ignore: avoid_print
      print('Error loading sentences from assets: $e');
      rethrow;
    }
  }

  Future<List<Sentence>> getSentencesByCategory(String category) async {
    await initialize();
    return _allSentences.where((s) => s.category == category).toList();
  }

  Future<List<Sentence>> getSentencesByCategoryAndDifficulty(
    String category,
    int difficulty,
  ) async {
    await initialize();
    return _allSentences
        .where((s) => s.category == category && s.difficulty == difficulty)
        .toList();
  }

  Future<List<String>> getAllCategories() async {
    await initialize();
    final categories = _allSentences.map((s) => s.category).toSet().toList();
    categories.sort();
    return categories;
  }

  Future<Map<String, List<Sentence>>> getSentencesGroupedByCategory() async {
    await initialize();
    final result = <String, List<Sentence>>{};
    final categories = await getAllCategories();

    for (final category in categories) {
      result[category] = await getSentencesByCategory(category);
    }

    return result;
  }

  Future<List<Sentence>> searchSentences(String query) async {
    await initialize();
    final results = <Sentence>[];
    final lowerQuery = query.toLowerCase();

    for (final sentence in _allSentences) {
      if (sentence.text.toLowerCase().contains(lowerQuery) ||
          sentence.keywords.any((keyword) => keyword.toLowerCase().contains(lowerQuery))) {
        results.add(sentence);
      }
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
      audioPath: audioPath ?? '',
      category: category,
      difficulty: difficulty,
      keywords: keywords,
      createdAt: DateTime.now(),
    );

    _allSentences.add(sentence);
    return sentence;
  }

  Future<List<Sentence>> getRecommendedSentences({
    required String userId,
    int limit = 5,
  }) async {
    await initialize();

    // 简单推荐算法：随机选择
    final shuffled = List<Sentence>.from(_allSentences)..shuffle();
    return shuffled.take(limit).toList();
  }

  Future<Sentence?> getSentenceById(String sentenceId) async {
    await initialize();

    try {
      return _allSentences.firstWhere((s) => s.id == sentenceId);
    } on StateError {
      return null;
    }
  }

  Future<void> updateSentenceDifficulty(String sentenceId, int newDifficulty) async {
    await initialize();
    final index = _allSentences.indexWhere((s) => s.id == sentenceId);
    if (index >= 0) {
      // 由于 Sentence 是不可变的，这里无法直接修改
      // 对于自定义句子功能，这个方法可以留待后续实现
      // ignore: avoid_print
      print('TODO: updateSentenceDifficulty not implemented for in-memory repo');
    }
  }

  /// 获取句子总数（用于调试）
  int get totalSentences => _allSentences.length;
}