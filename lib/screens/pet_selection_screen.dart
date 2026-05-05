import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/models/pet.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/widgets/pet_display.dart';
import 'package:children_english_learner/theme/app_theme.dart';

/// 宠物选择页面 - 展示所有宠物并允许切换活跃宠物
class PetSelectionScreen extends StatelessWidget {
  const PetSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('选择你的宠物'),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: '返回',
          onPressed: () => context.pop(),
        ),
      ),
      body: Consumer<AppProvider>(
        builder: (context, appProvider, _) {
          final activePet = appProvider.activePet;
          final allPets = appProvider.allPets;
          final unlockedPets = allPets.where((p) => p.isUnlocked).length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 当前活跃宠物
                _buildActivePetSection(context, activePet, allPets, appProvider),
                const SizedBox(height: 24),

                // 解锁进度
                _buildUnlockProgress(context, unlockedPets, allPets.length),
                const SizedBox(height: 24),

                // 宠物选择网格
                _buildPetGrid(context, allPets, activePet, appProvider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildActivePetSection(
    BuildContext context,
    Pet? activePet,
    List<Pet> allPets,
    AppProvider appProvider,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primary, AppTheme.primary.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadows(AppTheme.primary),
      ),
      child: Column(
        children: [
          const Text(
            '当前活跃宠物',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    activePet?.emoji ?? '🐱',
                    style: const TextStyle(fontSize: 48),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activePet?.name ?? '未选择',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (activePet != null)
                    Text(
                      _getPetDescription(activePet),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUnlockProgress(BuildContext context, int unlocked, int total) {
    final progress = total > 0 ? unlocked / total : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadows(),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '宠物图鉴',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                '$unlocked / $total 已解锁',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              tween: Tween<double>(begin: 0, end: progress),
              builder: (context, value, child) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 10,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPetGrid(
    BuildContext context,
    List<Pet> allPets,
    Pet? activePet,
    AppProvider appProvider,
  ) {
    return PetSelectionGrid(
      pets: allPets,
      activePet: activePet,
      onPetSelected: (pet) async {
        if (pet.isUnlocked) {
          await appProvider.setActivePet(pet);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('已切换到 ${pet.name}'),
                backgroundColor: AppTheme.primary,
                duration: const Duration(seconds: 1),
              ),
            );
          }
        }
      },
    );
  }

  String _getPetDescription(Pet pet) {
    switch (pet.type) {
      case PetType.cat:
        return '你的第一个伙伴！';
      case PetType.dog:
        return '需要 100 颗星星解锁';
      case PetType.rabbit:
        return '需要 14 天连续学习';
      case PetType.eagle:
        return '需要 5 个分类满星';
      case PetType.unicorn:
        return '需要达到 5 级';
      case PetType.dragon:
        return '需要达到 6 级';
    }
  }
}