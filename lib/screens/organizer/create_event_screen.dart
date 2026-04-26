import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../models/user_model.dart';
import '../../models/event_model.dart';
import '../../services/storage_service.dart';
import '../../utils/helpers.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';

class CreateEventScreen extends StatefulWidget {
  final EventModel? editEvent;
  const CreateEventScreen({super.key, this.editEvent});

  @override State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey      = GlobalKey<FormState>();
  final _titleCtrl    = TextEditingController();
  final _descCtrl     = TextEditingController();
  final _rulesCtrl    = TextEditingController();
  final _venueCtrl    = TextEditingController();
  final _clubCtrl     = TextEditingController();
  final _feeCtrl      = TextEditingController();
  final _maxCtrl      = TextEditingController(text: '100');
  final _storageSvc   = StorageService();

  DateTime  _eventDate        = DateTime.now().add(const Duration(days: 7));
  TimeOfDay _eventTime        = const TimeOfDay(hour: 10, minute: 0);
  DateTime  _regDeadline      = DateTime.now().add(const Duration(days: 5));
  String    _category         = EventCategory.workshop.name; // ✅ Use enum name
  bool      _isPaid           = false;
  bool      _isClubOnly       = false; // Added
  File?     _posterFile;
  String?   _existingPosterUrl;
  bool      _loading          = false;
  double    _uploadProgress   = 0; // Added
  int       _currentStep      = 0;

  bool get _isEditing => widget.editEvent != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _prefill(widget.editEvent!);
    } else {
      // ✅ Pre-fill with user's assigned club
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final user = context.read<AuthProvider>().user;
        if (user != null && user.assignedClub != null) {
          setState(() => _clubCtrl.text = user.assignedClub!);
        }
      });
    }
  }

  void _prefill(EventModel e) {
    _titleCtrl.text   = e.title;
    _descCtrl.text    = e.description;
    _rulesCtrl.text   = e.rules;
    _venueCtrl.text   = e.venue;
    _clubCtrl.text    = e.clubName;
    _feeCtrl.text     = e.fee.toStringAsFixed(0);
    _maxCtrl.text     = e.maxParticipants.toString();
    _eventDate        = e.eventDate;
    _eventTime        = TimeOfDay.fromDateTime(e.eventDate);
    _regDeadline      = e.registrationDeadline;
    _category         = e.category.name;
    _isPaid           = e.isPaid;
    _isClubOnly       = e.isClubOnly; // Added
    _existingPosterUrl= e.posterUrl;
  }

  @override
  void dispose() {
    for (final c in [_titleCtrl,_descCtrl,_rulesCtrl, _venueCtrl,_clubCtrl,_feeCtrl,_maxCtrl]) c.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final xfile = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70); // Slightly more compression
    if (xfile != null) setState(() => _posterFile = File(xfile.path));
  }

  Future<void> _pickDate(bool isDeadline) async {
    final date = await showDatePicker(
      context: context,
      initialDate: isDeadline ? _regDeadline : _eventDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)));
    if (date != null) setState(() {
      if (isDeadline) _regDeadline = date; else _eventDate = date;
    });
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _eventTime);
    if (t != null) setState(() => _eventTime = t);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final user = context.read<AuthProvider>().user!;
      
      String? posterUrl;
      if (_isEditing) {
        posterUrl = _existingPosterUrl;
      }

      if (_posterFile != null) {
        debugPrint('>>> Attempting poster upload...');
        try {
          posterUrl = await _storageSvc.uploadEventPoster(
              _posterFile!, 
              '${user.uid}_${DateTime.now().millisecondsSinceEpoch}',
              onProgress: (p) => setState(() => _uploadProgress = p),
          );
        } catch (e) {
          debugPrint('>>> Storage upload skipped/failed: $e');
          // Fallback: Continue without an image if storage isn't setup
        }
      }
      
      debugPrint("Poster URL FINAL: $posterUrl");

      final dt = DateTime(
        _eventDate.year, _eventDate.month, _eventDate.day,
        _eventTime.hour, _eventTime.minute);

      final event = EventModel(
        id:           _isEditing ? widget.editEvent!.id : '',
        title:        _titleCtrl.text.trim(),
        description:  _descCtrl.text.trim(),
        rules:        _rulesCtrl.text.trim(),
        // ✅ FIXED CATEGORY FIRSTWHERE
        category:     EventCategory.values.firstWhere(
            (c) => c.name == _category,
            orElse: () => EventCategory.workshop),
        clubName:     _clubCtrl.text.trim(),
        clubId:       '', // Set logic if needed
        venue:        _venueCtrl.text.trim(),
        eventDate:    dt,
        registrationDeadline: _regDeadline,
        organizerId:  user.uid,
        organizerName:user.name,
        posterUrl:    posterUrl,
        isPaid:       _isPaid,
        fee:          _isPaid ? (double.tryParse(_feeCtrl.text) ?? 0) : 0,
        maxParticipants: int.tryParse(_maxCtrl.text) ?? 100,
        status:       EventStatus.pending,
        createdAt:    _isEditing ? widget.editEvent!.createdAt : DateTime.now(),
        organizerDepartment: user.department,
        isClubOnly:   _isClubOnly, // Added
      );

      final prov = context.read<EventProvider>();
      if (_isEditing) {
        await prov.updateEvent(event.id, event.toFirestore());
      } else {
        await prov.createEvent(event);
      }

      if (mounted) {
        AppHelpers.showSnackBar(context, _isEditing ? '✅ Event updated!' : '✅ Event submitted for review!');
        context.pop();
      }
    } catch (e) {
      debugPrint('>>> Create Event Error: $e');
      if (mounted) AppHelpers.showSnackBar(context, e.toString(), isError: true);
    }
    setState(() {
      _loading = false;
      _uploadProgress = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text(_isEditing ? 'Edit Event ✏️' : 'Create Event ✨')),
      body: Form(
        key: _formKey,
        child: Stepper(
          currentStep: _currentStep,
          onStepTapped: (s) => setState(() => _currentStep = s),
          controlsBuilder: (context, details) => Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Row(children: [
              if (_currentStep < 2) ElevatedButton(onPressed: details.onStepContinue, child: const Text('Next →')),
              if (_currentStep == 2) ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(
                              strokeWidth: 2, 
                              value: _uploadProgress > 0 ? _uploadProgress : null,
                              color: Theme.of(context).colorScheme.onPrimary)),
                            if (_uploadProgress > 0) ...[
                              const SizedBox(width: 10),
                              Text('${(_uploadProgress * 100).toStringAsFixed(0)}%', style: const TextStyle(fontSize: 12)),
                            ]
                          ],
                        )
                      : Text(_isEditing ? 'Update' : 'Submit for Approval')),
              const SizedBox(width: 12),
              if (_currentStep > 0) OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).textTheme.bodySmall?.color, side: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                  onPressed: details.onStepCancel, child: const Text('Back')),
            ]),
          ),
          onStepContinue: () { if (_currentStep < 2) setState(() => _currentStep++); },
          onStepCancel: () { if (_currentStep > 0) setState(() => _currentStep--); },
          steps: [
            Step(
              title: const Text('Basic Info'),
              isActive: _currentStep >= 0,
              state: _currentStep > 0 ? StepState.complete : StepState.indexed,
              content: Column(children: [
                _posterPicker(),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: InputDecoration(labelText: 'Event Title *', prefixIcon: Icon(Icons.title_rounded, color: Theme.of(context).textTheme.bodySmall?.color)),
                  validator: (v) => v!.isEmpty ? 'Required' : null),
                const SizedBox(height: 14),
                Consumer<AuthProvider>(
                  builder: (context, auth, _) {
                    final user = auth.user;
                    final isRestricted = user?.role == UserRole.organizer && user?.assignedClub != null && user!.assignedClub!.isNotEmpty;
                    final availableClubs = isRestricted ? [user.assignedClub!] : AppConstants.clubs;
                    
                    return DropdownButtonFormField<String>(
                      value: (availableClubs.contains(_clubCtrl.text) && _clubCtrl.text.isNotEmpty)
                          ? _clubCtrl.text : null,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      decoration: InputDecoration(
                        labelText: 'Club / Organisation Name *',
                        prefixIcon: Icon(Icons.groups_rounded, color: Theme.of(context).textTheme.bodySmall?.color)),
                      items: availableClubs.toSet().map((c) =>
                        DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: isRestricted ? null : (v) { if (v != null) setState(() => _clubCtrl.text = v); },
                      validator: (_) => _clubCtrl.text.isEmpty ? 'Select club' : null);
                  },
                ),
                const SizedBox(height: 14),
                // ✅ FIXED DROPDOWN TO USE ENUM DIRECTLY
                DropdownButtonFormField<String>(
                  value: _category,
                  dropdownColor: Theme.of(context).colorScheme.surface,
                  decoration: InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_rounded, color: Theme.of(context).textTheme.bodySmall?.color)),
                  items: EventCategory.values.map((cat) => 
                    DropdownMenuItem(
                      value: cat.name,
                      child: Text('${cat.icon} ${cat.label}'),
                    )).toList(),
                  onChanged: (v) => setState(() => _category = v!)),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descCtrl, maxLines: 4,
                  decoration: InputDecoration(labelText: 'Description *', alignLabelWithHint: true, prefixIcon: Padding(padding: const EdgeInsets.only(bottom: 48), child: Icon(Icons.description_outlined, color: Theme.of(context).textTheme.bodySmall?.color))),
                  validator: (v) => v!.isEmpty ? 'Required' : null),
              ]),
            ),
            Step(
              title: const Text('Date & Venue'),
              isActive: _currentStep >= 1,
              state: _currentStep > 1 ? StepState.complete : StepState.indexed,
              content: Column(children: [
                Row(children: [
                  Expanded(child: _dateTile('Event Date', _eventDate, Icons.calendar_today_rounded, () => _pickDate(false))),
                  const SizedBox(width: 10),
                  Expanded(child: _dateTile('Event Time', null, Icons.access_time_rounded, _pickTime, timeText: _eventTime.format(context))),
                ]),
                const SizedBox(height: 10),
                _dateTile('Registration Deadline', _regDeadline, Icons.event_available_rounded, () => _pickDate(true)),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _venueCtrl,
                  decoration: InputDecoration(labelText: 'Venue *', prefixIcon: Icon(Icons.location_on_outlined, color: Theme.of(context).textTheme.bodySmall?.color)),
                  validator: (v) => v!.isEmpty ? 'Required' : null),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _maxCtrl, keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: 'Max Participants', prefixIcon: Icon(Icons.people_outline, color: Theme.of(context).textTheme.bodySmall?.color))),
              ]),
            ),
            Step(
              title: const Text('Rules & Fees'),
              isActive: _currentStep >= 2,
              content: Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                  child: SwitchListTile(
                    title: const Text('Paid Event', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    subtitle: Text('Collect registration fee', style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                    value: _isPaid, activeColor: AppColors.primary, contentPadding: EdgeInsets.zero,
                    onChanged: (v) => setState(() => _isPaid = v)),
                ),
                if (_isPaid) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _feeCtrl, keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: 'Fee Amount (₹)', prefixIcon: Icon(Icons.currency_rupee, color: Theme.of(context).textTheme.bodySmall?.color)),
                    validator: (v) => _isPaid && v!.isEmpty ? 'Enter fee' : null),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                  child: SwitchListTile(
                    title: const Text('Club Only 🔒', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    subtitle: Text('Only members of this club can attend', style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                    value: _isClubOnly, activeColor: AppColors.primary, contentPadding: EdgeInsets.zero,
                    onChanged: (v) => setState(() => _isClubOnly = v)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _rulesCtrl, maxLines: 6,
                  decoration: InputDecoration(labelText: 'Rules & Guidelines', alignLabelWithHint: true, hintText: '• Teams of 2-4 members\n• Bring your own laptop\n• No plagiarism allowed\n...', prefixIcon: Padding(padding: const EdgeInsets.only(bottom: 80), child: Icon(Icons.rule_rounded, color: Theme.of(context).textTheme.bodySmall?.color)))),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.06), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.primary.withOpacity(0.2))),
                  child: Row(children: [
                    const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Your event will be sent to Staff for review. After staff approval, Admin gives final approval.', style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.5))),
                  ])),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _posterPicker() => GestureDetector(
    onTap: _pickImage,
    child: Container(
      height: 160, width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1), style: BorderStyle.solid),
        image: _posterFile != null
            ? DecorationImage(image: FileImage(_posterFile!), fit: BoxFit.cover)
            : (_existingPosterUrl != null && _existingPosterUrl!.isNotEmpty)
                ? DecorationImage(image: NetworkImage(_existingPosterUrl!), fit: BoxFit.cover)
                : null),
      child: (_posterFile == null && (_existingPosterUrl == null || _existingPosterUrl!.isEmpty))
          ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(width: 52, height: 52, decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.15), shape: BoxShape.circle), child: const Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary, size: 26)),
              const SizedBox(height: 8),
              const Text('Add Event Poster', style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
              Text('JPG, PNG · Max 5MB', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 10)),
            ])
          : Align(alignment: Alignment.topRight, child: Padding(padding: const EdgeInsets.all(8), child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.edit_rounded, color: Colors.white, size: 16)))),
    ),
  );

  Widget _dateTile(String label, DateTime? date, IconData icon, VoidCallback onTap, {String? timeText}) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Row(children: [
        Icon(icon, color: Theme.of(context).textTheme.bodySmall?.color, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 9, color: Theme.of(context).textTheme.bodySmall?.color, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(timeText ?? (date != null ? AppHelpers.formatDate(date) : 'Select'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ])),
      ])),
  );
}
