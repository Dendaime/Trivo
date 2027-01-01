import 'package:material_ui/material_ui.dart';

/// User preferences, categories, notification reminders, Google Sign-In profile,
/// and Vercel sync settings.
class TrivoSettings {
  const TrivoSettings({
    this.themeMode = ThemeMode.system,
    this.dailyStepGoal = 11000,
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
  final String vercelApiUrl;
  final String vercelApiToken;
  final String userEmail;
  final String userName;
  final String userPhotoUrl;
  final DateTime? lastSyncedAt;

  bool get hasVercelConfigured => vercelApiUrl.trim().isNotEmpty;
  bool get isSignedIn =>
      userEmail.trim().isNotEmpty && vercelApiToken.trim().isNotEmpty;

  TrivoSettings copyWith({
    ThemeMode? themeMode,
    int? dailyStepGoal,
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

  factory TrivoSettings.fromJson(Map<String, dynamic> json) {
    final modeName = json['theme_mode'] as String?;
    final mode = ThemeMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => ThemeMode.system,
    );
    return TrivoSettings(
      themeMode: mode,
      dailyStepGoal: (json['daily_step_goal'] as num?)?.toInt() ?? 11000,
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
