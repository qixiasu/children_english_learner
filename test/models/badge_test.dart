import 'package:children_english_learner/models/badge.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Badge', () {
    test('JSON serialization roundtrip works correctly with unlocked date', () {
      // Arrange
      final badge = Badge(
        id: 'beginner',
        name: 'Beginner',
        icon: '🎓',
        description: 'Complete your first sentence',
        type: BadgeType.completion,
        unlockThreshold: 1,
        unlockedAt: DateTime(2024, 1, 1),
      );

      // Act
      final json = badge.toJson();
      final restored = Badge.fromJson(json);

      // Assert
      expect(restored.id, badge.id);
      expect(restored.name, badge.name);
      expect(restored.icon, badge.icon);
      expect(restored.description, badge.description);
      expect(restored.type, badge.type);
      expect(restored.unlockThreshold, badge.unlockThreshold);
      expect(restored.unlockedAt, badge.unlockedAt);
      expect(restored.isUnlocked, isTrue);
    });

    test('JSON serialization roundtrip works correctly with null unlocked date', () {
      // Arrange
      const badge = Badge(
        id: 'beginner',
        name: 'Beginner',
        icon: '🎓',
        description: 'Complete your first sentence',
        type: BadgeType.completion,
        unlockThreshold: 1,
      );

      // Act
      final json = badge.toJson();
      final restored = Badge.fromJson(json);

      // Assert
      expect(restored.id, badge.id);
      expect(restored.name, badge.name);
      expect(restored.icon, badge.icon);
      expect(restored.description, badge.description);
      expect(restored.type, badge.type);
      expect(restored.unlockThreshold, badge.unlockThreshold);
      expect(restored.unlockedAt, isNull);
      expect(restored.isUnlocked, isFalse);
    });

    test('fromJson handles unknown badge type gracefully', () {
      // Arrange
      final json = {
        'id': 'custom',
        'name': 'Custom',
        'icon': '🌟',
        'description': 'Custom badge',
        'type': 'non_existent_type',
        'unlock_threshold': 5,
      };

      // Act
      final badge = Badge.fromJson(json);

      // Assert
      expect(badge.type, equals(BadgeType.completion));
    });

    test('const constructor works correctly', () {
      const badge = Badge(
        id: 'test',
        name: 'Test',
        icon: '🧪',
        description: 'Test badge',
        type: BadgeType.accuracy,
        unlockThreshold: 10,
      );

      expect(badge.id, equals('test'));
      expect(badge.unlockedAt, isNull);
      expect(badge.isUnlocked, isFalse);
    });

    test('defaultBadges list is correctly const', () {
      expect(defaultBadges, isNotEmpty);
      expect(defaultBadges.length, equals(13));
      // Check that first badge has correct values
      expect(defaultBadges.first.id, equals('beginner'));
      expect(defaultBadges.first.type, equals(BadgeType.completion));
    });
  });
}
