import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/models/user_progress.dart';
import 'package:children_english_learner/models/user_grade.dart';
import 'package:children_english_learner/utils/constants.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, AppConstants.databaseName);

    return await openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // 版本 1 -> 2：添加 translation_zh 字段
      await db.execute('ALTER TABLE sentences ADD COLUMN translation_zh TEXT');
    }
    if (oldVersion < 4) {
      // 版本 3 -> 4：添加宠物表
      await db.execute('''
        CREATE TABLE IF NOT EXISTS user_pets (
          id TEXT PRIMARY KEY,
          user_id TEXT NOT NULL,
          pet_type TEXT NOT NULL,
          name TEXT NOT NULL,
          emoji TEXT NOT NULL,
          is_unlocked INTEGER DEFAULT 0,
          unlocked_at INTEGER,
          is_active INTEGER DEFAULT 0,
          created_at INTEGER,
          UNIQUE(user_id, pet_type)
        )
      ''');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // 创建句子表
    await db.execute('''
      CREATE TABLE sentences (
        id TEXT PRIMARY KEY,
        text TEXT NOT NULL,
        translation_zh TEXT,
        audio_path TEXT NOT NULL,
        category TEXT NOT NULL,
        difficulty INTEGER,
        keywords TEXT,
        created_at INTEGER
      )
    ''');

    // 创建用户进度表
    await db.execute('''
      CREATE TABLE user_progress (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sentence_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        score REAL,
        stars INTEGER,
        practice_count INTEGER DEFAULT 1,
        last_practiced_at INTEGER,
        FOREIGN KEY (sentence_id) REFERENCES sentences(id)
      )
    ''');

    // 创建游戏数据表
    await db.execute('''
      CREATE TABLE game_data (
        user_id TEXT PRIMARY KEY,
        total_stars INTEGER DEFAULT 0,
        unlocked_badges TEXT,
        current_streak INTEGER DEFAULT 0,
        last_practice_date INTEGER,
        settings TEXT,
        diamonds INTEGER DEFAULT 0
      )
    ''');

    // 创建用户等级表
    await db.execute('''
      CREATE TABLE user_grade (
        user_id TEXT PRIMARY KEY,
        current_xp INTEGER DEFAULT 0,
        current_level INTEGER DEFAULT 1,
        last_updated INTEGER,
        total_xp_earned INTEGER DEFAULT 0
      )
    ''');

    // 创建宠物表
    await db.execute('''
      CREATE TABLE user_pets (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        pet_type TEXT NOT NULL,
        name TEXT NOT NULL,
        emoji TEXT NOT NULL,
        is_unlocked INTEGER DEFAULT 0,
        unlocked_at INTEGER,
        is_active INTEGER DEFAULT 0,
        created_at INTEGER,
        UNIQUE(user_id, pet_type)
      )
    ''');

    // 创建索引以提高查询性能
    await db.execute('CREATE INDEX idx_sentences_category ON sentences(category)');
    await db.execute('CREATE INDEX idx_sentences_difficulty ON sentences(difficulty)');
    await db.execute('CREATE INDEX idx_user_progress_sentence ON user_progress(sentence_id)');
    await db.execute('CREATE INDEX idx_user_progress_user ON user_progress(user_id)');
  }

  // 用户等级操作
  Future<UserGrade> getUserGrade(String userId) async {
    try {
      final db = await database;
      final result = await db.query(
        'user_grade',
        where: 'user_id = ?',
        whereArgs: [userId],
      );

      if (result.isEmpty) {
        return UserGrade.empty(userId);
      }

      return UserGrade.fromJson(result.first);
    } on Exception catch (e) {
      debugPrint('Error in getUserGrade: $e');
      return UserGrade.empty(userId);
    }
  }

  Future<void> updateUserGrade(UserGrade grade) async {
    try {
      final db = await database;
      await db.insert(
        'user_grade',
        grade.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } on Exception catch (e) {
      debugPrint('Error in updateUserGrade: $e');
      rethrow;
    }
  }

  Future<UserGrade> addXp(String userId, int xpAmount) async {
    final currentGrade = await getUserGrade(userId);
    final newTotalXp = currentGrade.totalXpEarned + xpAmount;
    final newCurrentXp = currentGrade.currentXp + xpAmount;
    final newGradeInfo = UserGrade.getGradeInfo(newTotalXp);

    final newGrade = currentGrade.copyWith(
      currentXp: newCurrentXp,
      currentLevel: newGradeInfo.level,
      lastUpdated: DateTime.now(),
      totalXpEarned: newTotalXp,
    );

    await updateUserGrade(newGrade);
    return newGrade;
  }

  // 句子相关操作
  Future<List<Sentence>> getSentencesByCategory(String category) async {
    try {
      final db = await database;
      final maps = await db.query(
        'sentences',
        where: 'category = ?',
        whereArgs: [category],
        orderBy: 'difficulty ASC, created_at ASC',
      );

      return maps.map((map) => Sentence(
        id: map['id'] as String,
        text: map['text'] as String,
        translationZh: map['translation_zh'] as String?,
        audioPath: map['audio_path'] as String,
        category: map['category'] as String,
        difficulty: map['difficulty'] as int,
        keywords: (map['keywords'] as String?)?.split(',') ?? [],
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      )).toList();
    } on Exception catch (e) {
      debugPrint('Error in getSentencesByCategory: $e');
      rethrow;
    }
  }

  Future<List<Sentence>> getSentencesByCategoryAndDifficulty(
    String category,
    int difficulty,
  ) async {
    try {
      final db = await database;
      final maps = await db.query(
        'sentences',
        where: 'category = ? AND difficulty = ?',
        whereArgs: [category, difficulty],
        orderBy: 'created_at ASC',
      );

      return maps.map((map) => Sentence(
        id: map['id'] as String,
        text: map['text'] as String,
        translationZh: map['translation_zh'] as String?,
        audioPath: map['audio_path'] as String,
        category: map['category'] as String,
        difficulty: map['difficulty'] as int,
        keywords: (map['keywords'] as String?)?.split(',') ?? [],
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      )).toList();
    } on Exception catch (e) {
      // 使用debugPrint替代print，避免生产代码中的调试日志
      debugPrint('Error in getSentencesByCategoryAndDifficulty: $e');
      rethrow;
    }
  }

  Future<List<String>> getAllCategories() async {
    try {
      final db = await database;
      final maps = await db.rawQuery(
        'SELECT DISTINCT category FROM sentences ORDER BY category',
      );
      return maps.map((map) => map['category'] as String).toList();
    } on Exception catch (e) {
      debugPrint('Error in getAllCategories: $e');
      rethrow;
    }
  }

  Future<void> insertSentences(List<Sentence> sentences) async {
    try {
      final db = await database;
      final batch = db.batch();

      for (final sentence in sentences) {
        batch.insert(
          'sentences',
          {
            'id': sentence.id,
            'text': sentence.text,
            'translation_zh': sentence.translationZh,
            'audio_path': sentence.audioPath,
            'category': sentence.category,
            'difficulty': sentence.difficulty,
            'keywords': sentence.keywords.join(','),
            'created_at': sentence.createdAt.millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit();
    } on Exception catch (e) {
      debugPrint('Error in insertSentences: $e');
      rethrow;
    }
  }

  // 用户进度相关操作
  Future<void> updateUserProgress({
    required String userId,
    required String sentenceId,
    required double score,
    required int stars,
  }) async {
    try {
      final db = await database;
      final now = DateTime.now().millisecondsSinceEpoch;

      // 检查是否已有记录
      final existing = await db.query(
        'user_progress',
        where: 'user_id = ? AND sentence_id = ?',
        whereArgs: [userId, sentenceId],
      );

      if (existing.isEmpty) {
        // 插入新记录
        await db.insert(
          'user_progress',
          {
            'user_id': userId,
            'sentence_id': sentenceId,
            'score': score,
            'stars': stars,
            'practice_count': 1,
            'last_practiced_at': now,
          },
        );
      } else {
        // 更新现有记录
        await db.update(
          'user_progress',
          {
            'score': score,
            'stars': stars,
            'practice_count': (existing.first['practice_count'] as int) + 1,
            'last_practiced_at': now,
          },
          where: 'user_id = ? AND sentence_id = ?',
          whereArgs: [userId, sentenceId],
        );
      }
    } on Exception catch (e) {
      debugPrint('Error in updateUserProgress: $e');
      rethrow;
    }
  }

  Future<UserProgress> getUserProgress(String userId) async {
    try {
      final db = await database;

      // 获取游戏数据
      final gameData = await db.query(
        'game_data',
        where: 'user_id = ?',
        whereArgs: [userId],
      );

      if (gameData.isEmpty) {
        return UserProgress.empty(userId);
      }

      final data = gameData.first;
      final categoryStars = <String, int>{};

      // 计算每个分类的星星数
      final categoryResults = await db.rawQuery('''
        SELECT s.category, SUM(up.stars) as total_stars
        FROM user_progress up
        JOIN sentences s ON up.sentence_id = s.id
        WHERE up.user_id = ?
        GROUP BY s.category
      ''', [userId]);

      for (final row in categoryResults) {
        categoryStars[row['category'] as String] = row['total_stars'] as int;
      }

      // 获取已解锁徽章
      final unlockedBadgesJson = data['unlocked_badges'] as String? ?? '[]';
      final unlockedBadges = (json.decode(unlockedBadgesJson) as List<dynamic>)
          .cast<String>()
          .toList();

      return UserProgress(
        userId: userId,
        totalStars: data['total_stars'] as int,
        categoryStars: categoryStars,
        unlockedBadgeIds: unlockedBadges,
        lastPracticeDate: DateTime.fromMillisecondsSinceEpoch(
          data['last_practice_date'] as int,
        ),
        currentStreak: data['current_streak'] as int,
      );
    } on Exception catch (e) {
      debugPrint('Error in getUserProgress: $e');
      rethrow;
    }
  }

  Future<void> updateGameData({
    required String userId,
    required int totalStars,
    required List<String> unlockedBadges,
    required int currentStreak,
    String? settings,
  }) async {
    try {
      final db = await database;
      final now = DateTime.now().millisecondsSinceEpoch;

      final data = {
        'user_id': userId,
        'total_stars': totalStars,
        'unlocked_badges': json.encode(unlockedBadges),
        'current_streak': currentStreak,
        'last_practice_date': now,
      };
      if (settings != null) {
        data['settings'] = settings;
      }

      await db.insert(
        'game_data',
        data,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } on Exception catch (e) {
      debugPrint('Error in updateGameData: $e');
      rethrow;
    }
  }

  Future<String?> getSettings(String userId) async {
    try {
      final db = await database;
      final result = await db.query(
        'game_data',
        columns: ['settings'],
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      if (result.isEmpty) return null;
      return result.first['settings'] as String?;
    } on Exception catch (e) {
      debugPrint('Error in getSettings: $e');
      return null;
    }
  }

  // 数据导出/导入
  Future<String> exportUserData(String userId) async {
    try {
      final userProgress = await getUserProgress(userId);
      final db = await database;

      // 获取所有练习记录
      final practiceRecords = await db.query(
        'user_progress',
        where: 'user_id = ?',
        whereArgs: [userId],
      );

      final exportData = {
        'user_id': userId,
        'user_progress': userProgress.toJson(),
        'practice_records': practiceRecords,
        'exported_at': DateTime.now().toIso8601String(),
      };

      return json.encode(exportData);
    } on Exception catch (e) {
      debugPrint('Error in exportUserData: $e');
      rethrow;
    }
  }

  Future<void> close() async {
    try {
      if (_database != null) {
        await _database!.close();
        _database = null;
      }
    } on Exception catch (e) {
      debugPrint('Error in close: $e');
      rethrow;
    }
  }

  /// 获取句子总数
  Future<int> countSentences() async {
    try {
      final db = await database;
      final result = await db.rawQuery('SELECT COUNT(*) as count FROM sentences');
      return result.first['count'] as int;
    } on Exception catch (e) {
      debugPrint('Error in countSentences: $e');
      rethrow;
    }
  }

  /// 按分类获取句子数量
  Future<int> getSentenceCountByCategory(String category) async {
    try {
      final db = await database;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM sentences WHERE category = ?',
        [category],
      );
      return result.first['count'] as int;
    } on Exception catch (e) {
      debugPrint('Error in getSentenceCountByCategory: $e');
      rethrow;
    }
  }

  /// 获取所有分类的句子数量
  Future<Map<String, int>> getSentenceCountAllCategories() async {
    try {
      final db = await database;
      final result = await db.rawQuery(
        'SELECT category, COUNT(*) as count FROM sentences GROUP BY category',
      );
      return Map.fromEntries(
        result.map((row) => MapEntry(
          row['category'] as String,
          row['count'] as int,
        )),
      );
    } on Exception catch (e) {
      debugPrint('Error in getSentenceCountAllCategories: $e');
      rethrow;
    }
  }

  /// 获取所有句子
  Future<List<Sentence>> getAllSentences() async {
    try {
      final db = await database;
      final maps = await db.query(
        'sentences',
        orderBy: 'category ASC, difficulty ASC, created_at ASC',
      );

      return maps.map((map) => Sentence(
        id: map['id'] as String,
        text: map['text'] as String,
        translationZh: map['translation_zh'] as String?,
        audioPath: map['audio_path'] as String,
        category: map['category'] as String,
        difficulty: map['difficulty'] as int,
        keywords: (map['keywords'] as String?)?.split(',') ?? [],
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      )).toList();
    } on Exception catch (e) {
      debugPrint('Error in getAllSentences: $e');
      rethrow;
    }
  }

  /// 删除所有句子
  Future<void> deleteAllSentences() async {
    try {
      final db = await database;
      // 必须先删除 user_progress 中的关联记录，否则外键约束会失败
      await db.delete('user_progress');
      await db.delete('sentences');
    } on Exception catch (e) {
      debugPrint('Error in deleteAllSentences: $e');
      rethrow;
    }
  }

  /// 检查数据库句子表是否为空
  Future<bool> isEmpty() async {
    try {
      final count = await countSentences();
      return count == 0;
    } on Exception catch (e) {
      debugPrint('Error in isEmpty: $e');
      rethrow;
    }
  }

  /// 更新句子难度
  Future<void> updateSentenceDifficulty(String sentenceId, int difficulty) async {
    try {
      final db = await database;
      await db.update(
        'sentences',
        {'difficulty': difficulty},
        where: 'id = ?',
        whereArgs: [sentenceId],
      );
    } on Exception catch (e) {
      debugPrint('Error in updateSentenceDifficulty: $e');
      rethrow;
    }
  }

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

  /// 根据ID获取单个句子
  Future<Sentence?> getSentenceById(String sentenceId) async {
    try {
      final db = await database;
      final maps = await db.query(
        'sentences',
        where: 'id = ?',
        whereArgs: [sentenceId],
        limit: 1,
      );

      if (maps.isEmpty) return null;

      return Sentence(
        id: maps.first['id'] as String,
        text: maps.first['text'] as String,
        translationZh: maps.first['translation_zh'] as String?,
        audioPath: maps.first['audio_path'] as String,
        category: maps.first['category'] as String,
        difficulty: maps.first['difficulty'] as int,
        keywords: (maps.first['keywords'] as String?)?.split(',') ?? [],
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          maps.first['created_at'] as int,
        ),
      );
    } on Exception catch (e) {
      debugPrint('Error in getSentenceById: $e');
      rethrow;
    }
  }

  /// 搜索句子（在数据库层面过滤）
  Future<List<Sentence>> searchSentences(String query) async {
    try {
      final db = await database;
      // 使用 LIKE 查询进行搜索，搜索 text 和 keywords 字段
      final maps = await db.query(
        'sentences',
        where: 'text LIKE ? OR keywords LIKE ?',
        whereArgs: ['%$query%', '%$query%'],
        orderBy: 'difficulty ASC, created_at ASC',
      );

      return maps.map((map) => Sentence(
        id: map['id'] as String,
        text: map['text'] as String,
        translationZh: map['translation_zh'] as String?,
        audioPath: map['audio_path'] as String,
        category: map['category'] as String,
        difficulty: map['difficulty'] as int,
        keywords: (map['keywords'] as String?)?.split(',') ?? [],
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      )).toList();
    } on Exception catch (e) {
      debugPrint('Error in searchSentences: $e');
      rethrow;
    }
  }

  /// 获取推荐句子（使用数据库 LIMIT 优化）
  Future<List<Sentence>> getRecommendedSentences(int limit) async {
    try {
      final db = await database;
      final maps = await db.query(
        'sentences',
        orderBy: 'RANDOM()',
        limit: limit,
      );

      return maps.map((map) => Sentence(
        id: map['id'] as String,
        text: map['text'] as String,
        translationZh: map['translation_zh'] as String?,
        audioPath: map['audio_path'] as String,
        category: map['category'] as String,
        difficulty: map['difficulty'] as int,
        keywords: (map['keywords'] as String?)?.split(',') ?? [],
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      )).toList();
    } on Exception catch (e) {
      debugPrint('Error in getRecommendedSentences: $e');
      rethrow;
    }
  }

  /// 随机获取指定数量的句子（支持分类筛选）
  Future<List<Sentence>> getRandomSentences(
    int count, {
    String? categoryFilter,
  }) async {
    try {
      final db = await database;

      if (categoryFilter != null && categoryFilter.isNotEmpty) {
        // 按分类筛选
        final maps = await db.query(
          'sentences',
          where: 'category = ?',
          whereArgs: [categoryFilter],
          orderBy: 'RANDOM()',
          limit: count,
        );

        return maps.map((map) => Sentence(
          id: map['id'] as String,
          text: map['text'] as String,
          translationZh: map['translation_zh'] as String?,
          audioPath: map['audio_path'] as String,
          category: map['category'] as String,
          difficulty: map['difficulty'] as int,
          keywords: (map['keywords'] as String?)?.split(',') ?? [],
          createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        )).toList();
      } else {
        // 全局随机
        final maps = await db.query(
          'sentences',
          orderBy: 'RANDOM()',
          limit: count,
        );

        return maps.map((map) => Sentence(
          id: map['id'] as String,
          text: map['text'] as String,
          translationZh: map['translation_zh'] as String?,
          audioPath: map['audio_path'] as String,
          category: map['category'] as String,
          difficulty: map['difficulty'] as int,
          keywords: (map['keywords'] as String?)?.split(',') ?? [],
          createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        )).toList();
      }
    } on Exception catch (e) {
      debugPrint('Error in getRandomSentences: $e');
      rethrow;
    }
  }

  // ========== 宠物相关操作 ==========

  /// 获取用户的所有宠物
  Future<List<Map<String, dynamic>>> getUserPets(String userId) async {
    try {
      final db = await database;
      return await db.query(
        'user_pets',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
    } on Exception catch (e) {
      debugPrint('Error in getUserPets: $e');
      rethrow;
    }
  }

  /// 保存或更新宠物
  Future<void> savePet({
    required String userId,
    required String petId,
    required String petType,
    required String name,
    required String emoji,
    required bool isUnlocked,
    DateTime? unlockedAt,
    required bool isActive,
  }) async {
    try {
      final db = await database;
      await db.insert(
        'user_pets',
        {
          'id': petId,
          'user_id': userId,
          'pet_type': petType,
          'name': name,
          'emoji': emoji,
          'is_unlocked': isUnlocked ? 1 : 0,
          'unlocked_at': unlockedAt?.millisecondsSinceEpoch,
          'is_active': isActive ? 1 : 0,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } on Exception catch (e) {
      debugPrint('Error in savePet: $e');
      rethrow;
    }
  }

  /// 设置活跃宠物
  Future<void> setActivePet(String userId, String petId) async {
    try {
      final db = await database;
      // 先取消所有宠物的活跃状态
      await db.update(
        'user_pets',
        {'is_active': 0},
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      // 设置指定宠物为活跃
      await db.update(
        'user_pets',
        {'is_active': 1},
        where: 'id = ? AND user_id = ?',
        whereArgs: [petId, userId],
      );
    } on Exception catch (e) {
      debugPrint('Error in setActivePet: $e');
      rethrow;
    }
  }

  /// 解锁宠物
  Future<void> unlockPet(String userId, String petType) async {
    try {
      final db = await database;
      await db.update(
        'user_pets',
        {
          'is_unlocked': 1,
          'unlocked_at': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'user_id = ? AND pet_type = ?',
        whereArgs: [userId, petType],
      );
    } on Exception catch (e) {
      debugPrint('Error in unlockPet: $e');
      rethrow;
    }
  }

  /// 获取活跃宠物
  Future<Map<String, dynamic>?> getActivePet(String userId) async {
    try {
      final db = await database;
      final result = await db.query(
        'user_pets',
        where: 'user_id = ? AND is_active = 1',
        whereArgs: [userId],
        limit: 1,
      );
      return result.isEmpty ? null : result.first;
    } on Exception catch (e) {
      debugPrint('Error in getActivePet: $e');
      return null;
    }
  }
}
