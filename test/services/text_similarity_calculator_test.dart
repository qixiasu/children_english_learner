import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/text_similarity_calculator.dart';

void main() {
  group('TextSimilarityCalculator', () {
    late TextSimilarityCalculator calculator;

    setUp(() {
      calculator = TextSimilarityCalculator();
    });

    test('计算完全匹配的 Accuracy', () {
      final result = calculator.calculateAccuracy('hello world', 'hello world');
      expect(result, equals(100.0));
    });

    test('计算部分匹配的 Accuracy', () {
      final result = calculator.calculateAccuracy('hello world', 'hello');
      expect(result, equals(50.0)); // 50% 单词匹配
    });

    test('计算完全不同的 Accuracy', () {
      final result = calculator.calculateAccuracy('hello world', 'goodbye');
      expect(result, equals(0.0));
    });

    test('calculateAccuracy 处理空字符串', () {
      final result = calculator.calculateAccuracy('', 'hello world');
      expect(result, equals(0.0));
    });

    test('calculateFluency 处理零时长', () {
      final result = calculator.calculateFluency(wordCount: 5, durationSeconds: 0);
      expect(result, equals(0.0));
    });

    test('calculateAccuracy 大小写不敏感', () {
      final result = calculator.calculateAccuracy('Hello WORLD', 'hello world');
      expect(result, equals(100.0));
    });

    test('计算 Completeness（识别到的参考词比例）', () {
      final result = calculator.calculateCompleteness(
        recognizedWords: ['hello', 'world'],
        referenceWords: ['hello', 'world', 'foo', 'bar'],
      );
      expect(result, equals(50.0)); // 2/4 = 50%
    });

    test('计算 Fluency（基于语速）', () {
      final result = calculator.calculateFluency(
        wordCount: 5,
        durationSeconds: 2.0,
      );
      // 5/2 = 2.5 WPS, 2.5/2*100 = 125 → clamped to 100.0
      expect(result, equals(100.0));
    });

    test('计算最终综合分数', () {
      final result = calculator.calculateOverallScore(
        accuracy: 80.0,
        completeness: 70.0,
        fluency: 60.0,
      );
      // 0.4*80 + 0.3*70 + 0.3*60 = 32 + 21 + 18 = 71.0
      expect(result, equals(71.0));
    });
  });
}