// lib/models/pet.dart
enum PetType {
  cat,      // 小喵 - 默认
  dog,      // 小汪 - 100颗星解锁
  rabbit,   // 小兔 - 连续14天
  eagle,    // 小鹰 - 5个类别满星通关
  unicorn,  // 独角兽 - 小冠军段位
  dragon,   // 神龙 - 小传奇段位
}

class Pet {
  final String id;
  final PetType type;
  final String name;
  final String emoji;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final bool isActive;

  const Pet({
    required this.id,
    required this.type,
    required this.name,
    required this.emoji,
    this.isUnlocked = false,
    this.unlockedAt,
    this.isActive = false,
  });

  factory Pet.unlocked(PetType type, {DateTime? unlockedAt}) {
    return Pet(
      id: 'pet_${type.name}',
      type: type,
      name: getPetName(type),
      emoji: getPetEmoji(type),
      isUnlocked: true,
      unlockedAt: unlockedAt,
      isActive: false,
    );
  }

  Pet copyWith({
    String? id,
    PetType? type,
    String? name,
    String? emoji,
    bool? isUnlocked,
    DateTime? unlockedAt,
    bool? isActive,
  }) {
    return Pet(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  static bool _toBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return value == true;
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.parse(value);
    return null;
  }

  static String getPetName(PetType type) {
    switch (type) {
      case PetType.cat:
        return '小喵';
      case PetType.dog:
        return '小汪';
      case PetType.rabbit:
        return '小兔';
      case PetType.eagle:
        return '小鹰';
      case PetType.unicorn:
        return '独角兽';
      case PetType.dragon:
        return '神龙';
    }
  }

  static String getPetEmoji(PetType type) {
    switch (type) {
      case PetType.cat:
        return '🐱';
      case PetType.dog:
        return '🐶';
      case PetType.rabbit:
        return '🐰';
      case PetType.eagle:
        return '🦅';
      case PetType.unicorn:
        return '🦄';
      case PetType.dragon:
        return '🐉';
    }
  }

  static Pet get defaultPet => const Pet(
    id: 'pet_cat',
    type: PetType.cat,
    name: '小喵',
    emoji: '🐱',
    isUnlocked: true,
    isActive: true,
  );

  static List<Pet> get allPets => PetType.values.map((type) {
    final isDefault = type == PetType.cat;
    return Pet(
      id: 'pet_${type.name}',
      type: type,
      name: getPetName(type),
      emoji: getPetEmoji(type),
      isUnlocked: isDefault,
      isActive: isDefault,
    );
  }).toList();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'name': name,
      'emoji': emoji,
      'is_unlocked': isUnlocked,
      'unlocked_at': unlockedAt?.toIso8601String(),
      'is_active': isActive,
    };
  }

  factory Pet.fromJson(Map<String, dynamic> json) {
    return Pet(
      id: json['id'] as String,
      type: PetType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => PetType.cat,
      ),
      name: json['name'] as String,
      emoji: json['emoji'] as String,
      isUnlocked: _toBool(json['is_unlocked']),
      unlockedAt: _toDateTime(json['unlocked_at']),
      isActive: _toBool(json['is_active']),
    );
  }
}

// 解锁条件
class PetUnlockCondition {
  final PetType petType;
  final String description;
  final bool Function(int totalStars, int currentStreak, int level, Map<String, int> categoryStars) checkUnlock;

  const PetUnlockCondition({
    required this.petType,
    required this.description,
    required this.checkUnlock,
  });
}

final petUnlockConditions = [
  PetUnlockCondition(
    petType: PetType.cat,
    description: '注册即有',
    checkUnlock: (_, __, ___, ____) => true,
  ),
  PetUnlockCondition(
    petType: PetType.dog,
    description: '累计获得100颗星',
    checkUnlock: (totalStars, _, __, ___) => totalStars >= 100,
  ),
  PetUnlockCondition(
    petType: PetType.rabbit,
    description: '连续打卡14天',
    checkUnlock: (_, currentStreak, __, ___) => currentStreak >= 14,
  ),
  PetUnlockCondition(
    petType: PetType.eagle,
    description: '5个类别满星通关',
    checkUnlock: (_, __, ___, categoryStars) {
      return categoryStars.values.where((s) => s >= 3).length >= 5;
    },
  ),
  PetUnlockCondition(
    petType: PetType.unicorn,
    description: '达到小冠军段位',
    checkUnlock: (_, __, level, ___) => level >= 5,
  ),
  PetUnlockCondition(
    petType: PetType.dragon,
    description: '达到小传奇段位',
    checkUnlock: (_, __, level, ___) => level >= 6,
  ),
];
