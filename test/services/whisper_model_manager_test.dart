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

    test('loadModel 后 isModelLoaded 变为 true', () async {
      await manager.loadModel();
      expect(manager.isModelLoaded, isTrue);
    });

    test('loadModel 后 modelPath 被缓存', () async {
      final path1 = await manager.getModelPath();
      await manager.loadModel();
      expect(manager.modelPath, equals(path1));
    });

    test('unloadModel 清除 isModelLoaded 和 modelPath', () async {
      await manager.loadModel();
      expect(manager.isModelLoaded, isTrue);

      await manager.unloadModel();

      expect(manager.isModelLoaded, isFalse);
      expect(manager.modelPath, isNull);
    });

    test('setModelSize 切换大小时重置加载状态', () async {
      await manager.loadModel();
      expect(manager.isModelLoaded, isTrue);

      manager.setModelSize(WhisperModelSize.base);

      expect(manager.isModelLoaded, isFalse);
      expect(manager.currentModel, equals(WhisperModelSize.base));
    });

    test('setModelSize 切换到相同大小应是无操作', () async {
      await manager.loadModel();
      final originalPath = manager.modelPath;

      manager.setModelSize(WhisperModelSize.tiny); // already tiny

      // Should NOT reset state since it's the same size
      expect(manager.isModelLoaded, isTrue);
      expect(manager.modelPath, equals(originalPath));
    });
  });
}