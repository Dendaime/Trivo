import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import '../models/body_metric.dart';

class HealthSyncResult {
  const HealthSyncResult({
    required this.success,
    required this.message,
    this.metrics = const [],
    this.authorized = false,
  });

  final bool success;
  final String message;
  final List<BodyDailyMetric> metrics;
  final bool authorized;
}

/// Reads biometric & activity metrics from Apple Health (HealthKit) on iOS.
/// Xiaomi Home / Zepp Life (smart scale) and Fitia (calories) sync into Apple Health,
/// so Trivo consolidates them cleanly through HealthKit without third-party scraping.
class HealthKitService {
  final Health _health = Health();
  bool _configured = false;

  static const List<HealthDataType> _readTypes = [
    HealthDataType.WEIGHT,
    HealthDataType.BODY_FAT_PERCENTAGE,
    HealthDataType.BODY_MASS_INDEX,
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.DIETARY_ENERGY_CONSUMED,
    HealthDataType.WORKOUT,
  ];

  bool get isSupportedOnCurrentPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  /// Requests Apple Health read permissions and fetches the last [days] days.
  Future<HealthSyncResult> syncRecentDays({int days = 7}) async {
    if (!isSupportedOnCurrentPlatform) {
      return const HealthSyncResult(
        success: false,
        authorized: false,
        message:
            'Apple Health (HealthKit) está disponible al compilar en iOS desde Xcode. Usá el registro manual o datos de ejemplo para probar en esta plataforma.',
      );
    }

    try {
      await _ensureConfigured();

      final permissions =
          List<HealthDataAccess>.filled(_readTypes.length, HealthDataAccess.READ);
      final authorized = await _health.requestAuthorization(
        _readTypes,
        permissions: permissions,
      );

      if (!authorized) {
        return const HealthSyncResult(
          success: false,
          authorized: false,
          message:
              'No se otorgaron permisos de Apple Salud. Podés habilitarlos en Ajustes > Salud > Acceso a datos > Trivo.',
        );
      }

      final now = DateTime.now();
      final startOfWindow =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: days - 1));

      final rawPoints = await _health.getHealthDataFromTypes(
        types: _readTypes,
        startTime: startOfWindow,
        endTime: now,
      );
      final points = _health.removeDuplicates(rawPoints);

      // Prepare daily buckets for the last `days` days.
      final Map<String, _DayAccumulator> buckets = {};
      for (var i = 0; i < days; i++) {
        final day = startOfWindow.add(Duration(days: i));
        final key = formatDateKey(day);
        buckets[key] = _DayAccumulator(date: day);
      }

      // Fetch exact native step totals per day (more accurate than summing raw intervals).
      for (final entry in buckets.entries) {
        final dayStart = entry.value.date;
        final dayEnd = dayStart.add(const Duration(days: 1)).isAfter(now)
            ? now
            : dayStart.add(const Duration(days: 1));
        try {
          entry.value.steps =
              await _health.getTotalStepsInInterval(dayStart, dayEnd);
        } catch (_) {
          // Fall back to step points below if aggregate query fails.
        }
      }

      // Sort chronologically so the latest weight/fat/BMI sample of each day wins.
      points.sort((a, b) => a.dateFrom.compareTo(b.dateFrom));

      for (final point in points) {
        final key = formatDateKey(point.dateFrom);
        final bucket = buckets[key];
        if (bucket == null) continue;

        final value = point.value;
        switch (point.type) {
          case HealthDataType.WEIGHT:
            if (value is NumericHealthValue) {
              bucket.weightKg = value.numericValue.toDouble();
            }
          case HealthDataType.BODY_FAT_PERCENTAGE:
            if (value is NumericHealthValue) {
              final rawFat = value.numericValue.toDouble();
              // HealthKit may express percentages as 0..1 or 0..100 depending on plugin unit.
              bucket.bodyFatPct = rawFat <= 1.0 ? rawFat * 100.0 : rawFat;
            }
          case HealthDataType.BODY_MASS_INDEX:
            if (value is NumericHealthValue) {
              bucket.bmi = value.numericValue.toDouble();
            }
          case HealthDataType.ACTIVE_ENERGY_BURNED:
            if (value is NumericHealthValue) {
              bucket.caloriesBurned += value.numericValue.round();
            }
          case HealthDataType.DIETARY_ENERGY_CONSUMED:
            if (value is NumericHealthValue) {
              bucket.caloriesConsumed += value.numericValue.round();
            }
          case HealthDataType.WORKOUT:
            bucket.workoutsCount += 1;
            final mins = point.dateTo.difference(point.dateFrom).inMinutes;
            if (mins > 0) bucket.workoutMinutes += mins;
          case HealthDataType.STEPS:
            if (bucket.steps == 0 && value is NumericHealthValue) {
              bucket.steps += value.numericValue.round();
            }
          default:
            break;
        }
      }

      final syncedAt = DateTime.now();
      final resultMetrics = buckets.entries
          .map(
            (e) => BodyDailyMetric(
              dateKey: e.key,
              weightKg: e.value.weightKg,
              bodyFatPct: e.value.bodyFatPct,
              bmi: e.value.bmi,
              steps: e.value.steps,
              caloriesConsumed: e.value.caloriesConsumed,
              caloriesBurned: e.value.caloriesBurned,
              workoutMinutes: e.value.workoutMinutes,
              workoutsCount: e.value.workoutsCount,
              source: 'apple_health',
              updatedAt: syncedAt,
            ),
          )
          .where((m) => m.hasAnyData)
          .toList()
        ..sort((a, b) => b.dateKey.compareTo(a.dateKey));

      return HealthSyncResult(
        success: true,
        authorized: true,
        metrics: resultMetrics,
        message: resultMetrics.isEmpty
            ? 'Conectado a Apple Salud. Aún no hay registros nuevos en los últimos $days días.'
            : 'Sincronizado con Apple Salud (${resultMetrics.length} días actualizados).',
      );
    } catch (e) {
      return HealthSyncResult(
        success: false,
        authorized: false,
        message: 'Error al leer Apple Salud: $e',
      );
    }
  }

  static String formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

class _DayAccumulator {
  _DayAccumulator({required this.date});

  final DateTime date;
  double? weightKg;
  double? bodyFatPct;
  double? bmi;
  int steps = 0;
  int caloriesConsumed = 0;
  int caloriesBurned = 0;
  int workoutMinutes = 0;
  int workoutsCount = 0;
}
