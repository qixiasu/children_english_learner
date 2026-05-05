import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/models/pet.dart';
import 'package:children_english_learner/widgets/pet_display.dart';

void main() {
  group('PetDisplay', () {
    testWidgets('shows placeholder when activePet is null', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PetDisplay(
              activePet: null,
              allPets: [],
              nextUnlockProgress: null,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.pets), findsOneWidget);
    });

    testWidgets('shows active pet emoji when activePet is set', (tester) async {
      final cat = Pet.unlocked(PetType.cat);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PetDisplay(
              activePet: cat,
              allPets: [cat],
              nextUnlockProgress: null,
            ),
          ),
        ),
      );

      expect(find.text('🐱'), findsOneWidget);
    });

    testWidgets('shows unlock progress when nextUnlockProgress is provided', (tester) async {
      final cat = Pet.unlocked(PetType.cat);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PetDisplay(
              activePet: cat,
              allPets: [cat],
              nextUnlockProgress: const {
                'emoji': '🐶',
                'name': '小汪',
                'progressText': '50 / 100 颗星',
              },
            ),
          ),
        ),
      );

      expect(find.text('🐶'), findsOneWidget);
      expect(find.text('小汪'), findsOneWidget);
      expect(find.text('50 / 100 颗星'), findsOneWidget);
    });

    testWidgets('triggers onTap callback when tapped', (tester) async {
      var tapped = false;
      final cat = Pet.unlocked(PetType.cat);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PetDisplay(
              activePet: cat,
              allPets: [cat],
              onPetTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(PetDisplay));
      expect(tapped, isTrue);
    });
  });

  group('PetSelectionGrid', () {
    Pet makeUnlocked(PetType type) {
      return Pet(
        id: 'pet_${type.name}',
        type: type,
        name: Pet.getPetName(type),
        emoji: Pet.getPetEmoji(type),
        isUnlocked: true,
        isActive: false,
      );
    }

    Pet makeLocked(PetType type) {
      return Pet(
        id: 'pet_${type.name}',
        type: type,
        name: Pet.getPetName(type),
        emoji: Pet.getPetEmoji(type),
        isUnlocked: false,
        isActive: false,
      );
    }

    testWidgets('displays all pets in grid', (tester) async {
      final pets = [
        Pet.unlocked(PetType.cat),
        makeUnlocked(PetType.dog),
        makeLocked(PetType.rabbit),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PetSelectionGrid(
                pets: pets,
                activePet: pets[0],
                onPetSelected: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('🐱'), findsOneWidget);
      expect(find.text('🐶'), findsOneWidget);
      expect(find.text('🐰'), findsOneWidget);
    });

    testWidgets('shows locked state for locked pets', (tester) async {
      final pets = [
        Pet.unlocked(PetType.cat),
        makeLocked(PetType.dog),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PetSelectionGrid(
                pets: pets,
                activePet: pets[0],
                onPetSelected: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.lock), findsOneWidget);
    });

    testWidgets('calls onPetSelected when unlocked pet is tapped', (tester) async {
      Pet? selectedPet;
      final pets = [
        Pet.unlocked(PetType.cat),
        makeLocked(PetType.dog),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PetSelectionGrid(
                pets: pets,
                activePet: pets[0],
                onPetSelected: (pet) => selectedPet = pet,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('🐱'));
      await tester.pump();

      expect(selectedPet, equals(pets[0]));
    });

    testWidgets('does not call onPetSelected when locked pet is tapped', (tester) async {
      Pet? selectedPet;
      final pets = [
        Pet.unlocked(PetType.cat),
        makeLocked(PetType.dog),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PetSelectionGrid(
                pets: pets,
                activePet: pets[0],
                onPetSelected: (pet) => selectedPet = pet,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.lock));
      await tester.pump();

      expect(selectedPet, isNull);
    });

    testWidgets('shows unlock hint for locked pets', (tester) async {
      final pets = [
        Pet.unlocked(PetType.cat),
        makeLocked(PetType.dog),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PetSelectionGrid(
                pets: pets,
                activePet: pets[0],
                onPetSelected: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('累计获得100颗星'), findsOneWidget);
    });
  });
}