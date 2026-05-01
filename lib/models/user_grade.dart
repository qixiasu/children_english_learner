// lib/models/user_grade.dart
class UserGrade {
  final String userId;
  final int currentXp;
  final int currentLevel;
  final DateTime lastUpdated;
  final int totalXpEarned;

  const UserGrade({
    required this.userId,
    required this.currentXp,
    required this.currentLevel,
    required this.lastUpdated,
    required this.totalXpEarned,
  });

  factory UserGrade.empty(String userId) {
    return UserGrade(
      userId: userId,
      currentXp: 0,
      currentLevel: 1,
      lastUpdated: DateTime.now(),
      totalXpEarned: 0,
    );
  }

  UserGrade copyWith({
    String? userId,
    int? currentXp,
    int? currentLevel,
    DateTime? lastUpdated,
    int? totalXpEarned,
  }) {
    return UserGrade(
      userId: userId ?? this.userId,
      currentXp: currentXp ?? this.currentXp,
      currentLevel: currentLevel ?? this.currentLevel,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      totalXpEarned: totalXpEarned ?? this.totalXpEarned,
    );
  }

  // 获取当前段位信息
  GradeInfo get gradeInfo => getGradeInfo(currentXp);

  // 获取下一个段位的XP要求
  int get nextLevelXp => gradeInfo.maxXp;

  // 获取当前XP进度百分比
  double get xpProgress {
    final range = gradeInfo.maxXp - gradeInfo.minXp;
    if (range == 0) return 1.0;
    return (currentXp - gradeInfo.minXp) / range;
  }

  static GradeInfo getGradeInfo(int xp) {
    if (xp >= 2000) {
      return const GradeInfo(
        name: '小传奇',
        nameEn: 'Legend',
        minXp: 2000,
        maxXp: 999999,
        level: 6,
      );
    } else if (xp >= 1000) {
      return const GradeInfo(
        name: '小冠军',
        nameEn: 'Champion',
        minXp: 1000,
        maxXp: 1999,
        level: 5,
      );
    } else if (xp >= 600) {
      return const GradeInfo(
        name: '小勇士',
        nameEn: 'Brave Heart',
        minXp: 600,
        maxXp: 999,
        level: 4,
      );
    } else if (xp >= 300) {
      return const GradeInfo(
        name: '小达人',
        nameEn: 'Rising Star',
        minXp: 300,
        maxXp: 599,
        level: 3,
      );
    } else if (xp >= 100) {
      return const GradeInfo(
        name: '小学徒',
        nameEn: 'Apprentice',
        minXp: 100,
        maxXp: 299,
        level: 2,
      );
    } else {
      return const GradeInfo(
        name: '萌芽期',
        nameEn: 'Seedling',
        minXp: 0,
        maxXp: 99,
        level: 1,
      );
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'current_xp': currentXp,
      'current_level': currentLevel,
      'last_updated': lastUpdated.millisecondsSinceEpoch,
      'total_xp_earned': totalXpEarned,
    };
  }

  factory UserGrade.fromJson(Map<String, dynamic> json) {
    return UserGrade(
      userId: json['user_id'] as String,
      currentXp: json['current_xp'] as int,
      currentLevel: json['current_level'] as int,
      lastUpdated: DateTime.fromMillisecondsSinceEpoch(json['last_updated'] as int),
      totalXpEarned: json['total_xp_earned'] as int,
    );
  }
}

// 段位信息
class GradeInfo {
  final String name;
  final String nameEn;
  final int minXp;
  final int maxXp;
  final int level;

  const GradeInfo({
    required this.name,
    required this.nameEn,
    required this.minXp,
    required this.maxXp,
    required this.level,
  });
}
