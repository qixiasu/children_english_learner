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
        title: const Text('英语小达人'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 4,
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
        childAspectRatio: 1.2,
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
          description: _getCategoryDescription(categoryId),
          isSelected: isSelected,
          onTap: () async {
            appProvider.selectCategory(categoryId);
            // 加载该分类的句子并导航到学习页面
            await appProvider.loadSentencesByCategory(categoryId);
            if (context.mounted) {
              context.go(AppRoutes.learning);
            }
          },
        );
      },
    );
  }

  String _getCategoryDescription(String categoryId) {
    switch (categoryId) {
      case 'animals':
        return '学习各种动物的英语表达';
      case 'family':
        return '学习家庭成员的英语表达';
      case 'school':
        return '学习学校相关英语表达';
      case 'food':
        return '学习食物和水果的英语表达';
      case 'transport':
        return '学习交通工具的英语表达';
      case 'colors':
        return '学习颜色和形状的英语表达';
      default:
        return '开始学习英语句子';
    }
  }
}