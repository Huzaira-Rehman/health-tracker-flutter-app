import 'dart:async';
import 'dart:convert';
import 'dart:io';

class EmailOtpException implements Exception {
  final String message;
  final bool isNotConfigured;
  final int? statusCode;
  final int? retryAfterSeconds;
  final int? remainingAttempts;

  const EmailOtpException(
    this.message, {
    this.isNotConfigured = false,
    this.statusCode,
    this.retryAfterSeconds,
    this.remainingAttempts,
  });

  @override
  String toString() => message;
}

class SendOtpResult {
  final bool sent;
  final bool alreadyVerified;
  final int expiresInSeconds;
  final int cooldownSeconds;
  final String message;

  const SendOtpResult({
    required this.sent,
    this.alreadyVerified = false,
    this.expiresInSeconds = 300,
    this.cooldownSeconds = 60,
    required this.message,
  });
}

/// Client for the real 6-digit Email OTP Firebase Cloud Functions:
/// - `POST <EMAIL_OTP_BASE_URL>/sendEmailOtp`
/// - `POST <EMAIL_OTP_BASE_URL>/verifyEmailOtp`
///
/// Configure via:
/// `--dart-define=EMAIL_OTP_BASE_URL=https://us-central1-<project>.cloudfunctions.net`
///
/// No email API keys or OTP secrets are ever stored in the Flutter app.
class EmailOtpService {
  static const String _baseUrl = String.fromEnvironment(
    'EMAIL_OTP_BASE_URL',
    defaultValue: '',
  );

  static bool get isConfigured => _baseUrl.trim().isNotEmpty;

  static Uri _buildUri(String functionName, {String? baseUrlOverride}) {
    final raw = (baseUrlOverride ?? _baseUrl).trim();
    if (raw.isEmpty) {
      throw const EmailOtpException(
        'Six-digit Email OTP backend is not configured yet. Set EMAIL_OTP_BASE_URL via --dart-define after deploying sendEmailOtp and verifyEmailOtp Cloud Functions.',
        isNotConfigured: true,
      );
    }
    final normalized = raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
    final uri = Uri.tryParse('$normalized/$functionName');
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const EmailOtpException(
        'EMAIL_OTP_BASE_URL must be a valid HTTPS URL.',
      );
    }
    return uri;
  }

  static Future<Map<String, dynamic>> _post({
    required Uri uri,
    required String idToken,
    required Map<String, dynamic> body,
  }) async {
    if (idToken.trim().isEmpty) {
      throw const EmailOtpException('Please sign in to verify your email.');
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      req.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer ${idToken.trim()}',
      );
      req.write(jsonEncode(body));

      final res = await req.close().timeout(const Duration(seconds: 25));
      final rawBody = await res.transform(utf8.decoder).join();

      Map<String, dynamic> decoded = {};
      try {
        final parsed = jsonDecode(rawBody);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        }
      } catch (_) {}

      if (res.statusCode < 200 || res.statusCode >= 300) {
        final message = (decoded['error'] is String &&
                (decoded['error'] as String).trim().isNotEmpty)
            ? (decoded['error'] as String).trim()
            : 'Verification service returned HTTP ${res.statusCode}.';
        throw EmailOtpException(
          message,
          isNotConfigured: res.statusCode == 503,
          statusCode: res.statusCode,
          retryAfterSeconds: (decoded['retryAfterSeconds'] as num?)?.toInt(),
          remainingAttempts: (decoded['remainingAttempts'] as num?)?.toInt(),
        );
      }

      return decoded;
    } on EmailOtpException {
      rethrow;
    } on TimeoutException {
      throw const EmailOtpException(
        'Request timed out. Please check your internet connection and try again.',
      );
    } on SocketException {
      throw const EmailOtpException(
        'No internet connection. Please connect and try again.',
      );
    } catch (_) {
      throw const EmailOtpException(
        'Unable to reach the email verification service. Please try again.',
      );
    } finally {
      client.close(force: true);
    }
  }

  static Future<SendOtpResult> sendOtp({
    required String idToken,
    String? baseUrlOverride,
  }) async {
    final uri = _buildUri('sendEmailOtp', baseUrlOverride: baseUrlOverride);
    final decoded = await _post(uri: uri, idToken: idToken, body: const {});
    return SendOtpResult(
      sent: decoded['sent'] == true,
      alreadyVerified: decoded['alreadyVerified'] == true,
      expiresInSeconds: (decoded['expiresInSeconds'] as num?)?.toInt() ?? 300,
      cooldownSeconds: (decoded['cooldownSeconds'] as num?)?.toInt() ?? 60,
      message: (decoded['message'] as String?) ??
          'A 6-digit verification code has been sent to your email.',
    );
  }

  static Future<bool> verifyOtp({
    required String idToken,
    required String code,
    String? baseUrlOverride,
  }) async {
    final trimmed = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(trimmed)) {
      throw const EmailOtpException(
        'Please enter all 6 digits of the verification code.',
      );
    }
    final uri = _buildUri('verifyEmailOtp', baseUrlOverride: baseUrlOverride);
    final decoded = await _post(
      uri: uri,
      idToken: idToken,
      body: {'code': trimmed},
    );
    return decoded['verified'] == true;
  }
}
