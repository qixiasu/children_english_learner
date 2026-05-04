import 'package:flutter/material.dart';
import 'package:children_english_learner/models/pet.dart';
import 'package:children_english_learner/theme/app_theme.dart';

/// 宠物显示组件 - 显示当前活跃宠物和解锁进度
class PetDisplay extends StatelessWidget {
  final Pet? activePet;
  final List<Pet> allPets;
  final Map<String, dynamic>? nextUnlockProgress;
  final VoidCallback? onPetTap;

  const PetDisplay({
    super.key,
    this.activePet,
    required this.allPets,
    this.nextUnlockProgress,
    this.onPetTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPetTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildActivePet(),
          const SizedBox(height: 8),
          if (nextUnlockProgress != null) _buildUnlockProgress(),
        ],
      ),
    );
  }

  Widget _buildActivePet() {
    if (activePet == null) {
      return Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.pets, size: 30, color: Colors.grey),
      );
    }

    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primary, AppTheme.primary.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          activePet!.emoji,
          style: const TextStyle(fontSize: 30),
        ),
      ),
    );
  }

  Widget _buildUnlockProgress() {
    final emoji = nextUnlockProgress!['emoji'] as String;
    final name = nextUnlockProgress!['name'] as String;
    final progressText = nextUnlockProgress!['progressText'] as String;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadows(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                progressText,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 宠物选择网格（用于选择活跃宠物）
class PetSelectionGrid extends StatelessWidget {
  final List<Pet> pets;
  final Pet? activePet;
  final Function(Pet) onPetSelected;

  const PetSelectionGrid({
    super.key,
    required this.pets,
    this.activePet,
    required this.onPetSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.8,
      ),
      itemCount: pets.length,
      itemBuilder: (context, index) {
        final pet = pets[index];
        return _buildPetCard(pet);
      },
    );
  }

  Widget _buildPetCard(Pet pet) {
    final isActive = activePet?.id == pet.id;
    final isUnlocked = pet.isUnlocked;

    return GestureDetector(
      onTap: isUnlocked ? () => onPetSelected(pet) : null,
      child: Container(
        decoration: BoxDecoration(
          color: isUnlocked ? Colors.white : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: isActive ? Border.all(color: AppTheme.primary, width: 3) : null,
          boxShadow: isUnlocked ? AppTheme.cardShadows() : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  pet.emoji,
                  style: TextStyle(
                    fontSize: 40,
                    color: isUnlocked ? null : Colors.grey,
                  ),
                ),
                if (!isUnlocked)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              pet.name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isUnlocked ? AppTheme.textPrimary : Colors.grey,
              ),
            ),
            Text(
              pet.isUnlocked ? '已解锁' : _getUnlockHint(pet.type),
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getUnlockHint(PetType type) {
    final condition = petUnlockConditions.firstWhere((c) => c.petType == type);
    return condition.description;
  }
}