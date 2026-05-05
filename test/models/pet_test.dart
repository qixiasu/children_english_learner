import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/models/pet.dart';

void main() {
  group('Pet - Constructor', () {
    test('creates Pet with all required fields', () {
      final pet = Pet(
        id: 'pet_cat',
        type: PetType.cat,
        name: '小喵',
        emoji: '🐱',
        isUnlocked: true,
        isActive: true,
      );

      expect(pet.id, equals('pet_cat'));
      expect(pet.type, equals(PetType.cat));
      expect(pet.name, equals('小喵'));
      expect(pet.emoji, equals('🐱'));
      expect(pet.isUnlocked, isTrue);
      expect(pet.isActive, isTrue);
    });

    test('creates Pet with default unlocked false', () {
      final pet = Pet(
        id: 'pet_dog',
        type: PetType.dog,
        name: '小汪',
        emoji: '🐶',
      );

      expect(pet.isUnlocked, isFalse);
      expect(pet.isActive, isFalse);
    });
  });

  group('Pet - unlocked factory', () {
    test('creates unlocked pet', () {
      final pet = Pet.unlocked(PetType.dog);

      expect(pet.type, equals(PetType.dog));
      expect(pet.isUnlocked, isTrue);
      expect(pet.isActive, isFalse);
      expect(pet.name, equals('小汪'));
      expect(pet.emoji, equals('🐶'));
    });

    test('unlocked pet has correct id', () {
      final pet = Pet.unlocked(PetType.unicorn);
      expect(pet.id, equals('pet_unicorn'));
    });

    test('unlocked pet accepts custom unlockedAt date', () {
      final unlockDate = DateTime(2024, 1, 15);
      final pet = Pet.unlocked(PetType.dragon, unlockedAt: unlockDate);

      expect(pet.unlockedAt, equals(unlockDate));
    });
  });

  group('Pet - defaultPet', () {
    test('returns cat pet with correct properties', () {
      final cat = Pet.defaultPet;

      expect(cat.type, equals(PetType.cat));
      expect(cat.isUnlocked, isTrue);
      expect(cat.isActive, isTrue);
      expect(cat.id, equals('pet_cat'));
    });
  });

  group('Pet - allPets', () {
    test('returns all pet types', () {
      final allPets = Pet.allPets;

      expect(allPets.length, equals(PetType.values.length));
    });

    test('only cat is unlocked by default', () {
      final allPets = Pet.allPets;

      final unlockedPets = allPets.where((p) => p.isUnlocked).toList();
      expect(unlockedPets.length, equals(1));
      expect(unlockedPets.first.type, equals(PetType.cat));
    });

    test('other pets are locked by default', () {
      final allPets = Pet.allPets;

      final lockedPets = allPets.where((p) => !p.isUnlocked).toList();
      expect(lockedPets.length, equals(PetType.values.length - 1));
    });
  });

  group('Pet - copyWith', () {
    test('copies with new isUnlocked', () {
      final original = Pet.defaultPet;
      final copy = original.copyWith(isUnlocked: false);

      expect(copy.isUnlocked, isFalse);
      expect(copy.id, equals(original.id));
    });

    test('copies with new isActive', () {
      final original = Pet.defaultPet;
      final copy = original.copyWith(isActive: false);

      expect(copy.isActive, isFalse);
      expect(copy.isUnlocked, equals(original.isUnlocked));
    });

    test('preserves original when no changes', () {
      final original = Pet(
        id: 'pet_cat',
        type: PetType.cat,
        name: '小喵',
        emoji: '🐱',
        isUnlocked: true,
        isActive: true,
      );
      final copy = original.copyWith();

      expect(copy.id, equals(original.id));
      expect(copy.type, equals(original.type));
      expect(copy.isUnlocked, equals(original.isUnlocked));
    });
  });

  group('Pet - getPetName', () {
    test('returns correct name for each pet type', () {
      expect(Pet.getPetName(PetType.cat), equals('小喵'));
      expect(Pet.getPetName(PetType.dog), equals('小汪'));
      expect(Pet.getPetName(PetType.rabbit), equals('小兔'));
      expect(Pet.getPetName(PetType.eagle), equals('小鹰'));
      expect(Pet.getPetName(PetType.unicorn), equals('独角兽'));
      expect(Pet.getPetName(PetType.dragon), equals('神龙'));
    });
  });

  group('Pet - getPetEmoji', () {
    test('returns correct emoji for each pet type', () {
      expect(Pet.getPetEmoji(PetType.cat), equals('🐱'));
      expect(Pet.getPetEmoji(PetType.dog), equals('🐶'));
      expect(Pet.getPetEmoji(PetType.rabbit), equals('🐰'));
      expect(Pet.getPetEmoji(PetType.eagle), equals('🦅'));
      expect(Pet.getPetEmoji(PetType.unicorn), equals('🦄'));
      expect(Pet.getPetEmoji(PetType.dragon), equals('🐉'));
    });
  });

  group('Pet - JSON serialization', () {
    test('toJson returns correct map', () {
      final pet = Pet(
        id: 'pet_dog',
        type: PetType.dog,
        name: '小汪',
        emoji: '🐶',
        isUnlocked: true,
        isActive: false,
        unlockedAt: DateTime(2024, 1, 15),
      );

      final json = pet.toJson();

      expect(json['id'], equals('pet_dog'));
      expect(json['type'], equals('dog'));
      expect(json['name'], equals('小汪'));
      expect(json['emoji'], equals('🐶'));
      expect(json['is_unlocked'], isTrue);
      expect(json['is_active'], isFalse);
      expect(json['unlocked_at'], isNotNull);
    });

    test('fromJson creates correct object', () {
      final json = {
        'id': 'pet_dog',
        'type': 'dog',
        'name': '小汪',
        'emoji': '🐶',
        'is_unlocked': true,
        'is_active': false,
        'unlocked_at': '2024-01-15T00:00:00.000',
      };

      final pet = Pet.fromJson(json);

      expect(pet.id, equals('pet_dog'));
      expect(pet.type, equals(PetType.dog));
      expect(pet.name, equals('小汪'));
      expect(pet.emoji, equals('🐶'));
      expect(pet.isUnlocked, isTrue);
      expect(pet.isActive, isFalse);
    });

    test('fromJson handles missing optional fields', () {
      final json = {
        'id': 'pet_dog',
        'type': 'dog',
        'name': '小汪',
        'emoji': '🐶',
      };

      final pet = Pet.fromJson(json);

      expect(pet.isUnlocked, isFalse);
      expect(pet.isActive, isFalse);
      expect(pet.unlockedAt, isNull);
    });

    test('fromJson handles unknown pet type', () {
      final json = {
        'id': 'pet_unknown',
        'type': 'unknown_type',
        'name': 'Unknown',
        'emoji': '❓',
      };

      final pet = Pet.fromJson(json);

      expect(pet.type, equals(PetType.cat));
    });

    test('roundtrip serialization preserves data', () {
      final original = Pet(
        id: 'pet_unicorn',
        type: PetType.unicorn,
        name: '独角兽',
        emoji: '🦄',
        isUnlocked: true,
        isActive: true,
        unlockedAt: DateTime(2024, 3, 20),
      );

      final json = original.toJson();
      final restored = Pet.fromJson(json);

      expect(restored.id, equals(original.id));
      expect(restored.type, equals(original.type));
      expect(restored.name, equals(original.name));
      expect(restored.emoji, equals(original.emoji));
      expect(restored.isUnlocked, equals(original.isUnlocked));
      expect(restored.isActive, equals(original.isActive));
    });
  });

  group('PetType - values', () {
    test('has 6 pet types', () {
      expect(PetType.values.length, equals(6));
    });

    test('contains expected pet types', () {
      expect(PetType.values, contains(PetType.cat));
      expect(PetType.values, contains(PetType.dog));
      expect(PetType.values, contains(PetType.rabbit));
      expect(PetType.values, contains(PetType.eagle));
      expect(PetType.values, contains(PetType.unicorn));
      expect(PetType.values, contains(PetType.dragon));
    });
  });

  group('petUnlockConditions', () {
    test('has conditions for all pet types', () {
      expect(petUnlockConditions.length, equals(PetType.values.length));
    });

    test('cat is always unlocked', () {
      final catCondition = petUnlockConditions.firstWhere(
        (c) => c.petType == PetType.cat,
      );

      expect(catCondition.checkUnlock(0, 0, 1, {}), isTrue);
    });

    test('dog requires 100 stars', () {
      final dogCondition = petUnlockConditions.firstWhere(
        (c) => c.petType == PetType.dog,
      );

      expect(dogCondition.checkUnlock(100, 0, 1, {}), isTrue);
      expect(dogCondition.checkUnlock(99, 0, 1, {}), isFalse);
    });

    test('rabbit requires 14 day streak', () {
      final rabbitCondition = petUnlockConditions.firstWhere(
        (c) => c.petType == PetType.rabbit,
      );

      expect(rabbitCondition.checkUnlock(0, 14, 1, {}), isTrue);
      expect(rabbitCondition.checkUnlock(0, 13, 1, {}), isFalse);
    });
  });
}