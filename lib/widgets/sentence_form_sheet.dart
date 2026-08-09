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
    _category = s?.category ?? AppConstants.CATEGORIES.first['id'] as String;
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
