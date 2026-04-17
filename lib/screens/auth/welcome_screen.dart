import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _heroFloat;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..repeat(reverse: true);
    _heroFloat = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut)
        .drive(Tween(begin: -10.0, end: 10.0));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _handleGoogleSignIn() async {
    final auth = context.read<AuthProvider>();
    final success = await auth.signInWithGoogle();
    // No need to navigate here; the Router refreshListenable will handle it
    if (!success && mounted && auth.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(children: [
        // Hero section
        Expanded(
          flex: 5,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: Theme.of(context).brightness == Brightness.dark
                    ? [const Color(0xFF1A0533), const Color(0xFF0F1A40)]
                    : [AppColors.primary.withOpacity(0.8), AppColors.secondary.withOpacity(0.8)]),
            ),
            child: Stack(alignment: Alignment.center, children: [
              Positioned.fill(child: Opacity(
                opacity: 0.15,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 10, mainAxisSpacing: 20, crossAxisSpacing: 20),
                  itemBuilder: (_, __) => const CircleAvatar(
                    radius: 2, backgroundColor: AppColors.primary),
                ),
              )),
              AnimatedBuilder(
                animation: _heroFloat,
                builder: (_, child) => Transform.translate(
                  offset: Offset(0, _heroFloat.value), child: child),
                child: const Text('🎪', style: TextStyle(fontSize: 80)),
              ),
              Positioned(
                bottom: -1, left: 0, right: 0,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(top: Radius.elliptical(200, 50)),
                  ),
                ),
              ),
            ]),
          ),
        ),
        // Content
        Expanded(
          flex: 6,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: const Text('✨  2024 CAMPUS EDITION',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                        color: AppColors.primary, letterSpacing: 1.5)),
                ),
                const SizedBox(height: 16),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).textTheme.headlineMedium?.color,
                      height: 1.15,
                      letterSpacing: -0.5,
                    ),
                    children: const [
                      TextSpan(text: 'Discover\n'),
                      TextSpan(
                        text: 'Campus Events ',
                        style: TextStyle(color: AppColors.primary),
                      ),
                      TextSpan(text: 'That Matter'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Join hackathons, workshops, seminars and more. '
                  'Register in seconds with QR-based entry.',
                  style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.6)),
                const Spacer(),
                
                // 1. REGISTER BUTTON
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => context.push('/register'),
                    child: const Text('Get Started  →'),
                  ),
                ),
                const SizedBox(height: 12),
                
                // 2. GOOGLE LOGIN BUTTON
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: auth.isLoading 
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text('G', style: TextStyle(fontWeight: FontWeight.w900, color: Theme.of(context).brightness == Brightness.dark ? Colors.white : AppColors.primary)),
                    label: Text(auth.isLoading ? 'Processing...' : 'Continue with Google'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).textTheme.bodySmall?.color,
                      side: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.1)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: auth.isLoading ? null : _handleGoogleSignIn,
                  ),
                ),
                const SizedBox(height: 20),
                
                // 3. SIGN IN LINK
                Center(child: GestureDetector(
                  onTap: () => context.push('/login'),
                  child: RichText(text: TextSpan(
                    style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.bodySmall?.color, fontFamily: 'PlusJakartaSans'),
                    children: [
                      const TextSpan(text: 'Already have an account? '),
                      TextSpan(text: 'Sign In',
                        style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
                    ],
                  )),
                )),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}
