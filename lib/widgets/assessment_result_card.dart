import 'package:flutter/material.dart';
import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/theme/app_theme.dart';

/// 评估结果展示卡片
///
/// 显示总分、等级、详细分数和改进建议
class AssessmentResultCard extends StatelessWidget {
  const AssessmentResultCard({
    super.key,
    required this.result,
    this.onRetry,
  });

  final AssessmentResult result;
  final VoidCallback? onRetry;

  Color _getGradeColor(String grade) {
    switch (grade) {
      case 'A':
        return AppTheme.green;
      case 'B':
        return AppTheme.blue;
      case 'C':
        return AppTheme.orange;
      default:
        return AppTheme.red;
    }
  }

  String _getGradeDescription(String grade) {
    switch (grade) {
      case 'A':
        return 'Excellent! 发音非常标准！';
      case 'B':
        return 'Good! 发音不错，继续努力！';
      case 'C':
        return 'Fair 需要更多练习';
      default:
        return 'Needs improvement 建议多听多练';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      shadowColor: AppTheme.primary.withValues(alpha: 0.15),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '评估结果',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (onRetry != null)
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('重新录制'),
                  ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: _getGradeColor(result.pronunciationGrade),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      result.pronunciationGrade,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '总分: ${result.overallScore.round()}/100',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getGradeDescription(result.pronunciationGrade),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (result.detailedScores.isNotEmpty) ...[
              const Text(
                '详细评分',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...result.detailedScores.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              _getScoreName(entry.key),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(entry.value.round().toString()),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: entry.value / 100,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _getScoreColor(entry.value),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 16),
            ],
            if (result.tips.isNotEmpty) ...[
              const Text(
                '改进建议',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...result.tips.map((tip) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline,
                          color: Colors.orange, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          tip.description,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  String _getScoreName(String key) {
    switch (key) {
      case 'accuracy':
        return '准确度';
      case 'pronunciation':
        return '发音';
      case 'completeness':
        return '完整度';
      case 'fluency':
        return '流畅度';
      default:
        return key;
    }
  }

  Color _getScoreColor(double value) {
    if (value >= 90) return AppTheme.green;
    if (value >= 80) return AppTheme.blue;
    if (value >= 70) return AppTheme.orange;
    return AppTheme.red;
  }
}
