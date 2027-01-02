import 'package:material_ui/material_ui.dart';

/// User preferences, categories, notification reminders, Google Sign-In profile,
/// and Vercel sync settings.
class TrivoSettings {
  const TrivoSettings({
    this.themeMode = ThemeMode.system,
    this.dailyStepGoal = 11000,
    this.stepGoalByDate = const {},
    this.dailyBurnGoal = 450,
    this.preferredStepSource = 'huawei',
    this.mindCategories = defaultMindCategories,
    this.spiritCategories = defaultSpiritCategories,
    this.mindRemindersEnabled = false,
    this.mindReminderTimes = const ['20:00'],
    this.spiritRemindersEnabled = false,
    this.spiritReminderTimes = const ['21:00'],
    this.lastAwardedSilverDateKey = '',
    this.lastAwardedGoldDateKey = '',
    this.targetWeightKg,
    this.weightCheckupDateKey,
    this.vercelApiUrl = '',
    this.vercelApiToken = '',
    this.userEmail = '',
    this.userName = '',
    this.userPhotoUrl = '',
    this.lastSyncedAt,
  });

  static const List<String> defaultMindCategories = [
    'General',
    'Enfoque',
    'Aprendizaje',
    'Organización',
  ];

  static const List<String> defaultSpiritCategories = [
    'General',
    'Descanso',
    'Creatividad',
    'Bienestar',
  ];

  final ThemeMode themeMode;
  final int dailyStepGoal;

  /// Effective-date history for step goals (e.g. {'0000-01-01': 11000, '2027-01-02': 9000})
  /// so updating the step goal only affects that day forward, never retroactively.
  final Map<String, int> stepGoalByDate;
  final int dailyBurnGoal;
  final String preferredStepSource;
  final List<String> mindCategories;
  final List<String> spiritCategories;
  final bool mindRemindersEnabled;
  final List<String> mindReminderTimes;
  final bool spiritRemindersEnabled;
  final List<String> spiritReminderTimes;
  final String lastAwardedSilverDateKey;
  final String lastAwardedGoldDateKey;
  final double? targetWeightKg;

  /// Format: YYYY-MM-DD in local device timezone.
  final String? weightCheckupDateKey;
  final String vercelApiUrl;
  final String vercelApiToken;
  final String userEmail;
  final String userName;
  final String userPhotoUrl;
  final DateTime? lastSyncedAt;

  /// Returns the step goal that was active on [dateKey] (YYYY-MM-DD).
  int stepGoalForDate(String dateKey) {
    if (stepGoalByDate.isEmpty) return dailyStepGoal;
    String? bestKey;
    for (final key in stepGoalByDate.keys) {
      if (key.compareTo(dateKey) <= 0) {
        if (bestKey == null || key.compareTo(bestKey) > 0) {
          bestKey = key;
        }
      }
    }
    if (bestKey != null) return stepGoalByDate[bestKey]!;
    return dailyStepGoal;
  }

  bool get hasVercelConfigured => vercelApiUrl.trim().isNotEmpty;
  bool get isSignedIn =>
      userEmail.trim().isNotEmpty && vercelApiToken.trim().isNotEmpty;

  TrivoSettings copyWith({
    ThemeMode? themeMode,
    int? dailyStepGoal,
    Map<String, int>? stepGoalByDate,
    int? dailyBurnGoal,
    String? preferredStepSource,
    List<String>? mindCategories,
    List<String>? spiritCategories,
    bool? mindRemindersEnabled,
    List<String>? mindReminderTimes,
    bool? spiritRemindersEnabled,
    List<String>? spiritReminderTimes,
    String? lastAwardedSilverDateKey,
    String? lastAwardedGoldDateKey,
    double? targetWeightKg,
    bool clearTargetWeight = false,
    String? weightCheckupDateKey,
    bool clearWeightCheckupDate = false,
    String? vercelApiUrl,
    String? vercelApiToken,
    String? userEmail,
    String? userName,
    String? userPhotoUrl,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
  }) {
    return TrivoSettings(
      themeMode: themeMode ?? this.themeMode,
      dailyStepGoal: dailyStepGoal ?? this.dailyStepGoal,
      stepGoalByDate: stepGoalByDate ?? this.stepGoalByDate,
      dailyBurnGoal: dailyBurnGoal ?? this.dailyBurnGoal,
      preferredStepSource: preferredStepSource ?? this.preferredStepSource,
      mindCategories: mindCategories ?? this.mindCategories,
      spiritCategories: spiritCategories ?? this.spiritCategories,
      mindRemindersEnabled: mindRemindersEnabled ?? this.mindRemindersEnabled,
      mindReminderTimes: mindReminderTimes ?? this.mindReminderTimes,
      spiritRemindersEnabled:
          spiritRemindersEnabled ?? this.spiritRemindersEnabled,
      spiritReminderTimes: spiritReminderTimes ?? this.spiritReminderTimes,
      lastAwardedSilverDateKey:
          lastAwardedSilverDateKey ?? this.lastAwardedSilverDateKey,
      lastAwardedGoldDateKey:
          lastAwardedGoldDateKey ?? this.lastAwardedGoldDateKey,
      targetWeightKg:
          clearTargetWeight ? null : (targetWeightKg ?? this.targetWeightKg),
      weightCheckupDateKey: clearWeightCheckupDate
          ? null
          : (weightCheckupDateKey ?? this.weightCheckupDateKey),
      vercelApiUrl: vercelApiUrl ?? this.vercelApiUrl,
      vercelApiToken: vercelApiToken ?? this.vercelApiToken,
      userEmail: userEmail ?? this.userEmail,
      userName: userName ?? this.userName,
      userPhotoUrl: userPhotoUrl ?? this.userPhotoUrl,
      lastSyncedAt:
          clearLastSyncedAt ? null : (lastSyncedAt ?? this.lastSyncedAt),
    );
  }

  Map<String, dynamic> toJson() => {
        'theme_mode': themeMode.name,
        'daily_step_goal': dailyStepGoal,
        'step_goal_by_date': stepGoalByDate,
        'daily_burn_goal': dailyBurnGoal,
        'preferred_step_source': preferredStepSource,
        'mind_categories': mindCategories,
        'spirit_categories': spiritCategories,
        'mind_reminders_enabled': mindRemindersEnabled,
        'mind_reminder_times': mindReminderTimes,
        'spirit_reminders_enabled': spiritRemindersEnabled,
        'spirit_reminder_times': spiritReminderTimes,
        'last_awarded_silver_date': lastAwardedSilverDateKey,
        'last_awarded_gold_date': lastAwardedGoldDateKey,
        'target_weight_kg': targetWeightKg,
        'weight_checkup_date_key': weightCheckupDateKey,
        'vercel_api_url': vercelApiUrl,
        'vercel_api_token': vercelApiToken,
        'user_email': userEmail,
        'user_name': userName,
        'user_photo_url': userPhotoUrl,
        'last_synced_at': lastSyncedAt?.toUtc().toIso8601String(),
      };

  static List<String> _parseStringList(dynamic raw, List<String> fallback) {
    if (raw is List) {
      final parsed = raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parsed.isNotEmpty) return parsed;
    }
    return List.of(fallback);
  }

  static Map<String, int> _parseIntMap(dynamic raw) {
    if (raw is Map) {
      final result = <String, int>{};
      raw.forEach((k, v) {
        if (v is num) {
          result[k.toString()] = v.toInt();
        }
      });
      return result;
    }
    return const {};
  }

  factory TrivoSettings.fromJson(Map<String, dynamic> json) {
    final modeName = json['theme_mode'] as String?;
    final mode = ThemeMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => ThemeMode.system,
    );
    final rawCheckup = (json['weight_checkup_date_key'] as String?)?.trim();
    return TrivoSettings(
      themeMode: mode,
      dailyStepGoal: (json['daily_step_goal'] as num?)?.toInt() ?? 11000,
      stepGoalByDate: _parseIntMap(json['step_goal_by_date']),
      dailyBurnGoal: (json['daily_burn_goal'] as num?)?.toInt() ?? 450,
      preferredStepSource:
          (json['preferred_step_source'] as String?) ?? 'huawei',
      mindCategories: _parseStringList(
        json['mind_categories'],
        defaultMindCategories,
      ),
      spiritCategories: _parseStringList(
        json['spirit_categories'],
        defaultSpiritCategories,
      ),
      mindRemindersEnabled:
          (json['mind_reminders_enabled'] as bool?) ?? false,
      mindReminderTimes: _parseStringList(
        json['mind_reminder_times'],
        const ['20:00'],
      ),
      spiritRemindersEnabled:
          (json['spirit_reminders_enabled'] as bool?) ?? false,
      spiritReminderTimes: _parseStringList(
        json['spirit_reminder_times'],
        const ['21:00'],
      ),
      lastAwardedSilverDateKey:
          (json['last_awarded_silver_date'] as String?) ?? '',
      lastAwardedGoldDateKey:
          (json['last_awarded_gold_date'] as String?) ?? '',
      targetWeightKg: (json['target_weight_kg'] as num?)?.toDouble(),
      weightCheckupDateKey:
          (rawCheckup != null && rawCheckup.isNotEmpty) ? rawCheckup : null,
      vercelApiUrl: (json['vercel_api_url'] as String?) ?? '',
      vercelApiToken: (json['vercel_api_token'] as String?) ?? '',
      userEmail: (json['user_email'] as String?) ?? '',
      userName: (json['user_name'] as String?) ?? '',
      userPhotoUrl: (json['user_photo_url'] as String?) ?? '',
      lastSyncedAt:
          DateTime.tryParse((json['last_synced_at'] as String?) ?? ''),
    );
  }
}
