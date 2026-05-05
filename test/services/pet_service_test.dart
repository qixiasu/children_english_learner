import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:children_english_learner/models/pet.dart';
import 'package:children_english_learner/services/pet_service.dart';
import 'package:children_english_learner/services/database_service.dart';

class MockDatabaseService extends Mock implements DatabaseService {}

class FakePetData extends Fake implements Map<String, dynamic> {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockDatabaseService mockDatabaseService;
  late PetService petService;

  setUpAll(() {
    registerFallbackValue(FakePetData());
  });

  setUp(() {
    mockDatabaseService = MockDatabaseService();
    petService = PetService(mockDatabaseService, 'test_user');
  });

  group('PetService - initializePets', () {
    test('creates default cat pet and locked pets for all types', () async {
      // Arrange
      when(() => mockDatabaseService.savePet(
            userId: any(named: 'userId'),
            petId: any(named: 'petId'),
            petType: any(named: 'petType'),
            name: any(named: 'name'),
            emoji: any(named: 'emoji'),
            isUnlocked: any(named: 'isUnlocked'),
            unlockedAt: any(named: 'unlockedAt'),
            isActive: any(named: 'isActive'),
          )).thenAnswer((_) async {});

      // Act
      await petService.initializePets();

      // Assert - should be called for cat (unlocked) + 5 other pets (locked)
      verify(() => mockDatabaseService.savePet(
            userId: 'test_user',
            petId: 'pet_cat',
            petType: 'cat',
            name: '小喵',
            emoji: '🐱',
            isUnlocked: true,
            unlockedAt: any(named: 'unlockedAt'),
            isActive: true,
          )).called(1);

      verify(() => mockDatabaseService.savePet(
            userId: 'test_user',
            petId: 'pet_dog',
            petType: 'dog',
            name: '小汪',
            emoji: '🐶',
            isUnlocked: false,
            unlockedAt: any(named: 'unlockedAt'),
            isActive: false,
          )).called(1);

      verify(() => mockDatabaseService.savePet(
            userId: 'test_user',
            petId: 'pet_rabbit',
            petType: 'rabbit',
            name: '小兔',
            emoji: '🐰',
            isUnlocked: false,
            unlockedAt: any(named: 'unlockedAt'),
            isActive: false,
          )).called(1);

      verify(() => mockDatabaseService.savePet(
            userId: 'test_user',
            petId: 'pet_eagle',
            petType: 'eagle',
            name: '小鹰',
            emoji: '🦅',
            isUnlocked: false,
            unlockedAt: any(named: 'unlockedAt'),
            isActive: false,
          )).called(1);

      verify(() => mockDatabaseService.savePet(
            userId: 'test_user',
            petId: 'pet_unicorn',
            petType: 'unicorn',
            name: '独角兽',
            emoji: '🦄',
            isUnlocked: false,
            unlockedAt: any(named: 'unlockedAt'),
            isActive: false,
          )).called(1);

      verify(() => mockDatabaseService.savePet(
            userId: 'test_user',
            petId: 'pet_dragon',
            petType: 'dragon',
            name: '神龙',
            emoji: '🐉',
            isUnlocked: false,
            unlockedAt: any(named: 'unlockedAt'),
            isActive: false,
          )).called(1);
    });
  });

  group('PetService - getUserPets', () {
    test('returns list of pets from database', () async {
      // Arrange
      final petsData = [
        {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true},
        {'id': 'pet_dog', 'type': 'dog', 'name': '小汪', 'emoji': '🐶', 'is_unlocked': false, 'is_active': false},
      ];
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => petsData);

      // Act
      final pets = await petService.getUserPets();

      // Assert
      expect(pets.length, equals(2));
      expect(pets[0].type, equals(PetType.cat));
      expect(pets[0].isUnlocked, isTrue);
      expect(pets[1].type, equals(PetType.dog));
      expect(pets[1].isUnlocked, isFalse);
    });

    test('returns empty list when no pets exist', () async {
      // Arrange
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => []);

      // Act
      final pets = await petService.getUserPets();

      // Assert
      expect(pets, isEmpty);
    });
  });

  group('PetService - getUnlockedPets', () {
    test('returns only unlocked pets', () async {
      // Arrange
      final petsData = [
        {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true},
        {'id': 'pet_dog', 'type': 'dog', 'name': '小汪', 'emoji': '🐶', 'is_unlocked': false, 'is_active': false},
        {'id': 'pet_rabbit', 'type': 'rabbit', 'name': '小兔', 'emoji': '🐰', 'is_unlocked': true, 'is_active': false},
      ];
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => petsData);

      // Act
      final unlockedPets = await petService.getUnlockedPets();

      // Assert
      expect(unlockedPets.length, equals(2));
      expect(unlockedPets.map((p) => p.type), containsAll([PetType.cat, PetType.rabbit]));
    });
  });

  group('PetService - getActivePet', () {
    test('returns active pet when exists', () async {
      // Arrange
      final activeData = {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true};
      when(() => mockDatabaseService.getActivePet('test_user'))
          .thenAnswer((_) async => activeData);

      // Act
      final activePet = await petService.getActivePet();

      // Assert
      expect(activePet, isNotNull);
      expect(activePet!.type, equals(PetType.cat));
      expect(activePet.isActive, isTrue);
    });

    test('returns null when no active pet', () async {
      // Arrange
      when(() => mockDatabaseService.getActivePet('test_user'))
          .thenAnswer((_) async => null);

      // Act
      final activePet = await petService.getActivePet();

      // Assert
      expect(activePet, isNull);
    });
  });

  group('PetService - setActivePet', () {
    test('calls database to set active pet', () async {
      // Arrange
      when(() => mockDatabaseService.setActivePet('test_user', 'pet_dog'))
          .thenAnswer((_) async {});

      // Act
      await petService.setActivePet('pet_dog');

      // Assert
      verify(() => mockDatabaseService.setActivePet('test_user', 'pet_dog')).called(1);
    });
  });

  group('PetService - checkAndUnlockPets', () {
    test('returns empty list when no pets can be unlocked', () async {
      // Arrange - dog requires 100 stars, user has 50
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => [
            {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true},
            {'id': 'pet_dog', 'type': 'dog', 'name': '小汪', 'emoji': '🐶', 'is_unlocked': false, 'is_active': false},
          ]);
      when(() => mockDatabaseService.unlockPet('test_user', 'dog'))
          .thenAnswer((_) async {});

      // Act
      final unlocked = await petService.checkAndUnlockPets(
        totalStars: 50,
        currentStreak: 5,
        level: 1,
        categoryStars: {},
      );

      // Assert
      expect(unlocked, isEmpty);
      verifyNever(() => mockDatabaseService.unlockPet(any(), any()));
    });

    test('unlocks dog when user has 100 stars', () async {
      // Arrange
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => [
            {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true},
            {'id': 'pet_dog', 'type': 'dog', 'name': '小汪', 'emoji': '🐶', 'is_unlocked': false, 'is_active': false},
          ]);
      when(() => mockDatabaseService.unlockPet('test_user', 'dog'))
          .thenAnswer((_) async {});

      // Act
      final unlocked = await petService.checkAndUnlockPets(
        totalStars: 100,
        currentStreak: 5,
        level: 1,
        categoryStars: {},
      );

      // Assert
      expect(unlocked.length, equals(1));
      expect(unlocked[0].type, equals(PetType.dog));
      expect(unlocked[0].isUnlocked, isTrue);
      verify(() => mockDatabaseService.unlockPet('test_user', 'dog')).called(1);
    });

    test('unlocks rabbit when streak reaches 14 days', () async {
      // Arrange
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => [
            {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true},
            {'id': 'pet_rabbit', 'type': 'rabbit', 'name': '小兔', 'emoji': '🐰', 'is_unlocked': false, 'is_active': false},
          ]);
      when(() => mockDatabaseService.unlockPet('test_user', 'rabbit'))
          .thenAnswer((_) async {});

      // Act
      final unlocked = await petService.checkAndUnlockPets(
        totalStars: 50,
        currentStreak: 14,
        level: 1,
        categoryStars: {},
      );

      // Assert
      expect(unlocked.length, equals(1));
      expect(unlocked[0].type, equals(PetType.rabbit));
    });

    test('unlocks unicorn at level 5', () async {
      // Arrange
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => [
            {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true},
            {'id': 'pet_unicorn', 'type': 'unicorn', 'name': '独角兽', 'emoji': '🦄', 'is_unlocked': false, 'is_active': false},
          ]);
      when(() => mockDatabaseService.unlockPet('test_user', 'unicorn'))
          .thenAnswer((_) async {});

      // Act
      final unlocked = await petService.checkAndUnlockPets(
        totalStars: 50,
        currentStreak: 5,
        level: 5,
        categoryStars: {},
      );

      // Assert
      expect(unlocked.length, equals(1));
      expect(unlocked[0].type, equals(PetType.unicorn));
    });

    test('does not re-unlock already unlocked pet', () async {
      // Arrange - dog already unlocked
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => [
            {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true},
            {'id': 'pet_dog', 'type': 'dog', 'name': '小汪', 'emoji': '🐶', 'is_unlocked': true, 'is_active': false},
          ]);

      // Act
      final unlocked = await petService.checkAndUnlockPets(
        totalStars: 150, // enough to unlock dog
        currentStreak: 5,
        level: 1,
        categoryStars: {},
      );

      // Assert
      expect(unlocked, isEmpty);
      verifyNever(() => mockDatabaseService.unlockPet(any(), any()));
    });
  });

  group('PetService - getUnlockConditionDescription', () {
    test('returns correct description for each pet type', () {
      expect(petService.getUnlockConditionDescription(PetType.cat), equals('注册即有'));
      expect(petService.getUnlockConditionDescription(PetType.dog), equals('累计获得100颗星'));
      expect(petService.getUnlockConditionDescription(PetType.rabbit), equals('连续打卡14天'));
      expect(petService.getUnlockConditionDescription(PetType.eagle), equals('5个类别满星通关'));
      expect(petService.getUnlockConditionDescription(PetType.unicorn), equals('达到小冠军段位'));
      expect(petService.getUnlockConditionDescription(PetType.dragon), equals('达到小传奇段位'));
    });
  });

  group('PetService - getNextUnlockProgress', () {
    test('returns progress for dog when user has 50 stars', () async {
      // Arrange
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => [
            {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true},
            {'id': 'pet_dog', 'type': 'dog', 'name': '小汪', 'emoji': '🐶', 'is_unlocked': false, 'is_active': false},
          ]);

      // Act
      final progress = await petService.getNextUnlockProgress(
        totalStars: 50,
        currentStreak: 5,
        level: 1,
        categoryStars: {},
      );

      // Assert
      expect(progress, isNotNull);
      expect(progress!['petType'], equals(PetType.dog));
      expect(progress['progressText'], equals('50 / 100 颗星'));
    });

    test('returns progress for rabbit when streak is 7 days', () async {
      // Arrange - dog is already unlocked so rabbit becomes the next target
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => [
            {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true},
            {'id': 'pet_dog', 'type': 'dog', 'name': '小汪', 'emoji': '🐶', 'is_unlocked': true, 'is_active': false},
            {'id': 'pet_rabbit', 'type': 'rabbit', 'name': '小兔', 'emoji': '🐰', 'is_unlocked': false, 'is_active': false},
          ]);

      // Act
      final progress = await petService.getNextUnlockProgress(
        totalStars: 50,
        currentStreak: 7,
        level: 1,
        categoryStars: {},
      );

      // Assert
      expect(progress, isNotNull);
      expect(progress!['petType'], equals(PetType.rabbit));
      expect(progress['progressText'], equals('7 / 14 天'));
    });

    test('returns rabbit progress when dog is already unlocked', () async {
      // Arrange - dog already unlocked
      when(() => mockDatabaseService.getUserPets('test_user'))
          .thenAnswer((_) async => [
            {'id': 'pet_cat', 'type': 'cat', 'name': '小喵', 'emoji': '🐱', 'is_unlocked': true, 'is_active': true},
            {'id': 'pet_dog', 'type': 'dog', 'name': '小汪', 'emoji': '🐶', 'is_unlocked': true, 'is_active': false},
          ]);

      // Act
      final progress = await petService.getNextUnlockProgress(
        totalStars: 150,
        currentStreak: 5,
        level: 1,
        categoryStars: {},
      );

      // Assert - should skip dog and return rabbit progress
      expect(progress, isNotNull);
      expect(progress!['petType'], equals(PetType.rabbit));
    });
  });
}