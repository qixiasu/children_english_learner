import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/whisper_model_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  group('WhisperModelManager', () {
    late WhisperModelManager manager;

    setUp(() {
      manager = WhisperModelManager();
    });

    test('默认使用 tiny 模型', () {
      expect(manager.currentModel, equals(WhisperModelSize.tiny));
    });

    test('切换模型大小', () {
      manager.setModelSize(WhisperModelSize.base);
      expect(manager.currentModel, equals(WhisperModelSize.base));
    });

    test('检查模型是否已加载', () {
      expect(manager.isModelLoaded, isFalse);
    });

    test('获取模型路径', () async {
      final path = await manager.getModelPath();
      expect(path, contains('whisper'));
    });
  });
}