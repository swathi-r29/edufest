import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/club_model.dart';
import '../models/club_request_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

class ClubService {
  final _db = FirebaseFirestore.instance;

  // ── CLUBS ──────────────────────────────────────────────────

  Stream<List<ClubModel>> getClubs() => _db
      .collection(AppConstants.clubsCol)
      .snapshots()
      .map((s) => s.docs.map(ClubModel.fromFirestore).toList());

  Future<ClubModel?> getClubByName(String name) async {
    final q = await _db
        .collection(AppConstants.clubsCol)
        .where('name', isEqualTo: name)
        .limit(1)
        .get();
    return q.docs.isNotEmpty ? ClubModel.fromFirestore(q.docs.first) : null;
  }

  // ── REQUESTS ───────────────────────────────────────────────

  Future<void> requestToJoin(UserModel user, String clubName) async {
    // Check if already a member
    if (user.memberOfClubs.contains(clubName)) {
      throw 'Already a member of $clubName';
    }

    // Check if request already exists
    final existing = await _db
        .collection(AppConstants.clubRequestsCol)
        .where('userId', isEqualTo: user.uid)
        .where('clubName', isEqualTo: clubName)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      throw 'A request for $clubName is already pending';
    }

    // Create request
    final req = ClubRequestModel(
      id: '',
      userId:      user.uid,
      userName:    user.name,
      userEmail:   user.email,
      clubName:    clubName,
      status:      ClubRequestStatus.pending,
      requestedAt: DateTime.now(),
    );

    await _db.collection(AppConstants.clubRequestsCol).add(req.toFirestore());
  }

  Stream<List<ClubRequestModel>> getPendingRequests(String clubName) => _db
      .collection(AppConstants.clubRequestsCol)
      .where('clubName', isEqualTo: clubName)
      .where('status', isEqualTo: 'pending')
      .orderBy('requestedAt', descending: false)
      .snapshots()
      .map((s) => s.docs.map(ClubRequestModel.fromFirestore).toList());

  Future<void> processRequest(String requestId, bool approve) async {
    final reqDoc = await _db.collection(AppConstants.clubRequestsCol).doc(requestId).get();
    if (!reqDoc.exists) throw 'Request not found';

    final req = ClubRequestModel.fromFirestore(reqDoc);

    if (approve) {
      // 1. Get Club to check slots
      final club = await getClubByName(req.clubName);
      if (club == null) throw 'Club not found';
      if (club.isFull) throw 'Club is full! No slots available.';

      // 2. Transaction to update user and club
      await _db.runTransaction((tx) async {
        final userRef = _db.collection(AppConstants.usersCol).doc(req.userId);
        final clubRef = _db.collection(AppConstants.clubsCol).doc(club.id);

        tx.update(userRef, {
          'memberOfClubs': FieldValue.arrayUnion([req.clubName])
        });
        tx.update(clubRef, {
          'currentMemberCount': FieldValue.increment(1)
        });
        tx.update(reqDoc.reference, {'status': 'approved'});
      });
    } else {
      await reqDoc.reference.update({'status': 'rejected'});
    }
  }

  // ── HELPERS: Seed Initial Clubs ────────────────────────────
  // Call this once to populate from AppConstants
  Future<void> seedClubs() async {
    final existing = await _db.collection(AppConstants.clubsCol).limit(1).get();
    if (existing.docs.isNotEmpty) return;

    for (final name in AppConstants.clubs) {
      if (name == 'Other') continue;
      final club = ClubModel(
        id: '',
        name: name,
        description: '$name Club - Official student body of the department.',
        category: 'technical',
        maxSlots: 50,
        currentMemberCount: 0,
      );
      await _db.collection(AppConstants.clubsCol).add(club.toFirestore());
    }
  }
}
