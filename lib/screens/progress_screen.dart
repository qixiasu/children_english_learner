import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/navigation/app_router.dart';
import 'package:children_english_learner/models/badge.dart' as badge_model;
import 'package:children_english_learner/theme/app_theme.dart';
import 'package:children_english_learner/utils/constants.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  int _totalStars = 0;
  int _currentStreak = 0;
  int _unlockedBadges = 0;
  int _totalBadges = 0;
  Map<String, int> _categoryStars = {};
  Map<String, int> _categorySentenceCounts = {};

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final stats = await appProvider.getProgressStats();
    final sentenceCounts = await appProvider.repository.getSentenceCountAllCategories();

    if (mounted) {
      setState(() {
        _totalStars = stats['totalStars'] as int? ?? 0;
        _currentStreak = stats['currentStreak'] as int? ?? 0;
        _unlockedBadges = stats['unlockedBadges'] as int? ?? 0;
        _totalBadges = stats['totalBadges'] as int? ?? badge_model.defaultBadges.length;
        _categoryStars = stats['categoryProgress'] as Map<String, int>? ?? {};
        _categorySentenceCounts = sentenceCounts;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('学习进度'),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: '返回',
          onPressed: () => context.go('/home'),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProgress,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 总星星数卡片
                    _buildStatCard(
                      icon: Icons.star,
                      iconColor: Colors.amber,
                      title: '总星星数',
                      value: '$_totalStars',
                      subtitle: '继续努力收集更多星星！',
                      gradient: LinearGradient(
                        colors: [Colors.amber.shade400, Colors.orange.shade400],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 连胜天数卡片
                    _buildStatCard(
                      icon: Icons.local_fire_department,
                      iconColor: Colors.red,
                      title: '连续学习',
                      value: '$_currentStreak 天',
                      subtitle: _currentStreak > 0 ? '太棒了，保持这个势头！' : '今天开始你的学习之旅吧！',
                      gradient: LinearGradient(
                        colors: [Colors.red.shade400, Colors.deepOrange.shade400],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 徽章解锁卡片
                    _buildStatCard(
                      icon: Icons.emoji_events,
                      iconColor: Colors.purple,
                      title: '徽章解锁',
                      value: '$_unlockedBadges / $_totalBadges',
                      subtitle: '完成更多挑战来解锁新徽章！',
                      gradient: LinearGradient(
                        colors: [Colors.purple.shade400, Colors.deepPurple.shade400],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 我的宠物卡片
                    _buildPetCard(context),

                    const SizedBox(height: 24),

                    // 分类进度标题
                    const Text(
                      '分类进度',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 分类进度列表
                    ..._buildCategoryProgressCards(),

                    const SizedBox(height: 24),

                    // 鼓励语
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppTheme.cardShadows(),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.celebration, size: 48, color: AppTheme.orange),
                          SizedBox(height: 12),
                          Text(
                            '学习是一段美好的旅程！',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 8),
                          Text(
                            '每一次练习都让你离目标更近一步！',
                            style: TextStyle(fontSize: 15, color: AppTheme.textSecondary),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitle,
    required Gradient gradient,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadows(iconColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 14,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPetCard(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, _) {
        final activePet = appProvider.activePet;
        final allPets = appProvider.allPets;
        final unlockedPets = allPets.where((p) => p.isUnlocked).length;

        return GestureDetector(
          onTap: () => context.push(AppRoutes.pets),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.orange.shade400, Colors.deepOrange.shade400],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.cardShadows(Colors.orange),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    activePet?.emoji ?? '🐱',
                    style: const TextStyle(fontSize: 32),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '我的宠物',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        activePet?.name ?? '未选择',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$unlockedPets / ${allPets.length} 已解锁',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: Colors.white,
                  size: 28,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildCategoryProgressCards() {
    if (_categoryStars.isEmpty) {
      return [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppTheme.cardShadows(),
          ),
          child: const Column(
            children: [
              Icon(Icons.school, size: 56, color: AppTheme.textSecondary),
              SizedBox(height: 12),
              Text(
                '还没有学习记录',
                style: TextStyle(fontSize: 18, color: AppTheme.textSecondary, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                '开始学习来收集你的第一颗星星吧！',
                style: TextStyle(fontSize: 15, color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ];
    }

    return AppConstants.CATEGORIES.map((category) {
      final categoryId = category['id'] as String;
      final stars = _categoryStars[categoryId] ?? 0;
      final sentenceCount = _categorySentenceCounts[categoryId] ?? 0;
      final maxStars = sentenceCount * 3;
      final stage = stars > 0 ? (stars - 1) ~/ 3 + 1 : 0;
      final starsInStage = stars > 0 ? (stars - 1) % 3 + 1 : 0;
      final progress = maxStars > 0 ? stars / maxStars : 0.0;
      final categoryColor = AppTheme.getCategoryColor(categoryId);

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.cardShadows(categoryColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  category['icon'] as String,
                  style: const TextStyle(fontSize: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    category['name'] as String,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: categoryColor,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: List.generate(3, (index) {
                        final isFilled = index < starsInStage;
                        return Icon(
                          isFilled ? Icons.star : Icons.star_border,
                          color: isFilled ? AppTheme.yellow : Colors.grey.shade300,
                          size: 18,
                        );
                      }),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Lv.$stage',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: categoryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
                builder: (context, value, child) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 10,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(categoryColor),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${(progress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 12,
                    color: categoryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '$stars / $maxStars 颗星星',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }).toList();
  }
}
