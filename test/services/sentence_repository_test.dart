import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:children_english_learner/services/sentence_repository.dart';
import 'package:children_english_learner/services/database_service.dart';
import 'package:children_english_learner/models/sentence.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 初始化sqflite ffi用于测试
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  // Mock path_provider method channel
  const channel = MethodChannel('plugins.flutter.io/path_provider');

  // Mock rootBundle for loading sentences.json
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (methodCall) async {
      if (methodCall.method == 'loadString' &&
          methodCall.arguments == 'assets/data/sentences.json') {
        return json.encode({
          'sentences': [
            {
              'id': 'test1',
              'text': 'The cat is sleeping.',
              'audio_path': 'assets/test1.wav',
              'category': 'animals',
              'difficulty': 1,
              'keywords': ['cat', 'sleep'],
              'created_at': '2024-01-01T00:00:00Z',
            },
            {
              'id': 'test2',
              'text': 'The dog is running.',
              'audio_path': 'assets/test2.wav',
              'category': 'animals',
              'difficulty': 2,
              'keywords': ['dog', 'run'],
              'created_at': '2024-01-01T00:00:00Z',
            },
            {
              'id': 'test3',
              'text': 'My mother is cooking dinner.',
              'audio_path': 'assets/test3.wav',
              'category': 'family',
              'difficulty': 1,
              'keywords': ['mother', 'cook', 'dinner'],
              'created_at': '2024-01-01T00:00:00Z',
            },
          ]
        });
      }
      return null;
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      if (methodCall.method == 'getApplicationDocumentsDirectory') {
        return Directory.systemTemp.path;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('SentenceRepository', () {
    late DatabaseService dbService;
    late SentenceRepository repository;

    setUp(() async {
      // 清理数据库
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, 'english_learner.db');
      await deleteDatabase(path);

      dbService = DatabaseService();
      repository = SentenceRepository(dbService);
    });

    tearDown(() async {
      await dbService.close();
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, 'english_learner.db');
      await deleteDatabase(path);
    });

    test('should initialize and load sentences when empty', () async {
      // 数据库为空时应该加载初始句子
      await repository.initialize();

      final categories = await repository.getAllCategories();
      expect(categories, contains('animals'));
      expect(categories, contains('family'));

      final animalSentences = await repository.getSentencesByCategory('animals');
      expect(animalSentences.length, 3);
      expect(animalSentences[0].text, 'The cat is sleeping.');
      expect(animalSentences[0].difficulty, 1);
      expect(animalSentences[1].text, 'The dog is running in the park.');
      expect(animalSentences[1].difficulty, 2);
    });

    test('should not reload sentences when already populated', () async {
      // 先加载一次
      await repository.initialize();

      // 清除模拟，如果再次调用loadString会抛出异常
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);

      // 再次初始化应该不会调用loadString
      await repository.initialize();

      // 验证句子仍然存在
      final animalSentences = await repository.getSentencesByCategory('animals');
      expect(animalSentences.length, 3);
    });

    test('should get sentences by category and difficulty', () async {
      await repository.initialize();

      final easyAnimals = await repository.getSentencesByCategoryAndDifficulty('animals', 1);
      expect(easyAnimals.length, 1);
      expect(easyAnimals[0].text, 'The cat is sleeping.');

      final mediumAnimals = await repository.getSentencesByCategoryAndDifficulty('animals', 2);
      expect(mediumAnimals.length, 2);
      // 实际有两个难度为2的句子: "The dog is running in the park." 和 "The bird is singing on the tree."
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
      expect(runningResults[0].text, 'The dog is running in the park.');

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

      // 验证句子已保存到数据库
      final customSentences = await repository.getSentencesByCategory('custom');
      expect(customSentences.length, 1);
      expect(customSentences[0].text, 'I love learning English.');
    });

    test('should get sentence by ID', () async {
      await repository.initialize();

      final sentence = await repository.getSentenceById('animal_001');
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

      expect(grouped['animals']!.length, 3);
      expect(grouped['family']!.length, 2);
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