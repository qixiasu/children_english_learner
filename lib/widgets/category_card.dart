import 'package:flutter/material.dart';
import 'package:children_english_learner/theme/app_theme.dart';

/// 分类卡片组件
///
/// 展示一个学习分类的信息卡片，支持点击交互。
class CategoryCard extends StatelessWidget {
  const CategoryCard({
    super.key,
    required this.id,
    required this.name,
    required this.icon,
    required this.onTap,
    this.isSelected = false,
  });

  /// 分类ID
  final String id;

  /// 分类名称
  final String name;

  /// 图标Emoji
  final String icon;

  /// 点击回调
  final void Function() onTap;

  /// 是否被选中
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final cardColor = AppTheme.getCategoryColor(id);

    return Card(
      elevation: isSelected ? 12 : 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      color: isSelected ? cardColor.withValues(alpha: 0.2) : cardColor.withValues(alpha: 0.08),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    icon,
                    style: const TextStyle(fontSize: 56),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: cardColor,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
