// lib/services/translation_service.dart
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

/// Exception thrown when translation fails.
class TranslationException implements Exception {
  final String message;
  final int? statusCode;

  TranslationException(this.message, [this.statusCode]);

  @override
  String toString() => 'TranslationException: $message (status: $statusCode)';
}

/// Service for translating text using Tencent Cloud Translation API.
/// Results are cached in memory.
class TranslationService {
  final Dio _dio;
  final String _secretId;
  final String _secretKey;
  final String _region;

  // In-memory cache for translation results
  final Map<String, String> _cache = {};

  static const String _endpoint = 'tmt.tencentcloudapi.com';
  static const String _service = 'tmt';
  static const String _version = '2018-03-21';
  static const String _action = 'TextTranslate';

  /// Creates a TranslationService with the given credentials.
  TranslationService({
    required String secretId,
    required String secretKey,
    String region = 'ap-guangzhou',
    Dio? dio,
  })  : _secretId = secretId,
        _secretKey = secretKey,
        _region = region,
        _dio = dio ?? Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ));

  /// Translates the given text from English to Chinese.
  /// Returns the translated text.
  /// Results are cached in memory.
  Future<String> translate(String text) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) {
      return '';
    }

    // Check cache first
    if (_cache.containsKey(trimmedText)) {
      return _cache[trimmedText]!;
    }

    final payload = _buildRequestBody(text);
    final response = await _dio.post(
      'https://$_endpoint',
      data: payload,
      options: Options(
        headers: _buildHeaders(payload),
      ),
    );

    if (response.statusCode == 200) {
      final data = response.data as Map<String, dynamic>;
      final responseData = data['Response'] as Map<String, dynamic>?;
      if (responseData != null) {
        final targetText = responseData['TargetText'] as String?;
        if (targetText != null) {
          // Cache the result
          _cache[trimmedText] = targetText;
          return targetText;
        }
        final error = responseData['Error'] as Map<String, dynamic>?;
        if (error != null) {
          throw TranslationException(
            error['Message'] as String? ?? 'Unknown error',
          );
        }
      }
      throw TranslationException('Invalid response format');
    }

    throw TranslationException(
      'HTTP error: ${response.statusCode}',
      response.statusCode,
    );
  }

  Map<String, dynamic> _buildRequestBody(String text) {
    return {
      'SourceText': text,
      'Source': 'en',
      'Target': 'zh',
      'ProjectId': 0,
    };
  }

  Map<String, String> _buildHeaders(Map<String, dynamic> payload) {
    final timestamp = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    final date = _formatDate(timestamp);

    final payloadJson = jsonEncode(payload);
    final hashedPayload = _bytesToHex(sha256.convert(utf8.encode(payloadJson)).bytes);

    // Build string to sign
    final canonicalRequest = [
      'POST',
      '/',
      '',
      'content-type: application/json',
      'host: $_endpoint',
      '',
      '$hashedPayload',
      '$_service-$_version',
    ].join('\n');

    final stringToSign = [
      'TC3-HMAC-SHA256',
      timestamp.toString(),
      '${_formatDateShort(timestamp)}/$_service/tc3_request',
      _bytesToHex(sha256.convert(utf8.encode(canonicalRequest)).bytes),
    ].join('\n');

    // Calculate signature
    final secretDate = _hmacSha256(
      utf8.encode('TC3$_secretKey'),
      utf8.encode(date),
    );
    final secretService = _hmacSha256(secretDate, utf8.encode(_service));
    final secretSigning = _hmacSha256(secretService, utf8.encode('tc3_request'));
    final signature = _bytesToHex(_hmacSha256(secretSigning, utf8.encode(stringToSign)));

    return {
      'Content-Type': 'application/json',
      'Host': _endpoint,
      'X-TC-Action': _action,
      'X-TC-Version': _version,
      'X-TC-Timestamp': timestamp.toString(),
      'X-TC-Region': _region,
      'X-TC-Algorithm': 'TC3-HMAC-SHA256',
      'X-TC-Credential': '$_secretId/${_formatDateShort(timestamp)}/$_service/tc3_request',
      'X-TC-Signature': signature,
    };
  }

  String _formatDate(int timestamp) {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true);
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  String _formatDateShort(int timestamp) {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true);
    return '${dt.year}${dt.month.toString().padLeft(2, '0')}${dt.day.toString().padLeft(2, '0')}';
  }

  List<int> _hmacSha256(List<int> key, List<int> data) {
    final hmac = Hmac(sha256, key);
    return hmac.convert(data).bytes;
  }

  String _bytesToHex(List<int> bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Clears the translation cache.
  void clearCache() {
    _cache.clear();
  }

  /// Returns the number of cached entries.
  int get cacheSize => _cache.length;

  /// Disposes of the TranslationService resources.
  void dispose() {
    _dio.close();
  }
}