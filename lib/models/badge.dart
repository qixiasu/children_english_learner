enum BadgeType { completion, accuracy, consistency, speed, persistence }

class Badge {
  final String id;
  final String name;
  final String icon;
  final String description;
  final BadgeType type;
  final int unlockThreshold;
  final DateTime? unlockedAt;

  const Badge({
    required this.id,
    required this.name,
    required this.icon,
    required this.description,
    required this.type,
    required this.unlockThreshold,
    this.unlockedAt,
  });

  bool get isUnlocked => unlockedAt != null;

  factory Badge.fromJson(Map<String, dynamic> json) {
    return Badge(
      id: json['id'] as String,
      name: json['name'] as String,
      icon: json['icon'] as String,
      description: json['description'] as String,
      type: BadgeType.values.firstWhere(
        (e) => e.toString() == 'BadgeType.${json['type']}',
        orElse: () => BadgeType.completion,
      ),
      unlockThreshold: json['unlock_threshold'] as int,
      unlockedAt: json['unlocked_at'] != null
          ? DateTime.parse(json['unlocked_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'description': description,
      'type': type.toString().split('.').last,
      'unlock_threshold': unlockThreshold,
      'unlocked_at': unlockedAt?.toIso8601String(),
    };
  }
}

// 预定义徽章列表
const defaultBadges = [
  Badge(
    id: 'beginner',
    name: '英语小新手',
    icon: '🎓',
    description: '完成第1个句子',
    type: BadgeType.completion,
    unlockThreshold: 1,
  ),
  Badge(
    id: 'star_collector',
    name: '星星收集者',
    icon: '⭐',
    description: '收集50颗星星',
    type: BadgeType.completion,
    unlockThreshold: 50,
  ),
  Badge(
    id: 'star_master',
    name: '星星大师',
    icon: '🌟',
    description: '收集200颗星星',
    type: BadgeType.completion,
    unlockThreshold: 200,
  ),
  Badge(
    id: 'accuracy_master',
    name: '准确之星',
    icon: '🎯',
    description: '连续10个句子获得3星',
    type: BadgeType.accuracy,
    unlockThreshold: 10,
  ),
  Badge(
    id: 'consistency_champ',
    name: '坚持之星',
    icon: '🔥',
    description: '连续学习7天',
    type: BadgeType.persistence,
    unlockThreshold: 7,
  ),
  Badge(
    id: 'week_warrior',
    name: '周冠军',
    icon: '🏆',
    description: '连续打卡7天',
    type: BadgeType.persistence,
    unlockThreshold: 7,
  ),
  Badge(
    id: 'month_warrior',
    name: '月冠军',
    icon: '👑',
    description: '连续打卡30天',
    type: BadgeType.persistence,
    unlockThreshold: 30,
  ),
  Badge(
    id: 'speed_demon',
    name: '速度之王',
    icon: '⚡',
    description: '平均跟读时间<5秒',
    type: BadgeType.speed,
    unlockThreshold: 20,
  ),
  Badge(
    id: 'category_clear',
    name: '类别克星',
    icon: '🎪',
    description: '完成某个类别的全部句子',
    type: BadgeType.completion,
    unlockThreshold: 1,
  ),
  Badge(
    id: 'first_perfect',
    name: '完美开局',
    icon: '💯',
    description: '第一次获得3星',
    type: BadgeType.accuracy,
    unlockThreshold: 1,
  ),
  Badge(
    id: 'explorer',
    name: '探索者',
    icon: '🔭',
    description: '学习过所有7个类别',
    type: BadgeType.completion,
    unlockThreshold: 7,
  ),
  Badge(
    id: 'century',
    name: '百日达人',
    icon: '💎',
    description: '连续打卡100天',
    type: BadgeType.persistence,
    unlockThreshold: 100,
  ),
  Badge(
    id: 'level_up_10',
    name: '十级跳',
    icon: '🚀',
    description: '达到10级',
    type: BadgeType.completion,
    unlockThreshold: 10,
  ),
];
