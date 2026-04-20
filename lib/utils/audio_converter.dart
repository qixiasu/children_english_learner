// lib/utils/audio_converter.dart
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

class AudioConverter {
  static const int _noiseThreshold = 100;

  static Future<String> convertToWav(
    String sourcePath, {
    required int sampleRate,
    required int channels,
  }) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw Exception('Source file does not exist: $sourcePath');
    }

    final tempDir = await getTemporaryDirectory();
    final outputPath = '${tempDir.path}/converted_${DateTime.now().millisecondsSinceEpoch}.wav';
    final outputFile = File(outputPath);

    // 读取原始音频数据
    final sourceBytes = await sourceFile.readAsBytes();

    // 创建WAV文件头
    final wavHeader = _createWavHeader(
      dataSize: sourceBytes.length,
      sampleRate: sampleRate,
      channels: channels,
      bitsPerSample: 16,
    );

    // 写入WAV文件
    await outputFile.writeAsBytes([
      ...wavHeader,
      ...sourceBytes,
    ]);

    return outputPath;
  }

  static Uint8List _createWavHeader({
    required int dataSize,
    required int sampleRate,
    required int channels,
    required int bitsPerSample,
  }) {
    final byteRate = sampleRate * channels * bitsPerSample ~/ 8;
    final blockAlign = channels * bitsPerSample ~/ 8;
    final totalSize = 36 + dataSize;

    final header = Uint8List(44);
    var offset = 0;

    // RIFF chunk descriptor
    _writeString(header, offset, 'RIFF'); offset += 4;
    _writeUint32(header, offset, totalSize); offset += 4;
    _writeString(header, offset, 'WAVE'); offset += 4;

    // fmt sub-chunk
    _writeString(header, offset, 'fmt '); offset += 4;
    _writeUint32(header, offset, 16); offset += 4; // Subchunk1Size
    _writeUint16(header, offset, 1); offset += 2; // AudioFormat (PCM)
    _writeUint16(header, offset, channels); offset += 2;
    _writeUint32(header, offset, sampleRate); offset += 4;
    _writeUint32(header, offset, byteRate); offset += 4;
    _writeUint16(header, offset, blockAlign); offset += 2;
    _writeUint16(header, offset, bitsPerSample); offset += 2;

    // data sub-chunk
    _writeString(header, offset, 'data'); offset += 4;
    _writeUint32(header, offset, dataSize);

    return header;
  }

  static void _writeString(Uint8List data, int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      data[offset + i] = value.codeUnitAt(i);
    }
  }

  static void _writeUint16(Uint8List data, int offset, int value) {
    data[offset] = value & 0xFF;
    data[offset + 1] = (value >> 8) & 0xFF;
  }

  static void _writeUint32(Uint8List data, int offset, int value) {
    data[offset] = value & 0xFF;
    data[offset + 1] = (value >> 8) & 0xFF;
    data[offset + 2] = (value >> 16) & 0xFF;
    data[offset + 3] = (value >> 24) & 0xFF;
  }

  // 降噪处理（简单实现）
  static Future<String> applyNoiseReduction(String audioPath) async {
    final file = File(audioPath);
    final bytes = await file.readAsBytes();

    // 简单的降噪算法：移除低振幅样本
    final processedBytes = Float64List(bytes.length ~/ 2);
    var outputIndex = 0;

    for (var i = 0; i < bytes.length; i += 2) {
      final sample = ((bytes[i] & 0xFF) | ((bytes[i + 1] & 0xFF) << 8)).toSigned(16);

      // 简单的阈值滤波
      if (sample.abs() > _noiseThreshold) {
        processedBytes[outputIndex++] = sample.toDouble();
      } else {
        processedBytes[outputIndex++] = 0.0;
      }
    }

    // 保存处理后的音频
    final tempDir = await getTemporaryDirectory();
    final outputPath = '${tempDir.path}/denoised_${DateTime.now().millisecondsSinceEpoch}.wav';
    final outputFile = File(outputPath);

    // 转换回16位PCM并保存
    final outputBytes = Uint8List(processedBytes.length * 2);
    for (var i = 0; i < processedBytes.length; i++) {
      final sample = processedBytes[i].toInt();
      outputBytes[i * 2] = sample & 0xFF;
      outputBytes[i * 2 + 1] = (sample >> 8) & 0xFF;
    }

    await outputFile.writeAsBytes(outputBytes);
    return outputPath;
  }
}
