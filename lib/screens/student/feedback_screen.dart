import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../models/feedback_model.dart';
import '../../models/registration_model.dart';
import '../../models/certificate_model.dart';
import '../../services/event_service.dart';
import '../../services/certificate_service.dart';
import '../../widgets/star_rating.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class FeedbackScreen extends StatefulWidget {
  final String eventId;
  const FeedbackScreen({super.key, required this.eventId});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  double _overall      = 0;
  double _organization = 0;
  double _content      = 0;
  double _venue        = 0;
  double _speaker      = 0;
  final _commentCtrl = TextEditingController();
  bool _submitting = false;
  bool _loadingCert = false;
  RegistrationModel? _reg;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ep = context.read<EventProvider>();
      await ep.loadEvent(widget.eventId);
      
      final uid = context.read<AuthProvider>().user?.uid;
      if (uid != null) {
        final reg = await EventService().getRegistration(uid, widget.eventId);
        if (mounted) setState(() => _reg = reg);
      }
    });
  }

  Future<void> _submit() async {
    if (_overall == 0) {
      AppHelpers.showSnackBar(context, 'Please rate the event.', isError: true);
      return;
    }
    setState(() => _submitting = true);
    final user  = context.read<AuthProvider>().user!;
    final event = context.read<EventProvider>().selectedEvent!;
    await context.read<EventProvider>().submitFeedback(FeedbackModel(
      id: '', userId: user.uid, userName: user.name,
      eventId: event.id, eventName: event.title,
      overallRating: _overall, organizationRating: _organization,
      contentRating: _content, venueRating: _venue, speakerRating: _speaker,
      comment: _commentCtrl.text.isEmpty ? null : _commentCtrl.text,
      submittedAt: DateTime.now(),
    ));
    setState(() => _submitting = false);
    if (mounted) {
      AppHelpers.showSnackBar(context, 'Thank you for your feedback! 🎉');
      context.pop();
    }
  }

  Future<void> _downloadCert() async {
    if (_reg == null || eventProv.selectedEvent == null) return;
    setState(() => _loadingCert = true);
    
    try {
      final user = context.read<AuthProvider>().user!;
      final event = eventProv.selectedEvent!;
      final svc = CertificateService();
      
      // 1. Check if already exists in DB
      CertificateModel? cert = await svc.getCertForEvent(user.uid, event.id);
      
      if (cert == null) {
        // 2. Create new metadata
        cert = CertificateModel(
          id: '', // Firestore set
          userId: user.uid,
          userName: user.name,
          eventId: event.id,
          eventName: event.title,
          issuedAt: DateTime.now(),
          eventDate: event.eventDate,
          organizerName: event.organizerName,
        );
        await svc.saveCert(cert);
      }
      
      // 3. Generate PDF & Share
      final bytes = await svc.generateCertificate(cert);
      await svc.shareCertificate(bytes, cert.userName);
      
      if (mounted) AppHelpers.showSnackBar(context, 'Certificate shared successfully! 🎓');
    } catch (e) {
      if (mounted) AppHelpers.showSnackBar(context, 'Error: $e', isError: true);
    }
    setState(() => _loadingCert = false);
  }

  bool get _canGetCert {
    if (_reg?.status != RegistrationStatus.attended) return false;
    final event = eventProv.selectedEvent;
    if (event == null) return false;
    // Event is over if current time is after event date
    return DateTime.now().isAfter(event.eventDate);
  }

  late EventProvider eventProv;

  @override
  Widget build(BuildContext context) {
    eventProv = context.watch<EventProvider>();
    final event = eventProv.selectedEvent;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Rate & Review ⭐')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Event card
          if (event != null) Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
            child: Row(children: [
              Container(width: 52, height: 52, decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary]),
                borderRadius: BorderRadius.circular(14)),
                child: Center(child: Text(
                  AppHelpers.categoryIcon(event.category.name),
                  style: const TextStyle(fontSize: 24)))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(event.title, style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700)),
                Text(AppHelpers.formatDate(event.eventDate),
                  style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
              ])),
            ]),
          ),
          const SizedBox(height: 28),

          // Overall rating
          const Text('Overall Experience', style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('How was the event?', style: TextStyle(
              fontSize: 13, color: Theme.of(context).textTheme.bodySmall?.color)), // Keeping AppColors.textDim as it's a specific muted shade, but actually textTheme.bodySmall is better for light mode
          const SizedBox(height: 14),
          Center(child: StarRating(rating: _overall, size: 44,
              interactive: true, onRatingChanged: (r) => setState(() => _overall = r))),
          const SizedBox(height: 24),

          // Aspect ratings
          const Text('Detailed Rating', style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2, shrinkWrap: true,
            childAspectRatio: 1.8, crossAxisSpacing: 12, mainAxisSpacing: 12,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _aspectCard('Organization', _organization,
                  (r) => setState(() => _organization = r), Icons.event_available_rounded),
              _aspectCard('Content Quality', _content,
                  (r) => setState(() => _content = r), Icons.menu_book_rounded),
              _aspectCard('Venue & Facilities', _venue,
                  (r) => setState(() => _venue = r), Icons.location_on_rounded),
              _aspectCard('Speaker Quality', _speaker,
                  (r) => setState(() => _speaker = r), Icons.record_voice_over_rounded),
            ],
          ),
          const SizedBox(height: 20),

          // Comment
          const Text('Additional Comments (Optional)', style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          TextField(
            controller: _commentCtrl, maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Share your experience...'),
          ),
          const SizedBox(height: 24),

          // Certificate promo
          if (_canGetCert)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.accentOrange.withOpacity(0.15),
                    AppColors.primary.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.accentOrange.withOpacity(0.3)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentOrange.withOpacity(0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(children: [
                Container(
                  width: 54, height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.accentOrange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(child: Text('🎓', style: TextStyle(fontSize: 28))),
                ),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Certificate Ready!',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: -0.3)),
                  const SizedBox(height: 4),
                  Text('Download your achievement',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color, fontWeight: FontWeight.w600)),
                ])),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentOrange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: _loadingCert ? null : _downloadCert,
                  child: _loadingCert
                      ? const SizedBox(width: 16, height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Get', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
          if (_canGetCert)
            const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Submit Feedback →'),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _aspectCard(String name, double rating, ValueChanged<double> onChange, IconData icon) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface, 
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.08)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start, 
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: AppColors.primary.withOpacity(0.7)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(name, 
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11, 
                      color: Theme.of(context).textTheme.bodySmall?.color,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2
                    )),
                ),
              ],
            ),
            const SizedBox(height: 10),
            StarRating(rating: rating, size: 18, interactive: true, onRatingChanged: onChange),
          ],
        ),
      );
}
