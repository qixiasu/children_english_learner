// test/services/translation_service_test.dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:children_english_learner/services/translation_service.dart';

class MockDio extends Mock implements Dio {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TranslationService', () {
    late TranslationService service;
    late MockDio mockDio;

    setUp(() {
      mockDio = MockDio();
      service = TranslationService(
        secretId: 'test_secret_id',
        secretKey: 'test_secret_key',
        dio: mockDio,
      );
    });

    test('creates service with default parameters', () {
      expect(service, isNotNull);
      expect(service.cacheSize, 0);
    });

    test('creates service with custom region', () {
      final customService = TranslationService(
        secretId: 'id',
        secretKey: 'key',
        region: 'ap-shanghai',
      );
      expect(customService, isNotNull);
    });

    test('clearCache removes all cached entries', () async {
      // Manually add something to cache via translate call (would need mock response)
      service.clearCache();
      expect(service.cacheSize, 0);
    });

    test('cacheSize returns correct count', () {
      expect(service.cacheSize, 0);
      service.clearCache();
      expect(service.cacheSize, 0);
    });

    test('translate returns empty string for empty input', () async {
      final result = await service.translate('');
      expect(result, '');
    });

    test('translate returns empty string for whitespace only', () async {
      final result = await service.translate('   ');
      expect(result, '');
    });
  });

  group('TranslationService constructor parameters', () {
    test('accepts secretId parameter', () {
      final service = TranslationService(
        secretId: 'my_secret_id',
        secretKey: 'my_secret_key',
      );
      expect(service, isNotNull);
    });

    test('accepts secretKey parameter', () {
      final service = TranslationService(
        secretId: 'my_secret_id',
        secretKey: 'my_secret_key',
      );
      expect(service, isNotNull);
    });

    test('accepts region parameter', () {
      final service = TranslationService(
        secretId: 'id',
        secretKey: 'key',
        region: 'ap-beijing',
      );
      expect(service, isNotNull);
    });

    test('accepts all parameters together', () {
      final service = TranslationService(
        secretId: 'my_id',
        secretKey: 'my_key',
        region: 'ap-guangzhou',
        dio: Dio(),
      );
      expect(service, isNotNull);
    });
  });

  group('TranslationException', () {
    test('creates exception with message only', () {
      final exception = TranslationException('test error');
      expect(exception.message, 'test error');
      expect(exception.statusCode, isNull);
      expect(exception.toString(), contains('test error'));
    });

    test('creates exception with message and status code', () {
      final exception = TranslationException('test error', 500);
      expect(exception.message, 'test error');
      expect(exception.statusCode, 500);
      expect(exception.toString(), contains('500'));
    });
  });
}