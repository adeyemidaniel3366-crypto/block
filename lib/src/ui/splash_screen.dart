import 'dart:math' as math;

import 'package:flutter/material.dart';

class BlockDashSplashScreen extends StatefulWidget {
  const BlockDashSplashScreen({
    super.key,
    required this.onComplete,
    this.minimumDuration = const Duration(milliseconds: 1600),
  });

  final VoidCallback onComplete;
  final Duration minimumDuration;

  @override
  State<BlockDashSplashScreen> createState() => _BlockDashSplashScreenState();
}

class _BlockDashSplashScreenState extends State<BlockDashSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<double> _progress;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: widget.minimumDuration);

    _fade = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.0, 0.35, curve: Curves.easeIn),
    );

    _scale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _anim,
        curve: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
      ),
    );

    _progress = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.1, 0.95, curve: Curves.easeInOutCubic),
    );

    _anim.forward().whenComplete(_finish);
  }

  void _finish() {
    if (_completed || !mounted) return;
    _completed = true;
    widget.onComplete();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1033),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_anim.value > 0.5) {
            _anim.stop();
            _finish();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Deep radial gradient backdrop matching the reference artwork
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.0, -0.1),
                    radius: 1.25,
                    colors: [
                      Color(0xFF202A74),
                      Color(0xFF121748),
                      Color(0xFF090D2A),
                    ],
                    stops: [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),

            // Subtle animated ambient sparkle particles in background
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _anim,
                builder: (context, _) =>
                    CustomPaint(painter: _SplashParticlesPainter(_anim.value)),
              ),
            ),

            // Main splash screen visual (centered)
            Center(
              child: AnimatedBuilder(
                animation: _anim,
                builder: (context, child) => FadeTransition(
                  opacity: _fade,
                  child: Transform.scale(scale: _scale.value, child: child),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Image.asset(
                        'assets/branding/block_dash_splash.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bottom loading progress pill
            Positioned(
              left: 28,
              right: 28,
              bottom: 38,
              child: SafeArea(
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (context, _) {
                    final progressVal = _progress.value;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 12,
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF070B20)
                                .withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFF38478A)
                                  .withValues(alpha: 0.6),
                              width: 1.2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x35000000),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: progressVal,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFFB300),
                                    Color(0xFFFF8800),
                                    Color(0xFFFF4D79),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x60FFA000),
                                    blurRadius: 6,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              size: 13,
                              color: Color(0xFFFFC72C),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              progressVal >= 0.99
                                  ? 'READY!'
                                  : 'LOADING BLOCK DASH...',
                              style: const TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                                color: Color(0xFFD4E1FF),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashParticlesPainter extends CustomPainter {
  _SplashParticlesPainter(this.progress);
  final double progress;

  static final List<math.Point<double>> _points = List.generate(
    28,
    (i) => math.Point(
      (math.sin(i * 991.0) * 0.5 + 0.5),
      (math.cos(i * 337.0) * 0.5 + 0.5),
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < _points.length; i++) {
      final p = _points[i];
      final phase = (progress * 2.5 + i * 0.2) % 1.0;
      final opacity = math.sin(phase * math.pi) * 0.55;
      if (opacity <= 0) continue;

      paint.color =
          (i % 3 == 0
                  ? const Color(0xFFFFD54F)
                  : (i % 3 == 1
                        ? const Color(0xFF64B5F6)
                        : const Color(0xFFE040FB)))
              .withValues(alpha: opacity.clamp(0.0, 1.0));

      final x = p.x * size.width;
      final y = p.y * size.height;
      final r = 1.5 + (i % 3) * 1.2;

      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(_SplashParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
