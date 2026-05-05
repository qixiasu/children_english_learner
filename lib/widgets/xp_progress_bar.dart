// lib/widgets/xp_progress_bar.dart
import 'package:flutter/material.dart';
import 'package:children_english_learner/models/user_grade.dart';
import 'package:children_english_learner/theme/app_theme.dart';

class XpProgressBar extends StatelessWidget {
  final UserGrade grade;
  final bool showLabel;

  const XpProgressBar({
    super.key,
    required this.grade,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final gradeInfo = grade.gradeInfo;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppTheme.purple, AppTheme.blue],
                      ),
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                    child: Text(
                      gradeInfo.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Lv.${grade.currentLevel}',
                    style: const TextStyle(
                      color: AppTheme.purple,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (showLabel)
                Text(
                  '${grade.currentXp} / ${gradeInfo.maxXp == 999999 ? '∞' : gradeInfo.maxXp} XP',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: grade.xpProgress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(
                _getGradeColor(grade.currentLevel),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getGradeColor(int level) {
    switch (level) {
      case 1:
        return Colors.green;
      case 2:
        return Colors.blue;
      case 3:
        return Colors.purple;
      case 4:
        return Colors.orange;
      case 5:
        return Colors.red;
      case 6:
        return Colors.amber;
      default:
        return AppTheme.green;
    }
  }
}
