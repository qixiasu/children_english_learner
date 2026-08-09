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
                      ...AppConstants.CATEGORIES
                          .map((c) => DropdownMenuItem<String?>(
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
                                      '⭐' * s.difficulty,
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
