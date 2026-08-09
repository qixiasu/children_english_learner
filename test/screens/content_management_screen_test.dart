import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/screens/content_management_screen.dart';
import 'package:children_english_learner/services/sentence_repository.dart';

class MockSentenceRepository extends Mock implements SentenceRepository {}

void main() {
  late MockSentenceRepository repository;

  Sentence makeSentence({
    String id = 's1',
    String text = 'The cat is sleeping.',
    String category = 'animals',
    int difficulty = 1,
  }) {
    return Sentence(
      id: id,
      text: text,
      translationZh: '小猫正在睡觉。',
      audioPath: '',
      category: category,
      difficulty: difficulty,
      keywords: const ['cat'],
      createdAt: DateTime(2026, 1, 1),
    );
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: ContentManagementScreen(repository: repository)),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    repository = MockSentenceRepository();
  });

  testWidgets('shows empty state when no sentences', (tester) async {
    when(() => repository.getAllSentences()).thenAnswer((_) async => []);
    when(() => repository.searchSentences(any())).thenAnswer((_) async => []);

    await pumpScreen(tester);

    expect(find.text('还没有句子，点击右上角 + 添加'), findsOneWidget);
  });

  testWidgets('shows sentence list with text and translation', (tester) async {
    when(() => repository.getAllSentences())
        .thenAnswer((_) async => [makeSentence()]);
    when(() => repository.searchSentences(any())).thenAnswer((_) async => []);

    await pumpScreen(tester);

    expect(find.text('The cat is sleeping.'), findsOneWidget);
    expect(find.text('小猫正在睡觉。'), findsOneWidget);
  });

  testWidgets('adds a sentence via form', (tester) async {
    when(() => repository.getAllSentences()).thenAnswer((_) async => []);
    when(() => repository.searchSentences(any())).thenAnswer((_) async => []);
    when(() => repository.addCustomSentence(
              text: any(named: 'text'),
              translationZh: any(named: 'translationZh'),
              category: any(named: 'category'),
              difficulty: any(named: 'difficulty'),
              keywords: any(named: 'keywords'),
              audioPath: any(named: 'audioPath'),
            ))
        .thenAnswer((_) async =>
            makeSentence(text: 'I love apples.', category: 'food'));

    await pumpScreen(tester);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'I love apples.');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    verify(() => repository.addCustomSentence(
          text: 'I love apples.',
          translationZh: any(named: 'translationZh'),
          category: any(named: 'category'),
          difficulty: any(named: 'difficulty'),
          keywords: any(named: 'keywords'),
          audioPath: any(named: 'audioPath'),
        )).called(1);
  });

  testWidgets('edits a sentence via form', (tester) async {
    when(() => repository.getAllSentences())
        .thenAnswer((_) async => [makeSentence()]);
    when(() => repository.searchSentences(any())).thenAnswer((_) async => []);
    when(() => repository.updateSentence(
          id: any(named: 'id'),
          text: any(named: 'text'),
          translationZh: any(named: 'translationZh'),
          category: any(named: 'category'),
          difficulty: any(named: 'difficulty'),
          keywords: any(named: 'keywords'),
          audioPath: any(named: 'audioPath'),
        )).thenAnswer((_) async => {});

    await pumpScreen(tester);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byType(TextFormField).first, 'The cat is running.');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    verify(() => repository.updateSentence(
          id: 's1',
          text: 'The cat is running.',
          translationZh: any(named: 'translationZh'),
          category: any(named: 'category'),
          difficulty: any(named: 'difficulty'),
          keywords: any(named: 'keywords'),
          audioPath: any(named: 'audioPath'),
        )).called(1);
  });

  testWidgets('deletes a sentence after confirmation', (tester) async {
    when(() => repository.getAllSentences())
        .thenAnswer((_) async => [makeSentence()]);
    when(() => repository.searchSentences(any())).thenAnswer((_) async => []);
    when(() => repository.deleteSentence(any())).thenAnswer((_) async => {});

    await pumpScreen(tester);

    await tester.tap(find.byIcon(Icons.delete));
    await tester.pumpAndSettle();

    expect(find.text('确定删除这句吗？'), findsOneWidget);
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();

    verify(() => repository.deleteSentence('s1')).called(1);
  });

  testWidgets('reimports built-in sentences after confirmation',
      (tester) async {
    when(() => repository.getAllSentences()).thenAnswer((_) async => []);
    when(() => repository.searchSentences(any())).thenAnswer((_) async => []);
    when(() => repository.reimportAllFromAssets()).thenAnswer((_) async => 584);

    await pumpScreen(tester);

    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();

    expect(find.text('将清空所有自定义句子并恢复内置内容，确定吗？'), findsOneWidget);
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();

    verify(() => repository.reimportAllFromAssets()).called(1);
  });
}
