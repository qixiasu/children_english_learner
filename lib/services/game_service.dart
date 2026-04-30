// lib/services/game_service.dart
import '../models/user_progress.dart';
import '../models/badge.dart';
import 'database_service.dart';

class GameService {
  final DatabaseService _databaseService;

  GameService(this._databaseService);

  // 获取用户进度
  Future<UserProgress> getUserProgress(String userId) async {
    return _databaseService.getUserProgress(userId);
  }

  // 更新用户进度，添加练习记录
  Future<UserProgress> updateProgress({
    required String userId,
    required String sentenceId,
    required String category,
    required double score,
    DateTime? practiceTime,
  }) async {
    final progress = await getUserProgress(userId);
    final stars = progress.calculateStarsForScore(score);

    // 更新用户进度记录
    await _databaseService.updateUserProgress(
      userId: userId,
      sentenceId: sentenceId,
      score: score,
      stars: stars,
    );

    // 更新总星星数
    final newTotalStars = progress.totalStars + stars;

    // 更新分类星星数
    final newCategoryStars = Map<String, int>.from(progress.categoryStars);
    newCategoryStars[category] = (newCategoryStars[category] ?? 0) + stars;

    // 计算连胜
    final now = practiceTime ?? DateTime.now();
    final lastPracticeDate = progress.lastPracticeDate;
    final streakIncrement = _calculateStreakIncrement(lastPracticeDate, now, progress.currentStreak);
    final newStreak = progress.currentStreak + streakIncrement;

    // 更新游戏数据
    await _databaseService.updateGameData(
      userId: userId,
      totalStars: newTotalStars,
      unlockedBadges: progress.unlockedBadgeIds, // 暂不更新徽章
      currentStreak: newStreak,
    );

    // 检查并解锁新徽章
    final updatedProgress = await getUserProgress(userId);
    await _checkAndUnlockBadges(updatedProgress);

    return await getUserProgress(userId);
  }

  // 计算连胜增量
  int _calculateStreakIncrement(DateTime lastDate, DateTime currentDate, int currentStreak) {
    // 首次练习（从未练习过的情况）- currentStreak 为 0 表示新用户
    // 注意：不能仅靠日期判断，因为 UserProgress.empty() 的 lastDate 是今天
    if (currentStreak == 0) {
      return 1;
    }

    // 如果今天已经练习过，连胜不增加
    if (lastDate.year == currentDate.year &&
        lastDate.month == currentDate.month &&
        lastDate.day == currentDate.day) {
      return 0;
    }

    // 检查是否是连续天
    final yesterday = DateTime(currentDate.year, currentDate.month, currentDate.day - 1);
    if (lastDate.year == yesterday.year &&
        lastDate.month == yesterday.month &&
        lastDate.day == yesterday.day) {
      return 1;
    }

    // 不是连续天，重置连胜为 1（今天开始新的连胜）
    return -currentStreak + 1;
  }

  // 检查并解锁徽章
  Future<void> _checkAndUnlockBadges(UserProgress progress) async {
    final unlockedBadges = progress.unlockedBadgeIds.toList();
    bool updated = false;

    for (final badge in defaultBadges) {
      if (unlockedBadges.contains(badge.id)) continue; // 已解锁

      if (_checkBadgeUnlockCondition(badge, progress)) {
        unlockedBadges.add(badge.id);
        updated = true;
      }
    }

    if (updated) {
      await _databaseService.updateGameData(
        userId: progress.userId,
        totalStars: progress.totalStars,
        unlockedBadges: unlockedBadges,
        currentStreak: progress.currentStreak,
      );
    }
  }

  // 检查徽章解锁条件
  bool _checkBadgeUnlockCondition(Badge badge, UserProgress progress) {
    switch (badge.type) {
      case BadgeType.completion:
        return _checkCompletionBadge(badge, progress);
      case BadgeType.accuracy:
        return _checkAccuracyBadge(badge, progress);
      case BadgeType.consistency:
        return _checkConsistencyBadge(badge, progress);
      case BadgeType.speed:
        return _checkSpeedBadge(badge, progress);
      case BadgeType.persistence:
        return _checkPersistenceBadge(badge, progress);
    }
  }

  // 完成类徽章（如完成句子数、收集星星数）
  bool _checkCompletionBadge(Badge badge, UserProgress progress) {
    final practiceCount = progress.totalStars; // 使用星星数作为近似值
    return practiceCount >= badge.unlockThreshold;
  }

  // 准确类徽章（如连续高分）
  bool _checkAccuracyBadge(Badge badge, UserProgress progress) {
    // 这里需要从数据库获取最近的练习记录来检查连续高分
    // 目前简化为使用总星星数
    return progress.totalStars >= badge.unlockThreshold;
  }

  // 一致类徽章
  bool _checkConsistencyBadge(Badge badge, UserProgress progress) {
    return false; // 待实现
  }

  // 速度类徽章
  bool _checkSpeedBadge(Badge badge, UserProgress progress) {
    return false; // 待实现
  }

  // 坚持类徽章（如连续学习天数）
  bool _checkPersistenceBadge(Badge badge, UserProgress progress) {
    return progress.currentStreak >= badge.unlockThreshold;
  }

  // 获取所有徽章及其解锁状态
  Future<List<Badge>> getBadgesWithStatus(String userId) async {
    final progress = await getUserProgress(userId);
    final unlockedBadges = progress.unlockedBadgeIds;

    return defaultBadges.map((badge) {
      if (unlockedBadges.contains(badge.id)) {
        // 如果徽章已解锁，返回带解锁时间的版本
        return Badge(
          id: badge.id,
          name: badge.name,
          icon: badge.icon,
          description: badge.description,
          type: badge.type,
          unlockThreshold: badge.unlockThreshold,
          unlockedAt: DateTime.now(), // 这里应该从数据库获取实际解锁时间
        );
      }
      return badge; // 返回未解锁的徽章
    }).toList();
  }

  // 保存应用设置
  Future<void> saveSettings(String userId, String settingsJson) async {
    final progress = await getUserProgress(userId);
    await _databaseService.updateGameData(
      userId: userId,
      totalStars: progress.totalStars,
      unlockedBadges: progress.unlockedBadgeIds,
      currentStreak: progress.currentStreak,
      settings: settingsJson,
    );
  }

  // 获取应用设置
  Future<String?> getSettings(String userId) async {
    return _databaseService.getSettings(userId);
  }

  // 获取进度统计
  Future<Map<String, dynamic>> getProgressStats(String userId) async {
    final progress = await getUserProgress(userId);
    final badges = await getBadgesWithStatus(userId);

    final totalBadges = badges.length;
    final unlockedBadges = badges.where((b) => b.isUnlocked).length;

    return {
      'totalStars': progress.totalStars,
      'unlockedBadges': unlockedBadges,
      'totalBadges': totalBadges,
      'currentStreak': progress.currentStreak,
      'categoryProgress': progress.categoryStars,
      'badges': badges,
    };
  }
}