import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/models/app_settings.dart';

void main() {
  group('AppSettings', () {
    test('default constructor creates settings with correct default values', () {
      const settings = AppSettings();

      expect(settings.autoPlayEnabled, isTrue);
      expect(settings.playbackFeedbackEnabled, isTrue);
      expect(settings.volume, equals(1.0));
      expect(settings.darkModeEnabled, isFalse);
      expect(settings.userName, equals('小达人'));
      expect(settings.avatarColorSeed, equals(0));
    });

    test('copyWith creates modified copy without changing original', () {
      const original = AppSettings();

      final modified = original.copyWith(
        autoPlayEnabled: false,
        playbackFeedbackEnabled: false,
        volume: 0.5,
        darkModeEnabled: true,
        userName: '测试用户',
        avatarColorSeed: 5,
      );

      // Original should remain unchanged
      expect(original.autoPlayEnabled, isTrue);
      expect(original.volume, equals(1.0));

      // Modified should have new values
      expect(modified.autoPlayEnabled, isFalse);
      expect(modified.playbackFeedbackEnabled, isFalse);
      expect(modified.volume, equals(0.5));
      expect(modified.darkModeEnabled, isTrue);
      expect(modified.userName, equals('测试用户'));
      expect(modified.avatarColorSeed, equals(5));
    });

    test('copyWith with null arguments preserves original values', () {
      const original = AppSettings(
        autoPlayEnabled: false,
        userName: '原有用户',
      );

      final modified = original.copyWith();

      expect(modified.autoPlayEnabled, isFalse);
      expect(modified.userName, equals('原有用户'));
      expect(modified.volume, equals(1.0));
    });

    test('JSON serialization roundtrip works correctly', () {
      const settings = AppSettings(
        autoPlayEnabled: false,
        playbackFeedbackEnabled: true,
        volume: 0.75,
        darkModeEnabled: true,
        userName: 'JSON测试',
        avatarColorSeed: 3,
      );

      final json = settings.toJson();
      final restored = AppSettings.fromJson(json);

      expect(restored.autoPlayEnabled, equals(settings.autoPlayEnabled));
      expect(restored.playbackFeedbackEnabled, equals(settings.playbackFeedbackEnabled));
      expect(restored.volume, equals(settings.volume));
      expect(restored.darkModeEnabled, equals(settings.darkModeEnabled));
      expect(restored.userName, equals(settings.userName));
      expect(restored.avatarColorSeed, equals(settings.avatarColorSeed));
    });

    test('fromJson handles partial data gracefully', () {
      final partialJson = <String, dynamic>{
        'userName': '部分数据用户',
      };

      final settings = AppSettings.fromJson(partialJson);

      expect(settings.userName, equals('部分数据用户'));
      expect(settings.autoPlayEnabled, isTrue); // default
      expect(settings.volume, equals(1.0)); // default
    });

    test('fromJson handles empty map gracefully', () {
      final settings = AppSettings.fromJson(<String, dynamic>{});

      expect(settings.autoPlayEnabled, isTrue);
      expect(settings.userName, equals('小达人'));
      expect(settings.avatarColorSeed, equals(0));
    });

    test('equality comparison works correctly', () {
      const settings1 = AppSettings(userName: '用户A', volume: 0.8);
      const settings2 = AppSettings(userName: '用户A', volume: 0.8);
      const settings3 = AppSettings(userName: '用户B', volume: 0.8);

      expect(settings1, equals(settings2));
      expect(settings1, isNot(equals(settings3)));
    });

    test('hashCode works correctly for equality', () {
      const settings1 = AppSettings(userName: '用户A', volume: 0.8);
      const settings2 = AppSettings(userName: '用户A', volume: 0.8);

      expect(settings1.hashCode, equals(settings2.hashCode));
    });
  });
}
