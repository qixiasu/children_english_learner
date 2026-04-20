import 'package:children_english_learner/models/user_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserProgress', () {
    group('calculateStarsForScore', () {
      test('returns 3 stars for score >= 90', () {
        final progress = UserProgress.empty('user1');
        expect(progress.calculateStarsForScore(90), equals(3));
        expect(progress.calculateStarsForScore(95), equals(3));
        expect(progress.calculateStarsForScore(100), equals(3));
      });

      test('returns 2 stars for 80 <= score < 90', () {
        final progress = UserProgress.empty('user1');
        expect(progress.calculateStarsForScore(80), equals(2));
        expect(progress.calculateStarsForScore(85), equals(2));
        expect(progress.calculateStarsForScore(89), equals(2));
      });

      test('returns 1 star for 70 <= score < 80', () {
        final progress = UserProgress.empty('user1');
        expect(progress.calculateStarsForScore(70), equals(1));
        expect(progress.calculateStarsForScore(75), equals(1));
        expect(progress.calculateStarsForScore(79), equals(1));
      });

      test('returns 0 stars for score < 70', () {
        final progress = UserProgress.empty('user1');
        expect(progress.calculateStarsForScore(0), equals(0));
        expect(progress.calculateStarsForScore(50), equals(0));
        expect(progress.calculateStarsForScore(69), equals(0));
      });
    });

    test('JSON serialization roundtrip works correctly', () {
      // Arrange
      final progress = UserProgress(
        userId: 'user1',
        totalStars: 45,
        categoryStars: {'animals': 10, 'family': 15, 'food': 20},
        unlockedBadgeIds: ['beginner', 'star_collector'],
        lastPracticeDate: DateTime(2024, 1, 1),
        currentStreak: 5,
      );

      // Act
      final json = progress.toJson();
      final restored = UserProgress.fromJson(json);

      // Assert
      expect(restored.userId, progress.userId);
      expect(restored.totalStars, progress.totalStars);
      expect(restored.categoryStars, progress.categoryStars);
      expect(restored.unlockedBadgeIds, progress.unlockedBadgeIds);
      expect(restored.lastPracticeDate, progress.lastPracticeDate);
      expect(restored.currentStreak, progress.currentStreak);
    });

    test('empty constructor creates empty progress', () {
      final progress = UserProgress.empty('user1');
      expect(progress.userId, equals('user1'));
      expect(progress.totalStars, equals(0));
      expect(progress.categoryStars, isEmpty);
      expect(progress.unlockedBadgeIds, isEmpty);
      expect(progress.currentStreak, equals(0));
    });

    test('copyWith creates modified copy correctly', () {
      // Arrange
      final original = UserProgress(
        userId: 'user1',
        totalStars: 45,
        categoryStars: {'animals': 10},
        unlockedBadgeIds: ['beginner'],
        lastPracticeDate: DateTime(2024, 1, 1),
        currentStreak: 5,
      );

      // Act
      final modified = original.copyWith(
        totalStars: 48,
        currentStreak: 6,
      );

      // Assert
      expect(modified.userId, equals('user1'));
      expect(modified.totalStars, equals(48));
      expect(modified.categoryStars, equals({'animals': 10}));
      expect(modified.unlockedBadgeIds, equals(['beginner']));
      expect(modified.lastPracticeDate, equals(DateTime(2024, 1, 1)));
      expect(modified.currentStreak, equals(6));
    });

    test('categoryStars is unmodifiable', () {
      // Arrange
      final json = {
        'user_id': 'user1',
        'total_stars': 10,
        'category_stars': {'animals': 5},
        'unlocked_badge_ids': <String>[],
        'last_practice_date': DateTime(2024, 1, 1).toIso8601String(),
        'current_streak': 3,
      };
      final progress = UserProgress.fromJson(json);

      // Act & Assert
      expect(() => progress.categoryStars['animals'] = 10,
          throwsUnsupportedError);
      expect(() => progress.categoryStars.clear(), throwsUnsupportedError);
    });

    test('unlockedBadgeIds is unmodifiable', () {
      // Arrange
      final json = {
        'user_id': 'user1',
        'total_stars': 10,
        'category_stars': <String, int>{},
        'unlocked_badge_ids': ['beginner'],
        'last_practice_date': DateTime(2024, 1, 1).toIso8601String(),
        'current_streak': 3,
      };
      final progress = UserProgress.fromJson(json);

      // Act & Assert
      expect(() => progress.unlockedBadgeIds.add('new_badge'),
          throwsUnsupportedError);
      expect(() => progress.unlockedBadgeIds.clear(),
          throwsUnsupportedError);
    });
  });
}
