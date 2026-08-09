import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/services/sentence_repository.dart';
import 'package:children_english_learner/services/database_service.dart';

class MockDatabaseService extends Mock implements DatabaseService {}

void main() {
  group('SentenceRepository', () {
    late MockDatabaseService mockDatabaseService;
    late SentenceRepository repository;

    final testSentences = [
      Sentence(
        id: 'test1',
        text: 'The cat is sleeping.',
        audioPath: 'assets/test1.wav',
        category: 'animals',
        difficulty: 1,
        keywords: ['cat', 'sleep'],
        createdAt: DateTime.now(),
      ),
      Sentence(
        id: 'test2',
        text: 'The dog is running.',
        audioPath: 'assets/test2.wav',
        category: 'animals',
        difficulty: 2,
        keywords: ['dog', 'run'],
        createdAt: DateTime.now(),
      ),
      Sentence(
        id: 'test3',
        text: 'My mother is cooking dinner.',
        audioPath: 'assets/test3.wav',
        category: 'family',
        difficulty: 1,
        keywords: ['mother', 'cook', 'dinner'],
        createdAt: DateTime.now(),
      ),
    ];

    setUp(() {
      mockDatabaseService = MockDatabaseService();
      repository = SentenceRepository(mockDatabaseService);

      // Setup default behavior for all methods called during initialize
      when(() => mockDatabaseService.database).thenAnswer((_) async => throw UnimplementedError());
      when(() => mockDatabaseService.isEmpty()).thenAnswer((_) async => false);
      when(() => mockDatabaseService.countSentences()).thenAnswer((_) async => 3);
      when(() => mockDatabaseService.getAllSentences()).thenAnswer((_) async => testSentences);
      when(() => mockDatabaseService.getSentencesByCategory(any()))
          .thenAnswer((_) async => []);
      when(() => mockDatabaseService.getSentencesByCategoryAndDifficulty(any(), any()))
          .thenAnswer((_) async => []);
      when(() => mockDatabaseService.getAllCategories()).thenAnswer((_) async => []);
      when(() => mockDatabaseService.searchSentences(any())).thenAnswer((_) async => []);
      when(() => mockDatabaseService.getSentenceById(any())).thenAnswer((_) async => null);
      when(() => mockDatabaseService.getRecommendedSentences(any())).thenAnswer((_) async => []);
      when(() => mockDatabaseService.insertSentences(any())).thenAnswer((_) async => {});
      when(() => mockDatabaseService.updateSentenceDifficulty(any(), any()))
          .thenAnswer((_) async => {});
    });

    test('should initialize correctly when database not empty', () async {
      // Arrange
      when(() => mockDatabaseService.isEmpty()).thenAnswer((_) async => false);

      // Act
      await repository.initialize();

      // Assert
      verify(() => mockDatabaseService.isEmpty()).called(1);
      // Should not import when database has data
      verifyNever(() => mockDatabaseService.insertSentences(any()));
    });

    test('should get sentences by category', () async {
      // Arrange
      when(() => mockDatabaseService.getSentencesByCategory('animals'))
          .thenAnswer((_) async => testSentences.where((s) => s.category == 'animals').toList());

      // Act
      final result = await repository.getSentencesByCategory('animals');

      // Assert
      expect(result.length, 2);
      expect(result[0].text, 'The cat is sleeping.');
      expect(result[0].difficulty, 1);
      expect(result[1].text, 'The dog is running.');
      expect(result[1].difficulty, 2);
    });

    test('should get sentences by category and difficulty', () async {
      // Arrange
      when(() => mockDatabaseService.getSentencesByCategoryAndDifficulty('animals', 1))
          .thenAnswer((_) async => testSentences.where((s) => s.category == 'animals' && s.difficulty == 1).toList());
      when(() => mockDatabaseService.getSentencesByCategoryAndDifficulty('animals', 2))
          .thenAnswer((_) async => testSentences.where((s) => s.category == 'animals' && s.difficulty == 2).toList());

      // Act
      final easyAnimals = await repository.getSentencesByCategoryAndDifficulty('animals', 1);
      final mediumAnimals = await repository.getSentencesByCategoryAndDifficulty('animals', 2);

      // Assert
      expect(easyAnimals.length, 1);
      expect(easyAnimals[0].text, 'The cat is sleeping.');
      expect(mediumAnimals.length, 1);
    });

    test('should get all categories', () async {
      // Arrange
      when(() => mockDatabaseService.getAllCategories())
          .thenAnswer((_) async => ['animals', 'family']);

      // Act
      final categories = await repository.getAllCategories();

      // Assert
      expect(categories, contains('animals'));
      expect(categories, contains('family'));
    });

    test('should search sentences by query', () async {
      // Arrange
      when(() => mockDatabaseService.searchSentences('cat'))
          .thenAnswer((_) async => [testSentences[0]]);
      when(() => mockDatabaseService.searchSentences('running'))
          .thenAnswer((_) async => [testSentences[1]]);
      when(() => mockDatabaseService.searchSentences('mother'))
          .thenAnswer((_) async => [testSentences[2]]);
      when(() => mockDatabaseService.searchSentences('nonexistent'))
          .thenAnswer((_) async => []);

      // Act
      final catResults = await repository.searchSentences('cat');
      final runningResults = await repository.searchSentences('running');
      final motherResults = await repository.searchSentences('mother');
      final noResults = await repository.searchSentences('nonexistent');

      // Assert
      expect(catResults.length, 1);
      expect(catResults[0].text, 'The cat is sleeping.');
      expect(runningResults.length, 1);
      expect(runningResults[0].text, 'The dog is running.');
      expect(motherResults.length, 1);
      expect(motherResults[0].text, 'My mother is cooking dinner.');
      expect(noResults.length, 0);
    });

    test('should add custom sentence', () async {
      // Arrange
      when(() => mockDatabaseService.insertSentences(any())).thenAnswer((_) async => {});

      // Act
      final customSentence = await repository.addCustomSentence(
        text: 'I love learning English.',
        category: 'custom',
        difficulty: 1,
        keywords: ['love', 'learn', 'English'],
      );

      // Assert
      expect(customSentence.text, 'I love learning English.');
      expect(customSentence.category, 'custom');
      expect(customSentence.difficulty, 1);
      expect(customSentence.keywords, contains('English'));
      verify(() => mockDatabaseService.insertSentences(any())).called(1);
    });

    test('should throw ArgumentError when text is empty', () async {
      // Act & Assert
      expect(
        () => repository.addCustomSentence(
          text: '',
          category: 'custom',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('should throw ArgumentError when category is empty', () async {
      // Act & Assert
      expect(
        () => repository.addCustomSentence(
          text: 'Hello',
          category: '',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('should get sentence by ID', () async {
      // Arrange
      when(() => mockDatabaseService.getSentenceById('test1'))
          .thenAnswer((_) async => testSentences[0]);
      when(() => mockDatabaseService.getSentenceById('nonexistent'))
          .thenAnswer((_) async => null);

      // Act
      final sentence = await repository.getSentenceById('test1');
      final nonExistent = await repository.getSentenceById('nonexistent');

      // Assert
      expect(sentence, isNotNull);
      expect(sentence!.text, 'The cat is sleeping.');
      expect(sentence.category, 'animals');
      expect(nonExistent, isNull);
    });

    test('should get sentences grouped by category', () async {
      // Arrange
      when(() => mockDatabaseService.getAllSentences())
          .thenAnswer((_) async => testSentences);

      // Act
      final grouped = await repository.getSentencesGroupedByCategory();

      // Assert
      expect(grouped.keys, contains('animals'));
      expect(grouped.keys, contains('family'));
      expect(grouped['animals']!.length, 2);
      expect(grouped['family']!.length, 1);
    });

    test('should get recommended sentences', () async {
      // Arrange
      when(() => mockDatabaseService.getRecommendedSentences(2))
          .thenAnswer((_) async => testSentences.sublist(0, 2));

      const userId = 'test_user';
      // Act
      final recommended = await repository.getRecommendedSentences(userId: userId, limit: 2);

      // Assert
      expect(recommended.length, 2);
      expect(recommended.every((rec) => testSentences.any((s) => s.id == rec.id)), isTrue);
    });

    test('should return correct total sentences count', () async {
      // Arrange
      when(() => mockDatabaseService.countSentences())
          .thenAnswer((_) async => 3);

      // Act
      final count = await repository.totalSentences;

      // Assert
      expect(count, 3);
    });

    test('should get all sentences', () async {
      when(() => mockDatabaseService.getAllSentences())
          .thenAnswer((_) async => testSentences);

      final all = await repository.getAllSentences();

      expect(all.length, 3);
    });

    test('should update sentence', () async {
      when(() => mockDatabaseService.updateSentence(
        id: any(named: 'id'),
        text: any(named: 'text'),
        translationZh: any(named: 'translationZh'),
        category: any(named: 'category'),
        difficulty: any(named: 'difficulty'),
        keywords: any(named: 'keywords'),
        audioPath: any(named: 'audioPath'),
      )).thenAnswer((_) async => {});

      await repository.updateSentence(
        id: 'test1',
        text: 'Updated text.',
        translationZh: '更新',
        category: 'family',
        difficulty: 2,
        keywords: const ['updated'],
        audioPath: 'assets/updated.wav',
      );

      verify(() => mockDatabaseService.updateSentence(
        id: 'test1',
        text: 'Updated text.',
        translationZh: '更新',
        category: 'family',
        difficulty: 2,
        keywords: const ['updated'],
        audioPath: 'assets/updated.wav',
      )).called(1);
    });

    test('should throw ArgumentError when updating with empty text', () async {
      expect(
        () => repository.updateSentence(id: 'test1', text: '', category: 'animals'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('should delete sentence', () async {
      when(() => mockDatabaseService.deleteSentence(any()))
          .thenAnswer((_) async => {});

      await repository.deleteSentence('test1');

      verify(() => mockDatabaseService.deleteSentence('test1')).called(1);
    });
  });
}
