enum TipType { pronunciation, intonation, rhythm, fluency }

class PronunciationTip {
  final String description;
  final TipType type;
  final String? targetPhoneme;
  final String? targetWord;
  final double? wordScore;
  final String? example;

  const PronunciationTip({
    required this.description,
    required this.type,
    this.targetPhoneme,
    this.targetWord,
    this.wordScore,
    this.example,
  });
}

class AssessmentResult {
  final double overallScore; // 0-100分
  final String pronunciationGrade; // A/B/C/D等级
  final List<PronunciationTip> tips;
  final Map<String, double> detailedScores;
  final String? audioComparisonUrl;

  const AssessmentResult({
    required this.overallScore,
    required this.pronunciationGrade,
    required this.tips,
    required this.detailedScores,
    this.audioComparisonUrl,
  });

  factory AssessmentResult.fromAzureJson(Map<String, dynamic> json) {
    final words = json['words'] as List<dynamic>;

    return AssessmentResult(
      overallScore: json['accuracyScore'] as double,
      pronunciationGrade: _scoreToGrade(json['accuracyScore'] as double),
      tips: _generateTipsFromWords(words),
      detailedScores: {
        'accuracy': json['accuracyScore'] as double,
        'pronunciation': json['pronunciationScore'] as double,
        'completeness': json['completenessScore'] as double,
        'fluency': json['fluencyScore'] as double,
      },
      audioComparisonUrl: json['audioComparisonUrl'] as String?,
    );
  }

  static String _scoreToGrade(double score) {
    if (score >= 90) return 'A';
    if (score >= 80) return 'B';
    if (score >= 70) return 'C';
    return 'D';
  }

  static List<PronunciationTip> _generateTipsFromWords(List<dynamic> words) {
    final tips = <PronunciationTip>[];

    for (final word in words) {
      final errorType = word['errorType'] as String;
      if (errorType != 'None') {
        String? targetPhoneme;
        final phonemes = word['phonemes'];
        if (phonemes != null && phonemes is List && phonemes.isNotEmpty) {
          final firstPhoneme = phonemes.first;
          if (firstPhoneme is Map && firstPhoneme.containsKey('phoneme')) {
            targetPhoneme = firstPhoneme['phoneme'] as String?;
          }
        }
        tips.add(PronunciationTip(
          description: '注意单词 "${word['word']}" 的发音',
          type: TipType.pronunciation,
          targetPhoneme: targetPhoneme,
          example: targetPhoneme != null
              ? '尝试更清晰地发出 $targetPhoneme 音'
              : null,
        ));
      }
    }

    return tips;
  }
}
