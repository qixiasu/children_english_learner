import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/models/user_progress.dart';
import 'package:children_english_learner/models/app_settings.dart';
import 'package:children_english_learner/models/pet.dart';
import 'package:children_english_learner/models/user_grade.dart';
import 'package:children_english_learner/services/sentence_repository.dart';
import 'package:children_english_learner/services/game_service.dart';
import 'package:children_english_learner/services/pet_service.dart';
import 'package:children_english_learner/services/speech_assessment_service.dart';
import 'package:children_english_learner/services/local_whisper_assessment_service.dart';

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
  AppProvider(this._repository, this._gameService, this._petService);

  final SentenceRepository _repository;
  final GameService _gameService;
  final PetService _petService;
  final LocalWhisperAssessmentService _whisperService =
      LocalWhisperAssessmentService();

  /// 公开的Whisper语音评估服务引用
  SpeechAssessmentService get whisperService => _whisperService;

  /// 公开的Repository引用（用于访问数据库方法）
  SentenceRepository get repository => _repository;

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

  // SharedPreferences key for per-category progress persistence
  static const _keyCategoryProgress = 'category_progress';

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

  /// 宠物状态
  Pet? _activePet;
  Pet? get activePet => _activePet;

  List<Pet> _allPets = [];
  List<Pet> get allPets => List.unmodifiable(_allPets);

  Map<String, dynamic>? _nextUnlockProgress;
  Map<String, dynamic>? get nextUnlockProgress => _nextUnlockProgress;

  /// 用户等级数据
  UserGrade? _userGrade;
  UserGrade? get userGrade => _userGrade;

  /// 新解锁的宠物列表（用于显示庆祝动画）
  List<Pet> _justUnlockedPets = [];
  List<Pet> get justUnlockedPets => List.unmodifiable(_justUnlockedPets);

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

  /// 保存当前分类的学习进度到 SharedPreferences
  Future<void> saveSession() async {
    if (_selectedCategoryId == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_keyCategoryProgress);
      final map = jsonStr != null
          ? json.decode(jsonStr) as Map<String, dynamic>
          : <String, dynamic>{};
      map[_selectedCategoryId!] = _currentSentenceIndex;
      await prefs.setString(_keyCategoryProgress, json.encode(map));
    } on Exception catch (e) {
      if (kDebugMode) print('Error saving session: $e');
    }
  }

  /// 清除学习进度。不传参数清除全部，传 [categoryId] 只清除指定分类
  static Future<void> clearSession([String? categoryId]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (categoryId == null) {
        await prefs.remove(_keyCategoryProgress);
        return;
      }
      final jsonStr = prefs.getString(_keyCategoryProgress);
      if (jsonStr == null) return;
      final map = json.decode(jsonStr) as Map<String, dynamic>;
      map.remove(categoryId);
      await prefs.setString(_keyCategoryProgress, json.encode(map));
    } on Exception catch (e) {
      if (kDebugMode) print('Error clearing session: $e');
    }
  }

  /// 从 SharedPreferences 恢复指定分类的学习进度
  Future<bool> restoreSessionPosition(String categoryId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_keyCategoryProgress);
      if (jsonStr == null) return false;
      final map = json.decode(jsonStr) as Map<String, dynamic>;
      final savedIndex = map[categoryId];
      if (savedIndex == null) return false;
      final index = savedIndex as int;
      if (index > 0 && index < _sentences.length) {
        _currentSentenceIndex = index;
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

  /// 加载用户进度和等级
  Future<void> loadUserProgress() async {
    try {
      _userProgress = await _gameService.getUserProgress(_userId);
      _userGrade = await _gameService.getUserGrade(_userId);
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
    _persistSettings();
  }

  Future<void> _persistSettings() async {
    try {
      final jsonStr = json.encode(_settings.toJson());
      await _gameService.saveSettings(_userId, jsonStr);
    } on Exception catch (e) {
      if (kDebugMode) print('Error persisting settings: $e');
    }
  }

  Future<void> loadSettings() async {
    try {
      final jsonStr = await _gameService.getSettings(_userId);
      if (jsonStr == null || jsonStr.isEmpty) return;
      final map = json.decode(jsonStr) as Map<String, dynamic>;
      _settings = AppSettings.fromJson(map);
      notifyListeners();
    } on Exception catch (e) {
      if (kDebugMode) print('Error loading settings: $e');
    }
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

  /// 初始化宠物数据
  Future<void> initializePets() async {
    await _petService.initializePets();
    await loadPets();
  }

  /// 加载宠物数据
  Future<void> loadPets() async {
    _allPets = await _petService.getUserPets();
    _activePet = await _petService.getActivePet();

    // 获取当前等级
    final level = _userGrade?.gradeInfo.level ?? 1;

    // 获取下一解锁进度
    if (_userProgress != null) {
      _nextUnlockProgress = await _petService.getNextUnlockProgress(
        totalStars: _userProgress!.totalStars,
        currentStreak: _userProgress!.currentStreak,
        level: level,
        categoryStars: _userProgress!.categoryStars,
      );
    }

    notifyListeners();
  }

  /// 设置活跃宠物
  Future<void> setActivePet(Pet pet) async {
    if (!pet.isUnlocked) return;
    await _petService.setActivePet(pet.id);
    await loadPets();
  }

  /// 清除新解锁宠物列表（庆祝动画显示后调用）
  void clearJustUnlockedPets() {
    _justUnlockedPets = [];
    notifyListeners();
  }

  /// 检查并解锁可获得的宠物
  Future<List<Pet>> checkAndUnlockPets() async {
    if (_userProgress == null) return [];

    final level = _userGrade?.gradeInfo.level ?? 1;

    final unlockedPets = await _petService.checkAndUnlockPets(
      totalStars: _userProgress!.totalStars,
      currentStreak: _userProgress!.currentStreak,
      level: level,
      categoryStars: _userProgress!.categoryStars,
    );

    if (unlockedPets.isNotEmpty) {
      _justUnlockedPets = unlockedPets;
      await loadPets();
    }

    return unlockedPets;
  }
}
