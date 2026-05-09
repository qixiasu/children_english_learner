// ignore_for_file: constant_identifier_names

class AppConstants {
  // API配置 - 使用编译时常量从环境变量读取，例如：--dart-define=AZURE_SPEECH_API_KEY=your_key
  static const azureSpeechApiKey = String.fromEnvironment('AZURE_SPEECH_API_KEY', defaultValue: '');
  static const azureSpeechRegion = 'eastus';
  static const azurePronunciationAssessmentUrl =
      'https://$azureSpeechRegion.stt.speech.microsoft.com/speech/recognition/conversation/cognitiveservices/v1?language=en-US';

  // 腾讯云 SOE 评测配置
  // 使用: --dart-define=TENCENT_APP_ID=xxx --dart-define=TENCENT_SECRET_ID=xxx --dart-define=TENCENT_SECRET_KEY=xxx --dart-define=TENCENT_TOKEN=xxx
  static const int tencentAppId = int.fromEnvironment('TENCENT_APP_ID', defaultValue: 0);
  static const String tencentSecretId = String.fromEnvironment('TENCENT_SECRET_ID', defaultValue: '');
  static const String tencentSecretKey = String.fromEnvironment('TENCENT_SECRET_KEY', defaultValue: '');
  static const String tencentToken = String.fromEnvironment('TENCENT_TOKEN', defaultValue: '');

  // 音频配置
  static const defaultRecordingDuration = 5; // 默认录音时长（秒）
  static const audioSampleRate = 16000; // 采样率
  static const audioChannels = 1; // 声道数

  // 数据库配置
  static const databaseName = 'english_learner.db';
  static const databaseVersion = 4;

  // 游戏化配置
  static const maxStarsPerSentence = 3;
  static const starThresholds = [70.0, 80.0, 90.0]; // 1星, 2星, 3星阈值

  // XP奖励配置
  static const xpPerSentence = 10;
  static const xpPerThreeStar = 5;
  static const xpPerCategoryComplete = 20;
  static const xpPerDailyStreak = 10;
  static const xpPerWeekStreak = 50;
  static const xpPerMonthStreak = 200;
  static const xpPerBadgeUnlock = 15;

  // 分类定义
  static const CATEGORIES = [
    {'id': 'animals', 'name': '动物世界', 'icon': '🐶'},
    {'id': 'family', 'name': '家庭生活', 'icon': '🏠'},
    {'id': 'school', 'name': '学校生活', 'icon': '🏫'},
    {'id': 'food', 'name': '食物水果', 'icon': '🍎'},
    {'id': 'transport', 'name': '交通工具', 'icon': '🚗'},
    {'id': 'colors', 'name': '颜色形状', 'icon': '🎨'},
  ];

  // 难度定义
  static const DIFFICULTIES = [
    {'level': 1, 'name': '简单', 'icon': '⭐'},
    {'level': 2, 'name': '中等', 'icon': '⭐⭐'},
    {'level': 3, 'name': '困难', 'icon': '⭐⭐⭐'},
  ];
}
