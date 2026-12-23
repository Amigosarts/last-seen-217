import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen/app/home_screen.dart';
import 'package:last_seen/app/lock_screen.dart';
import 'package:last_seen/app/theme.dart';
import 'package:last_seen/app/title_screen.dart';
import 'package:last_seen/apps/loop_app.dart';
import 'package:last_seen/apps/settings_app.dart';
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

  final materialFont = File(
    '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (await materialFont.exists()) {
    final iconsLoader = FontLoader('MaterialIcons')
      ..addFont(_loadBytes(materialFont.path));
    await iconsLoader.load();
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
    },
    skip: !_renderScreenshots,
  );
}
