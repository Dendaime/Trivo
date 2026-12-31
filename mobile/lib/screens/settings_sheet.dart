import 'package:material_ui/material_ui.dart';
import '../config/trivo_config.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';

/// Settings bottom sheet for adaptive Light/Dark/System theme, Cuerpo goals,
/// and streamlined cloud sync with Vercel (no manual URL entry required).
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
  late TextEditingController _tokenCtrl;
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
    _tokenCtrl = TextEditingController(text: s.vercelApiToken);
  }

  @override
  void dispose() {
    _stepsCtrl.dispose();
    _burnCtrl.dispose();
    _urlCtrl.dispose();
    _tokenCtrl.dispose();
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
        vercelApiToken: _tokenCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lastSynced = widget.controller.settings.lastSyncedAt;
    final hasEndpoint = _urlCtrl.text.trim().isNotEmpty;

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

            // Clean Cloud Sync card (no raw URL/token inputs shown by default)
            Text(
              'Cuenta en la nube (Vercel)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hasEndpoint
                  ? 'Conectado a tu backend en Vercel para respaldar tu histórico y leer metas de Fitia.'
                  : 'Trivo funciona 100% local. Una vez que despleguemos el backend en Vercel, vas a poder sincronizar desde acá con un solo toque.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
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
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: widget.controller.isSyncingCloud || !hasEndpoint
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
                      : (hasEndpoint
                          ? 'Sincronizar ahora'
                          : 'Sincronización lista para conectar'),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: TrivoColors.mindPrimary,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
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
                TextField(
                  controller: _tokenCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Clave de sesión (TRIVO_API_SECRET)',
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
