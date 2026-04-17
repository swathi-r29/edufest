// KEY FIX: SplashScreen no longer calls context.go() at all.
// Navigation is handled entirely by GoRouter's redirect()
// which fires automatically when AuthProvider notifies listeners.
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

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600));

    _scale = CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut))
        .drive(Tween(begin: 0.3, end: 1.0));

    _fade = CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.5))
        .drive(Tween(begin: 0.0, end: 1.0));

    _ctrl.forward();
    // No context.go() here — GoRouter redirect() handles navigation
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(children: [
        // Premium Atmospheric Background
        Positioned(top: -120, left: -60,
            child: _orb(350, AppColors.primary, 0.12)),
        Positioned(bottom: -80, right: -40,
            child: _orb(300, AppColors.secondary, 0.10)),
        Positioned(top: 200, right: -100,
            child: _orb(250, AppColors.accent, 0.05)),

        Center(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo with Glow & Glass effect
                Opacity(
                    opacity: _fade.value.clamp(0.0, 1.0),
                    child: Transform.scale(
                        scale: _scale.value,
                        child: _logo())),
                
                const SizedBox(height: 48),

                // Branding Text
                Opacity(
                    opacity: (_fade.value * 1.2).clamp(0.0, 1.0),
                    child: Column(children: [
                      ShaderMask(
                          shaderCallback: (b) => LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: Theme.of(context).brightness == Brightness.dark
                                  ? [Colors.white, const Color(0xFFA7A5C0)]
                                  : [AppColors.primary, AppColors.secondary])
                              .createShader(b),
                          child: const Text('EduFest',
                              style: TextStyle(
                                  fontSize: 42,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -1.0))),
                      const SizedBox(height: 8),
                      Text('CAMPUS EVENTS · REIMAGINED',
                          style: TextStyle(
                              fontSize: 10,
                              color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.8),
                              letterSpacing: 4.0,
                              fontWeight: FontWeight.w700)),
                    ])),
                
                const SizedBox(height: 80),

                // Loading Progress
                Opacity(
                    opacity: _fade.value.clamp(0.0, 1.0),
                    child: Column(children: [
                      SizedBox(
                        width: 160, height: 2,
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                                backgroundColor: Theme.of(context).dividerColor.withOpacity(0.1),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.primary)))),
                      const SizedBox(height: 16),
                      Text('Loading Experience...',
                          style: TextStyle(
                              fontSize: 10,
                              color: Theme.of(context).textTheme.bodySmall?.color,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5)),
                    ])),
              ],
            ),
          ),
        ),

        // Versioning Footer
        Positioned(bottom: 40, left: 0, right: 0,
            child: Center(
                child: Opacity(
                  opacity: 0.3,
                  child: Text('v1.0.0-PRO',
                      style: TextStyle(fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                          color: Theme.of(context).textTheme.bodySmall?.color)),
                ))),
      ]),
    );
  }

  Widget _logo() => Container(
      width: 140, height: 140,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withOpacity(0.12),
              Colors.white.withOpacity(0.02),
            ]
          ),
          border: Border.all(
            color: Colors.white.withOpacity(0.15),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.2),
              blurRadius: 40,
              spreadRadius: 5,
              offset: const Offset(0, 0),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ]),
      padding: const EdgeInsets.all(12),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white, // Keep inner circle white for emblem clarity
        ),
        child: ClipOval(
          child: Image.asset(
            'assets/logo/logo.png',
            fit: BoxFit.contain,
          ),
        ),
      ));

  Widget _orb(double size, Color color, double opacity) => Container(
      width: size, height: size,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
              colors: [color.withOpacity(opacity), Colors.transparent])));
}