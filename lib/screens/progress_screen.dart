import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/models/badge.dart' as badge_model;
import 'package:children_english_learner/theme/app_theme.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  bool _isLoading = true;
  int _totalStars = 0;
  int _currentStreak = 0;
  int _unlockedBadges = 0;
  int _totalBadges = 0;
  Map<String, int> _categoryStars = {};

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final stats = await appProvider.getProgressStats();

    if (mounted) {
      setState(() {
        _totalStars = stats['totalStars'] as int? ?? 0;
        _currentStreak = stats['currentStreak'] as int? ?? 0;
        _unlockedBadges = stats['unlockedBadges'] as int? ?? 0;
        _totalBadges = stats['totalBadges'] as int? ?? badge_model.defaultBadges.length;
        _categoryStars = stats['categoryProgress'] as Map<String, int>? ?? {};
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

  List<Widget> _buildCategoryProgressCards() {
    final categories = [
      {'id': 'greetings', 'name': '问候语', 'icon': Icons.waving_hand},
      {'id': 'numbers', 'name': '数字', 'icon': Icons.onetwothree},
      {'id': 'colors', 'name': '颜色', 'icon': Icons.palette},
      {'id': 'animals', 'name': '动物', 'icon': Icons.pets},
      {'id': 'food', 'name': '食物', 'icon': Icons.restaurant},
      {'id': 'daily', 'name': '日常', 'icon': Icons.today},
    ];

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

    return categories.map((category) {
      final stars = _categoryStars[category['id'] as String] ?? 0;
      final categoryColor = AppTheme.getCategoryColor(category['id'] as String);
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.cardShadows(categoryColor),
        ),
        child: Row(
          children: [
            Icon(
              category['icon'] as IconData,
              color: categoryColor,
              size: 28,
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
            Row(
              children: List.generate(3, (index) {
                return Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(
                    index < stars ? Icons.star : Icons.star_border,
                    color: index < stars ? AppTheme.yellow : Colors.grey.shade300,
                    size: 22,
                  ),
                );
              }),
            ),
          ],
        ),
      );
    }).toList();
  }
}
