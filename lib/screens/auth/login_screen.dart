import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';
import '../../utils/helpers.dart';
import '../../models/user_model.dart'; // ✅ ADD THIS
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscurePass = true;

  @override
  void initState() {
    super.initState();
    // Listen for state changes in AuthProvider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      auth.addListener(_onAuthUpdate);
    });
  }

  void _onAuthUpdate() {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    
    if (auth.errorMessage != null) {
      AppHelpers.showSnackBar(context, auth.errorMessage!, isError: true);
      auth.clearError();
    } else if (auth.isAuthenticated && auth.user != null) {
      // Redirect as soon as we have a user
      _routeByRole(auth);
    }
  }

  @override
  void dispose() {
    try {
      context.read<AuthProvider>().removeListener(_onAuthUpdate);
    } catch (_) {}
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    await context.read<AuthProvider>().signInWithEmail(
      _emailCtrl.text.trim(),
      _passCtrl.text.trim(),
    );

    if (!mounted) return;

    final auth = context.read<AuthProvider>();

    if (auth.isAuthenticated && auth.user != null) {
      _routeByRole(auth);
    } else if (auth.errorMessage != null) {
      AppHelpers.showSnackBar(context, auth.errorMessage!, isError: true);
    }
  }

  Future<void> _googleLogin() async {
    await context.read<AuthProvider>().signInWithGoogle();
    // No need to route here, the listener _onAuthUpdate handles it
  }

  // ✅ FIXED ROLE ROUTING (NO SWITCH ERROR)
  void _routeByRole(AuthProvider auth) {
    final role = auth.user?.role;

    if (role == UserRole.organizer) {
      context.go('/organizer');
    } else if (role == UserRole.staff) {
      context.go('/staff');
    } else if (role == UserRole.admin) {
      context.go('/admin');
    } else {
      context.go('/student');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackButton(),
                const SizedBox(height: 16),

                Text(
                  'Welcome Back 👋',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    color: Theme.of(context).textTheme.headlineMedium?.color,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  'Sign in to your student account (Build v1.2 - ${auth.state.name})',
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 32),

                // 🔹 Email
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon:
                    Icon(Icons.email_outlined, color: Theme.of(context).textTheme.bodySmall?.color),
                  ),
                  validator: (v) =>
                  v != null && v.contains('@') ? null : 'Enter valid email',
                ),

                const SizedBox(height: 16),

                // 🔹 Password
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscurePass,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(
                      Icons.lock_outline,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePass
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePass = !_obscurePass;
                        });
                      },
                    ),
                  ),
                  validator: (v) => v != null && v.length >= 6
                      ? null
                      : 'Minimum 6 characters',
                ),

                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push('/forgot-password'),
                    child: const Text(
                      'Forgot Password?',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // 🔹 Sign In Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: auth.isLoading ? null : _login,
                    child: auth.isLoading
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text('Sign In'),
                  ),
                ),

                const SizedBox(height: 24),

                // 🔹 Divider
                Row(
                  children: [
                    Expanded(child: Divider(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'OR',
                        style: TextStyle(
                          color: Theme.of(context).textTheme.bodySmall?.color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                  ],
                ),

                const SizedBox(height: 20),

                // 🔹 Google Login
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Text(
                      'G',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    label: const Text('Continue with Google'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
                      side: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.1)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: auth.isLoading ? null : _googleLogin,
                  ),
                ),

                const SizedBox(height: 32),

                // 🔹 Register
Center(
                  child: GestureDetector(
                    onTap: () => context.push('/register'),
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 14,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                        children: [
                          const TextSpan(text: "New here? "),
                          TextSpan(
                            text: 'Create Account',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}