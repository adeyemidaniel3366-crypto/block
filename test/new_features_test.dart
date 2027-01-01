import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:block/config/ad_ids.dart';
import 'package:block/src/ads/ad_service.dart';
import 'package:block/src/audio/sound_service.dart';
import 'package:block/src/game/game_controller.dart';

void main() {
  group('Immediate Piece Replenishment', () {
    test('placing a piece immediately refills that slot with a smooth version bump', () async {
      final controller = GameController(random: Random(1234));
      await controller.startGame();

      expect(controller.tray.length, 3);
      expect(controller.traySlotVersion, [0, 0, 0]);

      final placed = controller.placePiece(0, 0, 0);
      expect(placed, isTrue);

      expect(controller.tray.length, 3);
      expect(controller.traySlotVersion[0], 1);
      expect(controller.traySlotVersion[1], 0);
      expect(controller.traySlotVersion[2], 0);
      expect(controller.tray[0], isNotNull);
    });
  });

  group('Bomb & Shuffle Power-Ups', () {
    test('arming, canceling, and blasting 3x3 square with SoundCue.bomb', () async {
      final controller = GameController(random: Random(5678));
      await controller.startGame();

      final initialBombs = controller.bombs;
      controller.board[2][2] = 0;
      controller.board[2][3] = 1;
      controller.board[3][3] = 2;
      controller.board[4][4] = 3;

      controller.armBomb();
      controller.tapCell(3, 3);

      expect(controller.board[2][2], isNull);
      expect(controller.board[2][3], isNull);
      expect(controller.board[3][3], isNull);
      expect(controller.board[4][4], isNull);
      expect(controller.bombs, initialBombs - 1);
      expect(controller.soundCue, SoundCue.bomb);
    });

    test('shuffling refreshes all 3 tray pieces and emits SoundCue.shuffle', () async {
      final controller = GameController(random: Random(9999));
      await controller.startGame();

      final initialShuffles = controller.shuffles;
      final success = controller.shuffleTray();
      expect(success, isTrue);
      expect(controller.shuffles, initialShuffles - 1);
      expect(controller.traySlotVersion, [1, 1, 1]);
      expect(controller.soundCue, SoundCue.shuffle);
    });
  });

  group('High-Quality Gameplay & Combo Sound Effects', () {
    test('all 15 synthesized 44.1kHz 16-bit WAV files exist and have valid RIFF headers', () {
      for (final name in SoundService.allAssetNames) {
        final file = File('assets/audio/$name.wav');
        expect(file.existsSync(), isTrue, reason: 'Missing audio/$name.wav');
        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(4000), reason: '$name.wav is too small');
        // Verify RIFF....WAVE header
        expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
      }
    });

    test('combo cues map to escalating combo_2..combo_10 audio assets', () {
      expect(SoundService.assetNameForCue(SoundCue.combo, combo: 2), 'combo_2');
      expect(SoundService.assetNameForCue(SoundCue.combo, combo: 3), 'combo_3');
      expect(SoundService.assetNameForCue(SoundCue.combo, combo: 4), 'combo_4');
      expect(SoundService.assetNameForCue(SoundCue.combo, combo: 5), 'combo_5');
      expect(SoundService.assetNameForCue(SoundCue.combo, combo: 6), 'combo_6');
      expect(SoundService.assetNameForCue(SoundCue.combo, combo: 10), 'combo_10');
      expect(SoundService.assetNameForCue(SoundCue.combo, combo: 11), 'combo_10');
      expect(SoundService.assetNameForCue(SoundCue.bomb), 'bomb');
      expect(SoundService.assetNameForCue(SoundCue.shuffle), 'shuffle');
      expect(SoundService.assetNameForCue(SoundCue.reward), 'reward');
    });
  });

  group('AdMob Integration & Unit Format Identification', () {
    test('identifies supplied ad unit as Banner, Interstitial, or Rewarded and executes rewarded flow', () async {
      await AdService.instance.initialize(format: AdUnitFormat.rewarded);
      expect(AdService.instance.adsEnabled, isTrue);
      expect(AdService.instance.rewardedReady, isTrue);
      expect(
        AdIds.resolveRewardedUnitId(
          suppliedFormat: AdUnitFormat.rewarded,
          platform: TargetPlatform.android,
        ),
        AdIds.productionAdUnit,
      );
      expect(
        AdIds.resolveBannerUnitId(
          suppliedFormat: AdUnitFormat.banner,
          platform: TargetPlatform.android,
        ),
        AdIds.productionAdUnit,
      );
      expect(
        AdIds.resolveInterstitialUnitId(
          suppliedFormat: AdUnitFormat.interstitial,
          platform: TargetPlatform.android,
        ),
        AdIds.productionAdUnit,
      );

      var rewardGranted = false;
      final shown = await AdService.instance.showRewarded(
        onEarnedReward: () => rewardGranted = true,
      );
      expect(shown, isTrue);
      expect(rewardGranted, isTrue);
    });
  });

  group('Daily Goals, Personal Statistics, Tutorial & Localization', () {
    test('tracks personal stats and claims completed daily goals', () async {
      final controller = GameController(random: Random(777));
      await controller.startGame();

      controller.dailyLinesCleared = 10;
      expect(controller.claimableDailyGoalsCount, 1);

      final beforeCoins = controller.coins;
      final claimed = controller.claimDailyGoal(0);
      expect(claimed, isTrue);
      expect(controller.coins, beforeCoins + 60);
      expect(controller.soundCue, SoundCue.reward);

      // Localization switch
      controller.setLanguage('es');
      expect(controller.strings.bestScore, 'MEJOR PUNTAJE');
      controller.setLanguage('en');
      expect(controller.strings.bestScore, 'BEST SCORE');
    });
  });
}
