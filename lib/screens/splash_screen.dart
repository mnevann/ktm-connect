import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/ktm_logo.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void initState() {
    super.initState();
    // Hitung waktu tampil splash mulai dari frame pertama yang benar-benar tergambar.
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    // Tampilkan splash minimal 2,4 detik sambil memuat katalog.
    await Future.wait([
      widget.state.init(),
      Future<void>.delayed(const Duration(milliseconds: 2400)),
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => HomeScreen(state: widget.state),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final logoIn = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0, 0.7, curve: Curves.easeOutCubic),
    );
    final textIn = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.35, 1, curve: Curves.easeOut),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.brown,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.15),
              radius: 1.1,
              colors: [Color(0xFF6A4A30), AppColors.brown, AppColors.brownDeep],
              stops: [0, 0.55, 1],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 5),
                FadeTransition(
                  opacity: logoIn,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.85, end: 1.0).animate(logoIn),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.7),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 30,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: const KtmLogo(size: 168),
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                FadeTransition(
                  opacity: textIn,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(textIn),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        children: [
                          Text(
                            'Komunitas\nTritunggal Mahakudus',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppFonts.serif,
                              fontWeight: FontWeight.w600,
                              fontSize: 28,
                              height: 1.2,
                              color: AppColors.white,
                            ),
                          ),
                          SizedBox(height: 16),
                          _GoldDivider(),
                        ],
                      ),
                    ),
                  ),
                ),
                const Spacer(flex: 6),
                FadeTransition(
                  opacity: textIn,
                  child: Text(
                    'KTM CONNECT',
                    style: TextStyle(
                      fontFamily: AppFonts.sans,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      letterSpacing: 4,
                      color: AppColors.gold.withValues(alpha: 0.9),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoldDivider extends StatelessWidget {
  const _GoldDivider();

  @override
  Widget build(BuildContext context) {
    Widget line() => Container(
      width: 36,
      height: 1,
      color: AppColors.gold.withValues(alpha: 0.8),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        line(),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Icon(Icons.add, size: 14, color: AppColors.gold),
        ),
        line(),
      ],
    );
  }
}
