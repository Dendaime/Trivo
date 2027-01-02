import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import '../models/body_metric.dart';

class HealthSyncResult {
  const HealthSyncResult({
    required this.success,
    required this.message,
    this.metrics = const [],
    this.authorized = false,
    this.todaySourceBreakdown = const {},
  });

  final bool success;
  final String message;
  final List<BodyDailyMetric> metrics;
  final bool authorized;

  /// Map of `"sourceName" -> steps` observed today (diagnostic).
  final Map<String, int> todaySourceBreakdown;
}

/// Reads biometric & activity metrics from Apple Health (HealthKit) on iOS.
/// Specifically extracts steps & workouts written by Huawei Health / watch
/// strictly excluding built-in iPhone step counts.
class HealthKitService {
  final Health _health = Health();
  bool _configured = false;

  static const List<HealthDataType> _stepTypes = [
    HealthDataType.STEPS,
  ];

  static const List<HealthDataType> _otherTypes = [
    HealthDataType.WEIGHT,
    HealthDataType.BODY_FAT_PERCENTAGE,
    HealthDataType.BODY_MASS_INDEX,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.DIETARY_ENERGY_CONSUMED,
    HealthDataType.WORKOUT,
  ];

  static const List<HealthDataType> _readTypes = [
    ..._stepTypes,
    ..._otherTypes,
  ];

  bool get isSupportedOnCurrentPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  /// Normalizes strings for resilient matching across Spanish/English source names.
  static String _norm(String value) => value.trim().toLowerCase();

  /// Returns true when the HealthKit sample comes from the iPhone itself
  /// rather than an external watch/companion app like Huawei Health.
  static bool isIPhoneSource({
    required String sourceName,
    required String sourceId,
  }) {
    final name = _norm(sourceName);
    final id = _norm(sourceId);
    if (name.contains('huawei') ||
        id.contains('huawei') ||
        name.contains('hihonor') ||
        id.contains('honor')) {
      return false;
    }
    return id.startsWith('com.apple.health.') ||
        name == 'iphone' ||
        name.startsWith('iphone ') ||
        name.contains('iphone de ');
  }

  /// Checks whether a HealthKit sample originates from the target watch source
  /// (defaults to Huawei Health, explicitly excluding built-in iPhone counters).
  static bool matchesWatchSource({
    required String sourceName,
    required String sourceId,
    required String preferredSource,
  }) {
    if (isIPhoneSource(sourceName: sourceName, sourceId: sourceId)) {
      return false;
    }

    final name = _norm(sourceName);
    final id = _norm(sourceId);
    final pref = _norm(preferredSource);

    // If preferred source accidentally references iPhone, still reject iPhone
    // and match Huawei Health / watch sources only.
    final effectivePref =
        pref.isEmpty || pref.contains('iphone') ? 'huawei' : pref;

    if (name.contains(effectivePref) || id.contains(effectivePref)) {
      return true;
    }

    // Resilient fallback when Huawei Health exposes localized / device names.
    if (effectivePref.contains('huawei')) {
      return name.contains('huawei') ||
          id.contains('huawei') ||
          name.contains('salud de huawei') ||
          name.contains('hihonor') ||
          id.contains('hihonor') ||
          name.contains('honor') ||
          name.contains('gt ');
    }

    return false;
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

  /// Sums step samples strictly from a single source while deduplicating exact
  /// retries and avoiding cross-source dropping (e.g., iPhone vs Huawei Health).
  static int _sumSingleSourceSteps(List<HealthDataPoint> samples) {
    if (samples.isEmpty) return 0;

    // Deduplicate identical intervals from the same source, keeping max value.
    final byInterval = <String, _StepInterval>{};
    for (final p in samples) {
      final value = p.value;
      if (value is! NumericHealthValue) continue;
      final n = value.numericValue.round();
      if (n <= 0) continue;

      final fromMs = p.dateFrom.toUtc().millisecondsSinceEpoch;
      final toMs = p.dateTo.toUtc().millisecondsSinceEpoch;
      final key = '$fromMs-$toMs';
      final existing = byInterval[key];
      if (existing == null || n > existing.steps) {
        byInterval[key] = _StepInterval(
          fromMs: fromMs,
          toMs: toMs,
          steps: n,
        );
      }
    }

    if (byInterval.isEmpty) return 0;

    final intervals = byInterval.values.toList()
      ..sort((a, b) {
        final c = a.fromMs.compareTo(b.fromMs);
        if (c != 0) return c;
        return b.toMs.compareTo(a.toMs);
      });

    // If a source wrote a huge summary span (e.g. >= 10h) that completely covers
    // smaller samples, prefer the summary rather than double counting.
    final accepted = <_StepInterval>[];
    for (final item in intervals) {
      final contained = accepted.any(
        (prev) => item.fromMs >= prev.fromMs && item.toMs <= prev.toMs,
      );
      if (!contained) {
        accepted.add(item);
      }
    }

    return accepted.fold<int>(0, (sum, item) => sum + item.steps);
  }

  /// Requests Apple Health read permissions and fetches the last [days] days.
  /// Queries STEPS per-day independently so cross-source deduplication or errors
  /// in other HealthKit types can never zero out Huawei watch steps.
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

      final permissions = List<HealthDataAccess>.filled(
        _readTypes.length,
        HealthDataAccess.READ,
      );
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
      final todayStart = DateTime(now.year, now.month, now.day);
      final startOfWindow = todayStart.subtract(Duration(days: days - 1));
      final todayKey = formatDateKey(todayStart);

      final Map<String, _DayAccumulator> buckets = {};
      for (var i = 0; i < days; i++) {
        final day = startOfWindow.add(Duration(days: i));
        final key = formatDateKey(day);
        buckets[key] = _DayAccumulator(date: day);
      }

      final globalSources = <String>{};
      final todaySourceBreakdown = <String, int>{};

      // 1. Query STEPS independently per day (avoids plugin caps & cross-source drops).
      for (final entry in buckets.entries) {
        final dayStart = entry.value.date;
        final nextDay = dayStart.add(const Duration(days: 1));
        final dayEnd = nextDay.isAfter(now) ? now : nextDay;

        try {
          entry.value.steps =
              await _health.getTotalStepsInInterval(dayStart, dayEnd);
        } catch (_) {
          // Diagnostic aggregate only.
        }

        try {
          final dayStepSamples = await _health.getHealthDataFromTypes(
            types: _stepTypes,
            startTime: dayStart,
            endTime: dayEnd,
          );

          // Group raw samples strictly by sourceName so iPhone samples NEVER
          // shadow or deduplicate Huawei Health samples.
          final bySource = <String, List<HealthDataPoint>>{};
          final sourceIdsByName = <String, String>{};
          for (final p in dayStepSamples) {
            final srcName = p.sourceName.trim().isNotEmpty
                ? p.sourceName.trim()
                : (p.sourceId.trim().isNotEmpty ? p.sourceId.trim() : 'Desconocida');
            bySource.putIfAbsent(srcName, () => []).add(p);
            sourceIdsByName.putIfAbsent(srcName, () => p.sourceId.trim());
            globalSources.add(srcName);
            entry.value.detectedSources.add(srcName);
          }

          int fallbackTotal = 0;
          int matchedWatchTotal = 0;
          String? matchedWatchSource;

          for (final srcEntry in bySource.entries) {
            final srcName = srcEntry.key;
            final srcId = sourceIdsByName[srcName] ?? '';
            final srcSteps = _sumSingleSourceSteps(srcEntry.value);
            if (srcSteps <= 0) continue;

            if (srcSteps > fallbackTotal) {
              fallbackTotal = srcSteps;
            }

            if (entry.key == todayKey) {
              todaySourceBreakdown[srcName] = srcSteps;
            }

            if (matchesWatchSource(
              sourceName: srcName,
              sourceId: srcId,
              preferredSource: preferredStepSource,
            )) {
              // Keep the highest single watch source count (avoids double-counting
              // if both "Salud de Huawei" and a watch alias report the same day).
              if (srcSteps > matchedWatchTotal) {
                matchedWatchTotal = srcSteps;
                matchedWatchSource = srcName;
              }
            }
          }

          entry.value.fallbackSteps = fallbackTotal;
          entry.value.watchSteps = matchedWatchTotal;
          entry.value.watchStepSource = matchedWatchSource;
          if (entry.value.steps == 0 && fallbackTotal > 0) {
            entry.value.steps = fallbackTotal;
          }
        } catch (_) {
          // Keep going for other days.
        }
      }

      // 2. Query workouts & body metrics separately so any failure cannot block STEPS.
      try {
        final rawOther = await _health.getHealthDataFromTypes(
          types: _otherTypes,
          startTime: startOfWindow,
          endTime: now,
        );
        final otherPoints = _health.removeDuplicates(rawOther)
          ..sort((a, b) => a.dateFrom.compareTo(b.dateFrom));

        for (final point in otherPoints) {
          final key = formatDateKey(point.dateFrom.toLocal());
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
            default:
              break;
          }
        }
      } catch (_) {
        // Non-fatal: steps were already collected independently.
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

      final breakdownText = todaySourceBreakdown.isEmpty
          ? (sortedGlobalSources.isEmpty
              ? 'No se encontraron fuentes de pasos hoy.'
              : 'Fuentes detectadas: ${sortedGlobalSources.join(", ")}.')
          : todaySourceBreakdown.entries
              .map((e) => '${e.key}: ${e.value}')
              .join(' · ');

      return HealthSyncResult(
        success: true,
        authorized: true,
        metrics: resultMetrics,
        todaySourceBreakdown: todaySourceBreakdown,
        message: 'Apple Salud sincronizado. $breakdownText',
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

class _StepInterval {
  const _StepInterval({
    required this.fromMs,
    required this.toMs,
    required this.steps,
  });

  final int fromMs;
  final int toMs;
  final int steps;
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
