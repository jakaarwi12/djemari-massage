import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Lama animasi splash. Dipakai juga oleh [DjemariApp] supaya splash ditahan
/// minimal selama ini agar logo sempat terlihat jelas.
const Duration kSplashAnimationDuration = Duration(milliseconds: 2800);

/// Splash screen bergaya Djemari: latar zamrud, logo krem, dan animasi
/// bertahap (logo muncul, halo berputar, kilau melintas, lalu teks & progress).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.animate = true});

  /// Kalau `false`, splash langsung ditampilkan pada frame akhir tanpa
  /// mengulang animasi. Dipakai saat aplikasi menyambung splash yang sama.
  final bool animate;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _brandFade;
  late final Animation<Offset> _brandSlide;
  late final Animation<double> _progress;
  late final Animation<double> _footerFade;
  late final Animation<double> _haloFade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: kSplashAnimationDuration,
    );

    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.04, 0.40, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.72, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.04, 0.62, curve: Curves.easeOutBack),
      ),
    );
    _haloFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.16, 0.52, curve: Curves.easeOut),
    );
    _brandFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.50, 0.76, curve: Curves.easeOut),
    );
    _brandSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.50, 0.80, curve: Curves.easeOutCubic),
          ),
        );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.52, 0.96, curve: Curves.easeInOut),
    );
    _footerFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.64, 0.90, curve: Curves.easeOut),
    );

    if (widget.animate) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.primaryDeep,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primaryDeep,
                AppColors.primaryDark,
                AppColors.primary,
              ],
            ),
          ),
          child: Stack(
            children: [
              const _GlowOrb(
                top: -120,
                right: -90,
                size: 300,
                color: AppColors.primaryLight,
                opacity: 0.22,
              ),
              const _GlowOrb(
                bottom: -140,
                left: -110,
                size: 340,
                color: AppColors.accent,
                opacity: 0.13,
              ),
              const _GlowOrb(
                top: 150,
                left: -150,
                size: 260,
                color: Colors.white,
                opacity: 0.06,
              ),
              Center(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final t = _controller.value;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildLogoStage(t),
                          const SizedBox(height: 20),
                          SlideTransition(
                            position: _brandSlide,
                            child: Opacity(
                              opacity: _brandFade.value,
                              child: Column(
                                children: [
                                  const Text(
                                    'Family Massage & Reflexology',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 1.1,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Catatan treatment harian yang rapi',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 10.5,
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 30),
                                  SizedBox(
                                    width: 150,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(99),
                                      child: LinearProgressIndicator(
                                        minHeight: 3.4,
                                        value: _progress.value,
                                        backgroundColor: const Color(
                                          0x33FFFFFF,
                                        ),
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Opacity(
                                    opacity: _footerFade.value,
                                    child: Text(
                                      'Menyiapkan data...',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 9.5,
                                        letterSpacing: 0.4,
                                        color: Colors.white.withValues(
                                          alpha: 0.62,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
      ),
    );
  }

  Widget _buildLogoStage(double t) {
    final rotation = t * math.pi * 2.2;
    final shimmerT = ((t - 0.28) / 0.46).clamp(0.0, 1.0);
    final shimmerOpacity = math.sin(shimmerT * math.pi) * 0.55;
    final pulse = 1 + 0.015 * math.sin((t * math.pi * 3).clamp(0, math.pi * 3));

    return SizedBox(
      width: 330,
      height: 300,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Halo berputar di belakang logo.
          Opacity(
            opacity: _haloFade.value,
            child: Transform.rotate(
              angle: rotation,
              child: CustomPaint(
                size: const Size(296, 296),
                painter: _HaloPainter(progress: _progress.value),
              ),
            ),
          ),
          // Cahaya lembut yang berdenyut.
          Transform.scale(
            scale: pulse,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primaryLight.withValues(
                      alpha: 0.18 * _logoFade.value,
                    ),
                    AppColors.primaryLight.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          // Kartu logo.
          Transform.scale(
            scale: _logoScale.value,
            child: Opacity(
              opacity: _logoFade.value,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.24),
                            blurRadius: 40,
                            offset: const Offset(0, 18),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/branding/logo_full.png',
                        width: 238,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                    // Kilau melintas dari kiri ke kanan.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: shimmerOpacity,
                          child: Transform.translate(
                            offset: Offset(-180 + shimmerT * 560, 0),
                            child: Transform.rotate(
                              angle: 0.45,
                              child: Container(
                                width: 54,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0x00FFFFFF),
                                      Color(0xB3FFFFFF),
                                      Color(0x00FFFFFF),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cincin busur yang tumbuh sambil berputar mengelilingi logo.
class _HaloPainter extends CustomPainter {
  const _HaloPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius, track);

    final sweep = math.pi * 1.35 * progress;
    final mainArc = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x00FFFFFF), AppColors.accent, Colors.white],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, mainArc);

    final secondArc = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      -math.pi / 2 + math.pi,
      sweep * 0.45,
      false,
      secondArc,
    );
  }

  @override
  bool shouldRepaint(covariant _HaloPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
    required this.size,
    required this.color,
    required this.opacity,
    this.top,
    this.bottom,
    this.left,
    this.right,
  });

  final double size;
  final Color color;
  final double opacity;
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
