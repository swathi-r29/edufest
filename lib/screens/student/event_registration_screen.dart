import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../models/registration_model.dart';
import '../../services/qr_service.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';
import '../../utils/constants.dart';

class EventRegistrationScreen extends StatefulWidget {
  final String eventId;
  const EventRegistrationScreen({super.key, required this.eventId});

  @override
  State<EventRegistrationScreen> createState() => _EventRegistrationScreenState();
}

class _EventRegistrationScreenState extends State<EventRegistrationScreen> {
  final _formKey  = GlobalKey<FormState>();
  late TextEditingController _nameCtrl, _phoneCtrl;
  String _year = '1st Year';
  String _dept = 'Computer Science';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nameCtrl  = TextEditingController(text: user?.name ?? '');
    _phoneCtrl = TextEditingController(text: user?.phone ?? '');
    
    // Guard department
    final profileDept = user?.department ?? '';
    _dept = AppConstants.departments.contains(profileDept) ? profileDept : AppConstants.departments.first;

    // Guard year to ensure it exists in AppConstants.years
    final profileYear = user?.year ?? '';
    _year = AppConstants.years.contains(profileYear) ? profileYear : '1st Year';
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final user  = context.read<AuthProvider>().user!;
    final event = context.read<EventProvider>().selectedEvent!;

    final reg = RegistrationModel(
      id: '', userId: user.uid, userName: _nameCtrl.text.trim(),
      userEmail: user.email, userPhone: _phoneCtrl.text.trim(),
      userDepartment: _dept, userYear: _year,
      eventId: event.id, eventTitle: event.title,
      ticketId: '', qrData: '',
      status: RegistrationStatus.registered,
      isPaid: !event.isPaid, registeredAt: DateTime.now(),
    );

    final result = await context.read<EventProvider>().registerForEvent(reg);
    setState(() => _loading = false);

    if (!mounted) return;
    if (result != null) {
      if (event.isPaid) {
        context.push('/student/payment/${result.id}', extra: event);
      } else {
        context.go('/student/ticket/${result.id}');
      }
    } else {
      AppHelpers.showSnackBar(context, 'Registration failed. Try again.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = context.watch<EventProvider>().selectedEvent;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Registration')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Event summary
            if (event != null) Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
              child: Row(children: [
                Text(AppHelpers.categoryIcon(event.category.name),
                  style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.title, style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                    Text('${AppHelpers.formatDate(event.eventDate)} • ${event.venue}',
                      style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                  ],
                )),
                if (event.isPaid)
                  Text(AppHelpers.formatCurrency(event.fee),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900,
                        color: AppColors.accentOrange)),
              ]),
            ),
            const SizedBox(height: 28),
            const Text('Your Details', style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),

            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.person_outline, color: AppColors.textDim)),
              validator: (v) => v!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: (AppConstants.departments.contains(_dept) && _dept.isNotEmpty)
                  ? _dept : null,
              dropdownColor: Theme.of(context).colorScheme.surface,
              decoration: const InputDecoration(
                  labelText: 'Department',
                  prefixIcon: Icon(Icons.apartment_outlined, color: AppColors.textDim)),
              items: AppConstants.departments.toSet()
                  .map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
              onChanged: (v) => setState(() => _dept = v!),
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: AppConstants.years.contains(_year) ? _year : null,
              dropdownColor: Theme.of(context).colorScheme.surface,
              decoration: const InputDecoration(
                labelText: 'Year',
                prefixIcon: Icon(Icons.school_outlined, color: AppColors.textDim)),
              items: AppConstants.years.toSet()
                  .map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
              onChanged: (v) => setState(() => _year = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 10,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                counterText: "",
                prefixIcon: Icon(Icons.phone_outlined, color: AppColors.textDim)),
              validator: (v) => v!.length == 10 ? null : 'Enter valid 10-digit phone',
            ),
            const SizedBox(height: 36),

            // Terms note
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.2))),
              child: Row(children: [
                Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'By registering, you agree to the event terms. '
                  'A QR ticket will be generated after registration.',
                  style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.5))),
              ]),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(event?.isPaid == true ? 'Continue to Payment →' : 'Complete Registration'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
