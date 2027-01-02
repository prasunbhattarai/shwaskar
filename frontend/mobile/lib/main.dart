import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';

import 'app_controller.dart';
import 'data/api_client.dart';
import 'data/local_store.dart';
import 'router.dart';
import 'screens/lock_screen.dart';
import 'screens/session_ended_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/app_backdrop.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final folder = await getApplicationSupportDirectory();
  final store = LocalStore(File('${folder.path}/preferences.json'));
  final controller = AppController(
    api: ApiClient(store: store),
    store: store,
  );
  await controller.start();
  runApp(ShwaskarApp(controller: controller));
}

class ShwaskarApp extends StatefulWidget {
  const ShwaskarApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<ShwaskarApp> createState() => _ShwaskarAppState();
}

class _ShwaskarAppState extends State<ShwaskarApp> with WidgetsBindingObserver {
  late final GoRouter _router = buildRouter(widget.controller);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) widget.controller.appPaused();
    if (state == AppLifecycleState.resumed) widget.controller.appResumed();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: widget.controller,
      child: MaterialApp.router(
        title: 'Shwaskar',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        routerConfig: _router,
        builder: (context, child) => ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) => Stack(
            children: [
              child!,
              if (widget.controller.sessionEnd != null)
                const Positioned.fill(
                  child: AppBackdrop(child: SessionEndedScreen()),
                ),
              if (widget.controller.locked)
                const Positioned.fill(child: AppBackdrop(child: LockScreen())),
            ],
          ),
        ),
      ),
    );
  }
}
