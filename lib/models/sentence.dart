class Sentence {
  final String id;
  final String text;
  final String? translationZh; // 中文翻译（可选）
  final String audioPath; // 本地路径或网络URL
  final String category;
  final int difficulty; // 1-3星难度
  final List<String> keywords;
  final DateTime createdAt;

  const Sentence({
    required this.id,
    required this.text,
    this.translationZh,
    required this.audioPath,
    required this.category,
    required this.difficulty,
    required this.keywords,
    required this.createdAt,
  });

  factory Sentence.fromJson(Map<String, dynamic> json) {
    return Sentence(
      id: json['id'] as String,
      text: json['text'] as String,
      translationZh: json['translation_zh'] as String?,
      audioPath: (json['audio_path'] as String?) ?? '',
      category: json['category'] as String,
      difficulty: json['difficulty'] as int,
      keywords: List.unmodifiable(List<String>.from(json['keywords'] ?? [])),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'translation_zh': translationZh,
      'audio_path': audioPath,
      'category': category,
      'difficulty': difficulty,
      'keywords': keywords,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
