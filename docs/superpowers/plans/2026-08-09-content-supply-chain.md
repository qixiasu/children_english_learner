# 内容供应链实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 打通内容供应链——新增 App 内句子增删改查入口、安全重新导入内置句子、清理 daily 分类尸体、确认 TTS 兜底发音。

**Architecture:** 在现有 `DatabaseService` → `SentenceRepository` 分层上加 `updateSentence` / `deleteSentence` / `getAllSentences` 三个数据方法；新增独立 `ContentManagementScreen` 屏幕（内容列表 + 筛选 + 表单），路由 `/content`，Home AppBar 加入口。学习页当前已是纯 TTS 播放，无需改动。

**Tech Stack:** Flutter, sqflite, sqflite_common_ffi (测试), provider, go_router, mocktail (测试), flutter_test。

## Global Constraints

- SDK: `>=3.3.0 <4.0.0`，Flutter `>=3.16.0`（项目实际使用 `withValues()`，为 Flutter 3.27+）。
- 语言：默认中文文案。
- 无代码生成，全部手写 model / method。
- 不引入新依赖（表单项用 Flutter 原生 `Form` / `TextFormField` / `DropdownButtonFormField`）。
- `PRAGMA foreign_keys = ON` 已在 `_initDatabase` 的 `onOpen` 中开启，删除句子前必须先删 `user_progress` 关联记录。
- 外键级联：`user_progress.sentence_id` 引用 `sentences.id`。
- 分类来自 `AppConstants.CATEGORIES`（6 类：animals/family/school/food/transport/colors）。
- 测试命令前缀：`flutter test <path>`。
- 提交信息风格：`type: 简短中文/英文说明`（现有：`docs:`、`style:`）。

---

### Task 1: DatabaseService 新增 `updateSentence` / `deleteSentence`

**Files:**
- Modify: `lib/services/database_service.dart`（在 `updateSentenceDifficulty` 方法 ~592 行后插入）
- Test: `test/services/database_service_test.dart`

**Interfaces:**
- Produces:
  - `Future<void> DatabaseService.updateSentence({required String id, required String text, String? translationZh, required String category, required int difficulty, List<String> keywords = const [], String? audioPath})`
  - `Future<void> DatabaseService.deleteSentence(String sentenceId)`
- Consumes: 现有 `database` getter、`getSentenceById(String id)`、`insertSentences(List<Sentence>)`、`updateUserProgress(...)`（测试用）

- [ ] **Step 1: 写失败测试**

在 `test/services/database_service_test.dart` 的 `group('DatabaseService', ...)` 内新增两个 test：

```dart
test('should update sentence fields', () async {
  final now = DateTime.now();
  final s = Sentence(
    id: 'u1',
    text: 'Hello world.',
    audioPath: '',
    category: 'animals',
    difficulty: 1,
    keywords: const ['hello'],
    createdAt: now,
  );
  await dbService.insertSentences([s]);

  await dbService.updateSentence(
    id: 'u1',
    text: 'Hello again.',
    translationZh: '你好',
    category: 'school',
    difficulty: 2,
    keywords: const ['hello', 'again'],
    audioPath: 'assets/u1.mp3',
  );

  final updated = await dbService.getSentenceById('u1');
  expect(updated, isNotNull);
  expect(updated!.text, 'Hello again.');
  expect(updated.translationZh, '你好');
  expect(updated.category, 'school');
  expect(updated.difficulty, 2);
  expect(updated.keywords, contains('again'));
  expect(updated.audioPath, 'assets/u1.mp3');
});

test('should delete sentence and its progress records', () async {
  final s = Sentence(
    id: 'd1',
    text: 'Delete me.',
    audioPath: '',
    category: 'animals',
    difficulty: 1,
    keywords: const [],
    createdAt: DateTime.now(),
  );
  await dbService.insertSentences([s]);
  await dbService.updateUserProgress(
    userId: 'user1',
    sentenceId: 'd1',
    score: 90,
    stars: 3,
  );

  await dbService.deleteSentence('d1');

  expect(await dbService.getSentenceById('d1'), isNull);
  final db = await dbService.database;
  final progress = await db.query(
    'user_progress',
    where: 'sentence_id = ?',
    whereArgs: ['d1'],
  );
  expect(progress, isEmpty);
});
```

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/services/database_service_test.dart --name "should update sentence fields"`
Expected: 编译失败（`updateSentence` 未定义）

- [ ] **Step 3: 实现**

在 `lib/services/database_service.dart` 的 `updateSentenceDifficulty` 方法之后插入：

```dart
/// 更新句子字段
Future<void> updateSentence({
  required String id,
  required String text,
  String? translationZh,
  required String category,
  required int difficulty,
  List<String> keywords = const [],
  String? audioPath,
}) async {
  try {
    final db = await database;
    await db.update(
      'sentences',
      {
        'text': text,
        'translation_zh': translationZh,
        'category': category,
        'difficulty': difficulty,
        'keywords': keywords.join(','),
        'audio_path': audioPath ?? '',
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  } on Exception catch (e) {
    debugPrint('Error in updateSentence: $e');
    rethrow;
  }
}

/// 删除句子及其关联的进度记录（外键约束要求先删 user_progress）
Future<void> deleteSentence(String sentenceId) async {
  try {
    final db = await database;
    await db.delete(
      'user_progress',
      where: 'sentence_id = ?',
      whereArgs: [sentenceId],
    );
    await db.delete(
      'sentences',
      where: 'id = ?',
      whereArgs: [sentenceId],
    );
  } on Exception catch (e) {
    debugPrint('Error in deleteSentence: $e');
    rethrow;
  }
}
```

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test test/services/database_service_test.dart`
Expected: 全部 PASS（含新增 2 个）

- [ ] **Step 5: 提交**

```bash
git add lib/services/database_service.dart test/services/database_service_test.dart
git commit -m "feat: add updateSentence and deleteSentence to DatabaseService"
```

---

### Task 2: SentenceRepository 新增 CRUD 方法并加固 `reimportAllFromAssets`

**Files:**
- Modify: `lib/services/sentence_repository.dart`
- Test: `test/services/sentence_repository_test.dart`

**Interfaces:**
- Consumes: Task 1 的 `DatabaseService.updateSentence(...)` / `DatabaseService.deleteSentence(String)`；现有 `_databaseService.getAllSentences()`
- Produces:
  - `Future<List<Sentence>> SentenceRepository.getAllSentences()`
  - `Future<void> SentenceRepository.updateSentence({required String id, required String text, String? translationZh, required String category, int difficulty = 2, List<String> keywords = const [], String? audioPath})`
  - `Future<void> SentenceRepository.deleteSentence(String sentenceId)`
  - `Future<int> SentenceRepository.reimportAllFromAssets()`（改为安全顺序）

- [ ] **Step 1: 写失败测试**

在 `test/services/sentence_repository_test.dart` 的 `group('SentenceRepository', ...)` 内新增 test：

```dart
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
```

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/services/sentence_repository_test.dart --name "should get all sentences"`
Expected: 编译失败（`getAllSentences` / `updateSentence` / `deleteSentence` 未定义）

- [ ] **Step 3: 实现**

在 `lib/services/sentence_repository.dart` 的 `getSentencesGroupedByCategory` 方法后新增三个方法：

```dart
/// 获取所有句子（内容管理页列表用）
Future<List<Sentence>> getAllSentences() async {
  await initialize();
  return _databaseService.getAllSentences();
}

/// 更新已有句子（校验规则与 addCustomSentence 一致）
Future<void> updateSentence({
  required String id,
  required String text,
  String? translationZh,
  required String category,
  int difficulty = 2,
  List<String> keywords = const [],
  String? audioPath,
}) async {
  await initialize();

  if (text.trim().isEmpty) {
    throw ArgumentError('句子文本不能为空');
  }
  if (text.length > 500) {
    throw ArgumentError('句子文本不能超过 500 字符');
  }
  if (category.trim().isEmpty) {
    throw ArgumentError('分类名称不能为空');
  }
  if (category.length > 50) {
    throw ArgumentError('分类名称不能超过 50 字符');
  }
  if (keywords.length > 20) {
    throw ArgumentError('关键词不能超过 20 个');
  }

  await _databaseService.updateSentence(
    id: id,
    text: text.trim(),
    translationZh: translationZh,
    category: category.trim(),
    difficulty: difficulty,
    keywords: keywords,
    audioPath: audioPath,
  );
}

/// 删除单个句子
Future<void> deleteSentence(String sentenceId) async {
  await initialize();
  await _databaseService.deleteSentence(sentenceId);
}
```

将现有 `_importInitialSentences` 改为复用提取的 `_loadInitialSentences`，并把 `reimportAllFromAssets` 改为安全顺序（先加载到内存，成功后才清空，避免清空后导入失败导致空库）：

```dart
Future<void> _importInitialSentences() async {
  await _databaseService.insertSentences(await _loadInitialSentences());
}

/// 从 assets 加载内置句子到内存（不触碰数据库）
Future<List<Sentence>> _loadInitialSentences() async {
  final jsonString = await rootBundle.loadString('assets/data/sentences.json');
  final jsonData = json.decode(jsonString) as Map<String, dynamic>;
  final sentencesJson = jsonData['sentences'] as List<dynamic>;
  return sentencesJson.map((sentenceJson) {
    return Sentence.fromJson(sentenceJson as Map<String, dynamic>);
  }).toList();
}

/// 清空所有句子并重新导入（用于更新内置数据；先加载成功再清空，避免空库）
Future<int> reimportAllFromAssets() async {
  await initialize();
  final sentences = await _loadInitialSentences();
  await _databaseService.deleteAllSentences();
  await _databaseService.insertSentences(sentences);
  return _databaseService.countSentences();
}
```

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test test/services/sentence_repository_test.dart`
Expected: 全部 PASS（含新增 4 个）

- [ ] **Step 5: 提交**

```bash
git add lib/services/sentence_repository.dart test/services/sentence_repository_test.dart
git commit -m "feat: add getAllSentences/updateSentence/deleteSentence and safe reimport"
```

---

### Task 3: 清理 `daily` 分类尸体数据

**Files:**
- Modify: `assets/data/sentences.json`（移除 `categories` 数组中 `daily` 条目）

**说明：** `sentences.json` 中 `daily` 分类的句子数为 0，只有 `categories` 数组里残留一个定义（`constants.dart` 已无 daily）。删除该定义即完成清理，数据库侧随 Task 2 的重新导入一并清除。

- [ ] **Step 1: 编辑 JSON**

将 `assets/data/sentences.json` 第 38-45 行：

```json
    {
      "id": "colors",
      "name": "颜色形状",
      "icon": "🎨",
      "description": "学习颜色和形状的英语表达"
    },
    {
      "id": "daily",
      "name": "日常生活",
      "icon": "📅",
      "description": "日常生活常用表达"
    }
  ],
```

改为：

```json
    {
      "id": "colors",
      "name": "颜色形状",
      "icon": "🎨",
      "description": "学习颜色和形状的英语表达"
    }
  ],
```

- [ ] **Step 2: 校验 JSON 合法性**

Run: `python -c "import json; json.load(open('assets/data/sentences.json', encoding='utf-8')); print('valid')"`
Expected: 输出 `valid`，无 `daily` 报错。

- [ ] **Step 3: 验证无 daily 残留**

Run: `pwsh -NoProfile -Command "$j = Get-Content assets\data\sentences.json -Raw -Encoding UTF8 | ConvertFrom-Json; $j.categories.id; ('daily sentences: ' + ($j.sentences | Where-Object { $_.category -eq 'daily' }).Count)"`
Expected: 分类列表中无 `daily`，`daily sentences: 0`

- [ ] **Step 4: 提交**

```bash
git add assets/data/sentences.json
git commit -m "chore: remove stale daily category from sentences.json"
```

---

### Task 4: 内容管理屏幕 + 表单 + 路由 + 入口

**Files:**
- Create: `lib/widgets/sentence_form_sheet.dart`（表单 + `SentenceFormData` + `showSentenceFormSheet` 帮助函数）
- Create: `lib/screens/content_management_screen.dart`
- Create: `test/screens/content_management_screen_test.dart`
- Modify: `lib/navigation/app_router.dart`（新增 `/content` 路由）
- Modify: `lib/screens/home_screen.dart`（AppBar 加入口）

**Interfaces:**
- Consumes: Task 1/2 的 `SentenceRepository.getAllSentences() / searchSentences(String) / addCustomSentence(...) / updateSentence(...) / deleteSentence(String) / reimportAllFromAssets()`；`AppConstants.CATEGORIES`；`AppProvider.repository` getter（`app_provider.dart:43`）
- Produces: 路由 `AppRoutes.content = '/content'`；`ContentManagementScreen({SentenceRepository? repository})`（注入便于测试，空则从 Provider 取）

- [ ] **Step 1: 写失败 widget 测试**

创建 `test/screens/content_management_screen_test.dart`：

```dart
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
    )).thenAnswer((_) async => makeSentence(text: 'I love apples.', category: 'food'));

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

    await tester.enterText(find.byType(TextFormField).first, 'The cat is running.');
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

  testWidgets('reimports built-in sentences after confirmation', (tester) async {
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
```

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/screens/content_management_screen_test.dart`
Expected: 编译失败（`content_management_screen.dart` 不存在）

- [ ] **Step 3: 创建表单 widget**

创建 `lib/widgets/sentence_form_sheet.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/utils/constants.dart';

/// 表单提交的数据载体
class SentenceFormData {
  final String text;
  final String? translationZh;
  final String category;
  final int difficulty;
  final List<String> keywords;
  final String audioPath;

  const SentenceFormData({
    required this.text,
    this.translationZh,
    required this.category,
    required this.difficulty,
    this.keywords = const [],
    this.audioPath = '',
  });
}

/// 打开底部表单。返回 null 表示取消。
Future<SentenceFormData?> showSentenceFormSheet(
  BuildContext context, {
  Sentence? initialSentence,
}) {
  return showModalBottomSheet<SentenceFormData>(
    context: context,
    isScrollControlled: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SentenceFormSheet(initialSentence: initialSentence),
    ),
  );
}

class SentenceFormSheet extends StatefulWidget {
  const SentenceFormSheet({super.key, this.initialSentence});

  final Sentence? initialSentence;

  @override
  State<SentenceFormSheet> createState() => _SentenceFormSheetState();
}

class _SentenceFormSheetState extends State<SentenceFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _textController;
  late final TextEditingController _translationController;
  late final TextEditingController _keywordsController;
  late final TextEditingController _audioPathController;
  late String _category;
  late int _difficulty;

  @override
  void initState() {
    super.initState();
    final s = widget.initialSentence;
    _textController = TextEditingController(text: s?.text ?? '');
    _translationController =
        TextEditingController(text: s?.translationZh ?? '');
    _keywordsController =
        TextEditingController(text: (s?.keywords ?? []).join(', '));
    _audioPathController = TextEditingController(text: s?.audioPath ?? '');
    _category =
        s?.category ?? AppConstants.CATEGORIES.first['id'] as String;
    _difficulty = s?.difficulty ?? 2;
  }

  @override
  void dispose() {
    _textController.dispose();
    _translationController.dispose();
    _keywordsController.dispose();
    _audioPathController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final keywords = _keywordsController.text
        .split(',')
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .toList();
    Navigator.pop(
      context,
      SentenceFormData(
        text: _textController.text.trim(),
        translationZh: _translationController.text.trim().isEmpty
            ? null
            : _translationController.text.trim(),
        category: _category,
        difficulty: _difficulty,
        keywords: keywords,
        audioPath: _audioPathController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.initialSentence == null ? '添加句子' : '编辑句子',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _textController,
              maxLines: 2,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: '英文句子',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '请输入英文句子' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _translationController,
              decoration: const InputDecoration(
                labelText: '中文翻译（可选）',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: '分类',
                border: OutlineInputBorder(),
              ),
              items: AppConstants.CATEGORIES
                  .map((c) => DropdownMenuItem(
                        value: c['id'] as String,
                        child: Text(c['name'] as String),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _difficulty,
              decoration: const InputDecoration(
                labelText: '难度',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 1, child: Text('简单')),
                DropdownMenuItem(value: 2, child: Text('中等')),
                DropdownMenuItem(value: 3, child: Text('困难')),
              ],
              onChanged: (v) => setState(() => _difficulty = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _keywordsController,
              decoration: const InputDecoration(
                labelText: '关键词（逗号分隔，可选）',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _audioPathController,
              decoration: const InputDecoration(
                labelText: '音频路径（留空使用 TTS）',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submit,
                child: const Text('保存'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: 创建内容管理屏幕**

创建 `lib/screens/content_management_screen.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/services/sentence_repository.dart';
import 'package:children_english_learner/utils/constants.dart';
import 'package:children_english_learner/widgets/sentence_form_sheet.dart';

class ContentManagementScreen extends StatefulWidget {
  const ContentManagementScreen({super.key, this.repository});

  /// 测试注入用；生产从 AppProvider 获取
  final SentenceRepository? repository;

  @override
  State<ContentManagementScreen> createState() =>
      _ContentManagementScreenState();
}

class _ContentManagementScreenState extends State<ContentManagementScreen> {
  late SentenceRepository _repository;
  List<Sentence> _sentences = [];
  bool _isLoading = false;
  String? _categoryFilter;
  int? _difficultyFilter;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        Provider.of<AppProvider>(context, listen: false).repository;
    _loadSentences();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSentences() async {
    setState(() => _isLoading = true);
    try {
      final query = _searchQuery.trim();
      final all = query.isEmpty
          ? await _repository.getAllSentences()
          : await _repository.searchSentences(query);
      if (!mounted) return;
      setState(() {
        _sentences = all.where((s) {
          final catOk =
              _categoryFilter == null || s.category == _categoryFilter;
          final diffOk =
              _difficultyFilter == null || s.difficulty == _difficultyFilter;
          return catOk && diffOk;
        }).toList();
      });
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('加载句子失败，请重试')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openAddSheet() async {
    final data = await showSentenceFormSheet(context);
    if (data == null) return;
    try {
      await _repository.addCustomSentence(
        text: data.text,
        translationZh: data.translationZh,
        category: data.category,
        difficulty: data.difficulty,
        keywords: data.keywords,
        audioPath: data.audioPath.isEmpty ? null : data.audioPath,
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('添加成功')));
        _loadSentences();
      }
    } on ArgumentError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('添加失败，请重试')),
        );
      }
    }
  }

  Future<void> _openEditSheet(Sentence sentence) async {
    final data = await showSentenceFormSheet(
      context,
      initialSentence: sentence,
    );
    if (data == null) return;
    try {
      await _repository.updateSentence(
        id: sentence.id,
        text: data.text,
        translationZh: data.translationZh,
        category: data.category,
        difficulty: data.difficulty,
        keywords: data.keywords,
        audioPath: data.audioPath,
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('已保存')));
        _loadSentences();
      }
    } on ArgumentError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('保存失败，请重试')),
        );
      }
    }
  }

  Future<void> _deleteSentence(Sentence sentence) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除句子'),
        content: const Text('确定删除这句吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.deleteSentence(sentence.id);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('已删除')));
        _loadSentences();
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('删除失败，请重试')),
        );
      }
    }
  }

  Future<void> _reimport() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('重新导入'),
        content: const Text('将清空所有自定义句子并恢复内置内容，确定吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.reimportAllFromAssets();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('重新导入完成')));
        _loadSentences();
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('重新导入失败，请重试')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('内容管理'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '重新导入内置句子',
            onPressed: _reimport,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: '添加句子',
            onPressed: _openAddSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _categoryFilter,
                    decoration: const InputDecoration(
                      labelText: '分类',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('全部'),
                      ),
                      ...AppConstants.CATEGORIES.map((c) =>
                          DropdownMenuItem<String?>(
                            value: c['id'] as String,
                            child: Text(c['name'] as String),
                          )),
                    ],
                    onChanged: (v) {
                      _categoryFilter = v;
                      _loadSentences();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: _difficultyFilter,
                    decoration: const InputDecoration(
                      labelText: '难度',
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem<int?>(value: null, child: Text('全部')),
                      DropdownMenuItem<int?>(value: 1, child: Text('简单')),
                      DropdownMenuItem<int?>(value: 2, child: Text('中等')),
                      DropdownMenuItem<int?>(value: 3, child: Text('困难')),
                    ],
                    onChanged: (v) {
                      _difficultyFilter = v;
                      _loadSentences();
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: '搜索句子或关键词',
                prefixIcon: Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (v) {
                _searchQuery = v;
                _loadSentences();
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _sentences.isEmpty
                    ? const Center(
                        child: Text('还没有句子，点击右上角 + 添加'),
                      )
                    : ListView.builder(
                        itemCount: _sentences.length,
                        itemBuilder: (context, index) {
                          final s = _sentences[index];
                          return ListTile(
                            title: Text(
                              s.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (s.translationZh != null &&
                                    s.translationZh!.isNotEmpty)
                                  Text(
                                    s.translationZh!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.grey),
                                  ),
                                Row(
                                  children: [
                                    Text(
                                      _categoryName(s.category),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${'⭐' * s.difficulty}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  tooltip: '编辑',
                                  onPressed: () => _openEditSheet(s),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  tooltip: '删除',
                                  onPressed: () => _deleteSentence(s),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  String _categoryName(String id) {
    for (final c in AppConstants.CATEGORIES) {
      if (c['id'] == id) return c['name'] as String;
    }
    return id;
  }
}
```

- [ ] **Step 5: 注册路由**

在 `lib/navigation/app_router.dart`：
- 在 `AppRoutes` 类中加 `static const content = '/content';`
- 在 import 区加 `import 'package:children_english_learner/screens/content_management_screen.dart';`
- 在 `_router` routes 中加：

```dart
    GoRoute(
      path: AppRoutes.content,
      builder: (context, state) => const ContentManagementScreen(),
    ),
```

- [ ] **Step 6: 加 Home 入口**

在 `lib/screens/home_screen.dart` 的 `AppBar` `actions` 中加入（在徽章按钮之前）：

```dart
          IconButton(
            icon: const Icon(Icons.library_books),
            tooltip: '内容管理',
            onPressed: () => context.push(AppRoutes.content),
          ),
```

- [ ] **Step 7: 运行测试确认通过**

Run: `flutter test test/screens/content_management_screen_test.dart`
Expected: 全部 PASS（6 个）

Run: `flutter analyze`
Expected: No issues found

- [ ] **Step 8: 提交**

```bash
git add lib/widgets/sentence_form_sheet.dart lib/screens/content_management_screen.dart lib/navigation/app_router.dart lib/screens/home_screen.dart test/screens/content_management_screen_test.dart
git commit -m "feat: add content management screen with sentence CRUD"
```

---

### Task 5: 确认 TTS 兜底播放（验证，无代码改动）

**Files:**
- Read: `lib/screens/learning_screen.dart`（`_playCurrentSentence`，约 148-194 行）

**说明：** 当前 `_playCurrentSentence` 已无条件走 TTS：`await _ttsService.speak(sentence.text)`，从未检查 `sentence.audioPath`。因此"无 MP3 自动 TTS"已天然成立，无需代码改动。本任务只做确认与手动冒烟验证。

- [ ] **Step 1: 阅读确认**

在 `lib/screens/learning_screen.dart` 确认 `_playCurrentSentence` 中：
- 播放逻辑为 `await _ttsService.speak(sentence.text);`（`learning_screen.dart:160`）
- 不存在对 `sentence.audioPath` 的分支判断

Expected: 确认 TTS 为唯一播放路径，无 MP3 时正常发音。

- [ ] **Step 2: 手动冒烟（可选）**

Run: `flutter run -d windows`
手动步骤：
1. 进入任意分类的学习页
2. 点击播放按钮
Expected: 能听到 TTS 标准发音，无报错。

- [ ] **Step 3: 全量测试收尾**

Run: `flutter test`
Expected: 全部 PASS

Run: `flutter analyze`
Expected: No issues found

- [ ] **Step 4: 无提交（本任务无代码改动）**

---

## Self-Review 记录

- **Spec 覆盖**：CRUD 屏幕（Task 4）✓；重新导入按钮（Task 4 `_reimport`）✓；daily 清理（Task 3）✓；TTS 兜底（Task 5）✓；`updateSentence`/`deleteSentence`/`getAllSentences`（Task 1/2）✓；`reimportAllFromAssets` 安全顺序（Task 2）✓。
- **占位符**：所有步骤含完整代码，无 TBD/TODO。
- **类型一致性**：`SentenceRepository.updateSentence` 的签名在 Task 2 定义、Task 4 的 `_openEditSheet` 调用参数一致；`DropdownButtonFormField.initialValue` 参数名项目内 Flutter 3.27+ 可用。搜索框用 `searchSentences`（spec 要求），分类/难度在内存过滤（避免多次 DB 往返，spec 允许的简化）。
- **已识别的 spec 偏差**：搜索复用 `searchSentences` 而非 `getAllSentences` + 全内存过滤——为满足 spec 的"复用 searchSentences"要求，搜索时走 DB 查询，分类/难度仍内存过滤，可接受。
