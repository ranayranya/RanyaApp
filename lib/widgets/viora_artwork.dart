import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';

/// Renders either bundled image assets with optional AI color grading,
/// or procedural generative AI artwork (plus animated motion mode for Reels).
class VioraMediaView extends StatelessWidget {
  const VioraMediaView({
    super.key,
    required this.media,
    this.fit = BoxFit.cover,
    this.animate = false,
    this.animationProgress = 0.0,
    this.borderRadius,
  });

  final MediaContent media;
  final BoxFit fit;
  final bool animate;
  final double animationProgress;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (media.memoryBytes != null || media.assetPath != null) {
      final Widget imageWidget = media.memoryBytes != null
          ? Image.memory(
              media.memoryBytes!,
              fit: fit,
              errorBuilder: (_, __, ___) => _GenerativeCanvas(
                style: media.generativeStyle,
                palette: media.palette,
                seed: media.seed,
                progress: animationProgress,
              ),
            )
          : Image.asset(
              media.assetPath!,
              fit: fit,
              cacheWidth: 640,
              errorBuilder: (_, __, ___) => _GenerativeCanvas(
                style: media.generativeStyle,
                palette: media.palette,
                seed: media.seed,
                progress: animationProgress,
              ),
            );
      content = Stack(
        fit: StackFit.expand,
        children: [
          imageWidget,
          if (media.filterOverlay != null && media.filterIntensity > 0)
            Container(
              color: media.filterOverlay!
                  .withValues(alpha: media.filterIntensity.clamp(0.0, 0.7)),
            ),
          if (animate)
            IgnorePointer(
              child: CustomPaint(
                painter: _AmbientSparkPainter(
                  progress: animationProgress,
                  palette: media.palette,
                ),
              ),
            ),
        ],
      );
    } else {
      content = _GenerativeCanvas(
        style: media.generativeStyle,
        palette: media.palette,
        seed: media.seed,
        progress: animationProgress,
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: content);
    }
    return content;
  }
}

class _GenerativeCanvas extends StatelessWidget {
  const _GenerativeCanvas({
    required this.style,
    required this.palette,
    required this.seed,
    required this.progress,
  });

  final GenerativeArtStyle style;
  final List<Color> palette;
  final int seed;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _VioraArtPainter(
        style: style,
        palette: palette,
        seed: seed,
        progress: progress,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _VioraArtPainter extends CustomPainter {
  _VioraArtPainter({
    required this.style,
    required this.palette,
    required this.seed,
    required this.progress,
  });

  final GenerativeArtStyle style;
  final List<Color> palette;
  final int seed;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c0 = palette.isNotEmpty ? palette[0] : const Color(0xFF1E0B36);
    final c1 = palette.length > 1 ? palette[1] : VioraColors.electricViolet;
    final c2 = palette.length > 2 ? palette[2] : VioraColors.neonMagenta;

    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Color.lerp(c0, Colors.black, 0.35)!,
          c0,
          Color.lerp(c1, c0, 0.45)!,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final phase = progress * math.pi * 2;
    final rng = math.Random(seed);

    switch (style) {
      case GenerativeArtStyle.cosmicCrystal:
        _paintOrbs(canvas, size, [c1, c2, VioraColors.aiCyanSpark], phase);
        _paintCrystalFacet(canvas, size, c1, c2, phase);
      case GenerativeArtStyle.cyberRain:
        _paintOrbs(canvas, size, [c1, c2], phase);
        _paintCyberGrid(canvas, size, c1, c2, phase);
      case GenerativeArtStyle.lavenderWaves:
      case GenerativeArtStyle.auroraMesh:
        _paintAuroraWaves(canvas, size, c0, c1, c2, phase);
      case GenerativeArtStyle.amethystPortal:
        _paintPortalRings(canvas, size, c1, c2, phase);
      case GenerativeArtStyle.neonDunes:
        _paintDunes(canvas, size, c0, c1, c2, phase);
    }

    // Subtle starry shimmer
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.42);
    for (var i = 0; i < 24; i++) {
      final sx = rng.nextDouble() * size.width;
      final sy = rng.nextDouble() * size.height * 0.72;
      final r = 0.7 + rng.nextDouble() * 1.4;
      final twinkle = 0.5 + 0.5 * math.sin(phase + i);
      starPaint.color = Colors.white.withValues(alpha: 0.18 + 0.45 * twinkle);
      canvas.drawCircle(Offset(sx, sy), r, starPaint);
    }
  }

  void _paintOrbs(
      Canvas canvas, Size size, List<Color> colors, double phase) {
    for (var i = 0; i < colors.length; i++) {
      final cx =
          size.width * (0.25 + 0.5 * (i / colors.length)) + math.sin(phase + i) * 18;
      final cy =
          size.height * (0.3 + 0.35 * ((i % 2))) + math.cos(phase + i) * 16;
      final radius = size.shortestSide * (0.45 + 0.1 * i);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            colors[i].withValues(alpha: 0.55),
            colors[i].withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: radius));
      canvas.drawCircle(Offset(cx, cy), radius, paint);
    }
  }

  void _paintCrystalFacet(
      Canvas canvas, Size size, Color c1, Color c2, double phase) {
    final center = Offset(size.width * 0.5, size.height * 0.48);
    final r = size.shortestSide * 0.3;
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) + phase * 0.2 - math.pi / 2;
      final pt = Offset(
        center.dx + math.cos(angle) * r * (i.isEven ? 1.0 : 0.76),
        center.dy + math.sin(angle) * r * (i.isEven ? 1.15 : 0.85),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          c2.withValues(alpha: 0.78),
          c1.withValues(alpha: 0.35),
          Colors.white.withValues(alpha: 0.25),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawPath(path, fillPaint);

    final strokePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawPath(path, strokePaint);
  }

  void _paintCyberGrid(
      Canvas canvas, Size size, Color c1, Color c2, double phase) {
    final horizon = size.height * 0.56;
    final linePaint = Paint()
      ..color = c2.withValues(alpha: 0.32)
      ..strokeWidth = 1.1;

    // Perspective vertical lines
    final vanish = Offset(size.width * 0.5, horizon);
    for (var i = -6; i <= 6; i++) {
      final bottomX = size.width * 0.5 + i * (size.width * 0.14);
      canvas.drawLine(vanish, Offset(bottomX, size.height), linePaint);
    }

    // Horizontal scrolling lines
    for (var i = 1; i <= 8; i++) {
      final t = ((i / 8.0) + (phase / (math.pi * 2)) * 0.25) % 1.0;
      final y = horizon + math.pow(t, 1.8) * (size.height - horizon);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    // Neon sun / moon
    final sunCenter = Offset(size.width * 0.5, horizon * 0.62);
    final sunRadius = size.shortestSide * 0.2;
    final sunPaint = Paint()
      ..shader = LinearGradient(
        colors: [c2, c1],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromCircle(center: sunCenter, radius: sunRadius));
    canvas.drawCircle(sunCenter, sunRadius, sunPaint);
  }

  void _paintAuroraWaves(Canvas canvas, Size size, Color c0, Color c1, Color c2,
      double phase) {
    for (var layer = 0; layer < 4; layer++) {
      final path = Path();
      final baseHeight = size.height * (0.28 + layer * 0.17);
      path.moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 12) {
        final y = baseHeight +
            math.sin((x / size.width) * math.pi * 2.2 + phase + layer * 0.9) *
                (22 + layer * 6);
        path.lineTo(x, y);
      }
      path.lineTo(size.width, size.height);
      path.close();

      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(c1, c2, layer / 3)!.withValues(alpha: 0.42),
            c0.withValues(alpha: 0.15),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size);
      canvas.drawPath(path, paint);
    }
  }

  void _paintPortalRings(
      Canvas canvas, Size size, Color c1, Color c2, double phase) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    for (var i = 4; i >= 1; i--) {
      final radius = size.shortestSide * (0.12 * i) + math.sin(phase + i) * 4;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5 + i * 1.2
        ..color = Color.lerp(c1, c2, i / 4)!.withValues(alpha: 0.45);
      canvas.drawCircle(center, radius, paint);
    }
    final corePaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white.withValues(alpha: 0.8), c2, c1.withValues(alpha: 0.0)],
      ).createShader(
        Rect.fromCircle(center: center, radius: size.shortestSide * 0.28),
      );
    canvas.drawCircle(center, size.shortestSide * 0.28, corePaint);
  }

  void _paintDunes(
      Canvas canvas, Size size, Color c0, Color c1, Color c2, double phase) {
    _paintOrbs(canvas, size, [c2, c1], phase);
    for (var i = 0; i < 3; i++) {
      final path = Path();
      final yBase = size.height * (0.52 + i * 0.15);
      path.moveTo(0, size.height);
      path.lineTo(0, yBase);
      path.quadraticBezierTo(
        size.width * (0.32 + i * 0.08),
        yBase - 34 + math.sin(phase + i) * 6,
        size.width * 0.65,
        yBase + 10,
      );
      path.quadraticBezierTo(
        size.width * 0.85,
        yBase + 26,
        size.width,
        yBase - 8,
      );
      path.lineTo(size.width, size.height);
      path.close();

      final paint = Paint()
        ..color = Color.lerp(c1, c0, 0.35 + i * 0.22)!.withValues(alpha: 0.92);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _VioraArtPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.style != style ||
        oldDelegate.seed != seed ||
        oldDelegate.palette != palette;
  }
}

class _AmbientSparkPainter extends CustomPainter {
  _AmbientSparkPainter({required this.progress, required this.palette});

  final double progress;
  final List<Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    final c = palette.length > 1 ? palette[1] : VioraColors.softOrchid;
    final paint = Paint()..blendMode = BlendMode.screen;
    for (var i = 0; i < 12; i++) {
      final t = (progress + i / 12.0) % 1.0;
      final x = size.width * ((i * 0.23 + 0.1) % 0.95);
      final y = size.height * (1.0 - t);
      final alpha = (1.0 - (t - 0.5).abs() * 2).clamp(0.0, 1.0) * 0.55;
      paint.color = c.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), 2.5 + (i % 3), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientSparkPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Circular avatar with Instagram-like purple/close-friends gradient ring,
/// optional LIVE badge, and crisp fallback initials.
class VioraAvatar extends StatelessWidget {
  const VioraAvatar({
    super.key,
    required this.user,
    this.radius = 24,
    this.showRing = true,
    this.isViewed = false,
    this.onTap,
    this.showAddBadge = false,
  });

  final UserProfile user;
  final double radius;
  final bool showRing;
  final bool isViewed;
  final VoidCallback? onTap;
  final bool showAddBadge;

  @override
  Widget build(BuildContext context) {
    final palette = context.viora;
    final ringGradient = user.isCloseFriend
        ? VioraGradients.closeFriendsRing
        : VioraGradients.storyRing;

    Widget avatarCore;
    if (user.avatarBytes != null) {
      avatarCore = CircleAvatar(
        radius: radius,
        backgroundColor: palette.elevated,
        backgroundImage: MemoryImage(user.avatarBytes!),
      );
    } else if (user.avatarAsset != null) {
      avatarCore = CircleAvatar(
        radius: radius,
        backgroundColor: palette.elevated,
        backgroundImage: ResizeImage.resizeIfNeeded(
          180,
          null,
          AssetImage(user.avatarAsset!),
        ),
      );
    } else if (user.customAvatarStyle != null) {
      avatarCore = ClipOval(
        child: SizedBox(
          width: radius * 2,
          height: radius * 2,
          child: VioraMediaView(
            media: MediaContent(
              generativeStyle: user.customAvatarStyle!,
              palette: user.avatarColors,
              seed: user.customAvatarSeed,
            ),
          ),
        ),
      );
    } else {
      final initials = user.username.length >= 2
          ? user.username.substring(0, 2).toUpperCase()
          : (user.username.isNotEmpty ? user.username.toUpperCase() : 'V');
      avatarCore = CircleAvatar(
        radius: radius,
        backgroundColor: palette.elevated,
        child: Text(
          initials,
          style: TextStyle(
            color: palette.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: radius * 0.65,
          ),
        ),
      );
    }

    if (showRing && user.hasStory) {
      avatarCore = Container(
        padding: EdgeInsets.all(radius > 28 ? 3.2 : 2.3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: isViewed ? null : ringGradient,
          color: isViewed ? palette.border : null,
        ),
        child: Container(
          padding: const EdgeInsets.all(2.0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.bg,
          ),
          child: avatarCore,
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          avatarCore,
          if (user.isLive)
            Positioned(
              bottom: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [VioraColors.liveCrimson, VioraColors.royalPurple],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: palette.bg, width: 1.5),
                ),
                child: const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
          if (showAddBadge)
            Positioned(
              bottom: -2,
              right: -2,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  gradient: VioraGradients.primaryPurple,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.bg, width: 2),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Animated double-tap glowing purple heart burst overlay.
class DoubleTapHeartOverlay extends StatefulWidget {
  const DoubleTapHeartOverlay({
    super.key,
    required this.child,
    required this.onDoubleTap,
    this.onSingleTap,
  });

  final Widget child;
  final VoidCallback onDoubleTap;
  final VoidCallback? onSingleTap;

  @override
  State<DoubleTapHeartOverlay> createState() => _DoubleTapHeartOverlayState();
}

class _DoubleTapHeartOverlayState extends State<DoubleTapHeartOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;
  bool _showBurst = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _showBurst = false);
        }
      });

    _scale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.2, end: 1.25)
              .chain(CurveTween(curve: Curves.easeOutBack)),
          weight: 45),
      TweenSequenceItem(
          tween: Tween(begin: 1.25, end: 0.96)
              .chain(CurveTween(curve: Curves.easeInOut)),
          weight: 25),
      TweenSequenceItem(
          tween: Tween(begin: 0.96, end: 1.1), weight: 30),
    ]).animate(_controller);

    _opacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 20),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 35),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _triggerBurst() {
    widget.onDoubleTap();
    setState(() => _showBurst = true);
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onSingleTap,
      onDoubleTap: _triggerBurst,
      child: Stack(
        alignment: Alignment.center,
        children: [
          widget.child,
          if (_showBurst)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => Opacity(
                  opacity: _opacity.value,
                  child: Transform.scale(
                    scale: _scale.value,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: VioraColors.neonMagenta.withValues(alpha: 0.6),
                            blurRadius: 36,
                            spreadRadius: 6,
                          ),
                        ],
                      ),
                      child: ShaderMask(
                        shaderCallback: (bounds) =>
                            VioraGradients.storyRing.createShader(bounds),
                        child: const Icon(
                          Icons.favorite_rounded,
                          size: 98,
                          color: Colors.white,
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
