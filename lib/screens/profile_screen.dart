import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/models/badge.dart' as badge_model;
import 'package:children_english_learner/theme/app_theme.dart';
import 'package:children_english_learner/utils/constants.dart';

/// 用户Profile页面 - 展示用户详细学习数据
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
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
    _loadData();
  }

  Future<void> _loadData() async {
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
    final appProvider = Provider.of<AppProvider>(context);
    final settings = appProvider.settings;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('个人中心'),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: '返回',
          onPressed: () => context.pop(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 用户头像和昵称
                    _buildProfileHeader(settings, appProvider),
                    const SizedBox(height: 24),

                    // 学习数据统计
                    _buildStatsSection(),
                    const SizedBox(height: 24),

                    // 分类详情
                    _buildCategoryDetails(),
                    const SizedBox(height: 24),

                    // 徽章预览
                    _buildBadgesPreview(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildProfileHeader(settings, appProvider) {
    final avatarColors = [
      AppTheme.primary,
      Colors.blue,
      Colors.purple,
      Colors.orange,
      Colors.red,
      Colors.teal,
    ];
    final avatarColor = avatarColors[settings.avatarColorSeed % avatarColors.length];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [avatarColor, avatarColor.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadows(avatarColor),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Text(
              settings.userName.isNotEmpty ? settings.userName[0] : '?',
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            settings.userName,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Lv.${appProvider.userGrade?.gradeInfo.level ?? 1} ${appProvider.userGrade?.gradeInfo.name ?? "萌芽期"}',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '学习统计',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildStatCard(Icons.star, '$_totalStars', '总星星', Colors.amber)),
            const SizedBox(width: 12),
            Expanded(child: _buildStatCard(Icons.local_fire_department, '$_currentStreak', '连续天数', Colors.red)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildStatCard(Icons.emoji_events, '$_unlockedBadges/$_totalBadges', '徽章', Colors.purple)),
            const SizedBox(width: 12),
            Expanded(child: _buildStatCard(Icons.school, '0', '练习次数', Colors.blue)),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadows(color),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '分类进度',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppTheme.cardShadows(),
          ),
          child: Column(
            children: AppConstants.CATEGORIES.map((category) {
              final categoryId = category['id'] as String;
              final stars = _categoryStars[categoryId] ?? 0;
              final sentenceCount = _categorySentenceCounts[categoryId] ?? 0;
              final maxStars = sentenceCount * 3;
              final progress = maxStars > 0 ? stars / maxStars : 0.0;
              final categoryColor = AppTheme.getCategoryColor(categoryId);

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Text(
                      category['icon'] as String,
                      style: const TextStyle(fontSize: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category['name'] as String,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(categoryColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$stars',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: categoryColor,
                          ),
                        ),
                        Text(
                          '/ $maxStars',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildBadgesPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '徽章',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            TextButton(
              onPressed: () => context.push('/badges'),
              child: const Text('查看全部'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppTheme.cardShadows(),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(
              badge_model.defaultBadges.length.clamp(0, 5),
              (index) {
                final badge = badge_model.defaultBadges[index];
                return Column(
                  children: [
                    Text(
                      badge.icon,
                      style: TextStyle(
                        fontSize: 32,
                        color: badge.isUnlocked ? null : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      badge.name,
                      style: TextStyle(
                        fontSize: 10,
                        color: badge.isUnlocked ? AppTheme.textPrimary : Colors.grey,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}