import 'package:children_english_learner/models/sentence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Sentence', () {
    test('JSON serialization roundtrip works correctly', () {
      // Arrange
      final now = DateTime(2024, 1, 1);
      final sentence = Sentence(
        id: '1',
        text: 'The cat sits on the mat',
        audioPath: 'audio/cat.mp3',
        category: 'animals',
        difficulty: 1,
        keywords: const ['cat', 'mat', 'sits'],
        createdAt: now,
      );

      // Act
      final json = sentence.toJson();
      final restored = Sentence.fromJson(json);

      // Assert
      expect(restored.id, sentence.id);
      expect(restored.text, sentence.text);
      expect(restored.audioPath, sentence.audioPath);
      expect(restored.category, sentence.category);
      expect(restored.difficulty, sentence.difficulty);
      expect(restored.keywords, sentence.keywords);
      expect(restored.createdAt, sentence.createdAt);
    });

    test('fromJson handles empty keywords gracefully', () {
      // Arrange
      final json = {
        'id': '1',
        'text': 'Hello',
        'audio_path': 'audio/hello.mp3',
        'category': 'greetings',
        'difficulty': 1,
        'created_at': DateTime(2024, 1, 1).toIso8601String(),
      };

      // Act
      final sentence = Sentence.fromJson(json);

      // Assert
      expect(sentence.keywords, isEmpty);
      expect(() => sentence.keywords.add('test'), throwsUnsupportedError);
    });

    test('keywords is unmodifiable', () {
      // Arrange
      final json = {
        'id': '1',
        'text': 'The cat sits on the mat',
        'audio_path': 'audio/cat.mp3',
        'category': 'animals',
        'difficulty': 1,
        'keywords': ['cat', 'mat'],
        'created_at': DateTime(2024, 1, 1).toIso8601String(),
      };
      final sentence = Sentence.fromJson(json);

      // Act & Assert
      expect(() => sentence.keywords.add('test'), throwsUnsupportedError);
      expect(() => sentence.keywords.clear(), throwsUnsupportedError);
    });
  });
}
