import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/models/badge.dart' as badge_model;
import 'package:children_english_learner/theme/app_theme.dart';

class BadgesScreen extends StatefulWidget {
  const BadgesScreen({super.key});

  @override
  State<BadgesScreen> createState() => _BadgesScreenState();
}

class _BadgesScreenState extends State<BadgesScreen> {
  bool _isLoading = true;
  List<badge_model.Badge> _badges = [];

  @override
  void initState() {
    super.initState();
    _loadBadges();
  }

  Future<void> _loadBadges() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final stats = await appProvider.getProgressStats();
    final badgesList = stats['badges'] as List<badge_model.Badge>? ?? badge_model.defaultBadges;

    if (mounted) {
      setState(() {
        _badges = badgesList;
        _isLoading = false;
      });
    }
  }

  Color _getBadgeColor(badge_model.BadgeType type) {
    switch (type) {
      case badge_model.BadgeType.completion:
        return AppTheme.green;
      case badge_model.BadgeType.accuracy:
        return AppTheme.blue;
      case badge_model.BadgeType.consistency:
        return AppTheme.purple;
      case badge_model.BadgeType.speed:
        return AppTheme.orange;
      case badge_model.BadgeType.persistence:
        return AppTheme.red;
    }
  }

  IconData _getBadgeIcon(String iconName) {
    switch (iconName) {
      case 'star':
        return Icons.star;
      case 'school':
        return Icons.school;
      case 'emoji_events':
        return Icons.emoji_events;
      case 'local_fire_department':
        return Icons.local_fire_department;
      case 'trending_up':
        return Icons.trending_up;
      case 'psychology':
        return Icons.psychology;
      case 'auto_graph':
        return Icons.auto_graph;
      case 'military_tech':
        return Icons.military_tech;
      case 'workspace_premium':
        return Icons.workspace_premium;
      case 'model_training':
        return Icons.model_training;
      default:
        return Icons.emoji_events;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('我的徽章'),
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
              onRefresh: _loadBadges,
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.85,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: _badges.length,
                itemBuilder: (context, index) {
                  final badge = _badges[index];
                  return _buildBadgeCard(badge);
                },
              ),
            ),
    );
  }

  Widget _buildBadgeCard(badge_model.Badge badge) {
    final isUnlocked = badge.isUnlocked;
    final badgeColor = _getBadgeColor(badge.type);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadows(badgeColor),
      ),
      child: Stack(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 徽章图标
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isUnlocked
                      ? LinearGradient(
                          colors: [badgeColor, HSLColor.fromColor(badgeColor).withLightness(0.35).toColor()],
                        )
                      : null,
                  color: isUnlocked ? null : Colors.grey.shade300,
                ),
                child: Icon(
                  _getBadgeIcon(badge.icon),
                  color: isUnlocked ? Colors.white : Colors.grey.shade500,
                  size: 38,
                ),
              ),
              const SizedBox(height: 12),

              // 徽章名称
              Text(
                badge.name,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isUnlocked ? badgeColor : Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),

              // 徽章描述
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  badge.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: isUnlocked ? AppTheme.textSecondary : Colors.grey.shade400,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          // 已解锁标记
          if (isUnlocked)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.check_circle,
                  color: badgeColor,
                  size: 22,
                ),
              ),
            ),

          // 未解锁遮罩
          if (!isUnlocked)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Center(
                  child: Icon(
                    Icons.lock,
                    color: Colors.grey,
                    size: 36,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
