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
/// Specifically distinguishes steps & workouts written by Huawei Health / watch
/// from built-in iPhone step counts, while reporting all detected sources so
/// the user can verify Huawei Health sharing directly on device.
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

  /// Checks whether a HealthKit sample originates from the target watch source
  /// (defaults to Huawei Health, explicitly excluding built-in iPhone counters).
  static bool matchesWatchSource({
    required String sourceName,
    required String sourceId,
    required String preferredSource,
  }) {
    final name = sourceName.toLowerCase();
    final id = sourceId.toLowerCase();
    final pref = preferredSource.trim().toLowerCase();

    // Never treat the iPhone's own step counter as watch steps.
    final isApplePhone = id.startsWith('com.apple.health.') ||
        name == 'iphone' ||
        name.startsWith('iphone ');
    if (isApplePhone && (pref.isEmpty || pref == 'huawei')) {
      return false;
    }

    if (pref.isNotEmpty) {
      return name.contains(pref) || id.contains(pref);
    }

    return name.contains('huawei') ||
        id.contains('huawei') ||
        name.contains('watch') ||
        name.contains('hihonor');
  }

  static String _labelForWorkout(HealthWorkoutActivityType type) {
    switch (type) {
      case HealthWorkoutActivityType.BIKING:
        return 'Ciclismo / Bicicleta fija';
      case HealthWorkoutActivityType.RUNNING:
        return 'Correr';
      case HealthWorkoutActivityType.WALKING:
        return 'Caminata';
      case HealthWorkoutActivityType.TRADITIONAL_STRENGTH_TRAINING:
      case HealthWorkoutActivityType.FUNCTIONAL_STRENGTH_TRAINING:
        return 'Fuerza';
      case HealthWorkoutActivityType.HIGH_INTENSITY_INTERVAL_TRAINING:
        return 'HIIT';
      case HealthWorkoutActivityType.SWIMMING:
        return 'Natación';
      case HealthWorkoutActivityType.YOGA:
        return 'Yoga';
      case HealthWorkoutActivityType.ELLIPTICAL:
        return 'Elíptica';
      case HealthWorkoutActivityType.ROWING:
        return 'Remo';
      default:
        final raw = type.name.toLowerCase().replaceAll('_', ' ');
        return raw.isEmpty
            ? 'Entrenamiento'
            : '${raw[0].toUpperCase()}${raw.substring(1)}';
    }
  }

  /// Requests Apple Health read permissions and fetches the last [days] days.
  Future<HealthSyncResult> syncRecentDays({
    int days = 7,
    String preferredStepSource = 'huawei',
  }) async {
    if (!isSupportedOnCurrentPlatform) {
      return const HealthSyncResult(
        success: false,
        authorized: false,
        message:
            'Apple Health (HealthKit) está disponible al compilar en iOS desde Xcode.',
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
      final startOfWindow = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: days - 1));

      final rawPoints = await _health.getHealthDataFromTypes(
        types: _readTypes,
        startTime: startOfWindow,
        endTime: now,
      );
      final points = _health.removeDuplicates(rawPoints);

      final Map<String, _DayAccumulator> buckets = {};
      for (var i = 0; i < days; i++) {
        final day = startOfWindow.add(Duration(days: i));
        final key = formatDateKey(day);
        buckets[key] = _DayAccumulator(date: day);
      }

      // Total Apple Health steps (diagnostic reference, includes iPhone).
      for (final entry in buckets.entries) {
        final dayStart = entry.value.date;
        final dayEnd = dayStart.add(const Duration(days: 1)).isAfter(now)
            ? now
            : dayStart.add(const Duration(days: 1));
        try {
          entry.value.steps =
              await _health.getTotalStepsInInterval(dayStart, dayEnd);
        } catch (_) {
          // Fall back below if aggregate query fails.
        }
      }

      points.sort((a, b) => a.dateFrom.compareTo(b.dateFrom));
      final globalSources = <String>{};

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
            if (point.sourceName.isNotEmpty) {
              globalSources.add(point.sourceName);
              bucket.detectedSources.add(point.sourceName);
            }
            bucket.workoutsCount += 1;
            final mins = point.dateTo.difference(point.dateFrom).inMinutes;
            if (mins > 0) bucket.workoutMinutes += mins;

            // Prefer Huawei workouts for displayed label/source when multiple exist.
            final isPreferred = matchesWatchSource(
              sourceName: point.sourceName,
              sourceId: point.sourceId,
              preferredSource: preferredStepSource,
            );
            if (isPreferred || bucket.activityName == null) {
              final label = value is WorkoutHealthValue
                  ? _labelForWorkout(value.workoutActivityType)
                  : 'Entrenamiento';
              bucket.activityName = label;
              bucket.activitySource = point.sourceName;
            }
          case HealthDataType.STEPS:
            if (point.sourceName.isNotEmpty) {
              globalSources.add(point.sourceName);
              bucket.detectedSources.add(point.sourceName);
            }
            if (value is NumericHealthValue) {
              final n = value.numericValue.round();
              if (bucket.steps == 0) {
                bucket.fallbackSteps += n;
              }
              if (matchesWatchSource(
                sourceName: point.sourceName,
                sourceId: point.sourceId,
                preferredSource: preferredStepSource,
              )) {
                bucket.watchSteps += n;
                bucket.watchStepSource = point.sourceName;
              }
            }
          default:
            break;
        }
      }

      final syncedAt = DateTime.now();
      final sortedGlobalSources = globalSources.toList()..sort();

      final resultMetrics = buckets.entries.map((e) {
        final b = e.value;
        final totalSteps = b.steps > 0 ? b.steps : b.fallbackSteps;
        return BodyDailyMetric(
          dateKey: e.key,
          weightKg: b.weightKg,
          bodyFatPct: b.bodyFatPct,
          bmi: b.bmi,
          steps: totalSteps,
          watchSteps: b.watchSteps,
          watchStepSource: b.watchStepSource,
          caloriesConsumed: b.caloriesConsumed,
          caloriesBurned: b.caloriesBurned,
          workoutMinutes: b.workoutMinutes,
          workoutsCount: b.workoutsCount,
          activityName: b.activityName,
          activitySource: b.activitySource,
          detectedSources: (b.detectedSources.isNotEmpty
                  ? b.detectedSources.toList()
                  : sortedGlobalSources)
            ..sort(),
          source: 'apple_health',
          updatedAt: syncedAt,
        );
      }).toList()
        ..sort((a, b) => b.dateKey.compareTo(a.dateKey));

      final huaweiFound = sortedGlobalSources.any(
        (s) => s.toLowerCase().contains(preferredStepSource.toLowerCase()),
      );
      final sourcesNote = sortedGlobalSources.isEmpty
          ? 'No se encontraron fuentes de pasos/entrenos.'
          : huaweiFound
              ? 'Fuente detectada: ${sortedGlobalSources.join(", ")}.'
              : 'Fuentes detectadas: ${sortedGlobalSources.join(", ")} (no aparece "$preferredStepSource").';

      return HealthSyncResult(
        success: true,
        authorized: true,
        metrics: resultMetrics,
        message: 'Sincronizado con Apple Salud. $sourcesNote',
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
  int fallbackSteps = 0;
  int watchSteps = 0;
  String? watchStepSource;
  int caloriesConsumed = 0;
  int caloriesBurned = 0;
  int workoutMinutes = 0;
  int workoutsCount = 0;
  String? activityName;
  String? activitySource;
  final Set<String> detectedSources = {};
}
