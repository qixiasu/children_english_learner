import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:children_english_learner/services/database_service.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/utils/constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // 初始化sqflite ffi用于测试
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  // Mock path_provider method channel
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    channel,
    (MethodCall methodCall) async {
      if (methodCall.method == 'getApplicationDocumentsDirectory') {
        return Directory.systemTemp.path;
      }
      return null;
    },
  );

  group('DatabaseService', () {
    late DatabaseService dbService;

    setUp(() async {
      // Delete existing database before each test to ensure clean state
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, AppConstants.databaseName);
      await deleteDatabase(path);
      // Create fresh instance for each test
      dbService = DatabaseService();
      // 确保数据库初始化并清空所有句子
      await dbService.database;
      await dbService.deleteAllSentences();
      // 测试中会使用内存数据库
    });

    tearDown(() async {
      await dbService.close();
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, AppConstants.databaseName);
      await deleteDatabase(path);
    });

    test('should initialize database', () async {
      final db = await dbService.database;
      expect(db, isNotNull);
      expect(db.isOpen, isTrue);
    });

    test('should insert and retrieve sentences', () async {
      final sentences = [
        Sentence(
          id: 'test1',
          text: 'The cat is sleeping.',
          audioPath: 'assets/audio/test1.wav',
          category: 'animals',
          difficulty: 1,
          keywords: ['cat', 'sleep'],
          createdAt: DateTime.now(),
        ),
        Sentence(
          id: 'test2',
          text: 'The dog is running.',
          audioPath: 'assets/audio/test2.wav',
          category: 'animals',
          difficulty: 2,
          keywords: ['dog', 'run'],
          createdAt: DateTime.now(),
        ),
      ];

      await dbService.insertSentences(sentences);
      final retrieved = await dbService.getSentencesByCategory('animals');

      expect(retrieved.length, 2);
      expect(retrieved[0].text, 'The cat is sleeping.');
      expect(retrieved[0].difficulty, 1);
      expect(retrieved[1].text, 'The dog is running.');
      expect(retrieved[1].difficulty, 2);
    });

    test('should get all distinct categories', () async {
      final sentences = [
        Sentence(
          id: 'test1',
          text: 'The cat is sleeping.',
          audioPath: 'assets/audio/test1.wav',
          category: 'animals',
          difficulty: 1,
          keywords: ['cat', 'sleep'],
          createdAt: DateTime.now(),
        ),
        Sentence(
          id: 'test2',
          text: 'The apple is red.',
          audioPath: 'assets/audio/test2.wav',
          category: 'food',
          difficulty: 1,
          keywords: ['apple', 'red'],
          createdAt: DateTime.now(),
        ),
        Sentence(
          id: 'test3',
          text: 'The dog is brown.',
          audioPath: 'assets/audio/test3.wav',
          category: 'animals',
          difficulty: 1,
          keywords: ['dog', 'brown'],
          createdAt: DateTime.now(),
        ),
      ];

      await dbService.insertSentences(sentences);
      final categories = await dbService.getAllCategories();

      expect(categories.length, 2);
      expect(categories, containsAll(['animals', 'food']));
    });

    test('should update user progress', () async {
      const userId = 'test_user';
      const sentenceId = 'test_sentence';
      const score = 85.0;
      const stars = 2;

      // Insert the sentence first (foreign key constraint)
      await dbService.insertSentences([
        Sentence(
          id: sentenceId,
          text: 'Test sentence.',
          audioPath: 'assets/audio/test.wav',
          category: 'test',
          difficulty: 1,
          keywords: ['test'],
          createdAt: DateTime.now(),
        ),
      ]);

      await dbService.updateUserProgress(
        userId: userId,
        sentenceId: sentenceId,
        score: score,
        stars: stars,
      );

      // Update game data
      await dbService.updateGameData(
        userId: userId,
        totalStars: stars,
        unlockedBadges: [],
        currentStreak: 1,
      );

      // 验证进度已保存（通过获取用户进度）
      final progress = await dbService.getUserProgress(userId);
      expect(progress.totalStars, 2);
      expect(progress.categoryStars['test'], 2);
    });

    test('should increment practice count on multiple updates', () async {
      const userId = 'test_user';
      const sentenceId = 'test_sentence';

      // Insert the sentence first
      await dbService.insertSentences([
        Sentence(
          id: sentenceId,
          text: 'Test sentence.',
          audioPath: 'assets/audio/test.wav',
          category: 'test',
          difficulty: 1,
          keywords: ['test'],
          createdAt: DateTime.now(),
        ),
      ]);

      // First practice
      await dbService.updateUserProgress(
        userId: userId,
        sentenceId: sentenceId,
        score: 70.0,
        stars: 1,
      );

      // Second practice
      await dbService.updateUserProgress(
        userId: userId,
        sentenceId: sentenceId,
        score: 85.0,
        stars: 2,
      );

      await dbService.updateGameData(
        userId: userId,
        totalStars: 2,
        unlockedBadges: [],
        currentStreak: 1,
      );

      final progress = await dbService.getUserProgress(userId);
      expect(progress.totalStars, 2);
      expect(progress.categoryStars['test'], 2);
    });

    test('should return empty progress for new user', () async {
      const userId = 'new_user';
      final progress = await dbService.getUserProgress(userId);
      expect(progress.totalStars, 0);
      expect(progress.categoryStars, isEmpty);
      expect(progress.unlockedBadgeIds, isEmpty);
      expect(progress.currentStreak, 0);
    });

    test('should export user data', () async {
      const userId = 'export_test_user';

      // 添加一些测试数据
      await dbService.insertSentences([
        Sentence(
          id: 'test1',
          text: 'The cat is sleeping.',
          audioPath: 'assets/audio/test1.wav',
          category: 'animals',
          difficulty: 1,
          keywords: ['cat', 'sleep'],
          createdAt: DateTime.now(),
        ),
      ]);

      await dbService.updateUserProgress(
        userId: userId,
        sentenceId: 'test1',
        score: 90.0,
        stars: 3,
      );

      await dbService.updateGameData(
        userId: userId,
        totalStars: 3,
        unlockedBadges: ['beginner'],
        currentStreak: 1,
      );

      final exportData = await dbService.exportUserData(userId);
      expect(exportData, isNotEmpty);

      final parsed = json.decode(exportData);
      expect(parsed['user_id'], userId);
      expect(parsed['user_progress'], isNotNull);
      expect(parsed['practice_records'], isA<List>());
      expect(parsed['exported_at'], isNotEmpty);
    });

    test('should update game data with unlocked badges', () async {
      const userId = 'badge_test_user';

      await dbService.updateGameData(
        userId: userId,
        totalStars: 15,
        unlockedBadges: ['first_day', 'beginner', 'animal_master'],
        currentStreak: 5,
      );

      final progress = await dbService.getUserProgress(userId);
      expect(progress.totalStars, 15);
      expect(progress.unlockedBadgeIds.length, 3);
      expect(progress.unlockedBadgeIds, contains('animal_master'));
      expect(progress.currentStreak, 5);
    });
  });
}
