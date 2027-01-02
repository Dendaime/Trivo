import 'package:material_ui/material_ui.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';
import '../widgets/medal_celebration_dialog.dart';
import 'body_screen.dart';
import 'metrics_screen.dart';
import 'mind_screen.dart';
import 'settings_sheet.dart';
import 'spirit_screen.dart';
import 'today_screen.dart';

/// Main adaptive shell holding the Trivo header brand mark and 5-tab navigation:
/// Hoy (0), Cuerpo (1), Mente (2), Espíritu (3), Métricas (4).
/// Also observes app lifecycle and displays Silver/Gold medal celebrations.
class RootShell extends StatefulWidget {
  const RootShell({super.key, required this.controller});

  final TrivoController controller;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> with WidgetsBindingObserver {
  int _index = 0;
  bool _showingMedal = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPendingMedal());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final inForeground = state == AppLifecycleState.resumed;
    widget.controller.setAppInForeground(inForeground);
    if (inForeground) {
      _checkPendingMedal();
      if (widget.controller.isHealthKitSupported &&
          !widget.controller.isSyncingHealth) {
        widget.controller.syncAppleHealth();
      }
    }
  }

  void _onControllerChanged() {
    _checkPendingMedal();
  }

  void _checkPendingMedal() {
    if (!mounted || _showingMedal) return;
    final event = widget.controller.pendingMedalCelebration;
    if (event == null) return;

    widget.controller.consumePendingMedalCelebration();
    _showingMedal = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _showingMedal = false;
        return;
      }
      await MedalCelebrationDialog.show(
        context,
        isGold: event.isGold,
        dateKey: event.dateKey,
      );
      _showingMedal = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final pages = [
      TodayScreen(
        controller: widget.controller,
        onNavigateTab: (i) => setState(() => _index = i),
      ),
      BodyScreen(controller: widget.controller),
      MindScreen(controller: widget.controller),
      SpiritScreen(controller: widget.controller),
      MetricsScreen(controller: widget.controller),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Image.asset(
              'assets/images/trivo_mark.png',
              width: 30,
              height: 30,
              filterQuality: FilterQuality.high,
            ),
            const SizedBox(width: 9),
            ShaderMask(
              shaderCallback: (bounds) => (isDark
                      ? TrivoColors.chromeGradientDark
                      : const LinearGradient(
                          colors: [Color(0xFF1E293B), Color(0xFF475569)],
                        ))
                  .createShader(bounds),
              child: const Text(
                'trivo',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (widget.controller.settings.hasVercelConfigured)
            IconButton(
              tooltip: 'Sincronizar con Vercel',
              onPressed: widget.controller.isSyncingCloud
                  ? null
                  : () async {
                      final res = await widget.controller.syncWithVercel();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(res.message)),
                        );
                      }
                    },
              icon: widget.controller.isSyncingCloud
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_done_outlined),
            ),
          IconButton(
            tooltip: 'Ajustes',
            onPressed: () {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => SettingsSheet(controller: widget.controller),
              );
            },
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: widget.controller.isLoading
            ? const Center(child: CircularProgressIndicator())
            : IndexedStack(
                index: _index,
                children: pages,
              ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: theme.dividerColor,
              width: 0.8,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.wb_sunny_outlined),
              selectedIcon: Icon(Icons.wb_sunny_rounded),
              label: 'Hoy',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_outline_rounded),
              selectedIcon: Icon(
                Icons.favorite_rounded,
                color: TrivoColors.bodyPrimary,
              ),
              label: 'Cuerpo',
            ),
            NavigationDestination(
              icon: Icon(Icons.bolt_outlined),
              selectedIcon: Icon(
                Icons.bolt_rounded,
                color: TrivoColors.mindPrimary,
              ),
              label: 'Mente',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(
                Icons.auto_awesome_rounded,
                color: TrivoColors.spiritPrimary,
              ),
              label: 'Espíritu',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(
                Icons.insights_rounded,
                color: Color(0xFF8B5CF6),
              ),
              label: 'Métricas',
            ),
          ],
        ),
      ),
    );
  }
}
