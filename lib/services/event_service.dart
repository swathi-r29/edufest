// ============================================================
// SERVICE: EventService
// Full CRUD for events, registrations, attendance, feedback
// ============================================================
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../models/feedback_model.dart';
import 'qr_service.dart';
import 'notification_service.dart';
import '../models/notification_model.dart';
import '../models/certificate_model.dart';

class EventService {
  final _db = FirebaseFirestore.instance;

  // ═══════════ EVENTS ═══════════

  Stream<List<EventModel>> getApprovedEvents() => _db
      .collection('events')
      .where('status', whereIn: ['approved', 'live'])
      .orderBy('eventDate')
      .snapshots()
      .map((s) => s.docs.map(EventModel.fromFirestore).toList());

  Stream<List<EventModel>> getAllEventsStream() => _db
      .collection('events')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(EventModel.fromFirestore).toList());

  Stream<List<EventModel>> getOrganizerEvents(String orgId) => _db
      .collection('events')
      .where('organizerId', isEqualTo: orgId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(EventModel.fromFirestore).toList());

  Stream<List<EventModel>> getPendingEvents({bool forwardedOnly = false}) {
    var q = _db.collection('events').where('status', isEqualTo: 'pending');
    if (forwardedOnly) q = q.where('forwardedByStaff', isEqualTo: true) as CollectionReference<Map<String, dynamic>>;
    return q.orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(EventModel.fromFirestore).toList());
  }

  Future<EventModel?> getEventById(String id) async {
    final doc = await _db.collection('events').doc(id).get();
    return doc.exists ? EventModel.fromFirestore(doc) : null;
  }

  Future<String> createEvent(EventModel event) async {
    final ref = await _db.collection('events').add(event.toFirestore());
    return ref.id;
  }

  Future<void> updateEvent(String id, Map<String, dynamic> data) =>
      _db.collection('events').doc(id).update(data);

  Future<void> deleteEvent(String id) =>
      _db.collection('events').doc(id).delete();

  // ═══════════ REGISTRATIONS ═══════════

  Future<RegistrationModel> registerForEvent(RegistrationModel reg) async {
    final batch = _db.batch();
    final regRef = _db.collection('registrations').doc();
    final eventRef = _db.collection('events').doc(reg.eventId);

    final ticketId = 'EF-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
    
    // Create base model first to generate QR from it
    final baseModel = RegistrationModel(
      id: regRef.id, userId: reg.userId, userName: reg.userName,
      userEmail: reg.userEmail, userPhone: reg.userPhone,
      userDepartment: reg.userDepartment, userYear: reg.userYear,
      eventId: reg.eventId, eventTitle: reg.eventTitle,
      ticketId: ticketId, qrData: '', // Temporary
      status: RegistrationStatus.registered,
      isPaid: reg.isPaid, registeredAt: DateTime.now(),
    );

    // Generate consistent QR data (Base64 JSON)
    final qrData = QrService.generateQrData(baseModel);
    final model  = baseModel.copyWith(qrData: qrData);

    batch.set(regRef, model.toFirestore());
    batch.update(eventRef, {'registeredCount': FieldValue.increment(1)});
    await batch.commit();

    // Trigger in-app notification
    await NotificationService().sendInAppNotification(
      userId: reg.userId,
      title: 'Registration Confirmed!',
      body: 'Your ticket for ${reg.eventTitle} is ready.',
      type: NotificationType.registration,
    );

    return model;
  }

  Stream<List<RegistrationModel>> getEventRegistrations(String eventId) => _db
      .collection('registrations')
      .where('eventId', isEqualTo: eventId)
      .snapshots()
      .map((s) => s.docs.map(RegistrationModel.fromFirestore).toList());

  Stream<List<RegistrationModel>> getUserRegistrations(String userId) => _db
      .collection('registrations')
      .where('userId', isEqualTo: userId)
      .orderBy('registeredAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(RegistrationModel.fromFirestore).toList());

  Future<bool> isUserRegistered(String userId, String eventId) async {
    final q = await _db.collection('registrations')
        .where('userId', isEqualTo: userId)
        .where('eventId', isEqualTo: eventId)
        .limit(1).get();
    return q.docs.isNotEmpty;
  }

  Future<RegistrationModel?> getRegistration(
      String userId, String eventId) async {
    final q = await _db.collection('registrations')
        .where('userId', isEqualTo: userId)
        .where('eventId', isEqualTo: eventId)
        .limit(1).get();
    if (q.docs.isEmpty) return null;
    return RegistrationModel.fromFirestore(q.docs.first);
  }

  Future<void> cancelRegistration(String regId, String eventId) async {
    final batch = _db.batch();
    batch.update(_db.collection('registrations').doc(regId),
        {'status': 'cancelled'});
    batch.update(_db.collection('events').doc(eventId),
        {'registeredCount': FieldValue.increment(-1)});
    await batch.commit();
  }

  Future<void> markAttended(String registrationId) async {
    final regDoc = await _db.collection('registrations').doc(registrationId).get();
    if (!regDoc.exists) return;
    
    final data = regDoc.data()!;
    if (data['status'] == 'attended') return;
    
    final eventId = (data['eventId'] as String);
    final userId = (data['userId'] as String);
    
    // Fetch event details for certificate
    final eDoc = await _db.collection('events').doc(eventId).get();
    if (!eDoc.exists) return;
    
    final event = EventModel.fromFirestore(eDoc);
    
    final batch = _db.batch();
    batch.update(regDoc.reference, {'status': 'attended'});
    batch.update(eDoc.reference, {'registeredCount': FieldValue.increment(0)}); // Dummy update to keep batch consistent if needed, but actually we want attendedCount
    batch.update(eDoc.reference, {'attendedCount': FieldValue.increment(1)});
    
    // 🎓 AUTO-ISSUE CERTIFICATE
    final certRef = _db.collection('certificates').doc();
    final cert = CertificateModel(
      id: certRef.id,
      userId: userId,
      userName: data['userName'] ?? 'Participant',
      eventId: eventId,
      eventName: event.title,
      organizerName: event.organizerName,
      eventDate: event.eventDate,
      issuedAt: DateTime.now(),
    );
    batch.set(certRef, cert.toFirestore());
    
    await batch.commit();

    // Trigger in-app notifications
    await NotificationService().sendInAppNotification(
      userId: userId,
      title: 'Attendance Marked!',
      body: 'You have successfully joined ${event.title}.',
      type: NotificationType.registration,
    );
    
    await NotificationService().sendInAppNotification(
      userId: userId,
      title: '🎓 Certificate Ready!',
      body: 'Your participation certificate for ${event.title} is now available.',
      type: NotificationType.certificate,
    );
  }

  // ═══════════ FEEDBACK ═══════════

  Future<void> submitFeedback(FeedbackModel feedback) async {
    await _db.collection('feedback').add(feedback.toFirestore());
    final eDoc = await _db.collection('events').doc(feedback.eventId).get();
    if (eDoc.exists) {
      final d        = eDoc.data()!;
      final oldAvg   = (d['rating'] ?? 0.0) as double;
      final oldCount = (d['ratingCount'] ?? 0) as int;
      final newCount = oldCount + 1;
      final newAvg   = ((oldAvg * oldCount) + feedback.overallRating) / newCount;
      await eDoc.reference.update({
        'rating': newAvg,
        'ratingCount': newCount
      });
    }
  }

  Stream<List<FeedbackModel>> getEventFeedback(String eventId) => _db
      .collection('feedback')
      .where('eventId', isEqualTo: eventId)
      .orderBy('submittedAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(FeedbackModel.fromFirestore).toList());
}
