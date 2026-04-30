import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/models/user_progress.dart';
import 'package:children_english_learner/models/app_settings.dart';
import 'package:children_english_learner/services/sentence_repository.dart';
import 'package:children_english_learner/services/game_service.dart';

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
  AppProvider(this._repository, this._gameService);

  final SentenceRepository _repository;
  final GameService _gameService;

  bool _isLoading = false;
  String? _selectedCategoryId;
  List<Sentence> _sentences = [];
  int _currentSentenceIndex = 0;
  LearningStatus _learningStatus = LearningStatus.initial;
  AssessmentResult? _lastAssessmentResult;

  // 随机学习模式相关
  bool _isRandomLearningMode = false;
  int? _plannedSentenceCount;

  /// 当前用户ID（简化为默认用户）
  final String _userId = 'default_user';

  // SharedPreferences keys for session persistence
  static const _keySessionCategoryId = 'session_category_id';
  static const _keySessionSentenceIdx = 'session_sentence_idx';
  static const _keySessionIsRandom = 'session_is_random';

  /// 最近一次获得的星星数
  int _earnedStars = 0;
  int get earnedStars => _earnedStars;

  /// 是否正在保存进度
  bool _isSavingProgress = false;
  bool get isSavingProgress => _isSavingProgress;

  /// 用户进度数据
  UserProgress? _userProgress;
  UserProgress? get userProgress => _userProgress;

  /// 应用设置
  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;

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

  /// 是否为随机学习模式
  bool get isRandomLearningMode => _isRandomLearningMode;

  /// 计划学习的句子数量
  int? get plannedSentenceCount => _plannedSentenceCount;

  /// 是否完成所有句子学习
  bool get isAllSentencesCompleted =>
      _currentSentenceIndex >= _sentences.length - 1 &&
      _learningStatus == LearningStatus.done;

  /// 加载指定分类的句子
  Future<void> loadSentencesByCategory(String categoryId) async {
    _isLoading = true;
    _selectedCategoryId = categoryId;
    _currentSentenceIndex = 0;
    _learningStatus = LearningStatus.initial;
    _lastAssessmentResult = null;
    _isRandomLearningMode = false;
    _plannedSentenceCount = null;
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

  /// 加载随机句子并进入随机学习模式
  Future<void> loadRandomSentences(int count, {String? categoryFilter}) async {
    _isLoading = true;
    _selectedCategoryId = categoryFilter;
    _currentSentenceIndex = 0;
    _learningStatus = LearningStatus.initial;
    _lastAssessmentResult = null;
    _isRandomLearningMode = true;
    _plannedSentenceCount = count;
    notifyListeners();

    try {
      _sentences = await _repository.getRandomSentences(
        count,
        categoryFilter: categoryFilter,
      );
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Error loading random sentences: $e');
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
    unawaited(clearSession());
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
    unawaited(saveSession());
  }

  /// 返回上一句
  void previousSentence() {
    if (!hasPrevious) return;
    _currentSentenceIndex--;
    _learningStatus = LearningStatus.initial;
    _lastAssessmentResult = null;
    notifyListeners();
    unawaited(saveSession());
  }

  /// 更新学习状态
  void setLearningStatus(LearningStatus status) {
    _learningStatus = status;
    notifyListeners();
  }

  /// 保存评估结果并自动保存进度
  Future<void> setAssessmentResult(AssessmentResult result) async {
    _lastAssessmentResult = result;
    _learningStatus = LearningStatus.done;

    // 计算获得的星星
    _earnedStars = _calculateStars(result.overallScore);
    notifyListeners();

    // 自动保存进度
    if (_selectedCategoryId != null && currentSentence != null) {
      await _saveProgress(result.overallScore);
    }
  }

  /// 根据分数计算获得的星星数
  int _calculateStars(double score) {
    if (score >= 90) return 3;
    if (score >= 70) return 2;
    if (score >= 50) return 1;
    return 0;
  }

  /// 保存学习进度
  Future<void> _saveProgress(double score) async {
    if (_selectedCategoryId == null || currentSentence == null) return;

    _isSavingProgress = true;
    notifyListeners();

    try {
      await _gameService.updateProgress(
        userId: _userId,
        sentenceId: currentSentence!.id,
        category: _selectedCategoryId!,
        score: score,
      );
      // 重新加载用户进度
      await loadUserProgress();
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Error saving progress: $e');
      }
    } finally {
      _isSavingProgress = false;
      notifyListeners();
    }
  }

  /// 保存当前学习位置到 SharedPreferences
  Future<void> saveSession() async {
    if (_selectedCategoryId == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keySessionCategoryId, _selectedCategoryId!);
      await prefs.setInt(_keySessionSentenceIdx, _currentSentenceIndex);
      await prefs.setBool(_keySessionIsRandom, _isRandomLearningMode);
    } on Exception catch (e) {
      if (kDebugMode) print('Error saving session: $e');
    }
  }

  /// 清除已保存的学习会话
  static Future<void> clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keySessionCategoryId);
      await prefs.remove(_keySessionSentenceIdx);
      await prefs.remove(_keySessionIsRandom);
    } on Exception catch (e) {
      if (kDebugMode) print('Error clearing session: $e');
    }
  }

  /// 从 SharedPreferences 恢复匹配的会话位置
  Future<bool> restoreSessionPosition(String categoryId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCategory = prefs.getString(_keySessionCategoryId);
      if (savedCategory != categoryId) return false;
      final isRandom = prefs.getBool(_keySessionIsRandom) ?? false;
      if (isRandom != _isRandomLearningMode) return false;
      final savedIndex = prefs.getInt(_keySessionSentenceIdx) ?? 0;
      if (savedIndex > 0 && savedIndex < _sentences.length) {
        _currentSentenceIndex = savedIndex;
        _learningStatus = LearningStatus.initial;
        _lastAssessmentResult = null;
        notifyListeners();
        return true;
      }
      return false;
    } on Exception catch (e) {
      if (kDebugMode) print('Error restoring session: $e');
      return false;
    }
  }

  /// 加载用户进度
  Future<void> loadUserProgress() async {
    try {
      _userProgress = await _gameService.getUserProgress(_userId);
      notifyListeners();
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Error loading user progress: $e');
      }
    }
  }

  /// 获取进度统计数据
  Future<Map<String, dynamic>> getProgressStats() async {
    return _gameService.getProgressStats(_userId);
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

  /// 更新应用设置
  void updateSettings(AppSettings newSettings) {
    _settings = newSettings;
    notifyListeners();
  }

  /// 重新导入所有句子数据（用于更新翻译后）
  /// 会清空数据库并从 assets/data/sentences.json 重新导入
  Future<int> reimportAllSentences() async {
    try {
      _isLoading = true;
      notifyListeners();

      final count = await _repository.reimportAllFromAssets();

      // 重新加载当前分类的句子
      if (_selectedCategoryId != null) {
        await loadSentencesByCategory(_selectedCategoryId!);
      }

      return count;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 获取所有分类列表
  Future<List<String>> getAllCategories() async {
    return _repository.getAllCategories();
  }
}
