# TTS 与翻译服务设计方案

## 目标

为口语喵 App 添加在线 TTS（文字转语音）和动态翻译功能，使应用在播放句子时无需依赖预录制的本地音频文件，从而减少 app 体积。

## 需求概述

- **TTS**：使用 `flutter_tts` 插件，通过系统/网络 TTS 引擎将英文句子转为语音
- **翻译**：调用腾讯云翻译 API，实时将英文翻译为中文显示
- **缓存**：仅内存缓存，不持久化，避免存储管理复杂性
- **兼容性**：保留现有本地音频播放逻辑，支持混合使用

## 架构设计

### 新增文件

```
lib/services/
├── tts_service.dart          # 新增：封装 flutter_tts
├── translation_service.dart   # 新增：封装腾讯云翻译 API
```

### 现有文件修改

```
lib/screens/learning_screen.dart  # 播放时优先本地音频，无本地音频时使用 TTS
```

### 服务职责

#### TtsService

- 封装 `flutter_tts` 插件
- `Future<void> speak(String text)` 播放英文句子
- `void setSpeechRate(double rate)` 设置语速（建议 0.3-0.5，适合儿童）
- `void stop()` 停止播放
- 内存缓存 `Map<String, Duration>` 记录已播放过的句子时长（避免重复调用 TTS）
- 错误处理：TTS 失败时抛出异常，由调用方显示错误提示

#### TranslationService

- 调用腾讯云翻译 API（复用现有的腾讯云鉴权机制）
- `Future<String> translate(String text)` 将英文翻译为中文
- 内存缓存 `Map<String, String>`，key=英文原文，value=中文译文
- 错误处理：翻译失败时抛出异常，由调用方显示错误提示

### LearningScreen 修改

播放流程：

```
播放按钮点击
    ↓
检查 Sentence 是否有本地音频路径？
    ├── 有 → _audioService.playSentence() [现有逻辑]
    └── 无 → ttsService.speak() + translationService.translate()
```

翻译结果显示逻辑复用现有的 `_showTranslation` 状态。

### 错误处理策略

| 场景 | TTS 失败 | 翻译失败 |
|------|----------|----------|
| UI 表现 | 显示错误提示"音频暂时不可用" | 隐藏翻译区域，提示"翻译暂时不可用" |
| 是否阻止学习 | 否（可跳过播放直接录音） | 否 |
| 降级方式 | 使用本地音频或提示用户 | 显示原文，不显示译文 |

## API 设计

### TtsService

```dart
class TtsService {
  Future<void> speak(String text);
  void stop();
  void setSpeechRate(double rate);
  bool get isPlaying;
  void dispose();
}
```

### TranslationService

```dart
class TranslationService {
  Future<String> translate(String text); // 英文 -> 中文
  void dispose();
}
```

## 依赖

```yaml
dependencies:
  flutter_tts: ^4.0.2  # TTS 插件
```

腾讯云翻译使用项目现有的 `tencent_cloud` 相关依赖。

## 实现步骤

1. 添加 `flutter_tts` 依赖
2. 实现 `TtsService`
3. 实现 `TranslationService`（复用腾讯云鉴权）
4. 修改 `LearningScreen` 集成两个服务
5. 测试 TTS 播放和翻译功能
6. 错误处理验证

## 已确认

- [x] TTS 引擎：flutter_tts（系统/网络 TTS）
- [x] 翻译 API：腾讯云翻译
- [x] 缓存策略：仅内存缓存
- [x] 实现方案：方案 A（最小改动）
