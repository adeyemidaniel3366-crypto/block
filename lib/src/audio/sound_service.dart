import 'package:audioplayers/audioplayers.dart';

import '../ads/ad_service.dart';
import '../game/game_controller.dart';

class SoundService {
  final Map<String, Future<AudioPool>> _pools = {};
  Future<void>? _initialization;
  bool _disposed = false;
  bool _mutedForAd = false;

  static const List<String> allAssetNames = [
    'tap',
    'place',
    'invalid',
    'clear',
    'combo_2',
    'combo_3',
    'combo_4',
    'combo_5',
    'combo_6',
    'combo_7',
    'combo_8',
    'combo_9',
    'combo_10',
    'hammer',
    'bomb',
    'shuffle',
    'revive',
    'new_best',
    'game_over',
    'reward',
  ];

  Future<void> initialize() async {
    if (_disposed) return;
    AdService.instance.onFullscreenAdMuteChanged = muteForFullscreenAd;
    _initialization ??= _preloadPools();
    await _initialization;
  }

  Future<void> _preloadPools() async {
    // Stagger preloading of only the most frequent core gameplay cues so
    // Android does not allocate 20 MediaPlayer instances simultaneously on launch.
    const coreCues = ['tap', 'place', 'clear'];
    for (final name in coreCues) {
      if (_disposed) return;
      try {
        await _poolFor(name);
      } catch (_) {
        // A missing/unsupported cue must not affect the other sounds.
      }
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
  }

  Future<AudioPool> _poolFor(String name) => _pools.putIfAbsent(
    name,
    () => AudioPool.createFromAsset(
      path: 'audio/$name.wav',
      minPlayers: 1,
      maxPlayers: 2,
      playerMode: PlayerMode.mediaPlayer,
    ),
  );

  static String assetNameForCue(SoundCue cue, {int combo = 1}) => switch (cue) {
    SoundCue.place => 'place',
    SoundCue.invalid => 'invalid',
    SoundCue.clear => 'clear',
    SoundCue.combo => 'combo_${combo.clamp(2, 10)}',
    SoundCue.hammer => 'hammer',
    SoundCue.bomb => 'bomb',
    SoundCue.shuffle => 'shuffle',
    SoundCue.revive => 'revive',
    SoundCue.newBest => 'new_best',
    SoundCue.gameOver => 'game_over',
    SoundCue.reward => 'reward',
    SoundCue.tap => 'tap',
  };

  static double volumeForCue(SoundCue cue, {int combo = 1}) => switch (cue) {
    SoundCue.tap => 0.65,
    SoundCue.place => 0.76,
    SoundCue.invalid => 0.68,
    SoundCue.clear => 0.84,
    SoundCue.combo => (0.82 + (combo.clamp(2, 10) - 2) * 0.02).clamp(0.82, 0.98),
    SoundCue.hammer => 0.88,
    SoundCue.bomb => 0.94,
    SoundCue.shuffle => 0.78,
    SoundCue.revive => 0.88,
    SoundCue.newBest => 0.95,
    SoundCue.gameOver => 0.78,
    SoundCue.reward => 0.86,
  };

  Future<void> play(SoundCue cue, {int combo = 1, bool enabled = true}) async {
    if (!enabled || _mutedForAd) return;
    if (_disposed) return;
    // A cue can be triggered while the splash screen is still loading. Awaiting
    // the shared preload future preserves that sound instead of dropping it.
    await initialize();
    if (_mutedForAd || _disposed) return;
    final name = assetNameForCue(cue, combo: combo);
    final volume = volumeForCue(cue, combo: combo);
    try {
      final pool = await _poolFor(name);
      await pool.start(volume: volume);
    } catch (_) {
      // Sound is a cosmetic effect.
    }
  }

  void muteForFullscreenAd(bool muted) => _mutedForAd = muted;

  Future<void> dispose() async {
    _disposed = true;
    for (final future in _pools.values) {
      try {
        await (await future).dispose();
      } catch (_) {
        // A pool that failed to initialize has nothing to release.
      }
    }
    _pools.clear();
  }
}
