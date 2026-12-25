import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen/app/home_screen.dart';
import 'package:last_seen/app/lock_screen.dart';
import 'package:last_seen/app/phone_state.dart';
import 'package:last_seen/app/theme.dart';
import 'package:last_seen/app/title_screen.dart';
import 'package:last_seen/apps/gallery_app.dart';
import 'package:last_seen/apps/loop/loop_controller.dart';
import 'package:last_seen/apps/loop_app.dart';
import 'package:last_seen/apps/notes_app.dart';
import 'package:last_seen/apps/recorder_app.dart';
import 'package:last_seen/apps/settings_app.dart';
import 'package:last_seen/apps/tunes_app.dart';
import 'package:last_seen/engine/engine.dart';
import 'package:material_ui/material_ui.dart';

const bool _renderScreenshots =
    bool.fromEnvironment('RENDER_SCREENSHOTS', defaultValue: false);

Future<void> _loadFonts() async {
  final nunitoLoader = FontLoader('Nunito')
    ..addFont(_loadBytes('assets/fonts/Nunito-Regular.ttf'))
    ..addFont(_loadBytes('assets/fonts/Nunito-Medium.ttf'))
    ..addFont(_loadBytes('assets/fonts/Nunito-SemiBold.ttf'))
    ..addFont(_loadBytes('assets/fonts/Nunito-Bold.ttf'));
  await nunitoLoader.load();

  final candidates = <String>[
    if (Platform.environment['FLUTTER_ROOT'] != null)
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '${File(Platform.resolvedExecutable).parent.parent.parent.parent.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    'C:/Users/irsha/develop/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];
  for (final path in candidates) {
    final materialFont = File(path);
    if (await materialFont.exists()) {
      final iconsLoader = FontLoader('MaterialIcons')
        ..addFont(_loadBytes(materialFont.path));
      await iconsLoader.load();
      break;
    }
  }
}

Future<ByteData> _loadBytes(String path) async {
  final bytes = await File(path).readAsBytes();
  return ByteData.view(bytes.buffer);
}

Future<void> _capture(
  WidgetTester tester, {
  required String name,
  required Size size,
  required Widget child,
}) async {
  final key = GlobalKey();
  tester.view.devicePixelRatio = 2.0;
  tester.view.physicalSize = Size(size.width * 2, size.height * 2);

  await tester.pumpWidget(
    ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          padding: const EdgeInsets.only(top: 28, bottom: 16),
          viewPadding: const EdgeInsets.only(top: 28, bottom: 16),
        ),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildPebbleTheme(),
          home: RepaintBoundary(
            key: key,
            child: child,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('test/screenshots/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(byteData!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets(
    'render main Pebble OS screens at small and large phone sizes',
    (tester) async {
      await tester.runAsync(_loadFonts);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sizes = <String, Size>{
        'small_360x640': const Size(360, 640),
        'large_412x915': const Size(412, 915),
      };

      for (final entry in sizes.entries) {
        final suffix = entry.key;
        final size = entry.value;

        await _capture(
          tester,
          name: 'title_$suffix',
          size: size,
          child: TitleScreen(onEnterPhone: () {}),
        );
        await _capture(
          tester,
          name: 'lock_$suffix',
          size: size,
          child: LockScreen(onUnlock: () {}),
        );
        await _capture(
          tester,
          name: 'home_$suffix',
          size: size,
          child: HomeScreen(
            onOpenApp: (_) {},
            onLockPhone: () {},
          ),
        );
      }

      await _capture(
        tester,
        name: 'loop_small_360x640',
        size: const Size(360, 640),
        child: const LoopAppScreen(),
      );
      await _capture(
        tester,
        name: 'settings_large_412x915',
        size: const Size(412, 915),
        child: SettingsAppScreen(onOpenChapters: () {}),
      );

      // Render Loop chat list & active chat screens at 360x640 and 412x915.
      final storyJson = jsonDecode(
        File('assets/story/test_story.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final catalog = ItemCatalog.fromJson(
        jsonDecode(File('assets/story/items.json').readAsStringSync())
            as Map<String, dynamic>,
      );

      for (final entry in sizes.entries) {
        final suffix = entry.key;
        final size = entry.value;
        final clock = FakeEngineClock();
        final container = ProviderContainer(
          overrides: [
            loopEngineConfigProvider.overrideWithValue(
              LoopEngineConfig(clock: clock, onHaptic: () {}),
            ),
          ],
        );
        final controller = container.read(loopControllerProvider.notifier);
        controller.loadStoryChapter(storyJson: storyJson, catalog: catalog);
        clock.elapse(const Duration(milliseconds: 3350));
        controller.syncNow();

        await _captureWithContainer(
          tester,
          container: container,
          name: 'loop_list_$suffix',
          size: size,
          child: const LoopAppScreen(),
        );

        controller.openChat('nina');
        await _captureWithContainer(
          tester,
          container: container,
          name: 'loop_chat_replies_$suffix',
          size: size,
          child: const LoopAppScreen(),
        );

        // Advance into the timed reply node with deleted-message system line.
        controller.selectChoice('open_tea');
        clock.elapse(const Duration(milliseconds: 800));
        clock.elapse(const Duration(milliseconds: 6700));
        controller.syncNow();
        await _captureWithContainer(
          tester,
          container: container,
          name: 'loop_chat_timed_$suffix',
          size: size,
          child: const LoopAppScreen(),
        );

        container.dispose();
      }

      // Render 360x640 at 2.0x text scale to visually verify zero clipping.
      {
        final clock = FakeEngineClock();
        final container = ProviderContainer(
          overrides: [
            loopEngineConfigProvider.overrideWithValue(
              LoopEngineConfig(clock: clock, onHaptic: () {}),
            ),
          ],
        );
        final controller = container.read(loopControllerProvider.notifier);
        controller.loadStoryChapter(storyJson: storyJson, catalog: catalog);
        clock.elapse(const Duration(milliseconds: 3350));
        controller.syncNow();

        await _captureWithContainer(
          tester,
          container: container,
          name: 'loop_list_small_360x640_2x',
          size: const Size(360, 640),
          textScale: 2.0,
          child: const LoopAppScreen(),
        );
        controller.openChat('nina');
        await _captureWithContainer(
          tester,
          container: container,
          name: 'loop_chat_small_360x640_2x',
          size: const Size(360, 640),
          textScale: 2.0,
          child: const LoopAppScreen(),
        );
        container.dispose();
      }

      // Render Prompt 4 apps (Gallery, Recorder, Tunes, Notes, Settings) at 360x640 and 412x915.
      final phoneCatalog = PhoneCatalog.fromJson(
        jsonDecode(File('assets/story/items.json').readAsStringSync())
            as Map<String, dynamic>,
      );
      for (final entry in sizes.entries) {
        final suffix = entry.key;
        final size = entry.value;
        final container = ProviderContainer(
          overrides: [
            phoneEngineConfigProvider.overrideWithValue(
              PhoneEngineConfig(initialCatalog: phoneCatalog),
            ),
          ],
        );
        final phone = container.read(phoneStateProvider.notifier);
        phone.triggerDebugK1Truth();

        await _captureWithContainer(
          tester,
          container: container,
          name: 'gallery_$suffix',
          size: size,
          child: const GalleryAppScreen(),
        );
        await _captureWithContainer(
          tester,
          container: container,
          name: 'recorder_$suffix',
          size: size,
          child: const RecorderAppScreen(),
        );
        await _captureWithContainer(
          tester,
          container: container,
          name: 'tunes_$suffix',
          size: size,
          child: const TunesAppScreen(),
        );
        await _captureWithContainer(
          tester,
          container: container,
          name: 'notes_$suffix',
          size: size,
          child: const NotesAppScreen(),
        );
        await _captureWithContainer(
          tester,
          container: container,
          name: 'settings_$suffix',
          size: size,
          child: SettingsAppScreen(onOpenChapters: () {}),
        );
        container.dispose();
      }
    },
    skip: !_renderScreenshots,
  );
}

Future<void> _captureWithContainer(
  WidgetTester tester, {
  required ProviderContainer container,
  required String name,
  required Size size,
  double textScale = 1.0,
  required Widget child,
}) async {
  final key = GlobalKey();
  tester.view.devicePixelRatio = 2.0;
  tester.view.physicalSize = Size(size.width * 2, size.height * 2);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
          padding: const EdgeInsets.only(top: 28, bottom: 16),
          viewPadding: const EdgeInsets.only(top: 28, bottom: 16),
        ),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildPebbleTheme(),
          home: RepaintBoundary(
            key: key,
            child: child,
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 260));
  await tester.pump(const Duration(milliseconds: 260));

  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('test/screenshots/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(byteData!.buffer.asUint8List());
    image.dispose();
  });
}
