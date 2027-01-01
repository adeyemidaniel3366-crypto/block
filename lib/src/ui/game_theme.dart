import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../ads/ad_service.dart';

// --- Color Palette matching the casual pastel 3D puzzle art style ---
const skyTop = Color(0xFF52AEFF);
const skyMid = Color(0xFF7ECCFF);
const skyBottom = Color(0xFFBCE6FF);

const orangePlay = Color(0xFFFF8800);
const orangePlayLight = Color(0xFFFFA62A);
const orangePlayDark = Color(0xFFDE5500);

const creamBg = Color(0xFFFFFBEF);
const creamBorder = Color(0xFFFEE7A8);
const creamText = Color(0xFF9E7238);

const mintBg = Color(0xFFF0FAF4);
const mintBorder = Color(0xFFBCEECE);
const mintText = Color(0xFF287950);

const lavenderBg = Color(0xFFF4F1FF);
const lavenderBorder = Color(0xFFDAD0FF);
const lavenderText = Color(0xFF5D4099);

const slateDark = Color(0xFF1B3252);
const slateMedium = Color(0xFF547397);
const slateLight = Color(0xFF8BA5C2);

// Backward-compatible color aliases
const ink = slateDark;
const inkLight = Color(0xFF2C486E);
const panel = Colors.white;
const panelLight = Color(0xFFF2F7FC);
const aqua = Color(0xFF22C5E2);
const gold = Color(0xFFFFB800);

// 7 Vibrant, juicy candy block colors (matching the floating puzzle pieces)
const gameColors = <Color>[
  Color(0xFFFF5277), // 0: Strawberry Pink
  Color(0xFFFF8E24), // 1: Tangerine Orange
  Color(0xFFFFC72C), // 2: Sunny Yellow
  Color(0xFF2ED573), // 3: Emerald Mint
  Color(0xFF22C5E2), // 4: Sky Aqua
  Color(0xFF4A7DFF), // 5: Royal Cobalt Blue
  Color(0xFFA855F7), // 6: Purple Amethyst
];

/// Formats numbers with commas (e.g. 128340 -> 128,340)
String formatNumber(int number) {
  final str = number.toString();
  final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
  return str.replaceAllMapped(reg, (match) => '${match[1]},');
}

ThemeData buildGameTheme() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  scaffoldBackgroundColor: skyBottom,
  colorScheme: ColorScheme.fromSeed(
    seedColor: skyTop,
    primary: orangePlay,
    brightness: Brightness.light,
  ),
  fontFamily: 'Roboto',
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontWeight: FontWeight.w900,
      letterSpacing: -1.2,
      color: slateDark,
    ),
    headlineMedium: TextStyle(
      fontWeight: FontWeight.w900,
      letterSpacing: -0.8,
      color: slateDark,
    ),
    titleLarge: TextStyle(fontWeight: FontWeight.w900, color: slateDark),
    titleMedium: TextStyle(fontWeight: FontWeight.w800, color: slateDark),
    bodyMedium: TextStyle(fontWeight: FontWeight.w600, color: slateDark),
    labelLarge: TextStyle(
      fontWeight: FontWeight.w900,
      letterSpacing: .5,
      color: slateDark,
    ),
  ),
);

/// The dreamy sky backdrop with layered fluffy clouds and floating 3D puzzle pieces
class GameSkyBackdrop extends StatelessWidget {
  const GameSkyBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [skyTop, skyMid, skyBottom],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: const RepaintBoundary(
          child: CustomPaint(painter: _SkyDecorPainter()),
        ),
      ),
      child,
    ],
  );
}

class _SkyDecorPainter extends CustomPainter {
  const _SkyDecorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawClouds(canvas, size);
    _drawSparklesAndHearts(canvas, size);
    _drawFloatingPuzzlePieces(canvas, size);
  }

  void _drawClouds(Canvas canvas, Size size) {
    // Upper soft clouds
    final cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.38)
      ..style = PaintingStyle.fill;

    _drawFluffyCloud(
      canvas,
      Offset(size.width * 0.32, size.height * 0.08),
      size.width * 0.35,
      cloudPaint,
    );
    _drawFluffyCloud(
      canvas,
      Offset(size.width * 0.92, size.height * 0.16),
      size.width * 0.3,
      cloudPaint,
    );
    _drawFluffyCloud(
      canvas,
      Offset(size.width * 0.05, size.height * 0.34),
      size.width * 0.32,
      cloudPaint,
    );
    _drawFluffyCloud(
      canvas,
      Offset(size.width * 0.95, size.height * 0.60),
      size.width * 0.36,
      cloudPaint,
    );

    // Bottom lush cumulus cloud horizon
    final bottomCloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    _drawFluffyCloud(
      canvas,
      Offset(size.width * 0.2, size.height * 0.94),
      size.width * 0.45,
      bottomCloudPaint,
    );
    _drawFluffyCloud(
      canvas,
      Offset(size.width * 0.65, size.height * 0.96),
      size.width * 0.5,
      bottomCloudPaint,
    );
    _drawFluffyCloud(
      canvas,
      Offset(size.width * 0.95, size.height * 0.92),
      size.width * 0.42,
      bottomCloudPaint,
    );
  }

  void _drawFluffyCloud(
    Canvas canvas,
    Offset center,
    double width,
    Paint paint,
  ) {
    final r = width * 0.28;
    canvas.drawCircle(center, r, paint);
    canvas.drawCircle(center + Offset(-r * 0.8, r * 0.2), r * 0.72, paint);
    canvas.drawCircle(center + Offset(r * 0.8, r * 0.2), r * 0.75, paint);
    canvas.drawCircle(center + Offset(r * 0.35, -r * 0.3), r * 0.8, paint);
    canvas.drawCircle(center + Offset(-r * 0.35, -r * 0.25), r * 0.76, paint);
  }

  void _drawSparklesAndHearts(Canvas canvas, Size size) {
    final sparklePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    // Small 4-point sparkle stars
    _drawSparkle(
      canvas,
      Offset(size.width * 0.12, size.height * 0.23),
      6,
      sparklePaint,
    );
    _drawSparkle(
      canvas,
      Offset(size.width * 0.92, size.height * 0.21),
      5,
      sparklePaint,
    );
    _drawSparkle(
      canvas,
      Offset(size.width * 0.09, size.height * 0.69),
      7,
      sparklePaint,
    );
    _drawSparkle(
      canvas,
      Offset(size.width * 0.88, size.height * 0.76),
      6,
      sparklePaint,
    );
    _drawSparkle(
      canvas,
      Offset(size.width * 0.15, size.height * 0.44),
      5,
      sparklePaint,
    );

    // Soft pastel hearts
    final heartPaint = Paint()
      ..color = const Color(0xFF8AC7FF).withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;

    _drawHeart(
      canvas,
      Offset(size.width * 0.78, size.height * 0.55),
      9,
      heartPaint,
    );
    _drawHeart(
      canvas,
      Offset(size.width * 0.92, size.height * 0.75),
      8,
      heartPaint,
    );
    _drawHeart(
      canvas,
      Offset(size.width * 0.24, size.height * 0.74),
      7,
      heartPaint,
    );
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    path.moveTo(center.dx, center.dy - radius);
    path.quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy);
    path.quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius);
    path.quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy);
    path.quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius);
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawHeart(Canvas canvas, Offset center, double size, Paint paint) {
    final path = Path();
    final w = size;
    final h = size;
    path.moveTo(center.dx, center.dy + h * 0.4);
    path.cubicTo(
      center.dx - w * 0.7,
      center.dy - h * 0.3,
      center.dx - w * 0.5,
      center.dy - h * 0.8,
      center.dx,
      center.dy - h * 0.4,
    );
    path.cubicTo(
      center.dx + w * 0.5,
      center.dy - h * 0.8,
      center.dx + w * 0.7,
      center.dy - h * 0.3,
      center.dx,
      center.dy + h * 0.4,
    );
    canvas.drawPath(path, paint);
  }

  void _drawFloatingPuzzlePieces(Canvas canvas, Size size) {
    // 1. Top-left Pink Jigsaw Piece (tilted -25 deg)
    _drawPuzzlePiece(
      canvas: canvas,
      center: Offset(size.width * 0.08, size.height * 0.08),
      size: 58,
      rotation: -0.42,
      baseColor: const Color(0xFFFF638A),
      topTab: true,
      rightTab: true,
      bottomTab: false,
      leftTab: false,
    );

    // 2. Top-right Orange Piece (tilted 18 deg)
    _drawPuzzlePiece(
      canvas: canvas,
      center: Offset(size.width * 0.95, size.height * 0.28),
      size: 56,
      rotation: 0.32,
      baseColor: const Color(0xFFFF9431),
      topTab: false,
      rightTab: true,
      bottomTab: true,
      leftTab: false,
    );

    // 3. Mid-left Orange/Yellow Piece (tilted -15 deg)
    _drawPuzzlePiece(
      canvas: canvas,
      center: Offset(size.width * 0.04, size.height * 0.58),
      size: 64,
      rotation: -0.26,
      baseColor: const Color(0xFFFF9D3B),
      topTab: true,
      rightTab: false,
      bottomTab: true,
      leftTab: false,
    );

    // 4. Bottom-left Mint/Teal Piece (tilted 28 deg)
    _drawPuzzlePiece(
      canvas: canvas,
      center: Offset(size.width * 0.10, size.height * 0.86),
      size: 68,
      rotation: 0.48,
      baseColor: const Color(0xFF42D79A),
      topTab: false,
      rightTab: true,
      bottomTab: false,
      leftTab: true,
    );

    // 5. Bottom-right Purple Jigsaw Piece (tilted -20 deg)
    _drawPuzzlePiece(
      canvas: canvas,
      center: Offset(size.width * 0.90, size.height * 0.84),
      size: 68,
      rotation: -0.36,
      baseColor: const Color(0xFF9E6BE6),
      topTab: true,
      rightTab: false,
      bottomTab: true,
      leftTab: true,
    );
  }

  void _drawPuzzlePiece({
    required Canvas canvas,
    required Offset center,
    required double size,
    required double rotation,
    required Color baseColor,
    required bool topTab,
    required bool rightTab,
    required bool bottomTab,
    required bool leftTab,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    final half = size / 2;
    final path = _buildPuzzlePath(
      half,
      topTab: topTab,
      rightTab: rightTab,
      bottomTab: bottomTab,
      leftTab: leftTab,
    );

    // 1. Soft Drop Shadow
    final shadowPaint = Paint()
      ..color = const Color(0x35103E6B)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.save();
    canvas.translate(0, 10);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    // 2. 3D Bottom Bevel Layer
    final darkerColor = Color.lerp(baseColor, Colors.black, 0.28)!;
    final bevelPaint = Paint()..color = darkerColor;
    canvas.save();
    canvas.translate(0, 7);
    canvas.drawPath(path, bevelPaint);
    canvas.restore();

    // 3. Main Face with Gradient
    final facePaint = Paint()
      ..shader =
          LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(baseColor, Colors.white, 0.24)!, baseColor],
          ).createShader(
            Rect.fromCenter(center: Offset.zero, width: size, height: size),
          );
    canvas.drawPath(path, facePaint);

    // 4. Inner Highlights (tactile soft rim)
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawPath(path, highlightPaint);

    canvas.restore();
  }

  Path _buildPuzzlePath(
    double h, {
    required bool topTab,
    required bool rightTab,
    required bool bottomTab,
    required bool leftTab,
  }) {
    final path = Path();
    final tabR = h * 0.36;

    // Top edge: -h to h along x at y = -h
    path.moveTo(-h, -h);
    if (topTab) {
      path.lineTo(-tabR * 0.7, -h);
      path.cubicTo(
        -tabR * 0.9,
        -h - tabR * 0.9,
        tabR * 0.9,
        -h - tabR * 0.9,
        tabR * 0.7,
        -h,
      );
    }
    path.lineTo(h, -h);

    // Right edge: -h to h along y at x = h
    if (rightTab) {
      path.lineTo(h, -tabR * 0.7);
      path.cubicTo(
        h + tabR * 0.9,
        -tabR * 0.9,
        h + tabR * 0.9,
        tabR * 0.9,
        h,
        tabR * 0.7,
      );
    }
    path.lineTo(h, h);

    // Bottom edge: h to -h along x at y = h
    if (bottomTab) {
      path.lineTo(tabR * 0.7, h);
      path.cubicTo(
        tabR * 0.9,
        h + tabR * 0.9,
        -tabR * 0.9,
        h + tabR * 0.9,
        -tabR * 0.7,
        h,
      );
    }
    path.lineTo(-h, h);

    // Left edge: h to -h along y at x = -h
    if (leftTab) {
      path.lineTo(-h, tabR * 0.7);
      path.cubicTo(
        -h - tabR * 0.9,
        tabR * 0.9,
        -h - tabR * 0.9,
        -tabR * 0.9,
        -h,
        -tabR * 0.7,
      );
    }
    path.lineTo(-h, -h);
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The bold 3D puffy cartoon "BLOCK DASH" title
class BlockDashTitle extends StatelessWidget {
  const BlockDashTitle({super.key, this.fontSize = 52});
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    const bevelColor = Color(0xFF5BA2DB);
    const bevelColorDark = Color(0xFF4A8EC5);

    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: fontSize,
          height: 0.96,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.2,
          color: Colors.white,
          shadows: const [
            // Extruded 3D bevel downward
            Shadow(color: bevelColor, offset: Offset(0, 1), blurRadius: 0),
            Shadow(color: bevelColor, offset: Offset(0, 2), blurRadius: 0),
            Shadow(color: bevelColor, offset: Offset(0, 3), blurRadius: 0),
            Shadow(color: bevelColor, offset: Offset(0, 4), blurRadius: 0),
            Shadow(color: bevelColorDark, offset: Offset(0, 5), blurRadius: 0),
            Shadow(
              color: bevelColorDark,
              offset: Offset(0, 6.5),
              blurRadius: 0,
            ),
            Shadow(
              color: Color(0x380F426F),
              offset: Offset(0, 12),
              blurRadius: 10,
            ),
          ],
        ),
        children: const [
          TextSpan(text: 'BLOCK\n'),
          TextSpan(text: 'DASH'),
        ],
      ),
    );
  }
}

typedef BlockBurstTitle = BlockDashTitle;

/// The arched-crown squircle stat card (Best Score, Coins, Hammers)
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.bgColor,
    required this.borderColor,
    required this.labelColor,
    this.valueColor = slateDark,
  });

  final Widget icon;
  final String label;
  final String value;
  final Color bgColor;
  final Color borderColor;
  final Color labelColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) => Container(
    height: 106,
    decoration: BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: borderColor, width: 2.2),
      boxShadow: [
        BoxShadow(
          color: const Color(0x1A14406B),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Top protruding icon badge / arched crown
        Positioned(
          top: -14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 2.2),
            ),
            child: SizedBox(width: 32, height: 32, child: Center(child: icon)),
          ),
        ),
        // Content
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 24, 6, 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: labelColor,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: valueColor,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// The giant juicy 3D orange play button with bouncy press animation
class PuffyPlayButton extends StatefulWidget {
  const PuffyPlayButton({
    super.key,
    required this.onTap,
    this.width = 240,
    this.height = 135,
  });

  final VoidCallback onTap;
  final double width;
  final double height;

  @override
  State<PuffyPlayButton> createState() => _PuffyPlayButtonState();
}

class _PuffyPlayButtonState extends State<PuffyPlayButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    const bevelHeight = 10.0;
    final currentBevel = _isPressed ? 3.0 : bevelHeight;
    final verticalTranslate = _isPressed ? bevelHeight - currentBevel : 0.0;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTap: widget.onTap,
      onTapCancel: () => setState(() => _isPressed = false),
      child: Transform.translate(
        offset: Offset(0, verticalTranslate),
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: Stack(
            children: [
              // 1. Bottom 3D bevel / base edge
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: widget.height - 4,
                child: Container(
                  decoration: BoxDecoration(
                    color: orangePlayDark,
                    borderRadius: BorderRadius.circular(38),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0x35652600),
                        blurRadius: 18,
                        offset: Offset(0, 10 - verticalTranslate),
                      ),
                    ],
                  ),
                ),
              ),
              // 2. Main Play Button Face
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: currentBevel,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [orangePlayLight, orangePlay],
                    ),
                    borderRadius: BorderRadius.circular(38),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 2.2,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      decoration: const BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x28000000),
                            blurRadius: 6,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        size: 78,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Circular white 3D button (used for Settings, Pause, Sound, Vibration, Home)
class Circular3DButton extends StatefulWidget {
  const Circular3DButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.iconColor = const Color(0xFF5A9FE8),
    this.size = 48,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;
  final double size;
  final String? tooltip;

  @override
  State<Circular3DButton> createState() => _Circular3DButtonState();
}

class _Circular3DButtonState extends State<Circular3DButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const bevel = 4.0;
    final currentBevel = _pressed ? 1.0 : bevel;
    final yOffset = _pressed ? bevel - currentBevel : 0.0;

    Widget button = GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      onTapCancel: () => setState(() => _pressed = false),
      child: Transform.translate(
        offset: Offset(0, yOffset),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            children: [
              // Bottom 3D rim
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: widget.size - 2,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFFC7DCF0),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x280E3860),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
              // White surface
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: currentBevel,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFE4F0FB),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      widget.icon,
                      color: widget.iconColor,
                      size: widget.size * 0.52,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}

/// Versatile 3D Pressable Juicy Button (Orange, Lavender, Mint, etc.)
class JuicyButton extends StatefulWidget {
  const JuicyButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.primaryColor = orangePlay,
    this.darkColor = orangePlayDark,
    this.textColor = Colors.white,
    this.height = 54,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color primaryColor;
  final Color darkColor;
  final Color textColor;
  final double height;
  final bool compact;

  @override
  State<JuicyButton> createState() => _JuicyButtonState();
}

class _JuicyButtonState extends State<JuicyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const bevel = 5.0;
    final currentBevel = _pressed ? 1.5 : bevel;
    final yOffset = _pressed ? bevel - currentBevel : 0.0;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      onTapCancel: () => setState(() => _pressed = false),
      child: Transform.translate(
        offset: Offset(0, yOffset),
        child: SizedBox(
          height: widget.height,
          child: Stack(
            children: [
              // Bottom bevel
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: widget.height - 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: widget.darkColor,
                    borderRadius: BorderRadius.circular(19),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x280D3558),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
              // Top face
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: currentBevel,
                child: Container(
                  decoration: BoxDecoration(
                    color: widget.primaryColor,
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1.8,
                    ),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 12 : 20,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        widget.icon,
                        size: widget.compact ? 18 : 22,
                        color: widget.textColor,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: widget.textColor,
                            fontWeight: FontWeight.w900,
                            fontSize: widget.compact ? 13 : 16,
                            letterSpacing: .3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Keep GameButton and StatPill as aliases for backward compatibility
typedef GameButton = JuicyButton;

class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.color = aqua,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFD6E8F7), width: 1.5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14103960),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: slateMedium,
                letterSpacing: .8,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: slateDark,
                height: 1.1,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// The bottom banner displaying real AdMob BannerAd when available,
/// or the reference styled cartoon banner card during loading / fallback.
class AdBannerCard extends StatelessWidget {
  const AdBannerCard({super.key});

  // Home and Game can briefly overlap while Flutter swaps screens. A stable
  // key reparents the single platform view instead of mounting the same ad twice.
  static final GlobalKey _bannerWidgetKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AdService.instance,
      builder: (context, _) {
        final adService = AdService.instance;
        final banner = adService.bannerAd;
        if (adService.adsEnabled && banner != null && adService.bannerLoaded) {
          return Container(
            height: banner.size.height.toDouble() + 6,
            alignment: Alignment.center,
            margin: const EdgeInsets.fromLTRB(16, 2, 16, 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD6E8F7), width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12103E6B),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: banner.size.width.toDouble(),
                height: banner.size.height.toDouble(),
                child: AdWidget(key: _bannerWidgetKey, ad: banner),
              ),
            ),
          );
        }

        // Sleek branded banner placeholder matching the reference art
        return Container(
          height: 52,
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFD6E8F7), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12103E6B),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome, size: 16, color: Color(0xFF7FA8CE)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      adService.lastBannerError != null
                          ? 'AD • AdMob Connected (${adService.forceTestAds ? "Test Mode" : "Live"})'
                          : 'AD • Enjoy Block Dash Premium — No Ads!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: slateMedium,
                      ),
                    ),
                    Text(
                      adService.lastBannerError != null
                          ? 'App ID: ca-app-pub-5079504347480400~9513671041'
                          : 'Upgrade Now',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: slateDark,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'Learn More',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF267CE8),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: Color(0xFF267CE8),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

typedef AdsPlaceholder = AdBannerCard;
