import 'dart:math';

import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../game/game_controller.dart';
import '../models/piece.dart';
import 'game_theme.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.controller});
  final GameController controller;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  final GlobalKey _boardKey = GlobalKey();
  final GlobalKey _effectLayerKey = GlobalKey();
  final List<_ActiveFx> _activeEffects = [];
  late final AnimationController _fxClock;
  late final AnimationController _shakeClock;
  late final AnimationController _invalidShake;
  OverlayEntry? _dragEntry;
  int? _dragSlot;
  Piece? _dragPiece;
  Offset _dragOverlayPosition = Offset.zero;
  int _previewRow = -20;
  int _previewColumn = -20;
  bool _previewValid = false;
  bool _dropTooFar = true;
  double _dragCellSize = 0;
  double _shakeStrength = 0;
  int _invalidSlot = -1;
  DateTime? _fxPausedAt;
  int _seenEffectId = 0;
  late final ValueNotifier<int> _previewRevision;
  late final ValueNotifier<int> _trayRevision;

  GameController get game => widget.controller;

  @override
  void initState() {
    super.initState();
    _fxClock = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..addStatusListener(_onEffectsStatus);
    _shakeClock = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _invalidShake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 230),
    );
    _previewRevision = ValueNotifier<int>(0);
    _trayRevision = ValueNotifier<int>(0);
    game.addListener(_onGameChanged);
    _seenEffectId = game.effectId;
  }

  @override
  void dispose() {
    game.removeListener(_onGameChanged);
    _removeDragEntry();
    _fxClock.dispose();
    _shakeClock.dispose();
    _invalidShake.dispose();
    _previewRevision.dispose();
    _trayRevision.dispose();
    super.dispose();
  }

  void _onGameChanged() {
    if (game.isPaused && _fxPausedAt == null) {
      _fxPausedAt = DateTime.now();
      _fxClock.stop(canceled: false);
      _shakeClock.stop(canceled: false);
    } else if (!game.isPaused && _fxPausedAt != null) {
      final pausedFor = DateTime.now().difference(_fxPausedAt!);
      for (final visual in _activeEffects) {
        visual.started = visual.started.add(pausedFor);
      }
      _fxPausedAt = null;
      if (_activeEffects.isNotEmpty) _fxClock.forward();
      if (_shakeClock.value > 0 && _shakeClock.value < 1) _shakeClock.forward();
    }
    final effect = game.effect;
    if (effect != null && effect.id != _seenEffectId) {
      _seenEffectId = effect.id;
      if (effect.kind == 'clear' ||
          effect.kind == 'revive' ||
          effect.kind == 'newBest' ||
          effect.kind == 'place' ||
          effect.kind == 'bomb' ||
          effect.kind == 'hammer' ||
          effect.newBest) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted ||
              _boardKey.currentContext == null ||
              _effectLayerKey.currentContext == null) {
            return;
          }
          final boardBox =
              _boardKey.currentContext!.findRenderObject()! as RenderBox;
          final layerBox =
              _effectLayerKey.currentContext!.findRenderObject()! as RenderBox;
          final origin = layerBox.globalToLocal(
            boardBox.localToGlobal(Offset.zero),
          );
          setState(() {
            _activeEffects.add(
              _ActiveFx(
                effect,
                origin,
                boardBox.size.width / 8,
                MediaQuery.sizeOf(context),
                DateTime.now(),
              ),
            );
            if (_activeEffects.length > 8) _activeEffects.removeAt(0);
            _capActiveParticles();
          });
          _fxClock.forward(from: 0);
          if (effect.kind == 'bomb' && !game.reduceEffects) {
            _shakeStrength = 8;
            _shakeClock.forward(from: 0);
          } else if (effect.combo >= 2 && !game.reduceEffects) {
            _shakeStrength = switch (effect.combo) {
              2 => 4,
              3 => 8,
              _ => 12,
            };
            _shakeClock.forward(from: 0);
          }
        });
      }
    }
    if (mounted) setState(() {});
  }

  void _capActiveParticles() {
    final cap = game.reduceEffects ? 80 : 140;
    var count = _activeEffects.fold<int>(
      0,
      (total, visual) => total + visual.particles.length,
    );
    while (count > cap && _activeEffects.isNotEmpty) {
      final oldest = _activeEffects.first;
      final excess = count - cap;
      if (oldest.particles.length <= excess) {
        count -= oldest.particles.length;
        _activeEffects.removeAt(0);
      } else {
        oldest.particles.removeRange(0, excess);
        count -= excess;
      }
    }
  }

  void _onEffectsStatus(AnimationStatus status) {
    if (!mounted || status != AnimationStatus.completed) return;
    final now = DateTime.now();
    _activeEffects.removeWhere(
      (fx) => now.difference(fx.started).inMilliseconds > 1200,
    );
    if (_activeEffects.isEmpty) {
      _fxClock.stop(canceled: false);
    } else {
      // A later effect may have restarted the clock while an older effect was
      // still alive. Keep repainting until the remaining effects expire.
      _fxClock.forward(from: 0);
    }
    setState(() {});
  }

  void _onOuterPointerDown(PointerDownEvent event) {
    if (!game.hammerArmed && !game.bombArmed) return;
    final boardContext = _boardKey.currentContext;
    if (boardContext == null) return;
    final box = boardContext.findRenderObject()! as RenderBox;
    final local = box.globalToLocal(event.position);
    if (!Rect.fromLTWH(0, 0, box.size.width, box.size.height).contains(local)) {
      game.cancelHammer();
      game.cancelBomb();
    }
  }

  void _startDrag(int slot, DragStartDetails details) {
    if (_dragSlot != null ||
        game.isPaused ||
        game.isGameOver ||
        slot >= game.tray.length) {
      return;
    }
    _dragSlot = slot;
    _dragPiece = game.tray[slot];
    game.selectPieceSlot(slot);
    _trayRevision.value++;
    _previewRevision.value++;
    final overlay = Overlay.of(context, rootOverlay: true);
    _dragEntry = OverlayEntry(
      builder: (_) {
        final piece = _dragPiece;
        if (piece == null) return const SizedBox.shrink();
        return Positioned(
          left: _dragOverlayPosition.dx - _dragCellSize * piece.width / 2,
          top:
              _dragOverlayPosition.dy -
              _dragCellSize * 1.5 -
              _dragCellSize * piece.height,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: .72, end: 1),
            duration: const Duration(milliseconds: 100),
            builder: (context, scale, child) => Transform.scale(
              alignment: Alignment.bottomCenter,
              scale: scale,
              child: child,
            ),
            child: _PiecePreview(
              piece: piece,
              cellSize: _dragCellSize * .88,
              pitch: _dragCellSize,
              shadow: true,
            ),
          ),
        );
      },
    );
    overlay.insert(_dragEntry!);
    _updateDrag(details.globalPosition);
  }

  void _updateDrag(Offset globalPosition) {
    final piece = _dragPiece;
    final boardContext = _boardKey.currentContext;
    final entry = _dragEntry;
    if (piece == null || boardContext == null || entry == null) return;
    final boardBox = boardContext.findRenderObject()! as RenderBox;
    final boardOrigin = boardBox.localToGlobal(Offset.zero);
    const outerPadding = 8.0;
    final innerWidth = boardBox.size.width - outerPadding * 2;
    final cell = innerWidth / 8;
    final pieceOrigin = Offset(
      globalPosition.dx - cell * piece.width / 2,
      globalPosition.dy - cell * (piece.height + 1.5),
    );
    final localTopLeft =
        pieceOrigin - boardOrigin - const Offset(outerPadding, outerPadding);
    final outsideMargin = cell * .5;
    final nextDropTooFar =
        localTopLeft.dx < -outsideMargin ||
        localTopLeft.dy < -outsideMargin ||
        localTopLeft.dx > innerWidth + outsideMargin ||
        localTopLeft.dy > innerWidth + outsideMargin;
    final nextPreviewColumn = ((localTopLeft.dx - cell * .05) / cell).round();
    final nextPreviewRow = ((localTopLeft.dy - cell * .05) / cell).round();
    final nextPreviewValid =
        !nextDropTooFar &&
        game.canPlaceTrayPiece(_dragSlot!, nextPreviewRow, nextPreviewColumn);

    final previewChanged =
        nextDropTooFar != _dropTooFar ||
        nextPreviewColumn != _previewColumn ||
        nextPreviewRow != _previewRow ||
        nextPreviewValid != _previewValid;

    _dragCellSize = cell;
    _dropTooFar = nextDropTooFar;
    _previewColumn = nextPreviewColumn;
    _previewRow = nextPreviewRow;
    _previewValid = nextPreviewValid;

    final overlay =
        Overlay.of(context, rootOverlay: true).context.findRenderObject()
            as RenderBox?;
    _dragOverlayPosition =
        overlay?.globalToLocal(globalPosition) ?? globalPosition;
    entry.markNeedsBuild();
    if (previewChanged) {
      _previewRevision.value++;
    }
  }

  void _updateDragFromDetails(DragUpdateDetails details) =>
      _updateDrag(details.globalPosition);

  void _finishDrag(DragEndDetails details) {
    final slot = _dragSlot;
    if (slot != null && !_dropTooFar && _previewValid) {
      game.placePiece(slot, _previewRow, _previewColumn);
    } else if (slot != null && !_dropTooFar) {
      game.invalidDrop();
      _invalidSlot = slot;
      _invalidShake.forward(from: 0);
    }
    _finishDragCleanup();
  }

  void _cancelDrag() {
    _finishDragCleanup();
  }

  void _finishDragCleanup() {
    _removeDragEntry();
    game.clearSelectedPiece();
    _dragSlot = null;
    _dragPiece = null;
    _previewRow = -20;
    _previewColumn = -20;
    _previewValid = false;
    _dropTooFar = true;
    _trayRevision.value++;
    _previewRevision.value++;
  }

  void _removeDragEntry() {
    _dragEntry?.remove();
    _dragEntry = null;
  }

  Future<void> _requestHammer() async {
    if (game.hammers > 0) {
      game.armHammer();
      return;
    }
    _showPowerUpShop(
      title: 'HAMMER 🔨',
      description: 'Smashes 1 targeted block anywhere on the board.',
      price: GameController.hammerPrice,
      onBuy: () {
        if (!game.buyHammer()) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Not enough coins.')));
        } else {
          Navigator.pop(context);
        }
      },
      onWatchAd: () async {
        final ready = await AdService.instance.showRewarded(
          onEarnedReward: () {
            game.grantRewardedHammer();
            Navigator.pop(context);
          },
        );
        if (!ready && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Reward ad is not ready yet.')),
          );
        }
      },
    );
  }

  Future<void> _requestBomb() async {
    if (game.bombs > 0) {
      game.armBomb();
      return;
    }
    _showPowerUpShop(
      title: 'BOMB 💣',
      description: 'Blasts a 3×3 square of blocks at once!',
      price: GameController.bombPrice,
      onBuy: () {
        if (!game.buyBomb()) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Not enough coins.')));
        } else {
          Navigator.pop(context);
        }
      },
      onWatchAd: () async {
        final ready = await AdService.instance.showRewarded(
          onEarnedReward: () {
            game.grantRewardedBomb();
            Navigator.pop(context);
          },
        );
        if (!ready && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Reward ad is not ready yet.')),
          );
        }
      },
    );
  }

  Future<void> _requestShuffle() async {
    if (game.shuffles > 0) {
      game.shuffleTray();
      return;
    }
    _showPowerUpShop(
      title: 'SHUFFLE 🔄',
      description: 'Refreshes all 3 pieces in your tray with fresh pieces!',
      price: GameController.shufflePrice,
      onBuy: () {
        if (!game.buyShuffle()) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Not enough coins.')));
        } else {
          Navigator.pop(context);
        }
      },
      onWatchAd: () async {
        final ready = await AdService.instance.showRewarded(
          onEarnedReward: () {
            game.grantRewardedShuffle();
            Navigator.pop(context);
          },
        );
        if (!ready && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Reward ad is not ready yet.')),
          );
        }
      },
    );
  }

  void _showPowerUpShop({
    required String title,
    required String description,
    required int price,
    required VoidCallback onBuy,
    required Future<void> Function() onWatchAd,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w900, color: slateDark),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              description,
              style: const TextStyle(color: slateMedium, fontSize: 13),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: JuicyButton(
                label: 'BUY FOR $price COINS',
                icon: Icons.monetization_on_rounded,
                primaryColor: const Color(0xFFFFB300),
                darkColor: const Color(0xFFC78500),
                onTap: onBuy,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: JuicyButton(
                label: 'FREE +1 WITH AD 🎬',
                icon: Icons.smart_display_rounded,
                primaryColor: const Color(0xFF9E6BE6),
                darkColor: const Color(0xFF7545B8),
                onTap: onWatchAd,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CANCEL',
              style: TextStyle(color: slateMedium, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  void _showAllPowerUpsShop() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          title: Row(
            children: const [
              Icon(Icons.storefront_rounded, color: orangePlay, size: 24),
              SizedBox(width: 8),
              Text(
                'POWER-UP SHOP',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: slateDark,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: mintBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: mintBorder, width: 1.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.circle,
                        size: 16,
                        color: Color(0xFFFFB300),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Your Coins: ${formatNumber(game.coins)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: slateDark,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _buildShopItemRow(
                  icon: Icons.hardware_rounded,
                  iconColor: const Color(0xFF9E6BE6),
                  name: 'HAMMER',
                  description: 'Smashes 1 block',
                  price: GameController.hammerPrice,
                  owned: game.hammers,
                  onBuy: () {
                    if (!game.buyHammer()) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Not enough coins.')),
                      );
                    } else {
                      setDialogState(() {});
                      setState(() {});
                    }
                  },
                ),
                const Divider(height: 20, color: Color(0xFFE5F1FC)),
                _buildShopItemRow(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: const Color(0xFFFF5277),
                  name: 'BOMB',
                  description: 'Blasts 3×3 square',
                  price: GameController.bombPrice,
                  owned: game.bombs,
                  onBuy: () {
                    if (!game.buyBomb()) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Not enough coins.')),
                      );
                    } else {
                      setDialogState(() {});
                      setState(() {});
                    }
                  },
                ),
                const Divider(height: 20, color: Color(0xFFE5F1FC)),
                _buildShopItemRow(
                  icon: Icons.sync_rounded,
                  iconColor: const Color(0xFF22C5E2),
                  name: 'SHUFFLE',
                  description: 'Refreshes 3 tray pieces',
                  price: GameController.shufflePrice,
                  owned: game.shuffles,
                  onBuy: () {
                    if (!game.buyShuffle()) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Not enough coins.')),
                      );
                    } else {
                      setDialogState(() {});
                      setState(() {});
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'CLOSE',
                style: TextStyle(
                  color: slateMedium,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShopItemRow({
    required IconData icon,
    required Color iconColor,
    required String name,
    required String description,
    required int price,
    required int owned,
    required VoidCallback onBuy,
  }) {
    final canAfford = game.coins >= price;
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$name ($owned)',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: slateDark,
                  fontSize: 13,
                ),
              ),
              Text(
                description,
                style: const TextStyle(color: slateMedium, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: canAfford
                ? const Color(0xFFFFB300)
                : const Color(0xFFB0C4D8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          ),
          onPressed: onBuy,
          child: Text(
            '$price 🪙',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _powerUpArmedBanner() {
    final isBomb = game.bombArmed;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isBomb ? const Color(0xFFFFECEF) : const Color(0xFFF3EDFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isBomb ? const Color(0xFFFF5277) : const Color(0xFF9E6BE6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (isBomb ? const Color(0xFFFF5277) : const Color(0xFF9E6BE6))
                .withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            isBomb
                ? '💣 TAP ANY CELL TO BLAST 3×3 AREA'
                : '🔨 TAP ANY BLOCK TO SMASH IT',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: isBomb ? const Color(0xFFC9284D) : const Color(0xFF5D4099),
              letterSpacing: .5,
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () {
              game.cancelHammer();
              game.cancelBomb();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isBomb
                      ? const Color(0xFFFF5277).withValues(alpha: 0.5)
                      : const Color(0xFF9E6BE6).withValues(alpha: 0.5),
                ),
              ),
              child: const Text(
                'CANCEL',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: slateDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) game.isPaused ? game.resume() : game.pause();
    },
    child: Scaffold(
      body: GameSkyBackdrop(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 700;
              final trayHeight = compact ? 92.0 : 102.0;
              return Stack(
                key: _effectLayerKey,
                children: [
                  AnimatedBuilder(
                    animation: _shakeClock,
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: _onOuterPointerDown,
                      child: Column(
                        children: [
                          _topBar(),
                          _scoreBar(compact),
                          if (game.hammerArmed || game.bombArmed)
                            _powerUpArmedBanner(),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, boardArea) {
                                final side = min(
                                  boardArea.maxWidth - 24,
                                  boardArea.maxHeight - 12,
                                ).clamp(0.0, double.infinity);
                                return Center(
                                  child: RepaintBoundary(
                                    child: ValueListenableBuilder<int>(
                                      valueListenable: _previewRevision,
                                      builder: (context, _, child) => SizedBox(
                                      key: _boardKey,
                                      width: side,
                                      height: side,
                                      child: _BoardGrid(
                                        board: game.board,
                                        previewRow: _dragSlot == null
                                            ? -20
                                            : _previewRow,
                                        previewColumn: _dragSlot == null
                                            ? -20
                                            : _previewColumn,
                                        previewPiece: _dragPiece,
                                        previewValid: _previewValid,
                                        hammerArmed: game.hammerArmed,
                                        bombArmed: game.bombArmed,
                                        onCellTap: game.tapCell,
                                        desaturated: false,
                                      ),
                                    ),
                                  ),
                                  ),
                                );
                              },
                            ),
                          ),
                          _pieceTray(trayHeight),
                          _gameActions(compact),
                          const AdBannerCard(),
                        ],
                      ),
                    ),
                    builder: (context, child) {
                      final phase = _shakeClock.value;
                      final offset =
                          sin(phase * pi * 8) * _shakeStrength * (1 - phase);
                      return Transform.translate(
                        offset: Offset(offset, 0),
                        child: child,
                      );
                    },
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _GameFxPainter(
                            _activeEffects,
                            reduceEffects: game.reduceEffects,
                            repaint: _fxClock,
                          ),
                          isComplex: true,
                          willChange: true,
                        ),
                      ),
                    ),
                  ),
                  if (game.isPaused) _pauseOverlay(),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _topBar() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
    child: SizedBox(
      height: 44,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD6E8F7), width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x10103A60),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(
                  Icons.grid_view_rounded,
                  color: Color(0xFF5A9FE8),
                  size: 16,
                ),
                SizedBox(width: 6),
                Text(
                  'BLOCK DASH',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                    letterSpacing: 1.1,
                    color: slateDark,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Circular3DButton(
            icon: Icons.pause_rounded,
            size: 42,
            iconColor: const Color(0xFF5A9FE8),
            tooltip: 'Pause',
            onTap: game.pause,
          ),
        ],
      ),
    ),
  );

  Widget _scoreBar(bool compact) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
    child: Row(
      children: [
        // Left: Score Card
        Expanded(
          child: Container(
            height: compact ? 48 : 54,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: mintBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: mintBorder, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x10143E65),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  color: Color(0xFF287950),
                  size: 20,
                ),
                const SizedBox(width: 6),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SCORE',
                      style: TextStyle(
                        fontSize: 9,
                        color: mintText,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                    Text(
                      formatNumber(game.score),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: slateDark,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Middle: Combo Badge if active
        if (game.combo >= 2) ...[
          const SizedBox(width: 8),
          TweenAnimationBuilder<double>(
            key: ValueKey('combo-${game.combo}'),
            tween: Tween(begin: 0.6, end: 1.0),
            duration: const Duration(milliseconds: 280),
            curve: Curves.elasticOut,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [orangePlayLight, orangePlay],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x28DE5500),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                '×${game.combo} COMBO',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                  letterSpacing: .5,
                ),
              ),
            ),
          ),
        ],

        const SizedBox(width: 8),

        // Right: Best Score Card
        Expanded(
          child: Container(
            height: compact ? 48 : 54,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: creamBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: creamBorder, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x10143E65),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'BEST',
                      style: TextStyle(
                        fontSize: 9,
                        color: creamText,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                    Text(
                      formatNumber(game.bestScore),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: slateDark,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.star_rounded,
                  color: Color(0xFFFFB800),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _pieceTray(double trayHeight) => ValueListenableBuilder<int>(
    valueListenable: _trayRevision,
    builder: (context, _, child) => SizedBox(
      height: trayHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFD6E8F7), width: 2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1210385C),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: List.generate(3, (slot) {
              final piece = slot < game.tray.length ? game.tray[slot] : null;
              final selected = _dragSlot == slot;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: piece == null
                        ? null
                        : (details) => _startDrag(slot, details),
                    onPanUpdate: piece == null ? null : _updateDragFromDetails,
                    onPanEnd: piece == null ? null : _finishDrag,
                    onPanCancel: _cancelDrag,
                    child: AnimatedBuilder(
                      animation: _invalidShake,
                      builder: (context, child) {
                        final amount = slot == _invalidSlot
                            ? sin(_invalidShake.value * pi * 6) *
                                  6 *
                                  (1 - _invalidShake.value)
                            : 0.0;
                        return Transform.translate(
                          offset: Offset(amount, 0),
                          child: child,
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFFD7EDFF)
                              : const Color(0xFFF0F6FD),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF5A9FE8)
                                : const Color(0xFFE2EDF9),
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: piece == null
                            ? const SizedBox.expand()
                            : Opacity(
                                opacity: selected ? .18 : 1,
                                child: Center(
                                  child: TweenAnimationBuilder<double>(
                                    key: ValueKey(
                                      'tray-slot-$slot-${game.traySlotVersion[slot]}',
                                    ),
                                    tween: Tween(begin: 0.0, end: 1.0),
                                    duration: const Duration(milliseconds: 320),
                                    curve: Curves.easeOutBack,
                                    builder: (context, scale, child) =>
                                        Transform.scale(
                                          scale: scale,
                                          child: child,
                                        ),
                                    child: _PiecePreview(
                                      piece: piece,
                                      cellSize: min(
                                        16.0,
                                        66 / max(piece.width, piece.height),
                                      ),
                                      shadow: false,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    ),
  );

  Widget _gameActions(bool compact) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 3, 14, 3),
    child: Row(
      children: [
        // 1. Hammer Power-Up
        Expanded(
          flex: 3,
          child: _Action3DButton(
            icon: Icons.hardware_rounded,
            label: game.hammers > 0 ? '${game.hammers}' : 'FREE',
            tooltip: 'Hammer (smash 1 block)',
            baseColor: const Color(0xFF9E6BE6),
            darkColor: const Color(0xFF7545B8),
            active: game.hammerArmed,
            onTap: _requestHammer,
          ),
        ),
        const SizedBox(width: 6),

        // 2. Bomb Power-Up
        Expanded(
          flex: 3,
          child: _Action3DButton(
            icon: Icons.local_fire_department_rounded,
            label: game.bombs > 0 ? '${game.bombs}' : 'FREE',
            tooltip: 'Bomb (blast 3×3 square)',
            baseColor: const Color(0xFFFF5277),
            darkColor: const Color(0xFFD62B54),
            active: game.bombArmed,
            onTap: _requestBomb,
          ),
        ),
        const SizedBox(width: 6),

        // 3. Shuffle Power-Up
        Expanded(
          flex: 3,
          child: _Action3DButton(
            icon: Icons.sync_rounded,
            label: game.shuffles > 0 ? '${game.shuffles}' : 'FREE',
            tooltip: 'Shuffle tray blocks',
            baseColor: const Color(0xFF22C5E2),
            darkColor: const Color(0xFF149CB5),
            active: false,
            onTap: _requestShuffle,
          ),
        ),
        const SizedBox(width: 6),

        // 4. Coins Pill (Tapping opens Power-Up Shop)
        GestureDetector(
          onTap: _showAllPowerUpsShop,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: mintBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: mintBorder, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x10143E65),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.circle, size: 14, color: Color(0xFFFFB300)),
                const SizedBox(width: 4),
                Text(
                  formatNumber(game.coins),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: slateDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _pauseOverlay() => Positioned.fill(
    child: Container(
      color: const Color(0x65103A60),
      alignment: Alignment.center,
      child: Container(
        width: 320,
        margin: const EdgeInsets.symmetric(horizontal: 26),
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFD6E8F7), width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x350A365C),
              blurRadius: 35,
              offset: Offset(0, 18),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'PAUSED',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
                color: slateDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Take a breath. Your puzzle run is waiting.',
              textAlign: TextAlign.center,
              style: TextStyle(color: slateMedium, fontSize: 13),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: JuicyButton(
                label: 'RESUME',
                icon: Icons.play_arrow_rounded,
                primaryColor: orangePlay,
                darkColor: orangePlayDark,
                onTap: game.resume,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: JuicyButton(
                label: 'RESTART',
                icon: Icons.restart_alt_rounded,
                primaryColor: const Color(0xFF9E6BE6),
                darkColor: const Color(0xFF7545B8),
                onTap: () => _confirmRestart(),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Circular3DButton(
                  icon: game.soundEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  iconColor: game.soundEnabled
                      ? const Color(0xFF22C5E2)
                      : slateLight,
                  tooltip: 'Sound',
                  onTap: () => game.setSound(!game.soundEnabled),
                ),
                Circular3DButton(
                  icon: game.vibrationEnabled
                      ? Icons.vibration_rounded
                      : Icons.mobile_off_rounded,
                  iconColor: game.vibrationEnabled
                      ? const Color(0xFFA855F7)
                      : slateLight,
                  tooltip: 'Vibration',
                  onTap: () => game.setVibration(!game.vibrationEnabled),
                ),
                Circular3DButton(
                  icon: Icons.home_rounded,
                  iconColor: const Color(0xFF5A9FE8),
                  tooltip: 'Home',
                  onTap: game.goHome,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _confirmRestart() async {
    final restart = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Restart this run?',
          style: TextStyle(fontWeight: FontWeight.w900, color: slateDark),
        ),
        content: const Text(
          'Your current board and score will be lost.',
          style: TextStyle(color: slateMedium),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'KEEP PLAYING',
              style: TextStyle(fontWeight: FontWeight.w900, color: slateMedium),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: orangePlay,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'RESTART',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
    if (restart == true) await game.startGame();
  }
}

/// 3D Action Button for game actions (Hammer, Bomb, Shuffle)
class _Action3DButton extends StatelessWidget {
  const _Action3DButton({
    required this.icon,
    required this.label,
    required this.baseColor,
    required this.darkColor,
    required this.onTap,
    this.tooltip,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final String? tooltip;
  final Color baseColor;
  final Color darkColor;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = baseColor;
    final shadowColor = darkColor;

    Widget button = SizedBox(
      height: 44,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: active ? Color.lerp(color, Colors.white, 0.2) : color,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.35),
              width: active ? 2.2 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: active
                    ? color.withValues(alpha: 0.6)
                    : shadowColor.withValues(alpha: 0.5),
                offset: Offset(0, active ? 4 : 3.5),
                blurRadius: active ? 8 : 0,
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 4),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: .3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

class _BoardGrid extends StatelessWidget {
  const _BoardGrid({
    required this.board,
    required this.previewRow,
    required this.previewColumn,
    required this.previewPiece,
    required this.previewValid,
    required this.hammerArmed,
    this.bombArmed = false,
    required this.onCellTap,
    required this.desaturated,
  });

  final List<List<int?>> board;
  final int previewRow;
  final int previewColumn;
  final Piece? previewPiece;
  final bool previewValid;
  final bool hammerArmed;
  final bool bombArmed;
  final void Function(int row, int col) onCellTap;
  final bool desaturated;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const outerPadding = 8.0;
      final innerWidth = constraints.maxWidth - outerPadding * 2;
      final pitch = innerWidth / 8;
      final gap = pitch * .08;
      final cell = pitch - gap;

      Color? activeBorderColor;
      if (bombArmed) {
        activeBorderColor = const Color(0xFFFF5277);
      } else if (hammerArmed) {
        activeBorderColor = const Color(0xFF9E6BE6);
      }

      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: activeBorderColor ?? const Color(0xFFD6E8F7),
            width: activeBorderColor != null ? 3.0 : 2.2,
          ),
          boxShadow: [
            BoxShadow(
              color: activeBorderColor != null
                  ? activeBorderColor.withValues(alpha: 0.28)
                  : const Color(0x18103A60),
              blurRadius: activeBorderColor != null ? 22 : 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            for (var row = 0; row < 8; row++)
              for (var col = 0; col < 8; col++)
                Positioned(
                  left: outerPadding + gap / 2 + col * pitch,
                  top: outerPadding + gap / 2 + row * pitch,
                  width: cell,
                  height: cell,
                  child: _BoardCell(
                    key: ValueKey('cell-$row-$col-${board[row][col]}'),
                    colorIndex: board[row][col],
                    desaturated: desaturated,
                  ),
                ),
            if (previewPiece != null && previewRow > -10)
              for (final offset in previewPiece!.cells)
                if (previewRow + offset.row >= 0 &&
                    previewRow + offset.row < 8 &&
                    previewColumn + offset.col >= 0 &&
                    previewColumn + offset.col < 8)
                  Positioned(
                    left:
                        outerPadding +
                        gap / 2 +
                        (previewColumn + offset.col) * pitch,
                    top:
                        outerPadding +
                        gap / 2 +
                        (previewRow + offset.row) * pitch,
                    width: cell,
                    height: cell,
                    child: Container(
                      decoration: BoxDecoration(
                        color:
                            (previewValid
                                    ? gameColors[previewPiece!.color]
                                    : const Color(0xFFFF5277))
                                .withValues(alpha: .45),
                        borderRadius: BorderRadius.circular(8.5),
                        border: Border.all(
                          color: previewValid
                              ? Colors.white
                              : const Color(0xFFFF5277),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
            if (hammerArmed)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: const Color(0xFF9E6BE6),
                        width: 3,
                      ),
                    ),
                  ),
                ),
              ),
            if (bombArmed)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: const Color(0xFFFF5277),
                        width: 3,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (event) {
                  final box = context.findRenderObject()! as RenderBox;
                  final local = box.globalToLocal(event.position);
                  final col = ((local.dx - outerPadding) / pitch).floor();
                  final row = ((local.dy - outerPadding) / pitch).floor();
                  if (row >= 0 && row < 8 && col >= 0 && col < 8) {
                    onCellTap(row, col);
                  }
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Juicy Candy 3D Block Cell
class _BoardCell extends StatelessWidget {
  const _BoardCell({
    super.key,
    required this.colorIndex,
    required this.desaturated,
  });
  final int? colorIndex;
  final bool desaturated;

  @override
  Widget build(BuildContext context) {
    if (colorIndex == null) {
      return const DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xFFE5F1FC),
          borderRadius: BorderRadius.all(Radius.circular(8.5)),
        ),
      );
    }
    final base = gameColors[colorIndex!];
    final color = desaturated ? Color.lerp(base, Colors.grey, .75)! : base;
    final darker = Color.lerp(color, Colors.black, 0.22)!;
    final lighter = Color.lerp(color, Colors.white, 0.28)!;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .72, end: 1),
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        decoration: BoxDecoration(
          color: darker,
          borderRadius: BorderRadius.circular(8.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: .36),
              blurRadius: 5,
              offset: const Offset(0, 2.5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 2.5),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [lighter, color],
              ),
              borderRadius: BorderRadius.circular(8.5),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.38),
                width: 1,
              ),
            ),
            child: Align(
              alignment: Alignment.topLeft,
              child: FractionallySizedBox(
                widthFactor: .38,
                heightFactor: .16,
                child: Container(
                  margin: const EdgeInsets.only(left: 3, top: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Preview of a piece in the tray or during drag
class _PiecePreview extends StatelessWidget {
  const _PiecePreview({
    required this.piece,
    required this.cellSize,
    this.pitch,
    required this.shadow,
  });
  final Piece piece;
  final double cellSize;
  final double? pitch;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final spacing = pitch ?? cellSize;
    final base = gameColors[piece.color];
    final darker = Color.lerp(base, Colors.black, 0.22)!;
    final lighter = Color.lerp(base, Colors.white, 0.25)!;

    return SizedBox(
      width: (piece.width - 1) * spacing + cellSize,
      height: (piece.height - 1) * spacing + cellSize,
      child: Stack(
        children: [
          for (final cell in piece.cells)
            Positioned(
              left: cell.col * spacing,
              top: cell.row * spacing,
              width: cellSize - 2,
              height: cellSize - 2,
              child: Container(
                decoration: BoxDecoration(
                  color: darker,
                  borderRadius: BorderRadius.circular(max(4, cellSize * .2)),
                  boxShadow: shadow
                      ? [
                          BoxShadow(
                            color: base.withValues(alpha: .45),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [lighter, base],
                      ),
                      borderRadius: BorderRadius.circular(
                        max(4, cellSize * .2),
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Container(
                        width: cellSize * .28,
                        height: cellSize * .14,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .38),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActiveFx {
  _ActiveFx(
    this.event,
    this.boardOrigin,
    this.cellSize,
    this.screenSize,
    this.started,
  ) : particles = _makeParticles(event, boardOrigin, cellSize, screenSize);
  final GameEffect event;
  final Offset boardOrigin;
  final double cellSize;
  final Size screenSize;
  DateTime started;
  final List<_FxParticle> particles;
  late final List<Point<int>> orderedCells = event.cells.toList()
    ..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));

  static List<_FxParticle> _makeParticles(
    GameEffect effect,
    Offset origin,
    double cell,
    Size screen,
  ) {
    final random = Random(effect.id * 9127 + 37);
    final result = <_FxParticle>[];
    final confetti =
        effect.lines >= 4 || effect.kind == 'newBest' || effect.newBest;
    if (confetti) {
      for (var i = 0; i < 160; i++) {
        result.add(
          _FxParticle(
            Offset(
              random.nextDouble() * screen.width,
              -random.nextDouble() * screen.height * .4,
            ),
            Offset(
              (random.nextDouble() - .5) * 90,
              90 + random.nextDouble() * 190,
            ),
            2 + random.nextDouble() * 4,
            gameColors[random.nextInt(7)],
            confetti: true,
          ),
        );
      }
    }
    final perCell = effect.kind == 'place' ? 0 : 8;
    for (final point in effect.cells) {
      final color = gameColors[effect.colorByCell[point] ?? 0];
      for (var i = 0; i < perCell && result.length < 200; i++) {
        final angle = random.nextDouble() * pi * 2;
        final speed = 50 + random.nextDouble() * 125;
        result.add(
          _FxParticle(
            Offset(
              origin.dx + (point.y + .5) * cell,
              origin.dy + (point.x + .5) * cell,
            ),
            Offset(cos(angle) * speed, sin(angle) * speed),
            2.5 + random.nextDouble() * 4,
            color,
          ),
        );
      }
    }
    return result.take(200).toList();
  }
}

class _FxParticle {
  const _FxParticle(
    this.position,
    this.velocity,
    this.size,
    this.color, {
    this.confetti = false,
  });
  final Offset position;
  final Offset velocity;
  final double size;
  final Color color;
  final bool confetti;
}

class _GameFxPainter extends CustomPainter {
  _GameFxPainter(
    this.effects, {
    required this.reduceEffects,
    required Listenable repaint,
  }) : super(repaint: repaint);
  final List<_ActiveFx> effects;
  final bool reduceEffects;

  @override
  void paint(Canvas canvas, Size size) {
    final now = DateTime.now();
    final particles =
        <({Offset position, double size, Color color, double opacity})>[];
    final cellPaint = Paint();
    final wavePaint = Paint()..style = PaintingStyle.stroke;
    for (final fx in effects) {
      final elapsed = now.difference(fx.started).inMilliseconds / 1000;
      final progress = (elapsed / 1.2).clamp(0.0, 1.0);
      if (fx.event.kind == 'clear' ||
          fx.event.kind == 'revive' ||
          fx.event.kind == 'bomb' ||
          fx.event.kind == 'hammer') {
        for (var i = 0; i < fx.orderedCells.length; i++) {
          final cell = fx.orderedCells[i];
          final delay = (i % 8) * .018;
          final phase = ((elapsed - delay) / .36).clamp(0.0, 1.0);
          if (phase >= 1) continue;
          final scale = phase < .24
              ? 1 + .32 * (phase / .24)
              : 1.32 * (1 - (phase - .24) / .76);
          final center = Offset(
            fx.boardOrigin.dx + (cell.y + .5) * fx.cellSize,
            fx.boardOrigin.dy + (cell.x + .5) * fx.cellSize,
          );
          final base = gameColors[fx.event.colorByCell[cell] ?? 0];
          final rect = Rect.fromCenter(
            center: center,
            width: fx.cellSize * scale,
            height: fx.cellSize * scale,
          );
          cellPaint.color = Color.lerp(
            base,
            Colors.white,
            (1 - phase).clamp(0.0, .9),
          )!.withValues(alpha: 1 - phase * .4);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, Radius.circular(7 * scale)),
            cellPaint,
          );
        }
      }
      if (fx.event.lines >= 2) {
        final center =
            fx.boardOrigin + Offset(fx.cellSize * 4, fx.cellSize * 4);
        final wave = (elapsed / .68).clamp(0.0, 1.0);
        wavePaint
          ..strokeWidth = 3 * (1 - wave) + .5
          ..color = const Color(0xFF22C5E2).withValues(alpha: (1 - wave) * .62);
        canvas.drawCircle(center, fx.cellSize * 5.5 * wave, wavePaint);
      }
      for (final particle in fx.particles) {
        final age = elapsed / (particle.confetti ? 1.15 : .72);
        if (age < 0 || age >= 1) continue;
        final pos =
            particle.position +
            Offset(
              particle.velocity.dx * elapsed,
              particle.velocity.dy * elapsed +
                  (particle.confetti ? 0 : 170 * elapsed * elapsed),
            );
        particles.add((
          position: pos,
          size: particle.size * (particle.confetti ? 1 : (1 - age * .55)),
          color: particle.color,
          opacity: (1 - age).clamp(0.0, 1.0),
        ));
      }
      if (fx.event.points > 0) {
        final center =
            fx.boardOrigin +
            Offset(fx.cellSize * 4, fx.cellSize * 3.7 - progress * 36);
        _drawText(
          canvas,
          '+${fx.event.points}',
          center,
          24,
          orangePlay.withValues(alpha: (1 - progress).clamp(0.0, 1.0)),
          bold: true,
        );
      }
      if (fx.event.combo >= 2) {
        final levelColor = fx.event.combo >= 4
            ? Color.lerp(
                const Color(0xFFFFB800),
                const Color(0xFF74E9D1),
                .5 + .5 * sin(elapsed * 10),
              )!
            : fx.event.combo == 3
            ? const Color(0xFFBD8CFF)
            : const Color(0xFF4A7DFF);
        final scale = Curves.elasticOut.transform(progress.clamp(0.0, 1.0));
        final center =
            fx.boardOrigin + Offset(fx.cellSize * 4, fx.cellSize * 4.35);
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.scale(scale);
        _drawText(
          canvas,
          'COMBO ×${fx.event.combo}',
          Offset.zero,
          28,
          levelColor,
          bold: true,
          shadow: true,
        );
        canvas.restore();
      }
      if (fx.event.lines >= 2) {
        final word = switch (fx.event.lines) {
          2 => 'DOUBLE!',
          3 => 'TRIPLE!',
          4 => 'QUAD!',
          _ => 'MEGA!',
        };
        _drawText(
          canvas,
          word,
          fx.boardOrigin + Offset(fx.cellSize * 4, -19),
          20,
          const Color(0xFFFFB800)
              .withValues(alpha: (1 - progress * .8).clamp(0.0, 1.0)),
          bold: true,
          shadow: true,
        );
      }
      if (fx.event.kind == 'newBest' || fx.event.newBest) {
        _drawText(
          canvas,
          'NEW BEST!',
          fx.boardOrigin + Offset(fx.cellSize * 4, -51),
          19,
          const Color(0xFFFFB800)
              .withValues(alpha: (1 - progress * .5).clamp(0.0, 1.0)),
          bold: true,
          shadow: true,
        );
      }
    }
    final particleLimit = reduceEffects ? 80 : 140;
    if (particles.length > particleLimit) {
      particles.removeRange(particleLimit, particles.length);
    }
    final paint = Paint()..style = PaintingStyle.fill;
    for (final particle in particles) {
      paint.color = particle.color.withValues(alpha: particle.opacity);
      if (particle.size < 3.5) {
        canvas.drawCircle(particle.position, particle.size, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: particle.position,
              width: particle.size * 1.7,
              height: particle.size,
            ),
            const Radius.circular(1),
          ),
          paint,
        );
      }
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center,
    double size,
    Color color, {
    bool bold = false,
    bool shadow = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
          letterSpacing: .8,
          shadows: shadow
              ? [Shadow(color: color.withValues(alpha: .7), blurRadius: 18)]
              : null,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _GameFxPainter oldDelegate) =>
      effects.isNotEmpty || oldDelegate.effects.isNotEmpty;
}
