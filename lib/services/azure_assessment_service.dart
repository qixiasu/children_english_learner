// lib/services/azure_assessment_service.dart
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:children_english_learner/services/speech_assessment_service.dart';
import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/utils/constants.dart';

class AzureAssessmentService implements SpeechAssessmentService {
  final Dio _dio = Dio();
  final String _apiKey = AppConstants.azureSpeechApiKey;
  final String _region = AppConstants.azureSpeechRegion;

  AzureAssessmentService() {
    _dio.options.baseUrl = 'https://$_region.stt.speech.microsoft.com';
    _dio.options.headers = {
      'Ocp-Apim-Subscription-Key': _apiKey,
      'Content-Type': 'audio/wav; codec=audio/pcm; samplerate=16000',
    };
  }

  @override
  Future<AssessmentResult> assessPronunciation({
    required String referenceText,
    required String audioFilePath,
    String language = 'en-US',
    Map<String, dynamic>? additionalParams,
  }) async {
    try {
      // 读取音频文件
      final audioFile = File(audioFilePath);
      if (!await audioFile.exists()) {
        throw Exception('Audio file does not exist: $audioFilePath');
      }

      final audioBytes = await audioFile.readAsBytes();

      // 准备评估参数
      final params = {
        'language': language,
        'referenceText': referenceText,
        'gradingSystem': 'HundredMark',
        'granularity': 'Phoneme',
        'enableMiscue': 'true',
      };

      final queryParams = params.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final url = '/speech/recognition/conversation/cognitiveservices/v1?$queryParams';

      // 发送请求
      final response = await _dio.post(
        url,
        data: Stream.fromIterable([audioBytes]),
        options: Options(
          responseType: ResponseType.json,
          headers: {
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode != 200) {
        throw Exception('API request failed: ${response.statusCode}');
      }

      final responseData = response.data as Map<String, dynamic>;
      return AssessmentResult.fromAzureJson(responseData);

    } catch (e) {
      // ignore: avoid_print
      print('Error in Azure speech assessment: $e');
      rethrow;
    }
  }

  @override
  Future<void> dispose() {
    _dio.close();
    return Future.value();
  }
}