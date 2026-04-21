import 'package:flutter/foundation.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/services/sentence_repository.dart';

/// 应用全局状态Provider
class AppProvider extends ChangeNotifier {
  AppProvider(this._repository);

  final SentenceRepository _repository;

  bool _isLoading = false;
  String? _selectedCategoryId;
  List<Sentence> _sentences = [];

  /// 是否正在加载
  bool get isLoading => _isLoading;

  /// 当前选中的分类ID
  String? get selectedCategoryId => _selectedCategoryId;

  /// 当前分类的句子列表
  List<Sentence> get sentences => List.unmodifiable(_sentences);

  /// 加载指定分类的句子
  Future<void> loadSentencesByCategory(String categoryId) async {
    _isLoading = true;
    _selectedCategoryId = categoryId;
    notifyListeners();

    try {
      _sentences = await _repository.getSentencesByCategory(categoryId);
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Error loading sentences: $e');
      }
      _sentences = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 选中分类并加载句子
  /// 加载在后台进行，不需要等待
  void selectCategory(String categoryId) {
    if (_selectedCategoryId == categoryId) return;
    // ignore: unawaited_futures
    loadSentencesByCategory(categoryId);
  }

  /// 刷新数据
  Future<void> refresh() async {
    if (_selectedCategoryId != null) {
      await loadSentencesByCategory(_selectedCategoryId!);
    }
  }

  /// 清除当前选中
  void clearSelection() {
    _selectedCategoryId = null;
    _sentences = [];
    notifyListeners();
  }
}
