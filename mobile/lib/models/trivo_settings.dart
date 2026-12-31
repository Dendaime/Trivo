import 'package:material_ui/material_ui.dart';

/// User preferences, Google Sign-In profile, and Vercel sync settings.
class TrivoSettings {
  const TrivoSettings({
    this.themeMode = ThemeMode.system,
    this.dailyStepGoal = 8000,
    this.dailyBurnGoal = 450,
    this.vercelApiUrl = '',
    this.vercelApiToken = '',
    this.userEmail = '',
    this.userName = '',
    this.userPhotoUrl = '',
    this.lastSyncedAt,
    this.demoBodyDataEnabled = false,
  });

  final ThemeMode themeMode;
  final int dailyStepGoal;
  final int dailyBurnGoal;
  final String vercelApiUrl;
  final String vercelApiToken;
  final String userEmail;
  final String userName;
  final String userPhotoUrl;
  final DateTime? lastSyncedAt;
  final bool demoBodyDataEnabled;

  bool get hasVercelConfigured => vercelApiUrl.trim().isNotEmpty;
  bool get isSignedIn =>
      userEmail.trim().isNotEmpty && vercelApiToken.trim().isNotEmpty;

  TrivoSettings copyWith({
    ThemeMode? themeMode,
    int? dailyStepGoal,
    int? dailyBurnGoal,
    String? vercelApiUrl,
    String? vercelApiToken,
    String? userEmail,
    String? userName,
    String? userPhotoUrl,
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
      userEmail: userEmail ?? this.userEmail,
      userName: userName ?? this.userName,
      userPhotoUrl: userPhotoUrl ?? this.userPhotoUrl,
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
        'user_email': userEmail,
        'user_name': userName,
        'user_photo_url': userPhotoUrl,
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
      userEmail: (json['user_email'] as String?) ?? '',
      userName: (json['user_name'] as String?) ?? '',
      userPhotoUrl: (json['user_photo_url'] as String?) ?? '',
      lastSyncedAt:
          DateTime.tryParse((json['last_synced_at'] as String?) ?? ''),
      demoBodyDataEnabled: (json['demo_body_data_enabled'] as bool?) ?? false,
    );
  }
}
