class UserProgress {
  final String userId;
  final int totalStars;
  final Map<String, int> categoryStars;
  final List<String> unlockedBadgeIds;
  final DateTime lastPracticeDate;
  final int currentStreak;

  const UserProgress({
    required this.userId,
    required this.totalStars,
    required this.categoryStars,
    required this.unlockedBadgeIds,
    required this.lastPracticeDate,
    required this.currentStreak,
  });

  factory UserProgress.empty(String userId) {
    return UserProgress(
      userId: userId,
      totalStars: 0,
      categoryStars: {},
      unlockedBadgeIds: [],
      lastPracticeDate: DateTime.now(),
      currentStreak: 0,
    );
  }

  UserProgress copyWith({
    String? userId,
    int? totalStars,
    Map<String, int>? categoryStars,
    List<String>? unlockedBadgeIds,
    DateTime? lastPracticeDate,
    int? currentStreak,
  }) {
    return UserProgress(
      userId: userId ?? this.userId,
      totalStars: totalStars ?? this.totalStars,
      categoryStars: categoryStars ?? this.categoryStars,
      unlockedBadgeIds: unlockedBadgeIds ?? this.unlockedBadgeIds,
      lastPracticeDate: lastPracticeDate ?? this.lastPracticeDate,
      currentStreak: currentStreak ?? this.currentStreak,
    );
  }

  int calculateStarsForScore(double score) {
    if (score >= 90) return 3;
    if (score >= 80) return 2;
    if (score >= 70) return 1;
    return 0;
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'total_stars': totalStars,
      'category_stars': categoryStars,
      'unlocked_badge_ids': unlockedBadgeIds,
      'last_practice_date': lastPracticeDate.toIso8601String(),
      'current_streak': currentStreak,
    };
  }

  factory UserProgress.fromJson(Map<String, dynamic> json) {
    return UserProgress(
      userId: json['user_id'] as String,
      totalStars: json['total_stars'] as int,
      categoryStars: Map.unmodifiable(Map<String, int>.from(json['category_stars'] ?? {})),
      unlockedBadgeIds: List.unmodifiable(List<String>.from(json['unlocked_badge_ids'] ?? [])),
      lastPracticeDate: DateTime.parse(json['last_practice_date'] as String),
      currentStreak: json['current_streak'] as int,
    );
  }
}
