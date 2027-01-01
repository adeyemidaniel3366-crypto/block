import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:block/src/game/game_controller.dart';
import 'package:block/src/ui/app_screens.dart';
import 'package:block/src/ui/game_screen.dart';
import 'package:block/src/ui/game_theme.dart';

void main() {
  testWidgets('pressing start button starts game and transitions to GameScreen', (tester) async {
    final controller = GameController(random: Random(42));
    controller.tutorialCompleted = true;
    expect(controller.screen, AppScreen.home);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
          theme: buildGameTheme(),
          home: const AppScreens(),
        ),
      ),
    );

    // Verify on HomeScreen
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(GameScreen), findsNothing);
    expect(find.byType(PuffyPlayButton), findsOneWidget);

    // Tap the giant orange play button
    await tester.tap(find.byType(PuffyPlayButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Verify controller transitioned to game screen and notified listeners
    expect(controller.screen, AppScreen.game);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('tapping settings button navigates to SettingsScreen and back', (tester) async {
    final controller = GameController(random: Random(42));
    controller.tutorialCompleted = true;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
          theme: buildGameTheme(),
          home: const AppScreens(),
        ),
      ),
    );

    expect(find.byType(HomeScreen), findsOneWidget);

    // Tap settings button
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(controller.screen, AppScreen.settings);
    expect(find.byType(SettingsScreen), findsOneWidget);

    // Tap back button
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump(const Duration(milliseconds: 200));

    expect(controller.screen, AppScreen.home);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('daily bonus badge is interactive and awards bonus via weekly dialog', (tester) async {
    final controller = GameController(random: Random(42));
    controller.tutorialCompleted = true;
    final initialCoins = controller.coins;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
          theme: buildGameTheme(),
          home: const AppScreens(),
        ),
      ),
    );

    expect(find.text('Daily Bonus Available!'), findsOneWidget);

    // Tap daily bonus badge to open weekly login dialog
    await tester.tap(find.text('Daily Bonus Available!'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('WEEKLY LOGIN BONUS'), findsOneWidget);
    expect(find.text('CLAIM DAY 1 REWARD'), findsOneWidget);

    // Tap claim button
    await tester.tap(find.text('CLAIM DAY 1 REWARD'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(controller.coins, initialCoins + 50);
    expect(find.text('🎉 Day 1 reward claimed!'), findsOneWidget);
  });

  test('number formatting helper formats correctly with commas', () {
    expect(formatNumber(0), '0');
    expect(formatNumber(99), '99');
    expect(formatNumber(1000), '1,000');
    expect(formatNumber(2415), '2,415');
    expect(formatNumber(128340), '128,340');
    expect(formatNumber(1000000), '1,000,000');
  });
}

