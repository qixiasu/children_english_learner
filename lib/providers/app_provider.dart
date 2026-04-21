import 'package:flutter/foundation.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/services/sentence_repository.dart';

/// 学习流程状态枚举
enum LearningStatus {
  /// 初始状态 - 等待用户开始
  initial,

  /// 正在播放标准发音
  playing,

  /// 正在录音
  recording,

  /// 正在评估发音
  assessing,

  /// 评估完成，显示结果
  done,
}

/// 应用全局状态Provider
class AppProvider extends ChangeNotifier {
  AppProvider(this._repository);

  final SentenceRepository _repository;

  bool _isLoading = false;
  String? _selectedCategoryId;
  List<Sentence> _sentences = [];
  int _currentSentenceIndex = 0;
  LearningStatus _learningStatus = LearningStatus.initial;
  AssessmentResult? _lastAssessmentResult;

  /// 是否正在加载
  bool get isLoading => _isLoading;

  /// 当前选中的分类ID
  String? get selectedCategoryId => _selectedCategoryId;

  /// 当前分类的句子列表
  List<Sentence> get sentences => List.unmodifiable(_sentences);

  /// 当前句子索引
  int get currentSentenceIndex => _currentSentenceIndex;

  /// 当前句子
  Sentence? get currentSentence {
    if (_sentences.isEmpty || _currentSentenceIndex >= _sentences.length) {
      return null;
    }
    return _sentences[_currentSentenceIndex];
  }

  /// 总句子数
  int get totalSentences => _sentences.length;

  /// 是否还有下一句
  bool get hasNext => _currentSentenceIndex < _sentences.length - 1;

  /// 是否有上一句
  bool get hasPrevious => _currentSentenceIndex > 0;

  /// 当前学习状态
  LearningStatus get learningStatus => _learningStatus;

  /// 最近一次评估结果
  AssessmentResult? get lastAssessmentResult => _lastAssessmentResult;

  /// 加载指定分类的句子
  Future<void> loadSentencesByCategory(String categoryId) async {
    _isLoading = true;
    _selectedCategoryId = categoryId;
    _currentSentenceIndex = 0;
    _learningStatus = LearningStatus.initial;
    _lastAssessmentResult = null;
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

  /// 前进到下一句
  void nextSentence() {
    if (!hasNext) return;
    _currentSentenceIndex++;
    _learningStatus = LearningStatus.initial;
    _lastAssessmentResult = null;
    notifyListeners();
  }

  /// 返回上一句
  void previousSentence() {
    if (!hasPrevious) return;
    _currentSentenceIndex--;
    _learningStatus = LearningStatus.initial;
    _lastAssessmentResult = null;
    notifyListeners();
  }

  /// 更新学习状态
  void setLearningStatus(LearningStatus status) {
    _learningStatus = status;
    notifyListeners();
  }

  /// 保存评估结果
  void setAssessmentResult(AssessmentResult result) {
    _lastAssessmentResult = result;
    _learningStatus = LearningStatus.done;
    notifyListeners();
  }

  /// 重置当前句子评估状态
  void resetAssessment() {
    _lastAssessmentResult = null;
    _learningStatus = LearningStatus.initial;
    notifyListeners();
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
    _currentSentenceIndex = 0;
    _learningStatus = LearningStatus.initial;
    _lastAssessmentResult = null;
    notifyListeners();
  }
}
