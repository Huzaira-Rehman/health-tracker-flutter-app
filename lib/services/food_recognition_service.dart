import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../repositories/app_preferences_controller.dart';

/// Single food item identified by a configured backend food-recognition service
/// (or entered/edited manually by the user during review).
///
/// This app NEVER invents food names or nutrition values. Fields returned by
/// the backend are always labeled as estimates until confirmed by the user.
class RecognizedFoodItem {
  final String name;
  final String servingSize;
  final double? estimatedGrams;
  final String? cookingMethod;
  final List<String> ingredients;
  final String? confidence; // 'high', 'medium', or 'low'
  final int? calories;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final double? fiberG;
  final double? sugarG;
  final String? nutritionSource;

  const RecognizedFoodItem({
    required this.name,
    this.servingSize = '',
    this.estimatedGrams,
    this.cookingMethod,
    this.ingredients = const [],
    this.confidence,
    this.calories,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.fiberG,
    this.sugarG,
    this.nutritionSource,
  });

  bool get hasNutrition => calories != null;

  /// Proportionally scales all nutrition values and grams by [multiplier].
  RecognizedFoodItem scaledBy(double multiplier) {
    final safeMult = multiplier.isFinite && multiplier > 0 ? multiplier : 1.0;
    double? scaleDouble(double? v) =>
        v == null ? null : ((v * safeMult) * 10).round() / 10;
    return copyWith(
      estimatedGrams: scaleDouble(estimatedGrams),
      calories: calories == null ? null : (calories! * safeMult).round(),
      proteinG: scaleDouble(proteinG),
      carbsG: scaleDouble(carbsG),
      fatG: scaleDouble(fatG),
      fiberG: scaleDouble(fiberG),
      sugarG: scaleDouble(sugarG),
    );
  }

  /// Proportionally scales nutrition values when the user adjusts [newGrams].
  RecognizedFoodItem scaledToGrams(double newGrams) {
    final base = estimatedGrams;
    if (base == null || base <= 0 || !newGrams.isFinite || newGrams <= 0) {
      return copyWith(estimatedGrams: newGrams);
    }
    return scaledBy(newGrams / base).copyWith(estimatedGrams: newGrams);
  }

  RecognizedFoodItem copyWith({
    String? name,
    String? servingSize,
    double? estimatedGrams,
    String? cookingMethod,
    List<String>? ingredients,
    String? confidence,
    int? calories,
    double? proteinG,
    double? carbsG,
    double? fatG,
    double? fiberG,
    double? sugarG,
    String? nutritionSource,
  }) {
    return RecognizedFoodItem(
      name: name ?? this.name,
      servingSize: servingSize ?? this.servingSize,
      estimatedGrams: estimatedGrams ?? this.estimatedGrams,
      cookingMethod: cookingMethod ?? this.cookingMethod,
      ingredients: ingredients ?? this.ingredients,
      confidence: confidence ?? this.confidence,
      calories: calories ?? this.calories,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
      fiberG: fiberG ?? this.fiberG,
      sugarG: sugarG ?? this.sugarG,
      nutritionSource: nutritionSource ?? this.nutritionSource,
    );
  }

  static List<String> _parseIngredients(dynamic raw) {
    if (raw is! List) return const [];
    final out = <String>[];
    for (final item in raw.take(20)) {
      final text = item?.toString().trim() ?? '';
      if (text.isNotEmpty) out.add(text);
    }
    return out;
  }

  static double? _parseNonNegativeDouble(dynamic raw) {
    if (raw is! num || !raw.isFinite) return null;
    if (raw < 0) return null;
    return raw.toDouble();
  }

  static int? _parseNonNegativeInt(dynamic raw) {
    if (raw is! num || !raw.isFinite) return null;
    if (raw < 0) return null;
    return raw.round();
  }

  static String? _parseOptionalText(dynamic raw) {
    if (raw == null) return null;
    final text = raw.toString().trim();
    return text.isEmpty ? null : text;
  }

  static String? _parseConfidence(dynamic raw) {
    final text = _parseOptionalText(raw)?.toLowerCase();
    if (text == null) return null;
    if (text == 'high' || text == 'medium' || text == 'low') return text;
    final numeric = num.tryParse(text);
    if (numeric != null) {
      if (numeric >= 0.8) return 'high';
      if (numeric >= 0.5) return 'medium';
      return 'low';
    }
    return text;
  }

  factory RecognizedFoodItem.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? json['foodName'] ?? '').toString().trim();
    if (name.isEmpty) {
      throw const FormatException(
        'Recognition response contained a food item without a name.',
      );
    }
    return RecognizedFoodItem(
      name: name,
      servingSize: (json['servingSize'] ?? '').toString().trim(),
      estimatedGrams: _parseNonNegativeDouble(json['estimatedGrams']),
      cookingMethod: _parseOptionalText(json['cookingMethod']),
      ingredients: _parseIngredients(json['ingredients']),
      confidence: _parseConfidence(json['confidence']),
      calories: _parseNonNegativeInt(json['calories']),
      proteinG: _parseNonNegativeDouble(json['proteinG']),
      carbsG: _parseNonNegativeDouble(json['carbsG']),
      fatG: _parseNonNegativeDouble(json['fatG']),
      fiberG: _parseNonNegativeDouble(json['fiberG']),
      sugarG: _parseNonNegativeDouble(json['sugarG']),
      nutritionSource: _parseOptionalText(json['nutritionSource']),
    );
  }
}

/// Parsed result returned by a configured backend food-recognition endpoint.
///
/// Supports both multi-item responses (`{ "items": [...] }`) and legacy
/// single-item responses (`{ "foodName": "...", "calories": ... }`).
class FoodRecognitionResult {
  final List<RecognizedFoodItem> items;
  final bool isUncertain;
  final String? uncertaintyReason;
  final String? notes;
  final String? source;

  const FoodRecognitionResult({
    required this.items,
    this.isUncertain = false,
    this.uncertaintyReason,
    this.notes,
    this.source,
  });

  /// Display name summarizing single or multiple items.
  String get foodName {
    if (items.isEmpty) return 'No food clearly identified';
    if (items.length == 1) return items.first.name;
    return '${items.first.name} + ${items.length - 1} more';
  }

  String get servingSize {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first.servingSize;
    return '${items.length} items';
  }

  bool get hasAnyCalories => items.any((item) => item.calories != null);

  int? get totalCalories {
    if (!hasAnyCalories) return null;
    return items.fold<int>(0, (sum, item) => sum + (item.calories ?? 0));
  }

  double? get totalProteinG {
    if (!items.any((item) => item.proteinG != null)) return null;
    return items.fold<double>(0, (sum, item) => sum + (item.proteinG ?? 0));
  }

  double? get totalCarbsG {
    if (!items.any((item) => item.carbsG != null)) return null;
    return items.fold<double>(0, (sum, item) => sum + (item.carbsG ?? 0));
  }

  double? get totalFatG {
    if (!items.any((item) => item.fatG != null)) return null;
    return items.fold<double>(0, (sum, item) => sum + (item.fatG ?? 0));
  }

  double? get totalFiberG {
    if (!items.any((item) => item.fiberG != null)) return null;
    return items.fold<double>(0, (sum, item) => sum + (item.fiberG ?? 0));
  }

  double? get totalSugarG {
    if (!items.any((item) => item.sugarG != null)) return null;
    return items.fold<double>(0, (sum, item) => sum + (item.sugarG ?? 0));
  }

  // Convenience getters kept for compatibility with single-item callers.
  int? get calories => totalCalories;
  double? get proteinG => totalProteinG;
  double? get carbsG => totalCarbsG;
  double? get fatG => totalFatG;
  double? get fiberG => totalFiberG;
  double? get sugarG => totalSugarG;

  FoodRecognitionResult copyWith({
    List<RecognizedFoodItem>? items,
    bool? isUncertain,
    String? uncertaintyReason,
    String? notes,
    String? source,
  }) {
    return FoodRecognitionResult(
      items: items ?? this.items,
      isUncertain: isUncertain ?? this.isUncertain,
      uncertaintyReason: uncertaintyReason ?? this.uncertaintyReason,
      notes: notes ?? this.notes,
      source: source ?? this.source,
    );
  }

  factory FoodRecognitionResult.fromJson(Map<String, dynamic> json) {
    final isUncertain = json['isUncertain'] == true;
    final uncertaintyReason =
        RecognizedFoodItem._parseOptionalText(json['uncertaintyReason']);
    final notes = RecognizedFoodItem._parseOptionalText(json['notes']);
    final source = RecognizedFoodItem._parseOptionalText(json['source']);

    final rawItems = json['items'];
    if (rawItems is List) {
      final parsedItems = <RecognizedFoodItem>[];
      for (final raw in rawItems) {
        if (raw is Map<String, dynamic>) {
          parsedItems.add(RecognizedFoodItem.fromJson(raw));
        } else if (raw is Map) {
          parsedItems.add(
            RecognizedFoodItem.fromJson(Map<String, dynamic>.from(raw)),
          );
        }
      }
      if (parsedItems.isEmpty && !isUncertain) {
        throw const FormatException(
          'Recognition response did not contain any food items.',
        );
      }
      return FoodRecognitionResult(
        items: parsedItems,
        isUncertain: isUncertain,
        uncertaintyReason: uncertaintyReason,
        notes: notes,
        source: source,
      );
    }

    // Legacy single-item fallback format.
    final single = RecognizedFoodItem.fromJson(json);
    return FoodRecognitionResult(
      items: [single],
      isUncertain: isUncertain,
      uncertaintyReason: uncertaintyReason,
      notes: notes,
      source: source,
    );
  }
}

class FoodRecognitionException implements Exception {
  final String message;
  final bool isNotConfigured;
  final int? statusCode;

  const FoodRecognitionException(
    this.message, {
    this.isNotConfigured = false,
    this.statusCode,
  });

  @override
  String toString() => message;
}

/// Supports two zero-hallucination modes:
/// 1. **Secure Cloud Backend Proxy** (`--dart-define=FOOD_ANALYSIS_ENDPOINT=https://...`)
///    using a Firebase Auth ID token (recommended for production).
/// 2. **Gemini API Free Tier (Spark / University Demo Mode)** calling Google's
///    verified multimodal `gemini-3.5-flash-lite:generateContent` endpoint directly
///    using either a user-supplied key saved locally on-device in
///    **Settings → AI Food Scanner** or `--dart-define=GEMINI_API_KEY=...`.
///
/// No API key is ever hardcoded or committed to source code.
class FoodRecognitionService {
  // 6 MB raw (~8 MB base64) stays safely inside Cloud Functions' 10 MB JSON limit.
  static const int maxImageBytes = 6 * 1024 * 1024; // 6 MB
  static const String geminiModel = 'gemini-3.5-flash-lite';
  static const String geminiModelLabel = 'Gemini 3.5 Flash-Lite';
  static const String geminiGenerateUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/$geminiModel:generateContent';
  static const Set<String> supportedExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
  };
  static const String _endpoint = String.fromEnvironment(
    'FOOD_ANALYSIS_ENDPOINT',
    defaultValue: '',
  );
  static const String _compileTimeGeminiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  static String get _effectiveGeminiKey {
    final runtime = AppPreferencesController.sanitizeGeminiApiKey(
      AppPreferencesController.instance.geminiApiKey,
    );
    if (runtime.isNotEmpty) return runtime;
    return AppPreferencesController.sanitizeGeminiApiKey(_compileTimeGeminiKey);
  }

  static String get _geminiKeySource {
    if (AppPreferencesController.instance.geminiApiKey.trim().isNotEmpty) {
      return 'local_settings';
    }
    if (_compileTimeGeminiKey.trim().isNotEmpty) {
      return 'dart_define';
    }
    return 'none';
  }

  static bool get hasBackendEndpoint => _endpoint.trim().isNotEmpty;
  static bool get hasDirectGeminiKey => _effectiveGeminiKey.isNotEmpty;
  static bool get isConfigured => hasBackendEndpoint || hasDirectGeminiKey;

  static String get activeModeLabel {
    if (hasBackendEndpoint) return 'Cloud backend';
    if (hasDirectGeminiKey) return 'Gemini free tier';
    return 'Not set';
  }

  static const String _geminiSystemPrompt = '''
You are a careful nutrition estimation assistant analyzing a meal photo.
Return ONLY a valid JSON object matching this exact schema:
{
  "isUncertain": boolean,
  "uncertaintyReason": string | null,
  "notes": string | null,
  "items": [
    {
      "name": string,
      "servingSize": string,
      "estimatedGrams": number | null,
      "cookingMethod": string | null,
      "ingredients": string[],
      "confidence": "high" | "medium" | "low",
      "calories": number | null,
      "proteinG": number | null,
      "carbsG": number | null,
      "fatG": number | null,
      "fiberG": number | null,
      "sugarG": number | null
    }
  ]
}
Rules:
- Identify EVERY distinct visible food, side dish, sauce, or beverage item separately.
- For mixed plates (e.g., chicken biryani with raita and salad), return each dish as its own separate item in "items".
- List key visible ingredients in "ingredients" (up to 10 short items) when reasonably identifiable.
- Estimate portion weight in grams ("estimatedGrams") carefully from plate context.
- If the image is blurry, dark, cropped, contains no food, or cannot be reasonably identified, set "isUncertain": true, explain why in "uncertaintyReason", and return "items": [] rather than guessing.
- If foods are visible but portion sizes or hidden ingredients (oils, ghee, sauces) are unclear, still set "isUncertain": true and explain briefly.
- Never present visual estimates as laboratory-exact measurements.
- Use null for any nutrient you cannot reasonably estimate.
- Keep all numeric values non-negative.
''';

  static String? validateExtension(String path) {
    final lower = path.toLowerCase();
    for (final ext in supportedExtensions) {
      if (lower.endsWith(ext)) return null;
    }
    return 'Unsupported image format. Please choose a JPG, PNG, or WEBP photo.';
  }

  /// Validates that [imagePath] exists, is non-empty, <= 8 MB, and has a
  /// supported image extension. Returns the validated [File].
  static Future<File> validateImageFile(String imagePath) async {
    final extError = validateExtension(imagePath);
    if (extError != null) {
      throw FoodRecognitionException(extError);
    }

    final file = File(imagePath);
    if (!await file.exists()) {
      throw const FoodRecognitionException('Photo could not be found.');
    }

    final size = await file.length();
    if (size <= 0) {
      throw const FoodRecognitionException('Selected photo is empty.');
    }
    if (size > maxImageBytes) {
      throw const FoodRecognitionException(
        'Image is too large (maximum 6 MB). Please retake closer to the meal or choose a smaller photo.',
      );
    }
    return file;
  }

  static FoodRecognitionResult parseGeminiResponseJson(
    Map<String, dynamic> geminiJson, {
    String sourceLabel = '$geminiModelLabel (Free tier estimate)',
  }) {
    final candidates = geminiJson['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const FoodRecognitionException(
        'AI model returned no recognition candidates. Please try another photo or enter details manually.',
      );
    }
    final first = candidates.first;
    final parts = first is Map ? (first['content'] is Map ? first['content']['parts'] : null) : null;
    if (parts is! List) {
      throw const FoodRecognitionException(
        'AI model returned an empty response. Please retry or enter details manually.',
      );
    }
    final text = parts
        .whereType<Map>()
        .map((p) => p['text'] is String ? p['text'] as String : '')
        .join('')
        .trim();
    if (text.isEmpty) {
      throw const FoodRecognitionException(
        'AI model returned empty text. Please retry or enter details manually.',
      );
    }

    // Strip accidental markdown code fences if present.
    var cleaned = text;
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    final decoded = jsonDecode(cleaned);
    if (decoded is! Map<String, dynamic>) {
      throw const FoodRecognitionException(
        'AI model returned malformed JSON. Please retry or enter details manually.',
      );
    }
    final withSource = Map<String, dynamic>.from(decoded);
    withSource['source'] ??= sourceLabel;
    return FoodRecognitionResult.fromJson(withSource);
  }

  static Future<FoodRecognitionResult> analyzeImage(
    String imagePath, {
    String? idToken,
    String? endpointOverride,
    String? geminiApiKeyOverride,
  }) async {
    final file = await validateImageFile(imagePath);

    final endpoint = (endpointOverride ?? _endpoint).trim();
    final directKey = AppPreferencesController.sanitizeGeminiApiKey(
      geminiApiKeyOverride ?? _effectiveGeminiKey,
    );

    if (endpoint.isEmpty && directKey.isEmpty) {
      throw const FoodRecognitionException(
        'Add your free Google AI Studio Gemini API key in Settings → AI Food Scanner (no credit card or Blaze plan needed), or enter meal details manually.',
        isNotConfigured: true,
      );
    }

    final bytes = await file.readAsBytes();
    final base64Image = base64Encode(bytes);
    final mime = mimeTypeForPath(imagePath);

    // Prefer secure backend proxy when configured.
    if (endpoint.isNotEmpty) {
      return _analyzeViaBackend(
        endpoint: endpoint,
        idToken: idToken,
        base64Image: base64Image,
        mimeType: mime,
      );
    }

    return _analyzeViaGeminiDirect(
      apiKey: directKey,
      base64Image: base64Image,
      mimeType: mime,
    );
  }

  /// Safely extracts the human-readable error message from a Gemini API error
  /// JSON response without ever exposing the user's API key.
  static String? extractGeminiErrorMessage(
    String body, {
    String? secretToRedact,
  }) {
    String? extracted;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final err = decoded['error'];
        if (err is Map) {
          final status = err['status'] is String
              ? (err['status'] as String).trim()
              : '';
          final message = err['message'] is String
              ? (err['message'] as String).trim()
              : '';
          if (message.isNotEmpty) {
            extracted = status.isNotEmpty ? '$status: $message' : message;
          } else if (status.isNotEmpty) {
            extracted = status;
          }
        } else if (err is String && err.trim().isNotEmpty) {
          extracted = err.trim();
        }
      }
    } catch (_) {
      final plain = body.trim();
      if (plain.isNotEmpty && !plain.startsWith('<')) {
        extracted = plain;
      }
    }

    if (extracted == null || extracted.isEmpty) return null;
    var safe = extracted;
    if (secretToRedact != null && secretToRedact.trim().isNotEmpty) {
      safe = safe.replaceAll(secretToRedact.trim(), '[REDACTED]');
    }
    if (safe.length > 260) {
      safe = '${safe.substring(0, 260)}...';
    }
    return safe;
  }

  static void _logSafe(String message, {String? secretToRedact}) {
    var safe = message;
    if (secretToRedact != null && secretToRedact.trim().isNotEmpty) {
      safe = safe.replaceAll(secretToRedact.trim(), '[REDACTED]');
    }
    debugPrint('[FoodRecognition] $safe');
  }

  /// Builds the Gemini `v1beta` `generateContent` JSON request body using
  /// `inlineData`/base64 image input and structured JSON output.
  ///
  /// Omits deprecated sampling parameters (such as `temperature`) that are
  /// unsupported by `gemini-3.5-flash-lite`.
  static Map<String, dynamic> buildGeminiRequestPayload({
    required String base64Image,
    required String mimeType,
  }) {
    return {
      'systemInstruction': {
        'parts': [
          {'text': _geminiSystemPrompt},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {
              'text':
                  'Analyze this meal photo. Separate mixed dishes and side items individually, list visible ingredients, estimate grams, and return structured nutrition JSON.',
            },
            {
              'inlineData': {
                'mimeType': mimeType,
                'data': base64Image,
              },
            },
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
      },
    };
  }

  static Future<FoodRecognitionResult> _analyzeViaGeminiDirect({
    required String apiKey,
    required String base64Image,
    required String mimeType,
  }) async {
    final uri = Uri.parse(geminiGenerateUrl);
    final payload = jsonEncode(
      buildGeminiRequestPayload(
        base64Image: base64Image,
        mimeType: mimeType,
      ),
    );
    final payloadBytes = utf8.encode(payload);

    _logSafe(
      'POST $uri | keySource=$_geminiKeySource | keyLen=${apiKey.length} | mime=$mimeType | b64Len=${base64Image.length}',
    );

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set('x-goog-api-key', apiKey);
      request.contentLength = payloadBytes.length;
      request.add(payloadBytes);

      final response = await request.close().timeout(const Duration(seconds: 45));
      final body = await response.transform(utf8.decoder).join();

      final preview = body.length > 800 ? '${body.substring(0, 800)}...' : body;
      _logSafe(
        'HTTP ${response.statusCode} | response=$preview',
        secretToRedact: apiKey,
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final apiDetail = extractGeminiErrorMessage(
          body,
          secretToRedact: apiKey,
        );

        if (response.statusCode == 429) {
          throw FoodRecognitionException(
            apiDetail != null
                ? 'Free-tier Gemini API quota reached ($apiDetail). Wait a minute and retry, or enter meal details manually.'
                : 'Free-tier Gemini API quota reached. Please wait a minute and retry, or enter meal details manually.',
            statusCode: 429,
          );
        }

        if (response.statusCode == 404) {
          throw FoodRecognitionException(
            apiDetail != null
                ? 'Gemini API HTTP 404: $apiDetail (Model "$geminiModel" was not found or is unavailable for this API key in Google AI Studio. You can enter meal details manually below.)'
                : 'Gemini API HTTP 404: Model "$geminiModel" was not found or is unavailable for this API key in Google AI Studio. You can enter meal details manually below.',
            statusCode: 404,
          );
        }

        if (response.statusCode == 400 ||
            response.statusCode == 401 ||
            response.statusCode == 403) {
          if (apiDetail != null &&
              apiDetail.toLowerCase().contains('api key')) {
            throw FoodRecognitionException(
              'Invalid Gemini API key ($apiDetail). Check your key in Settings → AI Food Scanner.',
              statusCode: response.statusCode,
            );
          }
          throw FoodRecognitionException(
            apiDetail != null
                ? 'Gemini API HTTP ${response.statusCode}: $apiDetail'
                : 'Gemini API rejected the request (HTTP ${response.statusCode}). Check your key in Settings or enter meal details manually.',
            statusCode: response.statusCode,
          );
        }

        throw FoodRecognitionException(
          apiDetail != null
              ? 'Gemini API HTTP ${response.statusCode}: $apiDetail'
              : 'Gemini API returned HTTP ${response.statusCode}. Please try again or enter meal details manually.',
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const FoodRecognitionException(
          'Invalid JSON response from Gemini API.',
        );
      }
      return parseGeminiResponseJson(decoded);
    } on FoodRecognitionException {
      rethrow;
    } on FormatException catch (e) {
      throw FoodRecognitionException(
        'AI response could not be read: ${e.message}',
      );
    } on TimeoutException {
      throw const FoodRecognitionException(
        'Food analysis timed out. Please retry on a stronger connection or enter meal details manually.',
      );
    } on SocketException {
      throw const FoodRecognitionException(
        'No internet connection. Connect to the internet to analyze photos, or enter meal details manually.',
      );
    } catch (_) {
      throw const FoodRecognitionException(
        'Could not reach Gemini API. Check your internet connection or enter meal details manually.',
      );
    } finally {
      client.close(force: true);
    }
  }

  static Future<FoodRecognitionResult> _analyzeViaBackend({
    required String endpoint,
    required String? idToken,
    required String base64Image,
    required String mimeType,
  }) async {
    final uri = Uri.tryParse(endpoint);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FoodRecognitionException(
        'Food recognition endpoint must be a valid HTTPS URL.',
      );
    }

    if (idToken == null || idToken.trim().isEmpty) {
      throw const FoodRecognitionException(
        'Please sign in before using AI meal analysis.',
      );
    }

    final payload = jsonEncode({
      'imageBase64': base64Image,
      'mimeType': mimeType,
    });

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer ${idToken.trim()}',
      );
      request.write(payload);

      final response = await request.close().timeout(const Duration(seconds: 45));
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        String? serverError;
        try {
          final errJson = jsonDecode(body);
          if (errJson is Map && errJson['error'] is String) {
            serverError = (errJson['error'] as String).trim();
          }
        } catch (_) {}

        throw FoodRecognitionException(
          (serverError != null && serverError.isNotEmpty)
              ? serverError
              : 'Recognition service returned HTTP ${response.statusCode}. Please try again or enter details manually.',
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const FoodRecognitionException(
          'Invalid JSON response from recognition service.',
        );
      }

      return FoodRecognitionResult.fromJson(decoded);
    } on FoodRecognitionException {
      rethrow;
    } on FormatException catch (e) {
      throw FoodRecognitionException(
        'Recognition response could not be read: ${e.message}',
      );
    } on TimeoutException {
      throw const FoodRecognitionException(
        'Food analysis timed out. Please retry on a stronger connection or enter meal details manually.',
      );
    } on SocketException {
      throw const FoodRecognitionException(
        'No internet connection. Connect to the internet to analyze photos, or enter meal details manually.',
      );
    } catch (_) {
      throw const FoodRecognitionException(
        'Could not reach the food recognition service. Check your connection or enter meal details manually.',
      );
    } finally {
      client.close(force: true);
    }
  }

  static String mimeTypeForPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
