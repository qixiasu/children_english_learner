import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/sentence_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock rootBundle for loading sentences.json
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (methodCall) async {
      // For web, assets are loaded differently, just handle it
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (byteData) async {
      // The incoming data is just the asset key string (assets/data/sentences.json)
      final buffer = byteData!.buffer;
      final key = utf8.decode(buffer.asUint8List());
      if (key == 'assets/data/sentences.json') {
        final jsonStr = json.encode({
          'categories': [
            {
              'id': 'animals',
              'name': '动物世界',
              'icon': '🐶',
            },
            {
              'id': 'family',
              'name': '家庭生活',
              'icon': '🏠',
            },
          ],
          'sentences': [
            {
              'id': 'test1',
              'text': 'The cat is sleeping.',
              'audio_path': 'assets/test1.wav',
              'category': 'animals',
              'difficulty': 1,
              'keywords': ['cat', 'sleep'],
            },
            {
              'id': 'test2',
              'text': 'The dog is running.',
              'audio_path': 'assets/test2.wav',
              'category': 'animals',
              'difficulty': 2,
              'keywords': ['dog', 'run'],
            },
            {
              'id': 'test3',
              'text': 'My mother is cooking dinner.',
              'audio_path': 'assets/test3.wav',
              'category': 'family',
              'difficulty': 1,
              'keywords': ['mother', 'cook', 'dinner'],
            },
          ]
        });
        return utf8.encode(jsonStr).buffer.asByteData();
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
  });

  group('SentenceRepository', () {
    late SentenceRepository repository;

    setUp(() {
      repository = SentenceRepository();
    });

    test('should initialize and load sentences', () async {
      await repository.initialize();

      final categories = await repository.getAllCategories();
      expect(categories, contains('animals'));
      expect(categories, contains('family'));

      final animalSentences = await repository.getSentencesByCategory('animals');
      expect(animalSentences.length, 2);
      expect(animalSentences[0].text, 'The cat is sleeping.');
      expect(animalSentences[0].difficulty, 1);
      expect(animalSentences[1].text, 'The dog is running.');
      expect(animalSentences[1].difficulty, 2);
    });

    test('should get sentences by category and difficulty', () async {
      await repository.initialize();

      final easyAnimals = await repository.getSentencesByCategoryAndDifficulty('animals', 1);
      expect(easyAnimals.length, 1);
      expect(easyAnimals[0].text, 'The cat is sleeping.');

      final mediumAnimals = await repository.getSentencesByCategoryAndDifficulty('animals', 2);
      expect(mediumAnimals.length, 1);
    });

    test('should search sentences by query', () async {
      await repository.initialize();

      // 搜索包含"cat"的句子
      final catResults = await repository.searchSentences('cat');
      expect(catResults.length, 1);
      expect(catResults[0].text, 'The cat is sleeping.');

      // 搜索包含"running"的句子
      final runningResults = await repository.searchSentences('running');
      expect(runningResults.length, 1);
      expect(runningResults[0].text, 'The dog is running.');

      // 搜索包含"mother"的句子
      final motherResults = await repository.searchSentences('mother');
      expect(motherResults.length, 1);
      expect(motherResults[0].text, 'My mother is cooking dinner.');

      // 搜索不存在的词
      final noResults = await repository.searchSentences('nonexistent');
      expect(noResults.length, 0);
    });

    test('should add custom sentence', () async {
      await repository.initialize();

      final customSentence = await repository.addCustomSentence(
        text: 'I love learning English.',
        category: 'custom',
        difficulty: 1,
        keywords: ['love', 'learn', 'English'],
      );

      expect(customSentence.text, 'I love learning English.');
      expect(customSentence.category, 'custom');
      expect(customSentence.difficulty, 1);
      expect(customSentence.keywords, contains('English'));

      // 验证句子已添加
      final customSentences = await repository.getSentencesByCategory('custom');
      expect(customSentences.length, 1);
      expect(customSentences[0].text, 'I love learning English.');
    });

    test('should get sentence by ID', () async {
      await repository.initialize();

      final sentence = await repository.getSentenceById('test1');
      expect(sentence, isNotNull);
      expect(sentence!.text, 'The cat is sleeping.');
      expect(sentence.category, 'animals');

      final nonExistent = await repository.getSentenceById('nonexistent');
      expect(nonExistent, isNull);
    });

    test('should get sentences grouped by category', () async {
      await repository.initialize();

      final grouped = await repository.getSentencesGroupedByCategory();
      expect(grouped.keys, contains('animals'));
      expect(grouped.keys, contains('family'));

      expect(grouped['animals']!.length, 2);
      expect(grouped['family']!.length, 1);
    });

    test('should get recommended sentences', () async {
      await repository.initialize();

      const userId = 'test_user';
      final recommended = await repository.getRecommendedSentences(userId: userId, limit: 2);

      expect(recommended.length, 2);
      // 由于是随机排序，只验证句子存在
      final allSentences = await repository.getSentencesByCategory('animals');
      final allFamilySentences = await repository.getSentencesByCategory('family');
      final all = [...allSentences, ...allFamilySentences];

      expect(recommended.every((rec) => all.any((s) => s.id == rec.id)), isTrue);
    });
  });
}
