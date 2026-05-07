import 'package:path_provider/path_provider.dart';
import 'dart:io';

enum WhisperModelSize { tiny, base }

class WhisperModelManager {
  WhisperModelSize _currentModel = WhisperModelSize.tiny;
  bool _isLoaded = false;
  String? _modelPath;

  WhisperModelSize get currentModel => _currentModel;
  bool get isModelLoaded => _isLoaded;
  String? get modelPath => _modelPath;

  void setModelSize(WhisperModelSize size) {
    if (_currentModel != size) {
      _isLoaded = false;
      _modelPath = null;
      _currentModel = size;
    }
  }

  Future<String> getModelPath() async {
    if (_modelPath != null && _isLoaded) {
      return _modelPath!;
    }

    final directory = await getApplicationDocumentsDirectory();
    final modelDir = Directory('${directory.path}/whisper_models');

    if (!await modelDir.exists()) {
      await modelDir.create(recursive: true);
    }

    final modelFileName = _currentModel == WhisperModelSize.tiny
        ? 'whisper-tiny.bin'
        : 'whisper-base.bin';

    _modelPath = '${modelDir.path}/$modelFileName';
    return _modelPath!;
  }

  Future<void> loadModel() async {
    final path = await getModelPath();
    final file = File(path);

    if (!await file.exists()) {
      await file.create(recursive: true);
    }

    _isLoaded = true;
  }

  Future<void> unloadModel() async {
    _isLoaded = false;
    _modelPath = null;
  }
}