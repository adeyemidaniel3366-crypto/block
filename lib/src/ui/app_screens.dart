import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ads/ad_service.dart';
import '../game/game_controller.dart';
import '../l10n/app_strings.dart';
import 'game_screen.dart';
import 'game_theme.dart';

class AppScreens extends StatelessWidget {
  const AppScreens({super.key});

  @override
  Widget build(BuildContext context) => Consumer<GameController>(
    builder: (context, game, _) {
      return switch (game.screen) {
        AppScreen.home => HomeScreen(controller: game),
        AppScreen.game => GameScreen(controller: game),
        AppScreen.gameOver => GameOverScreen(controller: game),
        AppScreen.settings => SettingsScreen(controller: game),
        AppScreen.stats => StatsScreen(controller: game),
      };
    },
  );
}

/// The Home Screen faithfully copying the design from the reference image
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});
  final GameController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _autoTutorialChecked = false;

  GameController get controller => widget.controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_autoTutorialChecked) {
      _autoTutorialChecked = true;
      if (!controller.tutorialCompleted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || controller.screen != AppScreen.home) return;
          showDialog(
            context: context,
            builder: (context) =>
                InteractiveTutorialDialog(controller: controller),
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    final claimableGoals = controller.claimableDailyGoalsCount;

    return Scaffold(
      body: GameSkyBackdrop(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              children: [
                // Top Bar: Tutorial, Daily Goals, Stats on left; Settings on right
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(
                    children: [
                      Circular3DButton(
                        icon: Icons.help_outline_rounded,
                        size: 44,
                        iconColor: const Color(0xFF9E6BE6),
                        tooltip: s.tutorialTitle,
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => InteractiveTutorialDialog(
                              controller: controller,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Circular3DButton(
                            icon: Icons.flag_rounded,
                            size: 44,
                            iconColor: const Color(0xFFFF8800),
                            tooltip: s.dailyGoalsTitle,
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (context) =>
                                    DailyGoalsDialog(controller: controller),
                              );
                            },
                          ),
                          if (claimableGoals > 0)
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF5277),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  '$claimableGoals',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      Circular3DButton(
                        icon: Icons.bar_chart_rounded,
                        size: 44,
                        iconColor: const Color(0xFF287950),
                        tooltip: s.statsTitle,
                        onTap: controller.openStats,
                      ),
                      const Spacer(),
                      Circular3DButton(
                        icon: Icons.settings_rounded,
                        size: 48,
                        iconColor: const Color(0xFF5A9FE8),
                        tooltip: 'Settings',
                        onTap: controller.openSettings,
                      ),
                    ],
                  ),
                ),

                // Main Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        const SizedBox(height: 4),

                        // Bubbly 3D Cartoon Title: BLOCK DASH
                        const BlockBurstTitle(fontSize: 54),

                        const SizedBox(height: 8),

                        // 3 Stat Cards in a row: BEST SCORE | COINS | HAMMERS
                        Row(
                          children: [
                            Expanded(
                              child: StatCard(
                                icon: const _StarIconWithSparkles(),
                                label: s.bestScore,
                                value: formatNumber(controller.bestScore),
                                bgColor: creamBg,
                                borderColor: creamBorder,
                                labelColor: creamText,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StatCard(
                                icon: const _CoinsStackIcon(),
                                label: s.coins,
                                value: formatNumber(controller.coins),
                                bgColor: mintBg,
                                borderColor: mintBorder,
                                labelColor: mintText,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StatCard(
                                icon: const _WoodenHammerIcon(),
                                label: s.hammers,
                                value: formatNumber(controller.hammers),
                                bgColor: lavenderBg,
                                borderColor: lavenderBorder,
                                labelColor: lavenderText,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Giant Juicy Orange Play Button
                        PuffyPlayButton(
                          width: constraints.maxWidth > 320 ? 250 : 220,
                          height: 135,
                          onTap: () => controller.startGame(),
                        ),

                        const SizedBox(height: 6),

                        // Daily Bonus Available badge (Expands into Weekly Login Bonus)
                        _DailyBonusBadge(
                          canClaim: controller.canClaimDailyBonus,
                          label: controller.canClaimDailyBonus
                              ? s.dailyBonusAvailable
                              : s.dailyBonusClaimed,
                          onClaim: () {
                            showDialog(
                              context: context,
                              builder: (context) =>
                                  WeeklyLoginDialog(controller: controller),
                            );
                          },
                        ),

                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                ),

                // Bottom Banner matching image
                const AdBannerCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Golden Star with subtle sparkles for the Best Score card
class _StarIconWithSparkles extends StatelessWidget {
  const _StarIconWithSparkles();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: const [
      Icon(Icons.star_rounded, size: 28, color: Color(0xFFFFB800)),
      Positioned(
        top: 0,
        right: 0,
        child: Icon(Icons.auto_awesome, size: 10, color: Color(0xFFFFD54F)),
      ),
    ],
  );
}

/// Stack of 2 golden coins with shine for the Coins card
class _CoinsStackIcon extends StatelessWidget {
  const _CoinsStackIcon();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 28,
    height: 28,
    child: Stack(
      children: const [
        Positioned(
          left: 0,
          top: 5,
          child: Icon(Icons.circle, size: 19, color: Color(0xFFFFC107)),
        ),
        Positioned(
          right: 0,
          bottom: 2,
          child: Icon(Icons.circle, size: 20, color: Color(0xFFFFB300)),
        ),
        Positioned(
          right: 4,
          bottom: 6,
          child: Icon(Icons.circle, size: 12, color: Color(0xFFFFE082)),
        ),
      ],
    ),
  );
}

/// Cartoon Wooden Hammer icon for the Hammers card
class _WoodenHammerIcon extends StatelessWidget {
  const _WoodenHammerIcon();

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -0.35,
    child: const Icon(
      Icons.hardware_rounded,
      size: 24,
      color: Color(0xFF8E65D4),
    ),
  );
}

/// Interactive Daily Bonus pill
class _DailyBonusBadge extends StatelessWidget {
  const _DailyBonusBadge({
    required this.canClaim,
    required this.onClaim,
    this.label,
  });
  final bool canClaim;
  final VoidCallback onClaim;
  final String? label;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onClaim,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: canClaim ? const Color(0xFFBCEECE) : const Color(0xFFD6E4F0),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1014385C),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🎁', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 7),
          Text(
            label ??
                (canClaim ? 'Daily Bonus Available!' : 'Daily Bonus Claimed!'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: canClaim ? const Color(0xFF1B4D3E) : slateMedium,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Settings Screen with bright casual styling, localization, and AdMob configuration
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    return Scaffold(
      body: GameSkyBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 20, 16),
                child: Row(
                  children: [
                    Circular3DButton(
                      icon: Icons.arrow_back_rounded,
                      size: 44,
                      iconColor: const Color(0xFF5A9FE8),
                      onTap: controller.closeSettings,
                    ),
                    const SizedBox(width: 14),
                    Text(
                      s.settings,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                        fontSize: 20,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: Color(0x350A365C),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    _SettingCard(
                      icon: Icons.volume_up_rounded,
                      iconColor: const Color(0xFF22C5E2),
                      title: 'Sound',
                      subtitle: 'Game sounds and combo harmonic audio',
                      value: controller.soundEnabled,
                      onChanged: controller.setSound,
                    ),
                    const SizedBox(height: 12),
                    _SettingCard(
                      icon: Icons.vibration_rounded,
                      iconColor: const Color(0xFFA855F7),
                      title: 'Vibration',
                      subtitle: 'Haptic taps and clear feedback',
                      value: controller.vibrationEnabled,
                      onChanged: controller.setVibration,
                    ),
                    const SizedBox(height: 12),
                    _SettingCard(
                      icon: Icons.auto_awesome_rounded,
                      iconColor: const Color(0xFFFFB300),
                      title: 'Reduce effects',
                      subtitle: 'Fewer particles and no screen shake',
                      value: controller.reduceEffects,
                      onChanged: controller.setReduceEffects,
                    ),
                    const SizedBox(height: 12),

                    // Language Picker Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFD6E8F7),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.language_rounded,
                                color: Color(0xFF4A7DFF),
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                s.languageLabel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: slateDark,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final lang in AppLanguage.values)
                                ChoiceChip(
                                  label: Text(
                                    '${lang.flag} ${lang.displayName}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      color:
                                          controller.languageCode == lang.code
                                          ? Colors.white
                                          : slateDark,
                                    ),
                                  ),
                                  selected:
                                      controller.languageCode == lang.code,
                                  selectedColor: orangePlay,
                                  backgroundColor: const Color(0xFFF0F6FD),
                                  onSelected: (_) =>
                                      controller.setLanguage(lang.code),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    const SizedBox(height: 20),
                    JuicyButton(
                      label: s.tutorialTitle,
                      icon: Icons.school_rounded,
                      primaryColor: const Color(0xFF9E6BE6),
                      darkColor: const Color(0xFF7545B8),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) =>
                              InteractiveTutorialDialog(controller: controller),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    JuicyButton(
                      label: s.statsTitle,
                      icon: Icons.bar_chart_rounded,
                      primaryColor: const Color(0xFF22C5E2),
                      darkColor: const Color(0xFF149CB5),
                      onTap: controller.openStats,
                    ),
                    const SizedBox(height: 10),
                    JuicyButton(
                      label: 'RESET BEST SCORE',
                      icon: Icons.restart_alt_rounded,
                      primaryColor: const Color(0xFFFF5277),
                      darkColor: const Color(0xFFC9284D),
                      onTap: () => _confirmReset(context),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFD6E8F7),
                          width: 1.5,
                        ),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BLOCK DASH',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                              color: slateDark,
                              fontSize: 15,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Version 1.0.0 • Original block-placement puzzle game',
                            style: TextStyle(color: slateMedium, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Reset best score?',
          style: TextStyle(color: slateDark, fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Your personal best will be cleared from this device.',
          style: TextStyle(color: slateMedium),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'CANCEL',
              style: TextStyle(fontWeight: FontWeight.w900, color: slateMedium),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF5277),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'RESET',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) await controller.resetBest();
  }
}

class _SettingCard extends StatelessWidget {
  const _SettingCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFD6E8F7), width: 1.5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1014385C),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: slateDark,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: slateMedium, fontSize: 11),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeTrackColor: orangePlay,
        ),
      ],
    ),
  );
}

/// Game Over Screen matching the bubbly pastel aesthetic
class GameOverScreen extends StatefulWidget {
  const GameOverScreen({super.key, required this.controller});
  final GameController controller;

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen> {
  String? _adMessage;
  bool _requestingAd = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller.showInterstitialAfterGameOver &&
        AdService.instance.adsEnabled) {
      Future<void>.delayed(const Duration(milliseconds: 500), () async {
        if (!mounted || widget.controller.screen != AppScreen.gameOver) return;
        await AdService.instance.showInterstitialIfReady();
        widget.controller.markInterstitialShown();
      });
    }
  }

  Future<void> _revive() async {
    if (_requestingAd || widget.controller.reviveUsed) return;
    setState(() {
      _requestingAd = true;
      _adMessage = null;
    });
    var earned = false;
    final ready = await AdService.instance.showRewarded(
      onEarnedReward: () {
        earned = true;
        widget.controller.revive();
      },
    );
    if (!mounted) return;
    setState(() {
      _requestingAd = false;
      if (!earned) {
        _adMessage = ready
            ? 'Watch the full ad to revive.'
            : 'Reward ad is not ready yet.';
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: GameSkyBackdrop(
      child: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 14,
              left: 35,
              right: 35,
              child: IgnorePointer(
                child: Opacity(
                  opacity: .35,
                  child: _GameOverBoard(board: widget.controller.board),
                ),
              ),
            ),
            Column(
              children: [
                const Spacer(),
                TweenAnimationBuilder<Offset>(
                  tween: Tween(begin: const Offset(0, .2), end: Offset.zero),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  builder: (context, offset, child) =>
                      FractionalTranslation(translation: offset, child: child),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 22),
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: const Color(0xFFD6E8F7),
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x350A365C),
                          blurRadius: 35,
                          offset: Offset(0, 18),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3CD),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFFFE082),
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.emoji_events_rounded,
                            color: Color(0xFFFFB800),
                            size: 36,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'RUN COMPLETE',
                          style: TextStyle(
                            color: slateMedium,
                            fontSize: 11,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'GAME OVER',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                            color: slateDark,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TweenAnimationBuilder<double>(
                          tween: Tween(
                            begin: 0,
                            end: widget.controller.score.toDouble(),
                          ),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) => Text(
                            formatNumber(value.round()),
                            style: const TextStyle(
                              color: orangePlay,
                              fontWeight: FontWeight.w900,
                              fontSize: 52,
                              height: 1,
                            ),
                          ),
                        ),
                        const Text(
                          'FINAL SCORE',
                          style: TextStyle(
                            color: slateMedium,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: creamBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: creamBorder, width: 1.5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFFFB800),
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'BEST  ${formatNumber(widget.controller.bestScore)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: slateDark,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.controller.newBestThisGame) ...[
                          const SizedBox(height: 10),
                          const Text(
                            '✦  NEW BEST SCORE!  ✦',
                            style: TextStyle(
                              color: Color(0xFFFF9800),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        if (!widget.controller.reviveUsed)
                          SizedBox(
                            width: double.infinity,
                            child: JuicyButton(
                              label: _requestingAd
                                  ? 'LOADING AD…'
                                  : 'REVIVE • WATCH AD',
                              icon: Icons.play_circle_outline_rounded,
                              primaryColor: const Color(0xFF9E6BE6),
                              darkColor: const Color(0xFF7545B8),
                              onTap: _requestingAd ? () {} : _revive,
                            ),
                          ),
                        if (_adMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _adMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFD32F2F),
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: JuicyButton(
                            label: 'PLAY AGAIN',
                            icon: Icons.replay_rounded,
                            primaryColor: orangePlay,
                            darkColor: orangePlayDark,
                            onTap: () => widget.controller.startGame(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: widget.controller.goHome,
                          icon: const Icon(
                            Icons.home_rounded,
                            size: 20,
                            color: slateMedium,
                          ),
                          label: const Text(
                            'BACK TO HOME',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              letterSpacing: .5,
                              color: slateMedium,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _GameOverBoard extends StatelessWidget {
  const _GameOverBoard({required this.board});
  final List<List<int?>> board;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final pitch = constraints.maxWidth / 8;
        final cell = pitch * .88;
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD6E8F7), width: 2),
          ),
          child: Stack(
            children: [
              for (var row = 0; row < 8; row++)
                for (var col = 0; col < 8; col++)
                  Positioned(
                    left: col * pitch + pitch * .06,
                    top: row * pitch + pitch * .06,
                    width: cell,
                    height: cell,
                    child: Container(
                      decoration: BoxDecoration(
                        color: board[row][col] == null
                            ? const Color(0xFFE5F1FB)
                            : Color.lerp(
                                gameColors[board[row][col]!],
                                Colors.grey,
                                .6,
                              ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    ),
  );
}

/// Modal dialog expanding Daily Bonus into an interactive 7-Day Weekly Login Bonus
class WeeklyLoginDialog extends StatefulWidget {
  const WeeklyLoginDialog({super.key, required this.controller});
  final GameController controller;

  @override
  State<WeeklyLoginDialog> createState() => _WeeklyLoginDialogState();
}

class _WeeklyLoginDialogState extends State<WeeklyLoginDialog> {
  String? _message;
  bool _adLoading = false;

  GameController get game => widget.controller;

  Future<void> _claimDoubleReward() async {
    if (_adLoading) return;
    setState(() {
      _adLoading = true;
      _message = null;
    });

    var earned = false;
    final ready = await AdService.instance.showRewarded(
      onEarnedReward: () {
        earned = true;
        game.claimWeeklyReward(doubleReward: true);
      },
    );

    if (!mounted) return;
    setState(() {
      _adLoading = false;
      if (earned) {
        _message = '🎉 2× Double Reward Claimed!';
      } else {
        _message = ready
            ? 'Watch full ad to double rewards.'
            : 'Ad not ready. Try normal claim!';
      }
    });
  }

  Future<void> _claimMysteryGift() async {
    if (_adLoading) return;
    setState(() {
      _adLoading = true;
      _message = null;
    });

    var earned = false;
    final ready = await AdService.instance.showRewarded(
      onEarnedReward: () {
        earned = true;
        game.claimMysteryAdGift();
      },
    );

    if (!mounted) return;
    setState(() {
      _adLoading = false;
      if (earned) {
        _message = '🎁 Mystery Gift Claimed: +60 Coins & Power-up!';
      } else {
        _message = ready
            ? 'Watch full ad to get mystery gift.'
            : 'Ad not ready yet.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final canClaim = game.canClaimDailyBonus;
    final currentDay = game.weeklyStreak.clamp(1, 7);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFFD6E8F7), width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x350A365C),
              blurRadius: 36,
              offset: Offset(0, 16),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Bar: Title & Close Button
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: creamBg,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: creamBorder, width: 2),
                  ),
                  child: const Center(
                    child: Text('🎁', style: TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'WEEKLY LOGIN BONUS',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: slateDark,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        'Login daily to claim special gifts!',
                        style: TextStyle(
                          fontSize: 12,
                          color: slateMedium,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Circular3DButton(
                  icon: Icons.close_rounded,
                  size: 38,
                  iconColor: slateMedium,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // 7 Days Grid: Top 4 days, Bottom 3 days with Day 7 as Big Mega Chest
            _buildDaysGrid(currentDay, canClaim),

            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(
                _message!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF287950),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],

            const SizedBox(height: 18),

            // Action Buttons
            if (canClaim) ...[
              SizedBox(
                width: double.infinity,
                child: JuicyButton(
                  label: 'CLAIM DAY $currentDay REWARD',
                  icon: Icons.check_circle_rounded,
                  primaryColor: orangePlay,
                  darkColor: orangePlayDark,
                  onTap: () {
                    game.claimWeeklyReward(doubleReward: false);
                    setState(() {
                      _message = '🎉 Day $currentDay reward claimed!';
                    });
                  },
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: JuicyButton(
                  label: _adLoading
                      ? 'LOADING AD…'
                      : 'CLAIM 2× DOUBLE WITH AD 🎬',
                  icon: Icons.smart_display_rounded,
                  primaryColor: const Color(0xFF9E6BE6),
                  darkColor: const Color(0xFF7545B8),
                  onTap: _claimDoubleReward,
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: mintBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: mintBorder, width: 1.5),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF287950),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        "Today's gift claimed! Come back tomorrow.",
                        style: TextStyle(
                          color: Color(0xFF287950),
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: JuicyButton(
                  label: _adLoading
                      ? 'LOADING AD…'
                      : 'WATCH AD FOR MYSTERY GIFT 🎁',
                  icon: Icons.card_giftcard_rounded,
                  primaryColor: const Color(0xFF22C5E2),
                  darkColor: const Color(0xFF149CB5),
                  onTap: _claimMysteryGift,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDaysGrid(int currentDay, bool canClaim) {
    return Column(
      children: [
        // Days 1 to 4
        Row(
          children: [
            for (var i = 1; i <= 4; i++) ...[
              Expanded(child: _buildDayCard(i, currentDay, canClaim)),
              if (i < 4) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 8),
        // Days 5, 6, and Day 7 (expanded)
        Row(
          children: [
            Expanded(child: _buildDayCard(5, currentDay, canClaim)),
            const SizedBox(width: 8),
            Expanded(child: _buildDayCard(6, currentDay, canClaim)),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: _buildDayCard(7, currentDay, canClaim, isMega: true),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDayCard(
    int day,
    int currentDay,
    bool canClaim, {
    bool isMega = false,
  }) {
    final reward = GameController.weeklyRewards[day - 1];
    final isPastClaimed = day < currentDay || (day == currentDay && !canClaim);
    final isToday = day == currentDay;

    Color bg;
    Color border;
    if (isPastClaimed) {
      bg = const Color(0xFFE8F7EE);
      border = const Color(0xFFBCEECE);
    } else if (isToday && canClaim) {
      bg = isMega ? const Color(0xFFFFF9E6) : creamBg;
      border = isMega ? const Color(0xFFFFB800) : orangePlay;
    } else {
      bg = const Color(0xFFF4F8FD);
      border = const Color(0xFFE0ECF8);
    }

    return Container(
      height: 88,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: border,
          width: isToday && canClaim ? 2.5 : 1.5,
        ),
        boxShadow: isToday && canClaim
            ? [
                BoxShadow(
                  color: orangePlay.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Text(
            isMega ? 'DAY 7 • MEGA' : 'DAY $day',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w900,
              color: isToday && canClaim ? orangePlayDark : slateMedium,
              letterSpacing: 0.4,
            ),
          ),
          FittedBox(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isPastClaimed)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF287950),
                    size: 24,
                  )
                else if (isMega) ...const [
                  Text('🎁', style: TextStyle(fontSize: 22)),
                ] else if (day == 2) ...const [
                  Text('🔨', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 2),
                  Icon(Icons.circle, size: 12, color: Color(0xFFFFB300)),
                ] else if (day == 4) ...const [
                  Text('🔄', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 2),
                  Icon(Icons.circle, size: 12, color: Color(0xFFFFB300)),
                ] else if (day == 6) ...const [
                  Text('💣', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 2),
                  Icon(Icons.circle, size: 12, color: Color(0xFFFFB300)),
                ] else
                  const Icon(Icons.circle, size: 18, color: Color(0xFFFFB300)),
              ],
            ),
          ),
          Text(
            isPastClaimed ? 'CLAIMED' : reward.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
              color: isPastClaimed ? const Color(0xFF287950) : slateDark,
            ),
          ),
        ],
      ),
    );
  }
}

/// Personal Statistics Screen showing Best Score, Best Combo, Longest Run,
/// Total Lines Cleared, Total Blocks Placed, and Games Played.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    return Scaffold(
      body: GameSkyBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 20, 16),
                child: Row(
                  children: [
                    Circular3DButton(
                      icon: Icons.arrow_back_rounded,
                      size: 44,
                      iconColor: const Color(0xFF5A9FE8),
                      onTap: controller.closeStats,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        s.statsTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                          fontSize: 19,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Color(0x350A365C),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    _StatRowCard(
                      icon: Icons.emoji_events_rounded,
                      color: const Color(0xFFFFB800),
                      title: s.bestScore,
                      value: formatNumber(controller.bestScore),
                    ),
                    const SizedBox(height: 12),
                    _StatRowCard(
                      icon: Icons.bolt_rounded,
                      color: orangePlay,
                      title: s.bestCombo,
                      value: '×${controller.bestCombo}',
                    ),
                    const SizedBox(height: 12),
                    _StatRowCard(
                      icon: Icons.trending_up_rounded,
                      color: const Color(0xFF2ED573),
                      title: s.longestRun,
                      value: formatNumber(controller.longestRunPieces),
                    ),
                    const SizedBox(height: 12),
                    _StatRowCard(
                      icon: Icons.auto_awesome_mosaic_rounded,
                      color: const Color(0xFF22C5E2),
                      title: s.linesCleared,
                      value: formatNumber(controller.totalLinesCleared),
                    ),
                    const SizedBox(height: 12),
                    _StatRowCard(
                      icon: Icons.extension_rounded,
                      color: const Color(0xFF9E6BE6),
                      title: 'Total Blocks Placed',
                      value: formatNumber(controller.totalPiecesPlaced),
                    ),
                    const SizedBox(height: 12),
                    _StatRowCard(
                      icon: Icons.sports_esports_rounded,
                      color: const Color(0xFFFF5277),
                      title: s.gamesPlayed,
                      value: formatNumber(controller.gamesPlayed),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatRowCard extends StatelessWidget {
  const _StatRowCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFD6E8F7), width: 2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1214385C),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: slateDark,
              fontSize: 14,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: color,
            fontSize: 22,
          ),
        ),
      ],
    ),
  );
}

/// Optional Daily Goals Dialog (Clear lines, reach combo level, place blocks)
class DailyGoalsDialog extends StatefulWidget {
  const DailyGoalsDialog({super.key, required this.controller});
  final GameController controller;

  @override
  State<DailyGoalsDialog> createState() => _DailyGoalsDialogState();
}

class _DailyGoalsDialogState extends State<DailyGoalsDialog> {
  GameController get game => widget.controller;

  @override
  Widget build(BuildContext context) {
    final goals = game.dailyGoals;
    final s = game.strings;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFFD6E8F7), width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x380B2F52),
              blurRadius: 30,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: creamBg,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: creamBorder, width: 2),
                  ),
                  child: const Icon(
                    Icons.flag_rounded,
                    color: orangePlay,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.dailyGoalsTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: slateDark,
                        ),
                      ),
                      const Text(
                        'Complete daily challenges for extra rewards!',
                        style: TextStyle(
                          fontSize: 12,
                          color: slateMedium,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Circular3DButton(
                  icon: Icons.close_rounded,
                  size: 38,
                  iconColor: slateMedium,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (final goal in goals) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: goal.claimed
                      ? const Color(0xFFE8F7EE)
                      : const Color(0xFFF4F8FD),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: goal.canClaim
                        ? orangePlay
                        : (goal.claimed
                              ? const Color(0xFFBCEECE)
                              : const Color(0xFFE0ECF8)),
                    width: goal.canClaim ? 2 : 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                goal.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: slateDark,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                goal.subtitle,
                                style: const TextStyle(
                                  color: slateMedium,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (goal.claimed)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF287950),
                            size: 26,
                          )
                        else if (goal.canClaim)
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: orangePlay,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              game.claimDailyGoal(goal.index);
                              setState(() {});
                            },
                            child: const Text(
                              'CLAIM',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              goal.rewardCoins > 0
                                  ? '+${goal.rewardCoins} 🪙'
                                  : '+${goal.rewardHammers} 🔨',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                                color: slateDark,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: goal.fraction,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFDCE9F7),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          goal.isCompleted
                              ? const Color(0xFF2ED573)
                              : orangePlay,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${goal.progress.clamp(0, goal.target)} / ${goal.target}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: slateMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Short Interactive 4-Step Tutorial explaining Placement, Clears, Combos,
/// Hammers/Power-Ups, and Optional Rewarded Ads.
class InteractiveTutorialDialog extends StatefulWidget {
  const InteractiveTutorialDialog({super.key, required this.controller});
  final GameController controller;

  @override
  State<InteractiveTutorialDialog> createState() =>
      _InteractiveTutorialDialogState();
}

class _InteractiveTutorialDialogState extends State<InteractiveTutorialDialog> {
  int _step = 0;

  static const _steps = [
    (
      emoji: '🧩',
      title: '1. Place & Replenish Blocks',
      body: 'Drag candy blocks from the bottom tray onto the 8×8 board. As soon as you drop a block, a new piece smoothly pops into that slot!',
    ),
    (
      emoji: '✨',
      title: '2. Clear Full Rows & Columns',
      body: 'Fill any complete 8-block horizontal row or vertical column to burst the line, score points, and earn coins.',
    ),
    (
      emoji: '🔥',
      title: '3. Chain Combos & Musical Chimes',
      body: 'Clear lines on consecutive moves to build ×2, ×3, ×4, and ×5+ Combo Streaks for massive bonus points and escalating musical fanfares!',
    ),
    (
      emoji: '🔨',
      title: '4. Hammers, Power-Ups & Optional Ads',
      body: 'Use Hammers (1 block), Bombs (3×3 blast), and Shuffles (reroll tray) anytime. Optional Rewarded Ads let you earn free power-ups, 2× daily gifts, or a second-chance Revive when out of moves!',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final current = _steps[_step];
    final isLast = _step == _steps.length - 1;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 390),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFFD6E8F7), width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x380B2F52),
              blurRadius: 30,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.controller.strings.tutorialTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: slateMedium,
                    letterSpacing: 0.8,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    widget.controller.completeTutorial();
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    'SKIP',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: slateMedium,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: creamBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: creamBorder, width: 2),
              ),
              alignment: Alignment.center,
              child: Text(current.emoji, style: const TextStyle(fontSize: 38)),
            ),
            const SizedBox(height: 16),
            Text(
              current.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: slateDark,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              current.body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: slateMedium,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _steps.length,
                (index) => Container(
                  width: index == _step ? 22 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: index == _step
                        ? orangePlay
                        : const Color(0xFFD6E8F7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: JuicyButton(
                label: isLast ? 'GOT IT! LET\'S PLAY' : 'NEXT',
                icon: isLast
                    ? Icons.check_circle_rounded
                    : Icons.arrow_forward_rounded,
                primaryColor: orangePlay,
                darkColor: orangePlayDark,
                onTap: () {
                  if (isLast) {
                    widget.controller.completeTutorial();
                    Navigator.of(context).pop();
                  } else {
                    setState(() => _step++);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
