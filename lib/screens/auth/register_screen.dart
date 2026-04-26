import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_model.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';
import '../../utils/helpers.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _name      = TextEditingController();
  final _email     = TextEditingController();
  final _phone     = TextEditingController();
  final _dept      = TextEditingController();
  final _pass      = TextEditingController();
  final _confirm   = TextEditingController();
  final _club      = TextEditingController(); // Added
  String   _year   = '1st Year';
  UserRole _role   = UserRole.student;
  bool     _hide   = true;
  bool     _hideC  = true;
  int      _step   = 0;
  final _secret    = TextEditingController(); // Added

  @override
  void dispose() {
    for (final c in [_name,_email,_phone,_dept,_pass,_confirm, _club, _secret]) c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pass.text != _confirm.text) {
      AppHelpers.showSnackBar(context, 'Passwords do not match', isError: true);
      return;
    }
    final ok = await context.read<AuthProvider>().register(
      email: _email.text.trim(),
      password: _pass.text.trim(),
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      department: _dept.text.trim(),
      year: (_role == UserRole.student) ? _year : '',
      assignedClub: (_role == UserRole.staff || _role == UserRole.organizer) ? _club.text.trim() : null,
      staffSecret: (_role != UserRole.student) ? _secret.text.trim() : null, // Added
      role: _role,
    );
    if (!mounted) return;
    if (ok) {
      if (_role == UserRole.student) {
        context.go('/otp-verify', extra: _phone.text.trim());
      } else if (_role == UserRole.organizer) {
        context.go('/organizer');
      } else {
        context.go('/staff');
      }
    } else {
      final err = context.read<AuthProvider>().errorMessage;
      if (err != null) AppHelpers.showSnackBar(context, err, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(children: [
          // Step indicator
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Row(children: [
              const BackButton(),
              const SizedBox(width: 8),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Create Account',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                Text('Step ${_step + 1} of 2',
                  style: TextStyle(
                      fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
              ])),
            ]),
          ),
          // Progress
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (_step + 1) / 2,
                backgroundColor: Theme.of(context).dividerColor.withOpacity(0.1),
                color: AppColors.primary, minHeight: 3)),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: _step == 0 ? _step1() : _step2(auth),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _step1() => Column(children: [
    // Role selector
    const SizedBox(height: 8),
    const Align(alignment: Alignment.centerLeft,
      child: Text('I am a...',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
    const SizedBox(height: 10),
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        SizedBox(
          width: 105,
          child: _roleCard('Student', UserRole.student, '🎓', 'Register for events'),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 105,
          child: _roleCard('Organizer', UserRole.organizer, '🏆', 'Create events'),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 105,
          child: _roleCard('Staff', UserRole.staff, '👩‍🏫', 'Review & Approve'),
        ),
      ]),
    ),
    const SizedBox(height: 14),
    _field(_name,  'Full Name *',       Icons.person_outline,
        validator: (v) => v!.isEmpty ? 'Required' : null),
    const SizedBox(height: 12),
    _field(_email, 'College Email *',   Icons.email_outlined,
        type: TextInputType.emailAddress,
        validator: (v) => v!.contains('@') ? null : 'Enter valid email'),
    const SizedBox(height: 12),
    _field(_phone, 'Phone Number *',    Icons.phone_outlined,
        type: TextInputType.phone,
        validator: (v) => v!.length >= 10 ? null : 'Enter 10-digit number'),
    const SizedBox(height: 24),
    SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          if (_name.text.isEmpty || _email.text.isEmpty || _phone.text.isEmpty) {
            AppHelpers.showSnackBar(context, 'Fill all fields', isError: true);
            return;
          }
          setState(() => _step = 1);
        },
        child: const Text('Next →'))),
  ]);

  Widget _step2(AuthProvider auth) => Column(children: [
    // Department
    DropdownButtonFormField<String>(
      value: (AppConstants.departments.contains(_dept.text) && _dept.text.isNotEmpty)
          ? _dept.text : null,
      dropdownColor: AppColors.surface2,
      decoration: InputDecoration(
        labelText: 'Department *',
        prefixIcon: Icon(Icons.apartment_outlined, color: Theme.of(context).textTheme.bodySmall?.color)),
      items: AppConstants.departments.toSet().map((d) =>
        DropdownMenuItem(value: d, child: Text(d))).toList(),
      onChanged: (v) { if (v != null) setState(() => _dept.text = v); },
      validator: (_) => _dept.text.isEmpty ? 'Select department' : null),
    const SizedBox(height: 12),
    if (_role == UserRole.student) ...[
      DropdownButtonFormField<String>(
        value: AppConstants.years.contains(_year) ? _year : null,
        dropdownColor: AppColors.surface2,
        decoration: InputDecoration(
          labelText: 'Year *',
          prefixIcon: Icon(Icons.school_outlined, color: Theme.of(context).textTheme.bodySmall?.color)),
        items: AppConstants.years.toSet().map((y) =>
          DropdownMenuItem(value: y, child: Text(y))).toList(),
        onChanged: (v) => setState(() => _year = v!)),
      const SizedBox(height: 12),
    ],
    if (_role == UserRole.staff || _role == UserRole.organizer) ...[
      DropdownButtonFormField<String>(
        value: (AppConstants.clubs.contains(_club.text) && _club.text.isNotEmpty)
            ? _club.text : null,
        dropdownColor: AppColors.surface2,
        decoration: InputDecoration(
          labelText: 'Assigned Club *',
          prefixIcon: Icon(Icons.groups_rounded, color: Theme.of(context).textTheme.bodySmall?.color)),
        items: AppConstants.clubs.toSet().map((c) => 
          DropdownMenuItem(value: c, child: Text(c))).toList(),
        onChanged: (v) { if (v != null) setState(() => _club.text = v); },
        validator: (_) => _club.text.isEmpty ? 'Select assigned club' : null),
      const SizedBox(height: 12),
    ],
    TextFormField(
      controller: _pass, obscureText: _hide,
      decoration: InputDecoration(
        labelText: 'Password *',
        prefixIcon: Icon(Icons.lock_outline, color: Theme.of(context).textTheme.bodySmall?.color),
        suffixIcon: IconButton(
          icon: Icon(_hide ? Icons.visibility_off_outlined
              : Icons.visibility_outlined, color: Theme.of(context).textTheme.bodySmall?.color),
          onPressed: () => setState(() => _hide = !_hide))),
      validator: (v) => v!.length >= 6 ? null : 'Min 6 characters'),
    TextFormField(
      controller: _confirm, obscureText: _hideC,
      decoration: InputDecoration(
        labelText: 'Confirm Password *',
        prefixIcon: Icon(Icons.lock_outline, color: Theme.of(context).textTheme.bodySmall?.color),
        suffixIcon: IconButton(
          icon: Icon(_hideC ? Icons.visibility_off_outlined
              : Icons.visibility_outlined, color: Theme.of(context).textTheme.bodySmall?.color),
          onPressed: () => setState(() => _hideC = !_hideC))),
      validator: (v) => v == _pass.text ? null : 'Passwords do not match'),
    const SizedBox(height: 12),
    if (_role != UserRole.student) ...[
      _field(_secret, 'Staff Access Code *', Icons.verified_user_outlined,
          validator: (v) => v!.isEmpty ? 'Admin code required for this role' : null),
      const SizedBox(height: 12),
    ],
    // Terms
    Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity(0.2))),
      child: Row(children: [
        Icon(Icons.shield_outlined, color: AppColors.primary, size: 16),
        SizedBox(width: 8),
        Expanded(child: Text(
          'By registering you agree to our Terms of Service and Privacy Policy.',
          style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.5))),
      ])),
    const SizedBox(height: 20),
    Row(children: [
      Expanded(child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).textTheme.bodyMedium?.color,
          side: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.1)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        onPressed: () => setState(() => _step = 0),
        child: const Text('← Back'))),
      const SizedBox(width: 12),
      Expanded(child: ElevatedButton(
        onPressed: auth.isLoading ? null : _submit,
        child: auth.isLoading
            ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : const Text('Create Account'))),
    ]),
    const SizedBox(height: 20),
    Center(child: GestureDetector(
      onTap: () => context.push('/login'),
      child: RichText(text: TextSpan(
        style: TextStyle(fontFamily: 'PlusJakartaSans',
            fontSize: 13, color: Theme.of(context).textTheme.bodySmall?.color),
        children: [
          const TextSpan(text: 'Already have an account? '),
          TextSpan(text: 'Sign In',
            style: TextStyle(
                color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
        ])),
    )),
  ]);

  Widget _roleCard(String label, UserRole role, String emoji, String sub) =>
      Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _role = role),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _role == role
                  ? AppColors.primary.withOpacity(0.1) : Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _role == role ? AppColors.primary : Theme.of(context).dividerColor.withOpacity(0.1),
                width: _role == role ? 1.5 : 1)),
            child: Column(children: [
              Text(emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w800,
                  color: _role == role ? AppColors.primary : Theme.of(context).textTheme.bodyLarge?.color)),
              const SizedBox(height: 2),
              Text(sub, style: TextStyle(
                  fontSize: 8, color: Theme.of(context).textTheme.bodySmall?.color),
                  textAlign: TextAlign.center),
            ]),
          ),
        ),
      );

  Widget _field(TextEditingController ctrl, String label, IconData icon,
      {TextInputType? type,
       String? Function(String?)? validator}) =>
      TextFormField(
        controller: ctrl, keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Theme.of(context).textTheme.bodySmall?.color)),
        validator: validator);
}
