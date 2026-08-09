import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/navigation/app_router.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/widgets/category_card.dart';
import 'package:children_english_learner/widgets/pet_display.dart';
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
            icon: const Icon(Icons.library_books),
            tooltip: '内容管理',
            onPressed: () => context.push(AppRoutes.content),
          ),
          IconButton(
            icon: const Icon(Icons.emoji_events),
            tooltip: '我的徽章',
            onPressed: () => context.push(AppRoutes.badges),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: '学习进度',
            onPressed: () => context.push(AppRoutes.progress),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: '设置',
            onPressed: () => context.push(AppRoutes.settings),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);

    return Column(
      children: [
        // 宠物状态显示
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: _buildPetSection(context, appProvider),
        ),
        // 自由练习入口
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _buildFreePracticeCard(context),
        ),
        // 分类网格
        Expanded(
          child: GridView.builder(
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
                  context.push(AppRoutes.learning);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPetSection(BuildContext context, AppProvider appProvider) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.pets),
      child: Row(
        children: [
          PetDisplay(
            activePet: appProvider.activePet,
            allPets: appProvider.allPets,
            nextUnlockProgress: appProvider.nextUnlockProgress,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '点击选择宠物',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _buildFreePracticeCard(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.learningPlan),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF667EEA),
              const Color(0xFF764BA2).withValues(alpha: 0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF667EEA).withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '自由练习',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '自定义学习计划，随机抽取句子练习',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
