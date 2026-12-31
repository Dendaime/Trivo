import 'package:material_ui/material_ui.dart';

/// User preferences and optional Vercel REST sync settings.
class TrivoSettings {
  const TrivoSettings({
    this.themeMode = ThemeMode.system,
    this.dailyStepGoal = 8000,
    this.dailyBurnGoal = 450,
    this.vercelApiUrl = '',
    this.vercelApiToken = '',
    this.lastSyncedAt,
    this.demoBodyDataEnabled = false,
  });

  final ThemeMode themeMode;
  final int dailyStepGoal;
  final int dailyBurnGoal;
  final String vercelApiUrl;
  final String vercelApiToken;
  final DateTime? lastSyncedAt;
  final bool demoBodyDataEnabled;

  bool get hasVercelConfigured => vercelApiUrl.trim().isNotEmpty;

  TrivoSettings copyWith({
    ThemeMode? themeMode,
    int? dailyStepGoal,
    int? dailyBurnGoal,
    String? vercelApiUrl,
    String? vercelApiToken,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
    bool? demoBodyDataEnabled,
  }) {
    return TrivoSettings(
      themeMode: themeMode ?? this.themeMode,
      dailyStepGoal: dailyStepGoal ?? this.dailyStepGoal,
      dailyBurnGoal: dailyBurnGoal ?? this.dailyBurnGoal,
      vercelApiUrl: vercelApiUrl ?? this.vercelApiUrl,
      vercelApiToken: vercelApiToken ?? this.vercelApiToken,
      lastSyncedAt:
          clearLastSyncedAt ? null : (lastSyncedAt ?? this.lastSyncedAt),
      demoBodyDataEnabled: demoBodyDataEnabled ?? this.demoBodyDataEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'theme_mode': themeMode.name,
        'daily_step_goal': dailyStepGoal,
        'daily_burn_goal': dailyBurnGoal,
        'vercel_api_url': vercelApiUrl,
        'vercel_api_token': vercelApiToken,
        'last_synced_at': lastSyncedAt?.toUtc().toIso8601String(),
        'demo_body_data_enabled': demoBodyDataEnabled,
      };

  factory TrivoSettings.fromJson(Map<String, dynamic> json) {
    final modeName = json['theme_mode'] as String?;
    final mode = ThemeMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => ThemeMode.system,
    );
    return TrivoSettings(
      themeMode: mode,
      dailyStepGoal: (json['daily_step_goal'] as num?)?.toInt() ?? 8000,
      dailyBurnGoal: (json['daily_burn_goal'] as num?)?.toInt() ?? 450,
      vercelApiUrl: (json['vercel_api_url'] as String?) ?? '',
      vercelApiToken: (json['vercel_api_token'] as String?) ?? '',
      lastSyncedAt:
          DateTime.tryParse((json['last_synced_at'] as String?) ?? ''),
      demoBodyDataEnabled: (json['demo_body_data_enabled'] as bool?) ?? false,
    );
  }
}
