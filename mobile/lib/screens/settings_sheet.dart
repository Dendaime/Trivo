import 'package:material_ui/material_ui.dart';
import '../config/trivo_config.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';

/// Settings bottom sheet for adaptive Light/Dark/System theme, Cuerpo goals,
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
  late TextEditingController _burnCtrl;
  late TextEditingController _urlCtrl;
  String? _feedback;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final s = widget.controller.settings;
    _themeMode = s.themeMode;
    _stepsCtrl = TextEditingController(text: '${s.dailyStepGoal}');
    _burnCtrl = TextEditingController(text: '${s.dailyBurnGoal}');
    _urlCtrl = TextEditingController(
      text: s.vercelApiUrl.isNotEmpty ? s.vercelApiUrl : TrivoConfig.apiBaseUrl,
    );
  }

  @override
  void dispose() {
    _stepsCtrl.dispose();
    _burnCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final current = widget.controller.settings;
    await widget.controller.updateSettings(
      current.copyWith(
        themeMode: _themeMode,
        dailyStepGoal:
            int.tryParse(_stepsCtrl.text.trim()) ?? current.dailyStepGoal,
        dailyBurnGoal:
            int.tryParse(_burnCtrl.text.trim()) ?? current.dailyBurnGoal,
        vercelApiUrl: _urlCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.controller.settings;
    final lastSynced = s.lastSyncedAt;
    final isSignedIn = s.isSignedIn;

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

            // Appearance selector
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
            const SizedBox(height: 18),

            // Cuerpo daily goals
            Text(
              'Objetivos diarios de Cuerpo',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _stepsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Meta de pasos',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _burnCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Meta kcal activas',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Google Sign-In + Vercel Cloud Sync
            Text(
              'Cuenta en la nube (Vercel)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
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
                    color: TrivoColors.spiritPrimary.withValues(alpha: 0.30),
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
                            s.userName.isNotEmpty ? s.userName : 'Cuenta Google',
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
                Text(
                  'Última sincronización: ${lastSynced.toLocal().toString().substring(0, 16)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: TrivoColors.spiritPrimary,
                    fontWeight: FontWeight.w600,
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
                          final res = await widget.controller.syncWithVercel();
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
                          final res = await widget.controller.signInWithGoogle(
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
            const SizedBox(height: 6),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: Text(
                'Configuración avanzada',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  fontWeight: FontWeight.w600,
                ),
              ),
              children: [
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
