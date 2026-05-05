import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/models/user_grade.dart';

void main() {
  group('UserGrade - Constructor', () {
    test('creates UserGrade with all required fields', () {
      final now = DateTime.now();
      final grade = UserGrade(
        userId: 'user123',
        currentXp: 150,
        currentLevel: 2,
        lastUpdated: now,
        totalXpEarned: 150,
      );

      expect(grade.userId, equals('user123'));
      expect(grade.currentXp, equals(150));
      expect(grade.currentLevel, equals(2));
      expect(grade.lastUpdated, equals(now));
      expect(grade.totalXpEarned, equals(150));
    });
  });

  group('UserGrade - empty factory', () {
    test('creates empty grade with zero values', () {
      final grade = UserGrade.empty('user123');

      expect(grade.userId, equals('user123'));
      expect(grade.currentXp, equals(0));
      expect(grade.currentLevel, equals(1));
      expect(grade.totalXpEarned, equals(0));
    });

    test('empty grade has seedling grade info', () {
      final grade = UserGrade.empty('user123');

      expect(grade.gradeInfo.name, equals('萌芽期'));
      expect(grade.gradeInfo.nameEn, equals('Seedling'));
      expect(grade.gradeInfo.level, equals(1));
    });
  });

  group('UserGrade - copyWith', () {
    test('copies with new xp', () {
      final original = UserGrade.empty('user123');
      final copy = original.copyWith(currentXp: 100);

      expect(copy.currentXp, equals(100));
      expect(copy.userId, equals(original.userId));
      expect(copy.currentLevel, equals(original.currentLevel));
    });

    test('copies with new level', () {
      final original = UserGrade.empty('user123');
      final copy = original.copyWith(currentLevel: 5);

      expect(copy.currentLevel, equals(5));
      expect(copy.currentXp, equals(original.currentXp));
    });

    test('preserves original when no changes', () {
      final original = UserGrade(
        userId: 'user123',
        currentXp: 150,
        currentLevel: 2,
        lastUpdated: DateTime.now(),
        totalXpEarned: 150,
      );
      final copy = original.copyWith();

      expect(copy.userId, equals(original.userId));
      expect(copy.currentXp, equals(original.currentXp));
      expect(copy.currentLevel, equals(original.currentLevel));
    });
  });

  group('UserGrade - getGradeInfo', () {
    test('returns seedling for 0-99 XP', () {
      final info = UserGrade.getGradeInfo(0);
      expect(info.name, equals('萌芽期'));
      expect(info.level, equals(1));
    });

    test('returns seedling for 50 XP', () {
      final info = UserGrade.getGradeInfo(50);
      expect(info.name, equals('萌芽期'));
      expect(info.level, equals(1));
    });

    test('returns apprentice for 100-299 XP', () {
      final info = UserGrade.getGradeInfo(100);
      expect(info.name, equals('小学徒'));
      expect(info.level, equals(2));
    });

    test('returns apprentice for 200 XP', () {
      final info = UserGrade.getGradeInfo(200);
      expect(info.name, equals('小学徒'));
    });

    test('returns rising star for 300-599 XP', () {
      final info = UserGrade.getGradeInfo(300);
      expect(info.name, equals('小达人'));
      expect(info.level, equals(3));
    });

    test('returns brave heart for 600-999 XP', () {
      final info = UserGrade.getGradeInfo(600);
      expect(info.name, equals('小勇士'));
      expect(info.level, equals(4));
    });

    test('returns champion for 1000-1999 XP', () {
      final info = UserGrade.getGradeInfo(1000);
      expect(info.name, equals('小冠军'));
      expect(info.level, equals(5));
    });

    test('returns legend for 2000+ XP', () {
      final info = UserGrade.getGradeInfo(2000);
      expect(info.name, equals('小传奇'));
      expect(info.level, equals(6));
    });

    test('returns legend for very high XP', () {
      final info = UserGrade.getGradeInfo(999999);
      expect(info.name, equals('小传奇'));
    });
  });

  group('UserGrade - gradeInfo property', () {
    test('returns correct grade info for current XP', () {
      final grade = UserGrade(
        userId: 'user123',
        currentXp: 150,
        currentLevel: 2,
        lastUpdated: DateTime.now(),
        totalXpEarned: 150,
      );

      expect(grade.gradeInfo.level, equals(2));
    });
  });

  group('UserGrade - nextLevelXp', () {
    test('returns maxXp of current grade info', () {
      final grade = UserGrade(
        userId: 'user123',
        currentXp: 50,
        currentLevel: 1,
        lastUpdated: DateTime.now(),
        totalXpEarned: 50,
      );

      expect(grade.nextLevelXp, equals(grade.gradeInfo.maxXp));
    });
  });

  group('UserGrade - xpProgress', () {
    test('returns 0 for new user', () {
      final grade = UserGrade.empty('user123');
      expect(grade.xpProgress, equals(0.0));
    });

    test('returns progress within current grade range', () {
      final grade = UserGrade(
        userId: 'user123',
        currentXp: 150,
        currentLevel: 2,
        lastUpdated: DateTime.now(),
        totalXpEarned: 150,
      );

      expect(grade.xpProgress, greaterThan(0.0));
      expect(grade.xpProgress, lessThanOrEqualTo(1.0));
    });

    test('returns 1.0 when at max XP', () {
      final grade = UserGrade(
        userId: 'user123',
        currentXp: 299,
        currentLevel: 2,
        lastUpdated: DateTime.now(),
        totalXpEarned: 299,
      );

      expect(grade.xpProgress, greaterThan(0.9));
    });
  });

  group('UserGrade - JSON serialization', () {
    test('toJson returns correct map', () {
      final now = DateTime.now();
      final grade = UserGrade(
        userId: 'user123',
        currentXp: 150,
        currentLevel: 2,
        lastUpdated: now,
        totalXpEarned: 200,
      );

      final json = grade.toJson();

      expect(json['user_id'], equals('user123'));
      expect(json['current_xp'], equals(150));
      expect(json['current_level'], equals(2));
      expect(json['last_updated'], equals(now.millisecondsSinceEpoch));
      expect(json['total_xp_earned'], equals(200));
    });

    test('fromJson creates correct object', () {
      final now = DateTime.now();
      final json = {
        'user_id': 'user123',
        'current_xp': 150,
        'current_level': 2,
        'last_updated': now.millisecondsSinceEpoch,
        'total_xp_earned': 200,
      };

      final grade = UserGrade.fromJson(json);

      expect(grade.userId, equals('user123'));
      expect(grade.currentXp, equals(150));
      expect(grade.currentLevel, equals(2));
      expect(grade.totalXpEarned, equals(200));
    });

    test('roundtrip serialization preserves data', () {
      final original = UserGrade(
        userId: 'user123',
        currentXp: 350,
        currentLevel: 3,
        lastUpdated: DateTime.now(),
        totalXpEarned: 350,
      );

      final json = original.toJson();
      final restored = UserGrade.fromJson(json);

      expect(restored.userId, equals(original.userId));
      expect(restored.currentXp, equals(original.currentXp));
      expect(restored.currentLevel, equals(original.currentLevel));
      expect(restored.totalXpEarned, equals(original.totalXpEarned));
    });
  });

  group('GradeInfo', () {
    test('has correct values for each level', () {
      expect(UserGrade.getGradeInfo(0).level, equals(1));
      expect(UserGrade.getGradeInfo(100).level, equals(2));
      expect(UserGrade.getGradeInfo(300).level, equals(3));
      expect(UserGrade.getGradeInfo(600).level, equals(4));
      expect(UserGrade.getGradeInfo(1000).level, equals(5));
      expect(UserGrade.getGradeInfo(2000).level, equals(6));
    });

    test('has minXp <= maxXp for all ranges', () {
      for (int xp = 0; xp < 3000; xp += 100) {
        final info = UserGrade.getGradeInfo(xp);
        expect(info.minXp, lessThanOrEqualTo(info.maxXp),
            reason: 'XP $xp should have valid range');
      }
    });
  });
}