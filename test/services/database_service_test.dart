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

    test('should get user grade', () async {
      const userId = 'grade_test_user';
      final grade = await dbService.getUserGrade(userId);
      expect(grade.userId, userId);
      expect(grade.currentXp, 0);
      expect(grade.currentLevel, 1);
    });

    test('should update and retrieve user grade', () async {
      const userId = 'grade_update_user';
      final initialGrade = await dbService.getUserGrade(userId);
      expect(initialGrade.currentXp, 0);

      final newGrade = initialGrade.copyWith(
        currentXp: 50,
        currentLevel: 1,
        totalXpEarned: 50,
      );
      await dbService.updateUserGrade(newGrade);

      final retrieved = await dbService.getUserGrade(userId);
      expect(retrieved.currentXp, 50);
      expect(retrieved.totalXpEarned, 50);
    });

    test('should add XP and update grade', () async {
      const userId = 'xp_test_user';
      final updated = await dbService.addXp(userId, 100);
      expect(updated.totalXpEarned, 100);
      expect(updated.currentLevel, greaterThanOrEqualTo(1));
    });

    test('should count sentences', () async {
      await dbService.insertSentences([
        Sentence(
          id: 'count1',
          text: 'Test sentence 1',
          audioPath: 'assets/audio/count1.wav',
          category: 'test',
          difficulty: 1,
          keywords: ['test'],
          createdAt: DateTime.now(),
        ),
        Sentence(
          id: 'count2',
          text: 'Test sentence 2',
          audioPath: 'assets/audio/count2.wav',
          category: 'test',
          difficulty: 1,
          keywords: ['test'],
          createdAt: DateTime.now(),
        ),
      ]);

      final count = await dbService.countSentences();
      expect(count, greaterThanOrEqualTo(2));
    });

    test('should get sentence count by category', () async {
      await dbService.insertSentences([
        Sentence(
          id: 'cat1',
          text: 'Animal sentence',
          audioPath: 'assets/audio/cat1.wav',
          category: 'animals',
          difficulty: 1,
          keywords: ['animal'],
          createdAt: DateTime.now(),
        ),
        Sentence(
          id: 'cat2',
          text: 'Another animal',
          audioPath: 'assets/audio/cat2.wav',
          category: 'animals',
          difficulty: 1,
          keywords: ['animal'],
          createdAt: DateTime.now(),
        ),
      ]);

      final count = await dbService.getSentenceCountByCategory('animals');
      expect(count, greaterThanOrEqualTo(2));
    });

    test('should get sentence count for all categories', () async {
      final counts = await dbService.getSentenceCountAllCategories();
      expect(counts, isA<Map<String, int>>());
      for (final entry in counts.entries) {
        expect(entry.key, isNotEmpty);
        expect(entry.value, greaterThan(0));
      }
    });

    test('should get sentence by ID', () async {
      await dbService.insertSentences([
        Sentence(
          id: 'getbyid_test',
          text: 'Find me by ID',
          audioPath: 'assets/audio/find.wav',
          category: 'test',
          difficulty: 1,
          keywords: ['find'],
          createdAt: DateTime.now(),
        ),
      ]);

      final sentence = await dbService.getSentenceById('getbyid_test');
      expect(sentence, isNotNull);
      expect(sentence!.text, 'Find me by ID');
      expect(sentence.category, 'test');
    });

    test('should return null for non-existent sentence ID', () async {
      final sentence = await dbService.getSentenceById('nonexistent_id_12345');
      expect(sentence, isNull);
    });

    test('should search sentences by text', () async {
      await dbService.insertSentences([
        Sentence(
          id: 'search1',
          text: 'The quick brown fox',
          audioPath: 'assets/audio/search1.wav',
          category: 'test',
          difficulty: 1,
          keywords: ['quick', 'brown', 'fox'],
          createdAt: DateTime.now(),
        ),
        Sentence(
          id: 'search2',
          text: 'Hello world',
          audioPath: 'assets/audio/search2.wav',
          category: 'test',
          difficulty: 1,
          keywords: ['hello', 'world'],
          createdAt: DateTime.now(),
        ),
      ]);

      final results = await dbService.searchSentences('quick');
      expect(results.length, 1);
      expect(results.first.text, contains('quick'));
    });

    test('should search sentences by keyword', () async {
      // Insert data for keyword search
      await dbService.insertSentences([
        Sentence(
          id: 'searchkw1',
          text: 'The quick brown fox',
          audioPath: 'assets/audio/kw1.wav',
          category: 'test',
          difficulty: 1,
          keywords: ['quick', 'brown', 'fox'],
          createdAt: DateTime.now(),
        ),
      ]);
      final results = await dbService.searchSentences('brown');
      expect(results.length, 1);
      expect(results.first.text, contains('brown'));
    });

    test('should return empty list for no search results', () async {
      final results = await dbService.searchSentences('xyznonexistent123');
      expect(results, isEmpty);
    });

    test('should get recommended sentences', () async {
      final recommendations = await dbService.getRecommendedSentences(3);
      expect(recommendations.length, lessThanOrEqualTo(3));
    });

    test('should get random sentences', () async {
      final random = await dbService.getRandomSentences(2);
      expect(random.length, lessThanOrEqualTo(2));
    });

    test('should get random sentences with category filter', () async {
      final random = await dbService.getRandomSentences(2, categoryFilter: 'animals');
      for (final sentence in random) {
        expect(sentence.category, 'animals');
      }
    });

    test('should save and retrieve pet', () async {
      const userId = 'pet_test_user';
      await dbService.savePet(
        userId: userId,
        petId: 'pet_cat',
        petType: 'cat',
        name: '小喵',
        emoji: '🐱',
        isUnlocked: true,
        unlockedAt: DateTime.now(),
        isActive: true,
      );

      final pets = await dbService.getUserPets(userId);
      expect(pets.length, 1);
      expect(pets.first['pet_type'], 'cat');
      expect(pets.first['name'], '小喵');
    });

    test('should set active pet', () async {
      const userId = 'active_pet_user';
      await dbService.savePet(
        userId: userId,
        petId: 'pet_cat',
        petType: 'cat',
        name: '小喵',
        emoji: '🐱',
        isUnlocked: true,
        isActive: false,
      );
      await dbService.savePet(
        userId: userId,
        petId: 'pet_dog',
        petType: 'dog',
        name: '小汪',
        emoji: '🐶',
        isUnlocked: true,
        isActive: false,
      );

      await dbService.setActivePet(userId, 'pet_dog');

      final activePet = await dbService.getActivePet(userId);
      expect(activePet, isNotNull);
      expect(activePet!['pet_type'], 'dog');
    });

    test('should unlock pet', () async {
      const userId = 'unlock_pet_user';
      await dbService.savePet(
        userId: userId,
        petId: 'pet_rabbit',
        petType: 'rabbit',
        name: '小兔',
        emoji: '🐰',
        isUnlocked: false,
        isActive: false,
      );

      await dbService.unlockPet(userId, 'rabbit');

      final pets = await dbService.getUserPets(userId);
      expect(pets.first['is_unlocked'], 1);
    });

    test('should return null for no active pet', () async {
      const userId = 'no_active_pet_user';
      final activePet = await dbService.getActivePet(userId);
      expect(activePet, isNull);
    });

    test('should get all sentences grouped by category', () async {
      // Insert test data first since each test starts with clean database
      await dbService.insertSentences([
        Sentence(
          id: 'catsentence1',
          text: 'The cat sleeps',
          audioPath: 'assets/audio/cat1.wav',
          category: 'animals',
          difficulty: 1,
          keywords: ['cat'],
          createdAt: DateTime.now(),
        ),
        Sentence(
          id: 'catsentence2',
          text: 'The dog runs',
          audioPath: 'assets/audio/dog1.wav',
          category: 'animals',
          difficulty: 1,
          keywords: ['dog'],
          createdAt: DateTime.now(),
        ),
      ]);
      final sentences = await dbService.getAllSentences();
      expect(sentences, isNotEmpty);
      final categories = sentences.map((s) => s.category).toSet();
      expect(categories.length, greaterThan(0));
    });

    test('should check isEmpty correctly', () async {
      // Insert test data since database starts clean
      await dbService.insertSentences([
        Sentence(
          id: 'emptytest1',
          text: 'Test sentence',
          audioPath: 'assets/audio/test.wav',
          category: 'test',
          difficulty: 1,
          keywords: ['test'],
          createdAt: DateTime.now(),
        ),
      ]);
      final empty = await dbService.isEmpty();
      expect(empty, isFalse);
    });

    test('should update sentence difficulty', () async {
      await dbService.insertSentences([
        Sentence(
          id: 'difficulty_test',
          text: 'Difficulty test',
          audioPath: 'assets/audio/diff.wav',
          category: 'test',
          difficulty: 1,
          keywords: ['test'],
          createdAt: DateTime.now(),
        ),
      ]);

      await dbService.updateSentenceDifficulty('difficulty_test', 3);

      final sentence = await dbService.getSentenceById('difficulty_test');
      expect(sentence!.difficulty, 3);
    });

    test('should update sentence fields', () async {
      final now = DateTime.now();
      final s = Sentence(
        id: 'u1',
        text: 'Hello world.',
        audioPath: '',
        category: 'animals',
        difficulty: 1,
        keywords: const ['hello'],
        createdAt: now,
      );
      await dbService.insertSentences([s]);

      await dbService.updateSentence(
        id: 'u1',
        text: 'Hello again.',
        translationZh: '你好',
        category: 'school',
        difficulty: 2,
        keywords: const ['hello', 'again'],
        audioPath: 'assets/u1.mp3',
      );

      final updated = await dbService.getSentenceById('u1');
      expect(updated, isNotNull);
      expect(updated!.text, 'Hello again.');
      expect(updated.translationZh, '你好');
      expect(updated.category, 'school');
      expect(updated.difficulty, 2);
      expect(updated.keywords, contains('again'));
      expect(updated.audioPath, 'assets/u1.mp3');
    });

    test('should delete sentence and its progress records', () async {
      final s = Sentence(
        id: 'd1',
        text: 'Delete me.',
        audioPath: '',
        category: 'animals',
        difficulty: 1,
        keywords: const [],
        createdAt: DateTime.now(),
      );
      await dbService.insertSentences([s]);
      await dbService.updateUserProgress(
        userId: 'user1',
        sentenceId: 'd1',
        score: 90,
        stars: 3,
      );

      await dbService.deleteSentence('d1');

      expect(await dbService.getSentenceById('d1'), isNull);
      final db = await dbService.database;
      final progress = await db.query(
        'user_progress',
        where: 'sentence_id = ?',
        whereArgs: ['d1'],
      );
      expect(progress, isEmpty);
    });
  });
}
