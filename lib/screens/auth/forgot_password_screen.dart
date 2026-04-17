import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';
import '../../utils/helpers.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  bool _sent = false;
  bool _loading = false;

  Future<void> _send() async {
    if (_emailCtrl.text.isEmpty) return;
    setState(() => _loading = true);
    try {
      await context.read<AuthProvider>().sendPasswordReset(_emailCtrl.text.trim());
      setState(() { _sent = true; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) AppHelpers.showSnackBar(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const BackButton(),
            const SizedBox(height: 20),
            const Text('🔐  Forgot Password',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
            const SizedBox(height: 8),
            Text('Enter your email and we\'ll send a reset link.',
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 14)),
            const SizedBox(height: 40),
            if (!_sent) ...[
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: Icon(Icons.email_outlined, color: Theme.of(context).textTheme.bodySmall?.color),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _send,
                  child: _loading
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Send Reset Link'),
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.accent.withOpacity(0.3)),
                ),
                child: Column(children: [
                  const Text('✅', style: TextStyle(fontSize: 40)),
                  const SizedBox(height: 12),
                  const Text('Email Sent!',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800,
                        color: AppColors.accent)),
                  const SizedBox(height: 8),
                  Text('Check ${_emailCtrl.text} for the reset link.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 14)),
                ]),
              ),
              const SizedBox(height: 24),
              Center(child: TextButton(
                onPressed: () => context.go('/login'),
                child: const Text('Back to Sign In',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
              )),
            ],
          ]),
        ),
      ),
    );
  }
}
