import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/app/app.dart';
import 'package:lifelog/app/design_tokens.dart';
import 'package:lifelog/app/theme.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/providers/database_provider.dart';
import 'package:lifelog/core/providers/ticker_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preview-only golden captures for the warm design system (design spec §5).
/// Nothing here ships: LifeLogApp is constructed with the preview hook.
class _PausedTicker extends IntervalTicker {
  _PausedTicker() {
    didChangeAppLifecycleState(AppLifecycleState.paused);
  }
}

Future<void> pumpUntil(WidgetTester tester, Finder finder, {int max = 40}) async {
  for (var i = 0; i < max; i++) {
    await tester.pump(const Duration(milliseconds: 40));
    if (finder.evaluate().isNotEmpty) return;
  }
}

/// Image.asset decodes over a few frames; pump until the pixels are there.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Asset decoding goes through a platform channel, so warm the image cache
/// inside the real-async window before capturing a golden.
Future<void> precache(WidgetTester tester, String asset) async {
  final element = tester.element(find.byType(Image));
  await tester.runAsync(() => precacheImage(AssetImage(asset), element));
  await tester.pump(const Duration(milliseconds: 50));
}

String _fontDir() {
  final root = Platform.environment['FLUTTER_ROOT'];
  return root != null
      ? '$root/bin/cache/artifacts/material_fonts'
      : 'F:/AndroidDev/flutter/bin/cache/artifacts/material_fonts';
}

Future<ByteData> _fontBytes(String name) async {
  final bytes = await File('${_fontDir()}/$name').readAsBytes();
  return ByteData.sublistView(Uint8List.fromList(bytes));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;

  setUpAll(() async {
    if (!Directory(_fontDir()).existsSync()) return;
    final text = FontLoader('Roboto')
      ..addFont(_fontBytes('roboto-regular.ttf'))
      ..addFont(_fontBytes('roboto-bold.ttf'));
    await text.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(_fontBytes('materialicons-regular.otf'));
    await icons.load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        intervalTickerProvider.overrideWith((ref) => _PausedTicker()),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> launch(WidgetTester tester) async {
    // Phone-like viewport so the illustrations sit at a realistic scale.
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LifeLogApp(
          themeStyle: AppThemeStyle.warm,
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
    await pumpUntil(tester, find.text('No events yet'));
    await settle(tester);
  }

  testWidgets('warm tokens are exposed and dark falls back to classic',
      (tester) async {
    await launch(tester);
    final context = tester.element(find.byType(NavigationBar));
    final tokens = AppDesignTokens.of(context);
    expect(tokens.style, AppThemeStyle.warm);
    expect(tokens.brand, const Color(0xFFF28C45));
    expect(tokens.pageBackground, const Color(0xFFFFFBF7));
    expect(tokens.illustration(AppIllustration.events),
        'assets/illustrations/warm_events.jpg');
    expect(AppTheme.dark(AppThemeStyle.warm).colorScheme.primary,
        AppTheme.dark().colorScheme.primary);
    expect(tester.takeException(), isNull);
  });

  testWidgets('three module home pages render warm style + illustration',
      (tester) async {
    await launch(tester);

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('No events yet'), findsOneWidget);
    await precache(tester, 'assets/illustrations/warm_events.jpg');
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/warm_01_events.png'),
    );

    await tester.tap(find.text('Shopping').first);
    await pumpUntil(tester, find.text('No shopping lists yet'));
    await settle(tester);
    expect(find.byType(Image), findsOneWidget);
    await precache(tester, 'assets/illustrations/warm_shopping.jpg');
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/warm_02_shopping.png'),
    );

    await tester.tap(find.text('Prices').first);
    await pumpUntil(tester, find.text('No products yet'));
    await settle(tester);
    expect(find.byType(Image), findsOneWidget);
    await precache(tester, 'assets/illustrations/warm_prices.jpg');
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/warm_03_prices.png'),
    );

    expect(tester.takeException(), isNull);
  });
}
