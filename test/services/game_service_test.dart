import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:children_english_learner/models/user_progress.dart';
import 'package:children_english_learner/models/user_grade.dart';
import 'package:children_english_learner/models/badge.dart';
import 'package:children_english_learner/services/game_service.dart';
import 'package:children_english_learner/services/database_service.dart';

class MockDatabaseService extends Mock implements DatabaseService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockDatabaseService mockDatabaseService;
  late GameService gameService;

  final testUserProgress = UserProgress(
    userId: 'test_user',
    totalStars: 10,
    currentStreak: 3,
    lastPracticeDate: DateTime.now().subtract(const Duration(days: 1)),
    categoryStars: const {'animals': 5, 'food': 5},
    unlockedBadgeIds: const ['beginner'],
  );

  final testUserGrade = UserGrade(
    userId: 'test_user',
    currentXp: 100,
    currentLevel: 2,
    lastUpdated: DateTime.now(),
    totalXpEarned: 100,
  );

  setUp(() {
    mockDatabaseService = MockDatabaseService();
    gameService = GameService(mockDatabaseService);
  });

  group('GameService - getUserProgress', () {
    test('returns user progress from database', () async {
      when(() => mockDatabaseService.getUserProgress('test_user'))
          .thenAnswer((_) async => testUserProgress);

      final result = await gameService.getUserProgress('test_user');

      expect(result, equals(testUserProgress));
      verify(() => mockDatabaseService.getUserProgress('test_user')).called(1);
    });
  });

  group('GameService - getUserGrade', () {
    test('returns user grade from database', () async {
      when(() => mockDatabaseService.getUserGrade('test_user'))
          .thenAnswer((_) async => testUserGrade);

      final result = await gameService.getUserGrade('test_user');

      expect(result, equals(testUserGrade));
      verify(() => mockDatabaseService.getUserGrade('test_user')).called(1);
    });
  });

  group('GameService - updateProgress', () {
    test('updates progress and returns new progress', () async {
      when(() => mockDatabaseService.getUserProgress('test_user'))
          .thenAnswer((_) async => testUserProgress);
      when(() => mockDatabaseService.updateUserProgress(
            userId: any(named: 'userId'),
            sentenceId: any(named: 'sentenceId'),
            score: any(named: 'score'),
            stars: any(named: 'stars'),
          )).thenAnswer((_) async {});
      when(() => mockDatabaseService.updateGameData(
            userId: any(named: 'userId'),
            totalStars: any(named: 'totalStars'),
            unlockedBadges: any(named: 'unlockedBadges'),
            currentStreak: any(named: 'currentStreak'),
            settings: any(named: 'settings'),
          )).thenAnswer((_) async {});
      when(() => mockDatabaseService.addXp(any(), any()))
          .thenAnswer((_) async => testUserGrade);

      final updatedProgress = testUserProgress.copyWith(totalStars: 13);
      var callCount = 0;
      when(() => mockDatabaseService.getUserProgress('test_user'))
          .thenAnswer((_) async {
        callCount++;
        return callCount == 1 ? testUserProgress : updatedProgress;
      });

      await gameService.updateProgress(
        userId: 'test_user',
        sentenceId: 'sentence_1',
        category: 'animals',
        score: 85.0,
      );

      verify(() => mockDatabaseService.updateUserProgress(
            userId: 'test_user',
            sentenceId: 'sentence_1',
            score: 85.0,
            stars: 2,
          )).called(1);
    });

    test('awards bonus XP for 3-star performance', () async {
      final freshProgress = UserProgress.empty('test_user');
      when(() => mockDatabaseService.getUserProgress('test_user'))
          .thenAnswer((_) async => freshProgress);
      when(() => mockDatabaseService.updateUserProgress(
            userId: any(named: 'userId'),
            sentenceId: any(named: 'sentenceId'),
            score: any(named: 'score'),
            stars: any(named: 'stars'),
          )).thenAnswer((_) async {});
      when(() => mockDatabaseService.updateGameData(
            userId: any(named: 'userId'),
            totalStars: any(named: 'totalStars'),
            unlockedBadges: any(named: 'unlockedBadges'),
            currentStreak: any(named: 'currentStreak'),
            settings: any(named: 'settings'),
          )).thenAnswer((_) async {});
      when(() => mockDatabaseService.addXp(any(), any()))
          .thenAnswer((_) async => testUserGrade);

      final updatedProgress = freshProgress.copyWith(totalStars: 3);
      var callCount = 0;
      when(() => mockDatabaseService.getUserProgress('test_user'))
          .thenAnswer((_) async {
        callCount++;
        return callCount == 1 ? freshProgress : updatedProgress;
      });

      await gameService.updateProgress(
        userId: 'test_user',
        sentenceId: 'sentence_1',
        category: 'animals',
        score: 95.0,
      );

      verify(() => mockDatabaseService.addXp('test_user', 15)).called(1);
    });
  });

  group('GameService - getBadgesWithStatus', () {
    test('returns all badges with unlock status', () async {
      final progressWithBadges = testUserProgress.copyWith(
        unlockedBadgeIds: const ['beginner', 'star_collector'],
      );

      when(() => mockDatabaseService.getUserProgress('test_user'))
          .thenAnswer((_) async => progressWithBadges);

      final badges = await gameService.getBadgesWithStatus('test_user');

      expect(badges.length, equals(defaultBadges.length));
      final beginnerBadge = badges.firstWhere((b) => b.id == 'beginner');
      expect(beginnerBadge.isUnlocked, isTrue);
      expect(beginnerBadge.unlockedAt, isNotNull);
    });

    test('locked badges have null unlockedAt', () async {
      when(() => mockDatabaseService.getUserProgress('test_user'))
          .thenAnswer((_) async => testUserProgress);

      final badges = await gameService.getBadgesWithStatus('test_user');

      final lockedBadge = badges.firstWhere((b) => b.id == 'star_collector');
      expect(lockedBadge.isUnlocked, isFalse);
      expect(lockedBadge.unlockedAt, isNull);
    });
  });

  group('GameService - saveSettings', () {
    test('saves settings to database', () async {
      when(() => mockDatabaseService.getUserProgress('test_user'))
          .thenAnswer((_) async => testUserProgress);
      when(() => mockDatabaseService.updateGameData(
            userId: any(named: 'userId'),
            totalStars: any(named: 'totalStars'),
            unlockedBadges: any(named: 'unlockedBadges'),
            currentStreak: any(named: 'currentStreak'),
            settings: any(named: 'settings'),
          )).thenAnswer((_) async {});

      await gameService.saveSettings('test_user', '{"theme": "dark"}');

      verify(() => mockDatabaseService.updateGameData(
            userId: 'test_user',
            totalStars: testUserProgress.totalStars,
            unlockedBadges: testUserProgress.unlockedBadgeIds,
            currentStreak: testUserProgress.currentStreak,
            settings: '{"theme": "dark"}',
          )).called(1);
    });
  });

  group('GameService - getSettings', () {
    test('returns settings from database', () async {
      when(() => mockDatabaseService.getSettings('test_user'))
          .thenAnswer((_) async => '{"theme": "dark"}');

      final result = await gameService.getSettings('test_user');

      expect(result, equals('{"theme": "dark"}'));
    });

    test('returns null when no settings saved', () async {
      when(() => mockDatabaseService.getSettings('test_user'))
          .thenAnswer((_) async => null);

      final result = await gameService.getSettings('test_user');

      expect(result, isNull);
    });
  });

  group('GameService - getProgressStats', () {
    test('returns complete progress statistics', () async {
      when(() => mockDatabaseService.getUserProgress('test_user'))
          .thenAnswer((_) async => testUserProgress);
      when(() => mockDatabaseService.getUserGrade('test_user'))
          .thenAnswer((_) async => testUserGrade);

      final stats = await gameService.getProgressStats('test_user');

      expect(stats['totalStars'], equals(10));
      expect(stats['currentStreak'], equals(3));
      expect(stats['categoryProgress'], equals({'animals': 5, 'food': 5}));
      expect(stats['badges'], isA<List<Badge>>());
    });
  });
}