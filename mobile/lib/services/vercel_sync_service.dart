import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/body_metric.dart';
import '../models/mind_goal.dart';
import '../models/spirit_item.dart';

class VercelSyncPayload {
  const VercelSyncPayload({
    required this.bodyMetrics,
    required this.mindGoals,
    required this.mindLogs,
    required this.spiritItems,
    required this.spiritLogs,
  });

  final List<BodyDailyMetric> bodyMetrics;
  final List<MindDailyGoal> mindGoals;
  final List<MindGoalLog> mindLogs;
  final List<SpiritItem> spiritItems;
  final List<SpiritGoalLog> spiritLogs;

  Map<String, dynamic> toJson() => {
        'body_daily_metrics': bodyMetrics.map((e) => e.toJson()).toList(),
        'mind_daily_goals': mindGoals.map((e) => e.toJson()).toList(),
        'mind_goal_logs': mindLogs.map((e) => e.toJson()).toList(),
        'spirit_items': spiritItems.map((e) => e.toJson()).toList(),
        'spirit_goal_logs': spiritLogs.map((e) => e.toJson()).toList(),
      };

  factory VercelSyncPayload.fromJson(Map<String, dynamic> json) {
    return VercelSyncPayload(
      bodyMetrics: ((json['body_daily_metrics'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(BodyDailyMetric.fromJson)
          .toList(),
      mindGoals: ((json['mind_daily_goals'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MindDailyGoal.fromJson)
          .toList(),
      mindLogs: ((json['mind_goal_logs'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MindGoalLog.fromJson)
          .toList(),
      spiritItems: ((json['spirit_items'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(SpiritItem.fromJson)
          .toList(),
      spiritLogs: ((json['spirit_goal_logs'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(SpiritGoalLog.fromJson)
          .toList(),
    );
  }
}

class VercelSyncResult {
  const VercelSyncResult({
    required this.success,
    required this.message,
    this.mergedPayload,
  });

  final bool success;
  final String message;
  final VercelSyncPayload? mergedPayload;
}

/// REST client for Trivo's Vercel Serverless API + Postgres/Neon backend.
class VercelSyncService {
  VercelSyncService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Uri _buildUri(String baseUrl, String path) {
    final cleaned = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$cleaned$path');
  }

  Map<String, String> _headers(String token) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${token.trim()}';
    }
    return headers;
  }

  Future<VercelSyncResult> testConnection({
    required String baseUrl,
    required String token,
  }) async {
    if (baseUrl.trim().isEmpty) {
      return const VercelSyncResult(
        success: false,
        message: 'Ingresá la URL de tu despliegue en Vercel (ej. https://trivo-api.vercel.app).',
      );
    }
    try {
      final response = await _client
          .get(_buildUri(baseUrl, '/api/health'), headers: _headers(token))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return const VercelSyncResult(
          success: true,
          message: 'Conexión exitosa con el backend de Trivo en Vercel.',
        );
      }
      return VercelSyncResult(
        success: false,
        message: 'Vercel respondió HTTP ${response.statusCode}. Revisá la URL o el token.',
      );
    } catch (e) {
      return VercelSyncResult(
        success: false,
        message: 'No se pudo conectar con Vercel: $e',
      );
    }
  }

  /// Pushes local offline-first records to `/api/sync` and receives the
  /// authoritative merged cloud snapshot from Postgres/Neon.
  Future<VercelSyncResult> syncAll({
    required String baseUrl,
    required String token,
    required VercelSyncPayload payload,
  }) async {
    if (baseUrl.trim().isEmpty) {
      return const VercelSyncResult(
        success: false,
        message: 'Configurá primero tu URL de Vercel en Ajustes.',
      );
    }

    try {
      final response = await _client
          .post(
            _buildUri(baseUrl, '/api/sync'),
            headers: _headers(token),
            body: jsonEncode(payload.toJson()),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final data = (decoded['data'] as Map<String, dynamic>?) ?? decoded;
        return VercelSyncResult(
          success: true,
          message: 'Sincronización con Vercel completada.',
          mergedPayload: VercelSyncPayload.fromJson(data),
        );
      }

      if (response.statusCode == 401) {
        return const VercelSyncResult(
          success: false,
          message: 'Token inválido (401). Verificá TRIVO_API_SECRET en Ajustes.',
        );
      }

      return VercelSyncResult(
        success: false,
        message: 'Error al sincronizar (HTTP ${response.statusCode}).',
      );
    } catch (e) {
      return VercelSyncResult(
        success: false,
        message: 'Error de red al sincronizar con Vercel: $e',
      );
    }
  }

  /// Fetches read-only daily Fitia nutrition summary (calorie goal, consumed, macros)
  /// via `/api/fitia/summary?date=YYYY-MM-DD`.
  Future<FitiaSummaryResult> fetchFitiaSummary({
    required String baseUrl,
    required String token,
    required String dateKey,
  }) async {
    if (baseUrl.trim().isEmpty) {
      return const FitiaSummaryResult(
        success: false,
        message:
            'Configurá tu URL de Vercel en Ajustes para sincronizar macros desde Fitia.',
      );
    }

    try {
      final response = await _client
          .get(
            _buildUri(baseUrl, '/api/fitia/summary?date=$dateKey'),
            headers: _headers(token),
          )
          .timeout(const Duration(seconds: 12));

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = (decoded['data'] as Map<String, dynamic>?) ?? decoded;
        return FitiaSummaryResult(
          success: true,
          message: 'Macros sincronizados desde Fitia.',
          caloriesConsumed: (data['calories_consumed'] as num?)?.toInt() ?? 0,
          caloriesGoal: (data['calories_goal'] as num?)?.toInt(),
          proteinG: (data['protein_g'] as num?)?.toDouble(),
          proteinGoalG: (data['protein_goal_g'] as num?)?.toDouble(),
          carbsG: (data['carbs_g'] as num?)?.toDouble(),
          carbsGoalG: (data['carbs_goal_g'] as num?)?.toDouble(),
          fatG: (data['fat_g'] as num?)?.toDouble(),
          fatGoalG: (data['fat_goal_g'] as num?)?.toDouble(),
          nutritionSource: (data['nutrition_source'] as String?) ?? 'fitia',
        );
      }

      final errorMsg = (decoded['error'] as String?) ??
          'Fitia respondió HTTP ${response.statusCode}.';
      return FitiaSummaryResult(success: false, message: errorMsg);
    } catch (e) {
      return FitiaSummaryResult(
        success: false,
        message: 'No se pudo consultar Fitia vía Vercel: $e',
      );
    }
  }

  /// Exchanges a Google Sign-In ID token for a signed Trivo session token
  /// via `POST /api/auth/google` on Vercel.
  Future<GoogleAuthResult> authenticateWithGoogle({
    required String baseUrl,
    required String idToken,
  }) async {
    if (baseUrl.trim().isEmpty) {
      return const GoogleAuthResult(
        success: false,
        message:
            'El backend en Vercel todavía no está configurado en esta compilación.',
      );
    }

    try {
      final response = await _client
          .post(
            _buildUri(baseUrl, '/api/auth/google'),
            headers: _headers(''),
            body: jsonEncode({'id_token': idToken}),
          )
          .timeout(const Duration(seconds: 12));

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final user = (decoded['user'] as Map<String, dynamic>?) ?? {};
        return GoogleAuthResult(
          success: true,
          message: 'Sesión iniciada con Google.',
          sessionToken: (decoded['token'] as String?) ?? '',
          email: (user['email'] as String?) ?? '',
          name: (user['name'] as String?) ?? '',
          photoUrl: (user['picture_url'] as String?) ?? '',
        );
      }

      return GoogleAuthResult(
        success: false,
        message: (decoded['error'] as String?) ??
            'Error al autenticar con Google (HTTP ${response.statusCode}).',
      );
    } catch (e) {
      return GoogleAuthResult(
        success: false,
        message: 'No se pudo iniciar sesión en Vercel: $e',
      );
    }
  }
}

class GoogleAuthResult {
  const GoogleAuthResult({
    required this.success,
    required this.message,
    this.sessionToken = '',
    this.email = '',
    this.name = '',
    this.photoUrl = '',
  });

  final bool success;
  final String message;
  final String sessionToken;
  final String email;
  final String name;
  final String photoUrl;
}

class FitiaSummaryResult {
  const FitiaSummaryResult({
    required this.success,
    required this.message,
    this.caloriesConsumed = 0,
    this.caloriesGoal,
    this.proteinG,
    this.proteinGoalG,
    this.carbsG,
    this.carbsGoalG,
    this.fatG,
    this.fatGoalG,
    this.nutritionSource = 'fitia',
  });

  final bool success;
  final String message;
  final int caloriesConsumed;
  final int? caloriesGoal;
  final double? proteinG;
  final double? proteinGoalG;
  final double? carbsG;
  final double? carbsGoalG;
  final double? fatG;
  final double? fatGoalG;
  final String nutritionSource;
}
