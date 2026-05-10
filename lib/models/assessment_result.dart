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

  // fromAzureJson removed - using Tencent cloud assessment only
}
