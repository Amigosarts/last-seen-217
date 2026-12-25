import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../apps/gallery_app.dart';
import '../apps/loop_app.dart';
import '../apps/notes_app.dart';
import '../apps/recorder_app.dart';
import '../apps/settings_app.dart';
import '../apps/tunes_app.dart';
import 'home_screen.dart';
import 'lock_screen.dart';
import 'pebble_app_id.dart';
import 'phone_state.dart';
import 'title_screen.dart';

/// Route names for the shell navigation stack.
abstract final class PebbleRoutes {
  static const String title = '/';
  static const String lock = '/lock';
  static const String home = '/home';
  static const String loop = '/app/loop';
  static const String gallery = '/app/gallery';
  static const String recorder = '/app/recorder';
  static const String tunes = '/app/tunes';
  static const String notes = '/app/notes';
  static const String settings = '/app/settings';

  static String forApp(PebbleAppId appId) => switch (appId) {
        PebbleAppId.loop => loop,
        PebbleAppId.gallery => gallery,
        PebbleAppId.recorder => recorder,
        PebbleAppId.tunes => tunes,
        PebbleAppId.notes => notes,
        PebbleAppId.settings => settings,
      };
}

Route<void> _calmRoute(RouteSettings settings, Widget child) {
  return PageRouteBuilder<void>(
    settings: settings,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, animation, secondaryAnimation) => child,
    transitionsBuilder: (context, animation, secondaryAnimation, page) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(curved),
          child: page,
        ),
      );
    },
  );
}

Route<void> onGeneratePebbleRoute(RouteSettings settings) {
  return switch (settings.name) {
    PebbleRoutes.title => _calmRoute(
        settings,
        Builder(
          builder: (context) => TitleScreen(
            onEnterPhone: () =>
                Navigator.of(context).pushNamed(PebbleRoutes.lock),
          ),
        ),
      ),
    PebbleRoutes.lock => _calmRoute(
        settings,
        Builder(
          builder: (context) => LockScreen(
            onUnlock: () =>
                Navigator.of(context).pushNamed(PebbleRoutes.home),
          ),
        ),
      ),
    PebbleRoutes.home => _calmRoute(
        settings,
        Consumer(
          builder: (context, ref, _) => HomeScreen(
            badgedApps: ref.watch(phoneStateProvider).badgedApps,
            onOpenApp: (appId) {
              ref.read(phoneStateProvider.notifier).clearAppBadge(appId);
              Navigator.of(context).pushNamed(PebbleRoutes.forApp(appId));
            },
            onLockPhone: () => Navigator.of(context).maybePop(),
          ),
        ),
      ),
    PebbleRoutes.loop => _calmRoute(settings, const LoopAppScreen()),
    PebbleRoutes.gallery => _calmRoute(settings, const GalleryAppScreen()),
    PebbleRoutes.recorder => _calmRoute(settings, const RecorderAppScreen()),
    PebbleRoutes.tunes => _calmRoute(settings, const TunesAppScreen()),
    PebbleRoutes.notes => _calmRoute(settings, const NotesAppScreen()),
    PebbleRoutes.settings => _calmRoute(
        settings,
        Builder(
          builder: (context) => SettingsAppScreen(
            onOpenChapters: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ),
      ),
    _ => _calmRoute(
        settings,
        Builder(
          builder: (context) => TitleScreen(
            onEnterPhone: () =>
                Navigator.of(context).pushNamed(PebbleRoutes.lock),
          ),
        ),
      ),
  };
}
