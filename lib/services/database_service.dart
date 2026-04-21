import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/models/user_progress.dart';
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
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 创建句子表
    await db.execute('''
      CREATE TABLE sentences (
        id TEXT PRIMARY KEY,
        text TEXT NOT NULL,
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
        settings TEXT
      )
    ''');

    // 创建索引以提高查询性能
    await db.execute('CREATE INDEX idx_sentences_category ON sentences(category)');
    await db.execute('CREATE INDEX idx_sentences_difficulty ON sentences(difficulty)');
    await db.execute('CREATE INDEX idx_user_progress_sentence ON user_progress(sentence_id)');
    await db.execute('CREATE INDEX idx_user_progress_user ON user_progress(user_id)');
  }

  // 句子相关操作
  Future<List<Sentence>> getSentencesByCategory(String category) async {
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
      audioPath: map['audio_path'] as String,
      category: map['category'] as String,
      difficulty: map['difficulty'] as int,
      keywords: (map['keywords'] as String?)?.split(',') ?? [],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    )).toList();
  }

  Future<List<String>> getAllCategories() async {
    final db = await database;
    final maps = await db.rawQuery(
      'SELECT DISTINCT category FROM sentences ORDER BY category',
    );
    return maps.map((map) => map['category'] as String).toList();
  }

  Future<void> insertSentences(List<Sentence> sentences) async {
    final db = await database;
    final batch = db.batch();

    for (final sentence in sentences) {
      batch.insert(
        'sentences',
        {
          'id': sentence.id,
          'text': sentence.text,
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
  }

  // 用户进度相关操作
  Future<void> updateUserProgress({
    required String userId,
    required String sentenceId,
    required double score,
    required int stars,
  }) async {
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
  }

  Future<UserProgress> getUserProgress(String userId) async {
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
  }

  Future<void> updateGameData({
    required String userId,
    required int totalStars,
    required List<String> unlockedBadges,
    required int currentStreak,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert(
      'game_data',
      {
        'user_id': userId,
        'total_stars': totalStars,
        'unlocked_badges': json.encode(unlockedBadges),
        'current_streak': currentStreak,
        'last_practice_date': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // 数据导出/导入
  Future<String> exportUserData(String userId) async {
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
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  /// 获取句子总数
  Future<int> countSentences() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM sentences');
    return result.first['count'] as int;
  }
}
