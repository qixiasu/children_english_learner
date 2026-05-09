// lib/services/speech_assessment_service.dart
import '../models/assessment_result.dart';
import 'azure_assessment_service.dart';
import 'local_assessment_service.dart';
import 'local_whisper_assessment_service.dart';
import 'tencent_assessment_service.dart';

enum ApiProvider { azure, google, iflytek, local, localWhisper, tencent }

abstract class SpeechAssessmentService {
  Future<AssessmentResult> assessPronunciation({
    required String referenceText,
    required String audioFilePath,
    String language = 'en-US',
    Map<String, dynamic>? additionalParams,
  });

  Future<void> dispose();
}

// 服务工厂
class AssessmentServiceFactory {
  static SpeechAssessmentService createService(ApiProvider provider) {
    switch (provider) {
      case ApiProvider.azure:
        return AzureAssessmentService();
      case ApiProvider.google:
        // return GoogleAssessmentService();
        throw UnimplementedError('Google assessment service not implemented yet');
      case ApiProvider.iflytek:
        // return IflytekAssessmentService();
        throw UnimplementedError('Iflytek assessment service not implemented yet');
      case ApiProvider.local:
        return LocalAssessmentService();
      case ApiProvider.localWhisper:
        return LocalWhisperAssessmentService();
      case ApiProvider.tencent:
        return TencentAssessmentService();
    }
  }
}