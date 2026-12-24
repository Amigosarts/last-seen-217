import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_config.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'apps/loop/loop_controller.dart';
import 'apps/loop/loop_save_paths.dart';
import 'engine/engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait-only and edge-to-edge display (GAME_SPEC.md Section 7).
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ),
  );

  // Connect SaveStore to app-private storage (zero runtime permissions).
  // Kept in a separate file for the debug test story so restarting it never
  // clears real story progress.
  SaveStore? testSaveStore;
  if (kDebugMode) {
    try {
      testSaveStore = await openTestStorySaveStore();
    } catch (_) {
      testSaveStore = null;
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        if (testSaveStore != null)
          loopEngineConfigProvider.overrideWithValue(
            LoopEngineConfig(
              saveStore: testSaveStore,
              autoResumeTestStory: true,
            ),
          ),
      ],
      child: const LastSeenApp(),
    ),
  );
}

class LastSeenApp extends ConsumerStatefulWidget {
  const LastSeenApp({super.key});

  @override
  ConsumerState<LastSeenApp> createState() => _LastSeenAppState();
}

class _LastSeenAppState extends ConsumerState<LastSeenApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final config = ref.read(loopEngineConfigProvider);
      if (kDebugMode && config.autoResumeTestStory && config.saveStore != null) {
        ref.read(loopControllerProvider.notifier).resumeSavedTestStoryIfPresent();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appDisplayName,
      debugShowCheckedModeBanner: false,
      theme: buildPebbleTheme(),
      initialRoute: PebbleRoutes.title,
      onGenerateRoute: onGeneratePebbleRoute,
    );
  }
}
