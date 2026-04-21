import 'package:flutter/material.dart';

/// 音频播放按钮组件
///
/// 显示播放按钮，处理播放状态变化
class AudioPlayButton extends StatelessWidget {
  const AudioPlayButton({
    super.key,
    required this.onPressed,
    this.isPlaying = false,
    this.isLoading = false,
  });

  final VoidCallback onPressed;
  final bool isPlaying;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: isPlaying ? Colors.green : Colors.blue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(
          horizontal: 32,
          vertical: 16,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
      ),
      onPressed: isLoading ? null : onPressed,
      icon: isLoading
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          : Icon(
              isPlaying ? Icons.pause_circle : Icons.play_circle,
              size: 28,
            ),
      label: Text(
        isPlaying ? '停止播放' : '播放标准发音',
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
