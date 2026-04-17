// ============================================================
// screens/auth/splash_screen.dart — FIXED
//
// KEY CHANGE:
// The old SplashScreen tried to navigate itself after a delay.
// This caused a race condition with the GoRouter redirect.
//
// New approach:
// - SplashScreen just shows the animation.
// - Navigation is handled ENTIRELY by GoRouter's redirect().
//   When AuthProvider notifies (loading → authenticated/unauth),
//   GoRouter re-evaluates redirect and moves automatically.
// - No manual context.go() calls here.
// ============================================================
import 'package:flutter/material.dart';
import '../../utils/theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _scale;
  late Animation<double>   _fade;
  late Animation<double>   _progress;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2000));

    _scale = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.6, curve: Curves.elasticOut))
        .drive(Tween(begin: 0.3, end: 1.0));

    _fade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.5))
        .drive(Tween(begin: 0.0, end: 1.0));

    _progress = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.3, 1.0))
        .drive(Tween(begin: 0.0, end: 1.0));

    // Run animation on repeat until router navigates away
    _ctrl.forward().then((_) {
      if (mounted) _ctrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: Stack(children: [
        // Ambient orbs
        Positioned(top: -80, left: -80,
          child: _orb(280, AppColors.primary, 0.20)),
        Positioned(bottom: 60, right: -60,
          child: _orb(220, AppColors.secondary, 0.15)),
        Positioned(top: 200, right: -40,
          child: _orb(160, AppColors.accent, 0.10)),

        // Main content
        Center(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo
                Opacity(
                  opacity: _fade.value.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: _scale.value,
                    child: _logo())),
                const SizedBox(height: 28),

                // App name
                Opacity(
                  opacity: _fade.value.clamp(0.0, 1.0),
                  child: Column(children: [
                    ShaderMask(
                      shaderCallback: (b) => const LinearGradient(
                        colors: [Colors.white, Color(0xFFA7A5C0)])
                          .createShader(b),
                      child: const Text('EduFest',
                        style: TextStyle(
                          fontSize: 38, fontWeight: FontWeight.w900,
                          color: Colors.white, letterSpacing: -1.5))),
                    const SizedBox(height: 6),
                    const Text('CAMPUS EVENTS · REIMAGINED',
                      style: TextStyle(
                        fontSize: 11, color: AppColors.textDim,
                        letterSpacing: 3.5, fontWeight: FontWeight.w600)),
                  ])),
                const SizedBox(height: 60),

                // Progress bar
                Opacity(
                  opacity: _fade.value.clamp(0.0, 1.0),
                  child: Column(children: [
                    SizedBox(
                      width: 140, height: 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          // indeterminate while loading
                          backgroundColor: AppColors.surface3,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary)))),
                    const SizedBox(height: 12),
                    const Text('Loading...',
                      style: TextStyle(
                        fontSize: 11, color: AppColors.textDim,
                        fontWeight: FontWeight.w500)),
                  ])),
              ],
            ),
          ),
        ),

        // Version tag
        Positioned(
          bottom: 32, left: 0, right: 0,
          child: Center(
            child: Text('EduFest v1.0',
              style: TextStyle(fontSize: 10,
                  color: AppColors.textDim.withOpacity(0.4))))),
      ]),
    );
  }

  Widget _logo() => Container(
    width: 100, height: 100,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [AppColors.primary, AppColors.secondary]),
      borderRadius: BorderRadius.circular(30),
      boxShadow: [
        BoxShadow(color: AppColors.primary.withOpacity(0.5),
            blurRadius: 40, offset: const Offset(0, 16)),
        BoxShadow(color: AppColors.secondary.withOpacity(0.3),
            blurRadius: 20, offset: const Offset(0, 8)),
      ]),
    child: const Center(
      child: Text('🎓', style: TextStyle(fontSize: 48))));

  Widget _orb(double size, Color color, double opacity) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color.withOpacity(opacity), Colors.transparent])));
}
