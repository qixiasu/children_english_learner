import 'package:children_english_learner/models/pet.dart';
import 'package:children_english_learner/services/database_service.dart';

/// 宠物服务 - 处理宠物的业务逻辑
class PetService {
  final DatabaseService _databaseService;
  final String _userId;

  PetService(this._databaseService, this._userId);

  /// 初始化用户宠物数据（确保默认宠物存在）
  Future<void> initializePets() async {
    // 确保默认宠物（猫）存在
    final cat = Pet.defaultPet;
    await _databaseService.savePet(
      userId: _userId,
      petId: cat.id,
      petType: cat.type.name,
      name: cat.name,
      emoji: cat.emoji,
      isUnlocked: true,
      unlockedAt: DateTime.now(),
      isActive: true,
    );

    // 为其他宠物创建锁定状态的记录
    for (final type in PetType.values) {
      if (type == PetType.cat) continue;

      final pet = Pet(
        id: 'pet_${type.name}',
        type: type,
        name: Pet.getPetName(type),
        emoji: Pet.getPetEmoji(type),
        isUnlocked: false,
        isActive: false,
      );

      await _databaseService.savePet(
        userId: _userId,
        petId: pet.id,
        petType: pet.type.name,
        name: pet.name,
        emoji: pet.emoji,
        isUnlocked: false,
        isActive: false,
      );
    }
  }

  /// 获取用户所有宠物
  Future<List<Pet>> getUserPets() async {
    final petsData = await _databaseService.getUserPets(_userId);
    return petsData.map((data) => Pet.fromJson(data)).toList();
  }

  /// 获取已解锁的宠物
  Future<List<Pet>> getUnlockedPets() async {
    final pets = await getUserPets();
    return pets.where((p) => p.isUnlocked).toList();
  }

  /// 获取活跃宠物
  Future<Pet?> getActivePet() async {
    final activeData = await _databaseService.getActivePet(_userId);
    if (activeData == null) return null;
    return Pet.fromJson(activeData);
  }

  /// 设置活跃宠物
  Future<void> setActivePet(String petId) async {
    await _databaseService.setActivePet(_userId, petId);
  }

  /// 检查并解锁可获得的宠物
  Future<List<Pet>> checkAndUnlockPets({
    required int totalStars,
    required int currentStreak,
    required int level,
    required Map<String, int> categoryStars,
  }) async {
    final unlockedPets = <Pet>[];

    for (final condition in petUnlockConditions) {
      if (condition.checkUnlock(totalStars, currentStreak, level, categoryStars)) {
        final wasUnlocked = await _isPetUnlocked(condition.petType);

        if (!wasUnlocked) {
          await _databaseService.unlockPet(_userId, condition.petType.name);
          final pet = Pet.unlocked(condition.petType, unlockedAt: DateTime.now());
          unlockedPets.add(pet);
        }
      }
    }

    return unlockedPets;
  }

  /// 检查某个宠物是否已解锁
  Future<bool> _isPetUnlocked(PetType petType) async {
    final pets = await getUserPets();
    final pet = pets.firstWhere(
      (p) => p.type == petType,
      orElse: () => Pet.unlocked(petType),
    );
    return pet.isUnlocked;
  }

  /// 获取宠物的解锁条件描述
  String getUnlockConditionDescription(PetType type) {
    final condition = petUnlockConditions.firstWhere((c) => c.petType == type);
    return condition.description;
  }

  /// 获取下一个可解锁宠物的进度信息
  Future<Map<String, dynamic>?> getNextUnlockProgress({
    required int totalStars,
    required int currentStreak,
    required int level,
    required Map<String, int> categoryStars,
  }) async {
    // 先获取已解锁的宠物列表，避免重复检查数据库
    final unlockedPets = await getUserPets();
    final unlockedTypes = unlockedPets.where((p) => p.isUnlocked).map((p) => p.type).toSet();

    for (final condition in petUnlockConditions) {
      // 跳过已解锁的宠物
      if (unlockedTypes.contains(condition.petType)) continue;

      if (!condition.checkUnlock(totalStars, currentStreak, level, categoryStars)) {
        // 计算进度
        String progressText;
        int targetValue;

        switch (condition.petType) {
          case PetType.dog:
            targetValue = 100;
            progressText = '$totalStars / $targetValue 颗星';
            break;
          case PetType.rabbit:
            targetValue = 14;
            progressText = '$currentStreak / $targetValue 天';
            break;
          case PetType.eagle:
            targetValue = 5;
            final categoriesWith3Stars = categoryStars.values.where((s) => s >= 3).length;
            progressText = '$categoriesWith3Stars / $targetValue 类别满星';
            break;
          case PetType.unicorn:
            targetValue = 5;
            progressText = 'Lv.$level / Lv.$targetValue';
            break;
          case PetType.dragon:
            targetValue = 6;
            progressText = 'Lv.$level / Lv.$targetValue';
            break;
          default:
            progressText = '';
        }

        return {
          'petType': condition.petType,
          'emoji': Pet.getPetEmoji(condition.petType),
          'name': Pet.getPetName(condition.petType),
          'description': condition.description,
          'progressText': progressText,
        };
      }
    }
    return null; // 所有宠物已解锁
  }
}