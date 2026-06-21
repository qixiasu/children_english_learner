/// 应用设置模型
class AppSettings {
  /// 是否启用自动播放标准发音
  final bool autoPlayEnabled;

  /// 是否启用录音播放反馈
  final bool playbackFeedbackEnabled;

  /// 播放音量 (0.0 - 1.0)
  final double volume;

  /// 是否启用暗模式
  final bool darkModeEnabled;

  /// 用户昵称
  final String userName;

  /// 用户头像颜色种子值
  final int avatarColorSeed;

  /// 发音评估服务类型
  final String assessmentProvider;

  /// 评分标准 (strict/standard/lenient)
  final String assessmentStandard;

  /// 语言设置 (en/zh/bilingual)
  final String language;

  /// 是否启用每日提醒
  final bool dailyReminderEnabled;

  /// 每日提醒时间
  final int reminderHour;

  /// 每日提醒分钟
  final int reminderMinute;

  const AppSettings({
    this.autoPlayEnabled = true,
    this.playbackFeedbackEnabled = true,
    this.volume = 1.0,
    this.darkModeEnabled = false,
    this.userName = '小达人',
    this.avatarColorSeed = 0,
    this.assessmentProvider = 'tencent',
    this.assessmentStandard = 'standard',
    this.language = 'bilingual',
    this.dailyReminderEnabled = false,
    this.reminderHour = 9,
    this.reminderMinute = 0,
  });

  /// 复制并修改设置
  AppSettings copyWith({
    bool? autoPlayEnabled,
    bool? playbackFeedbackEnabled,
    double? volume,
    bool? darkModeEnabled,
    String? userName,
    int? avatarColorSeed,
    String? assessmentProvider,
    String? assessmentStandard,
    String? language,
    bool? dailyReminderEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return AppSettings(
      autoPlayEnabled: autoPlayEnabled ?? this.autoPlayEnabled,
      playbackFeedbackEnabled: playbackFeedbackEnabled ?? this.playbackFeedbackEnabled,
      volume: volume ?? this.volume,
      darkModeEnabled: darkModeEnabled ?? this.darkModeEnabled,
      userName: userName ?? this.userName,
      avatarColorSeed: avatarColorSeed ?? this.avatarColorSeed,
      assessmentProvider: assessmentProvider ?? this.assessmentProvider,
      assessmentStandard: assessmentStandard ?? this.assessmentStandard,
      language: language ?? this.language,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'autoPlayEnabled': autoPlayEnabled,
      'playbackFeedbackEnabled': playbackFeedbackEnabled,
      'volume': volume,
      'darkModeEnabled': darkModeEnabled,
      'userName': userName,
      'avatarColorSeed': avatarColorSeed,
      'assessmentProvider': assessmentProvider,
      'assessmentStandard': assessmentStandard,
      'language': language,
      'dailyReminderEnabled': dailyReminderEnabled,
      'reminderHour': reminderHour,
      'reminderMinute': reminderMinute,
    };
  }

  /// 从 JSON 创建
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      autoPlayEnabled: json['autoPlayEnabled'] as bool? ?? true,
      playbackFeedbackEnabled: json['playbackFeedbackEnabled'] as bool? ?? true,
      volume: (json['volume'] as num?)?.toDouble() ?? 1.0,
      darkModeEnabled: json['darkModeEnabled'] as bool? ?? false,
      userName: json['userName'] as String? ?? '小达人',
      avatarColorSeed: json['avatarColorSeed'] as int? ?? 0,
      assessmentProvider: json['assessmentProvider'] as String? ?? 'tencent',
      assessmentStandard: json['assessmentStandard'] as String? ?? 'standard',
      language: json['language'] as String? ?? 'bilingual',
      dailyReminderEnabled: json['dailyReminderEnabled'] as bool? ?? false,
      reminderHour: json['reminderHour'] as int? ?? 9,
      reminderMinute: json['reminderMinute'] as int? ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings &&
          runtimeType == other.runtimeType &&
          autoPlayEnabled == other.autoPlayEnabled &&
          playbackFeedbackEnabled == other.playbackFeedbackEnabled &&
          volume == other.volume &&
          darkModeEnabled == other.darkModeEnabled &&
          userName == other.userName &&
          avatarColorSeed == other.avatarColorSeed &&
          assessmentProvider == other.assessmentProvider &&
          assessmentStandard == other.assessmentStandard &&
          language == other.language &&
          dailyReminderEnabled == other.dailyReminderEnabled &&
          reminderHour == other.reminderHour &&
          reminderMinute == other.reminderMinute;

  @override
  int get hashCode => Object.hash(
        autoPlayEnabled,
        playbackFeedbackEnabled,
        volume,
        darkModeEnabled,
        userName,
        avatarColorSeed,
        assessmentProvider,
        assessmentStandard,
        language,
        dailyReminderEnabled,
        reminderHour,
        reminderMinute,
      );
}
