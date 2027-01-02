import 'package:material_ui/material_ui.dart';
import '../config/trivo_config.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';

/// Settings bottom sheet for adaptive Light/Dark/System theme, Cuerpo goals,
/// predefined categories (Mente & Espíritu), local notification reminders,
/// and Google Sign-In authentication against the Trivo Vercel backend.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key, required this.controller});

  final TrivoController controller;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late ThemeMode _themeMode;
  late TextEditingController _stepsCtrl;
  late TextEditingController _urlCtrl;
  late TextEditingController _newCategoryCtrl;
  int _categoryTab = 0; // 0 = Mente, 1 = Espíritu
  String? _feedback;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final s = widget.controller.settings;
    _themeMode = s.themeMode;
    _stepsCtrl = TextEditingController(text: '${s.dailyStepGoal}');
    _urlCtrl = TextEditingController(
      text: s.vercelApiUrl.isNotEmpty ? s.vercelApiUrl : TrivoConfig.apiBaseUrl,
    );
    _newCategoryCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _stepsCtrl.dispose();
    _urlCtrl.dispose();
    _newCategoryCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final current = widget.controller.settings;
    await widget.controller.updateSettings(
      current.copyWith(
        themeMode: _themeMode,
        dailyStepGoal:
            int.tryParse(_stepsCtrl.text.trim()) ?? current.dailyStepGoal,
        vercelApiUrl: _urlCtrl.text.trim(),
      ),
    );
  }

  Future<void> _addCategory() async {
    final value = _newCategoryCtrl.text.trim();
    if (value.isEmpty) return;
    if (_categoryTab == 0) {
      await widget.controller.addMindCategory(value);
    } else {
      await widget.controller.addSpiritCategory(value);
    }
    _newCategoryCtrl.clear();
    if (mounted) setState(() {});
  }

  Future<void> _toggleReminder({
    required bool isMind,
    required bool enabled,
  }) async {
    if (enabled) {
      final granted = await widget.controller.requestNotificationPermissions();
      if (!granted && mounted && widget.controller.areNotificationsSupported) {
        setState(() {
          _feedback =
              'Activá las notificaciones de Trivo en Ajustes del iPhone.';
        });
        return;
      }
    }
    final s = widget.controller.settings;
    await widget.controller.updateSettings(
      isMind
          ? s.copyWith(mindRemindersEnabled: enabled)
          : s.copyWith(spiritRemindersEnabled: enabled),
    );
    if (mounted) setState(() {});
  }

  Future<void> _addReminderTime({required bool isMind}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: isMind ? 20 : 21, minute: 0),
    );
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    final s = widget.controller.settings;
    final list = List<String>.from(
      isMind ? s.mindReminderTimes : s.spiritReminderTimes,
    );
    if (!list.contains(formatted)) {
      list.add(formatted);
      list.sort();
      await widget.controller.updateSettings(
        isMind
            ? s.copyWith(mindReminderTimes: list)
            : s.copyWith(spiritReminderTimes: list),
      );
      if (mounted) setState(() {});
    }
  }

  Future<void> _removeReminderTime({
    required bool isMind,
    required String time,
  }) async {
    final s = widget.controller.settings;
    final list = List<String>.from(
      isMind ? s.mindReminderTimes : s.spiritReminderTimes,
    )..remove(time);
    await widget.controller.updateSettings(
      isMind
          ? s.copyWith(
              mindReminderTimes: list,
              mindRemindersEnabled:
                  list.isEmpty ? false : s.mindRemindersEnabled,
            )
          : s.copyWith(
              spiritReminderTimes: list,
              spiritRemindersEnabled:
                  list.isEmpty ? false : s.spiritRemindersEnabled,
            ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.controller.settings;
    final lastSynced = s.lastSyncedAt;
    final isSignedIn = s.isSignedIn;
    final currentCategories =
        _categoryTab == 0 ? s.mindCategories : s.spiritCategories;
    final catAccent = _categoryTab == 0
        ? TrivoColors.mindPrimary
        : TrivoColors.spiritPrimary;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset(
                  'assets/images/trivo_mark.png',
                  width: 30,
                  height: 30,
                ),
                const SizedBox(width: 10),
                Text(
                  'Ajustes de Trivo',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // 1. Appearance selector
            Text(
              'Apariencia',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_rounded, size: 17),
                    label: Text('Sistema'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_rounded, size: 17),
                    label: Text('Claro'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_rounded, size: 17),
                    label: Text('Oscuro'),
                  ),
                ],
                selected: {_themeMode},
                showSelectedIcon: false,
                onSelectionChanged: (v) async {
                  setState(() => _themeMode = v.first);
                  await _saveSettings();
                },
              ),
            ),
            const SizedBox(height: 20),

            // 2. Cuerpo daily goals
            Text(
              'Objetivos diarios de Cuerpo',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _stepsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Meta de pasos',
              ),
            ),
            const SizedBox(height: 16),

            // Preferred Apple Health sources (moved from Cuerpo)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Fuentes preferidas de Apple Salud',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final res = await widget.controller.syncAppleHealth();
                    if (!mounted) return;
                    setState(() {});
                    messenger.showSnackBar(
                      SnackBar(content: Text(res.message)),
                    );
                  },
                  icon: const Icon(Icons.sync_rounded, size: 16),
                  label: const Text('Detectar'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Elegí la fuente que corresponde a tu reloj (filtro actual: "${s.preferredStepSource}").',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 8),
            if (widget.controller.todayBodyMetric.detectedSources.isEmpty)
              Text(
                'Tocá "Detectar" para leer las fuentes registradas hoy en Apple Salud.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.56),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: widget.controller.todayBodyMetric.detectedSources
                    .map((src) {
                  final selected = src.toLowerCase().contains(
                        s.preferredStepSource.toLowerCase(),
                      );
                  return ChoiceChip(
                    label: Text(src),
                    selected: selected,
                    onSelected: (_) async {
                      await widget.controller.setPreferredStepSource(src);
                      if (mounted) setState(() {});
                    },
                  );
                }).toList(),
              ),
            const SizedBox(height: 20),

            // 3. Predefined Categories Manager (Mente & Espíritu)
            Text(
              'Categorías predefinidas',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Mente')),
                  ButtonSegment(value: 1, label: Text('Espíritu')),
                ],
                selected: {_categoryTab},
                showSelectedIcon: false,
                onSelectionChanged: (v) =>
                    setState(() => _categoryTab = v.first),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: currentCategories.map((cat) {
                final canDelete = currentCategories.length > 1;
                return InputChip(
                  label: Text(cat),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: catAccent,
                  ),
                  side: BorderSide(color: catAccent.withValues(alpha: 0.4)),
                  deleteIconColor: catAccent,
                  onDeleted: canDelete
                      ? () async {
                          if (_categoryTab == 0) {
                            await widget.controller.removeMindCategory(cat);
                          } else {
                            await widget.controller.removeSpiritCategory(cat);
                          }
                          if (mounted) setState(() {});
                        }
                      : null,
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newCategoryCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText:
                          'Nueva categoría (${_categoryTab == 0 ? 'Mente' : 'Espíritu'})',
                    ),
                    onSubmitted: (_) => _addCategory(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addCategory,
                  style: IconButton.styleFrom(
                    backgroundColor: catAccent,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 4. Smart Notification Reminders (Mente & Espíritu)
            Text(
              'Recordatorios diarios',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Te avisamos a la hora elegida solo si todavía no registraste nada en ese día.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 10),
            _ReminderCard(
              title: 'Mente',
              color: TrivoColors.mindPrimary,
              enabled: s.mindRemindersEnabled,
              times: s.mindReminderTimes,
              onToggle: (v) => _toggleReminder(isMind: true, enabled: v),
              onAddTime: () => _addReminderTime(isMind: true),
              onRemoveTime: (t) => _removeReminderTime(isMind: true, time: t),
            ),
            const SizedBox(height: 10),
            _ReminderCard(
              title: 'Espíritu',
              color: TrivoColors.spiritPrimary,
              enabled: s.spiritRemindersEnabled,
              times: s.spiritReminderTimes,
              onToggle: (v) => _toggleReminder(isMind: false, enabled: v),
              onAddTime: () => _addReminderTime(isMind: false),
              onRemoveTime: (t) => _removeReminderTime(isMind: false, time: t),
            ),
            const SizedBox(height: 20),

            // 5. Configuración avanzada (incluye Cuenta en la nube / Vercel)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 10, bottom: 8),
              title: Text(
                'Configuración avanzada',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Cuenta en la nube (Vercel)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (isSignedIn) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: TrivoColors.spiritPrimary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color:
                            TrivoColors.spiritPrimary.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor:
                              TrivoColors.mindPrimary.withValues(alpha: 0.2),
                          backgroundImage: s.userPhotoUrl.isNotEmpty
                              ? NetworkImage(s.userPhotoUrl)
                              : null,
                          child: s.userPhotoUrl.isEmpty
                              ? const Icon(Icons.person_rounded)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.userName.isNotEmpty
                                    ? s.userName
                                    : 'Cuenta Google',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                s.userEmail,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await widget.controller.signOutGoogle();
                            if (mounted) {
                              setState(() => _feedback = 'Sesión cerrada.');
                            }
                          },
                          child: const Text('Salir'),
                        ),
                      ],
                    ),
                  ),
                  if (lastSynced != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Última sincronización: ${lastSynced.toLocal().toString().substring(0, 16)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: TrivoColors.spiritPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: widget.controller.isSyncingCloud
                          ? null
                          : () async {
                              await _saveSettings();
                              final res =
                                  await widget.controller.syncWithVercel();
                              if (mounted) {
                                setState(() => _feedback = res.message);
                              }
                            },
                      icon: const Icon(Icons.cloud_sync_rounded, size: 18),
                      label: Text(
                        widget.controller.isSyncingCloud
                            ? 'Sincronizando...'
                            : 'Sincronizar ahora',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: TrivoColors.mindPrimary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ] else ...[
                  Text(
                    'Iniciá sesión con tu cuenta de Google para respaldar tu histórico en Vercel y sincronizar tus metas.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: widget.controller.isSyncingCloud
                          ? null
                          : () async {
                              await _saveSettings();
                              final res =
                                  await widget.controller.signInWithGoogle(
                                overrideBaseUrl: _urlCtrl.text.trim(),
                              );
                              if (mounted) {
                                setState(() => _feedback = res.message);
                              }
                            },
                      icon: widget.controller.isSyncingCloud
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.login_rounded, size: 19),
                      label: Text(
                        widget.controller.isSyncingCloud
                            ? 'Iniciando sesión...'
                            : 'Continuar con Google',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: TrivoColors.mindPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: _urlCtrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Endpoint de Vercel (opcional)',
                    hintText: 'https://trivo-api.vercel.app',
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    onPressed: _testing
                        ? null
                        : () async {
                            setState(() {
                              _testing = true;
                              _feedback = null;
                            });
                            await _saveSettings();
                            final res =
                                await widget.controller.testVercelConnection();
                            if (mounted) {
                              setState(() {
                                _testing = false;
                                _feedback = res.message;
                              });
                            }
                          },
                    child: Text(_testing ? 'Probando...' : 'Probar conexión'),
                  ),
                ),
              ],
            ),
            if (_feedback != null) ...[
              const SizedBox(height: 8),
              Text(
                _feedback!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: TrivoColors.mindPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  await _saveSettings();
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: const Text('Guardar y cerrar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.title,
    required this.color,
    required this.enabled,
    required this.times,
    required this.onToggle,
    required this.onAddTime,
    required this.onRemoveTime,
  });

  final String title;
  final Color color;
  final bool enabled;
  final List<String> times;
  final ValueChanged<bool> onToggle;
  final VoidCallback onAddTime;
  final ValueChanged<String> onRemoveTime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notifications_active_outlined, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Recordatorio · $title',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Switch.adaptive(
                value: enabled,
                activeTrackColor: color,
                onChanged: onToggle,
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ...times.map(
                  (t) => InputChip(
                    avatar: Icon(Icons.schedule_rounded, size: 15, color: color),
                    label: Text(
                      t,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    deleteIconColor: color,
                    onDeleted: () => onRemoveTime(t),
                  ),
                ),
                ActionChip(
                  avatar: Icon(Icons.add_alarm_rounded, size: 16, color: color),
                  label: const Text('Agregar hora'),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                  onPressed: onAddTime,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
