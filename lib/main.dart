import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'src/ads/ad_service.dart';
import 'src/audio/sound_service.dart';
import 'src/game/game_controller.dart';
import 'src/ui/app_screens.dart';
import 'src/ui/game_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Android already declares portrait in the activity configuration. Do not
  // hold the first Flutter frame while waiting for this optional platform call.
  unawaited(
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]).catchError((Object error) {
      debugPrint('Could not set preferred orientation: $error');
    }),
  );
  runApp(const BlockDashBootstrap());
}

class BlockDashBootstrap extends StatefulWidget {
  const BlockDashBootstrap({super.key});

  @override
  State<BlockDashBootstrap> createState() => _BlockDashBootstrapState();
}

class _BlockDashBootstrapState extends State<BlockDashBootstrap> {
  late final Future<GameController> _load = GameController.load().timeout(
    const Duration(seconds: 3),
    onTimeout: () {
      debugPrint('Game preferences took too long; starting with defaults.');
      return GameController();
    },
  );
  SoundService? _soundService;
  bool _soundStarted = false;
  GameController? _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (!mounted) return;
        unawaited(AdService.instance.initialize());
      });
    });
    _load.then(
      (controller) {
        if (!mounted) return;
        setState(() => _controller = controller);
      },
      onError: (Object error, StackTrace stackTrace) {
        // Preferences can fail on devices with a damaged or unavailable app
        // data store. Keep the game launchable with its default in-memory state.
        debugPrint('Could not load saved game data: $error\n$stackTrace');
        if (!mounted) return;
        setState(() => _controller = GameController());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return MaterialApp(
      title: 'Block Dash',
      debugShowCheckedModeBanner: false,
      theme: buildGameTheme(),
      home: controller == null
          ? const Scaffold(body: GameSkyBackdrop(child: SizedBox.expand()))
          : _buildGameContent(controller),
    );
  }

  Widget _buildGameContent(GameController controller) {
    final sounds = _soundService ??= SoundService();
    if (!_soundStarted) {
      _soundStarted = true;
      unawaited(sounds.initialize());
    }
    return ChangeNotifierProvider.value(
      key: const ValueKey('game_screens'),
      value: controller,
      child: _SoundHost(
        controller: controller,
        sounds: sounds,
        child: const AppScreens(),
      ),
    );
  }
}

class _SoundHost extends StatefulWidget {
  const _SoundHost({
    required this.controller,
    required this.sounds,
    required this.child,
  });
  final GameController controller;
  final SoundService sounds;
  final Widget child;

  @override
  State<_SoundHost> createState() => _SoundHostState();
}

class _SoundHostState extends State<_SoundHost> {
  int _lastSoundId = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
  }

  void _onChange() {
    final controller = widget.controller;
    if (controller.soundId == _lastSoundId || controller.soundCue == null) {
      return;
    }
    _lastSoundId = controller.soundId;
    unawaited(
      widget.sounds.play(
        controller.soundCue!,
        combo: controller.combo,
        enabled: controller.soundEnabled,
      ),
    );
    if (!controller.vibrationEnabled) return;
    switch (controller.soundCue) {
      case SoundCue.place:
      case SoundCue.tap:
        unawaited(HapticFeedback.lightImpact());
      case SoundCue.clear:
      case SoundCue.revive:
        unawaited(HapticFeedback.mediumImpact());
      case SoundCue.combo:
        unawaited(
          controller.combo >= 3
              ? HapticFeedback.heavyImpact()
              : HapticFeedback.mediumImpact(),
        );
      case SoundCue.hammer:
      case SoundCue.shuffle:
        unawaited(HapticFeedback.selectionClick());
      case SoundCue.bomb:
        unawaited(HapticFeedback.heavyImpact());
      case SoundCue.reward:
        unawaited(HapticFeedback.lightImpact());
      case SoundCue.invalid:
      case SoundCue.newBest:
      case SoundCue.gameOver:
      case null:
        break;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    unawaited(widget.sounds.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
