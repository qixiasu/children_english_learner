import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/navigation/app_router.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/widgets/category_card.dart';
import 'package:children_english_learner/utils/constants.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('口语喵'),
        elevation: 4,
        actions: [
          IconButton(
            icon: const Icon(Icons.emoji_events),
            tooltip: '我的徽章',
            onPressed: () => context.go(AppRoutes.badges),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: '学习进度',
            onPressed: () => context.go(AppRoutes.progress),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: '设置',
            onPressed: () => context.go(AppRoutes.settings),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildCategoryGrid(context),
    );
  }

  Widget _buildCategoryGrid(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.9,
      ),
      itemCount: AppConstants.CATEGORIES.length,
      itemBuilder: (context, index) {
        final category = AppConstants.CATEGORIES[index];
        final categoryId = category['id'] as String;
        final isSelected = appProvider.selectedCategoryId == categoryId;

        return CategoryCard(
          id: categoryId,
          name: category['name'] as String,
          icon: category['icon'] as String,
          isSelected: isSelected,
          onTap: () {
            appProvider.selectCategory(categoryId);
            // 导航到学习页面，在学习页面加载数据
            context.go(AppRoutes.learning);
          },
        );
      },
    );
  }

}