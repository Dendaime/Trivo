import 'package:material_ui/material_ui.dart';
import 'screens/root_shell.dart';
import 'state/trivo_controller.dart';
import 'theme/trivo_theme.dart';

class TrivoApp extends StatefulWidget {
  const TrivoApp({super.key, this.controller});

  final TrivoController? controller;

  @override
  State<TrivoApp> createState() => _TrivoAppState();
}

class _TrivoAppState extends State<TrivoApp> {
  late final TrivoController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TrivoController();
    _controller.initialize();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Trivo',
          debugShowCheckedModeBanner: false,
          theme: TrivoTheme.light(),
          darkTheme: TrivoTheme.dark(),
          themeMode: _controller.settings.themeMode,
          home: RootShell(controller: _controller),
        );
      },
    );
  }
}
