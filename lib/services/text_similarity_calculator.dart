class TextSimilarityCalculator {
  static const double _fluencyStandardWps = 2.0;
  static const double _accuracyWeight = 0.4;
  static const double _completenessWeight = 0.3;
  static const double _fluencyWeight = 0.3;

  /// 计算单词级别 Accuracy（匹配百分比）
  double calculateAccuracy(String recognized, String reference) {
    final recognizedWords = _tokenize(recognized);
    final referenceWords = _tokenize(reference);

    if (recognizedWords.isEmpty) return 0.0;

    int matchCount = 0;
    for (final word in recognizedWords) {
      if (referenceWords.contains(word.toLowerCase())) {
        matchCount++;
      }
    }
    return (matchCount / recognizedWords.length) * 100;
  }

  /// 计算 Completeness（参考文本中被正确识别的比例）
  double calculateCompleteness({
    required List<String> recognizedWords,
    required List<String> referenceWords,
  }) {
    if (referenceWords.isEmpty) return 0.0;

    int matchCount = 0;
    for (final refWord in referenceWords) {
      if (recognizedWords.contains(refWord.toLowerCase())) {
        matchCount++;
      }
    }
    return (matchCount / referenceWords.length) * 100;
  }

  /// 计算 Fluency（基于语速，标准：2 WPS）
  double calculateFluency({
    required int wordCount,
    required double durationSeconds,
  }) {
    if (durationSeconds <= 0) return 0.0;
    final wps = wordCount / durationSeconds;
    // 标准化到 0-100，假设 2 WPS 为 100 分基准
    return (wps / _fluencyStandardWps * 100).clamp(0.0, 100.0);
  }

  /// 计算最终综合分数
  double calculateOverallScore({
    required double accuracy,
    required double completeness,
    required double fluency,
  }) {
    return (_accuracyWeight * accuracy + _completenessWeight * completeness + _fluencyWeight * fluency);
  }

  List<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
  }
}