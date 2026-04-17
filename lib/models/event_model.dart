import 'package:cloud_firestore/cloud_firestore.dart';

enum EventCategory { hackathon, workshop, conference, clubActivity, seminar, competition }
enum EventStatus   { pending, staffReviewed, approved, rejected, live, completed }

extension EventCategoryExt on EventCategory {
  String get label => switch (this) {
    EventCategory.hackathon    => 'Hackathon',
    EventCategory.workshop     => 'Workshop',
    EventCategory.conference   => 'Conference',
    EventCategory.clubActivity => 'Club Activity',
    EventCategory.seminar      => 'Seminar',
    EventCategory.competition  => 'Competition',
  };
  String get icon => switch (this) {
    EventCategory.hackathon    => '💻',
    EventCategory.workshop     => '🔧',
    EventCategory.conference   => '🎤',
    EventCategory.clubActivity => '🎮',
    EventCategory.seminar      => '🎓',
    EventCategory.competition  => '🏆',
  };
}

class EventModel {
  final String        id;
  final String        title;
  final String        description;
  final String        rules;
  final EventCategory category;
  final String        clubName;
  final String        clubId;
  final String        venue;
  final DateTime      eventDate;
  final DateTime      registrationDeadline;
  final String        organizerId;
  final String        organizerName;
  final String?       posterUrl;
  final bool          isPaid;
  final double        fee;
  final int           maxParticipants;
  final int           registeredCount;
  final EventStatus   status;
  final DateTime      createdAt;
  final double        rating; // Renamed from averageRating
  final int           ratingCount;
  final String?       rejectionReason;
  final bool          forwardedByStaff; 
  final String        organizerDepartment; // Added
  final bool          isClubOnly; // Added

  // ── computed ──────────────────────────────────────────────
  bool get isUpcoming => eventDate.isAfter(DateTime.now()) && 
      (status == EventStatus.approved || status == EventStatus.staffReviewed);
  bool get isLive     => status == EventStatus.live;
  bool get isOpen     => registrationDeadline.isAfter(DateTime.now()) &&
      registeredCount < maxParticipants &&
      (status == EventStatus.approved || status == EventStatus.live);
  
  int get seatsLeft => maxParticipants - registeredCount; // Added
  bool get isFull   => registeredCount >= maxParticipants; // Added

  const EventModel({
    required this.id,
    required this.title,
    required this.description,
    this.rules         = '',
    required this.category,
    this.clubName      = '',
    this.clubId        = '',
    required this.venue,
    required this.eventDate,
    required this.registrationDeadline,
    required this.organizerId,
    required this.organizerName,
    this.posterUrl,
    this.isPaid        = false,
    this.fee           = 0,
    this.maxParticipants = 100,
    this.registeredCount = 0,
    required this.status,
    required this.createdAt,
    this.rating        = 0,
    this.ratingCount   = 0,
    this.rejectionReason,
    this.forwardedByStaff = false,
    this.organizerDepartment = '', // Added
    this.isClubOnly    = false, // Added
  });

  EventModel copyWith({
    String?        id,
    String?        title,
    String?        description,
    String?        rules,
    EventCategory? category,
    String?        clubName,
    String?        clubId,
    String?        venue,
    DateTime?      eventDate,
    DateTime?      registrationDeadline,
    String?        organizerId,
    String?        organizerName,
    String?        posterUrl,
    bool?          isPaid,
    double?        fee,
    int?           maxParticipants,
    int?           registeredCount,
    EventStatus?   status,
    DateTime?      createdAt,
    double?        rating,
    int?           ratingCount,
    String?        rejectionReason,
    bool?          forwardedByStaff,
    String?        organizerDepartment,
    bool?          isClubOnly,
  }) =>
      EventModel(
        id:                   id                   ?? this.id,
        title:                title                ?? this.title,
        description:          description          ?? this.description,
        rules:                rules                ?? this.rules,
        category:             category             ?? this.category,
        clubName:             clubName             ?? this.clubName,
        clubId:               clubId               ?? this.clubId,
        venue:                venue                ?? this.venue,
        eventDate:            eventDate            ?? this.eventDate,
        registrationDeadline: registrationDeadline ?? this.registrationDeadline,
        organizerId:          organizerId          ?? this.organizerId,
        organizerName:        organizerName        ?? this.organizerName,
        posterUrl:            posterUrl            ?? this.posterUrl,
        isPaid:               isPaid               ?? this.isPaid,
        fee:                  fee                  ?? this.fee,
        maxParticipants:      maxParticipants      ?? this.maxParticipants,
        registeredCount:      registeredCount      ?? this.registeredCount,
        status:               status               ?? this.status,
        createdAt:            createdAt            ?? this.createdAt,
        rating:               rating               ?? this.rating,
        ratingCount:          ratingCount          ?? this.ratingCount,
        rejectionReason:      rejectionReason      ?? this.rejectionReason,
        forwardedByStaff:     forwardedByStaff     ?? this.forwardedByStaff,
        organizerDepartment:  organizerDepartment  ?? this.organizerDepartment,
        isClubOnly:           isClubOnly           ?? this.isClubOnly,
      );

  Map<String, dynamic> toFirestore() => {
    'title':                title,
    'description':          description,
    'rules':                rules,
    'category':             category.name,
    'clubName':             clubName,
    'clubId':               clubId,
    'venue':                venue,
    'eventDate':            Timestamp.fromDate(eventDate),
    'registrationDeadline': Timestamp.fromDate(registrationDeadline),
    'organizerId':          organizerId,
    'organizerName':        organizerName,
    'posterUrl':            posterUrl,
    'isPaid':               isPaid,
    'fee':                  fee,
    'maxParticipants':      maxParticipants,
    'registeredCount':      registeredCount,
    'status':               status.name,
    'createdAt':            Timestamp.fromDate(createdAt),
    'rating':               rating,
    'ratingCount':          ratingCount,
    'rejectionReason':      rejectionReason,
    'forwardedByStaff':     forwardedByStaff,
    'organizerDepartment':  organizerDepartment,
    'isClubOnly':           isClubOnly,
  };

  factory EventModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return EventModel(
      id:                   doc.id,
      title:                d['title']           as String? ?? '',
      description:          d['description']     as String? ?? '',
      rules:                d['rules']           as String? ?? '',
      category:             EventCategory.values.firstWhere(
              (c) => c.name == d['category'],
          orElse: ()  => EventCategory.workshop),
      clubName:             d['clubName']        as String? ?? '',
      clubId:               d['clubId']          as String? ?? '',
      venue:                d['venue']           as String? ?? '',
      eventDate:            (d['eventDate']      as Timestamp).toDate(),
      registrationDeadline: (d['registrationDeadline'] as Timestamp).toDate(),
      organizerId:          d['organizerId']     as String? ?? '',
      organizerName:        d['organizerName']   as String? ?? '',
      posterUrl:            d['posterUrl']       as String?,
      isPaid:               d['isPaid']          as bool?   ?? false,
      fee:                  (d['fee']            as num?)?.toDouble() ?? 0,
      maxParticipants:      d['maxParticipants'] as int?    ?? 100,
      registeredCount:      d['registeredCount'] as int?    ?? 0,
      status:               EventStatus.values.firstWhere(
              (s) => s.name == d['status'],
          orElse: ()    => EventStatus.pending),
      createdAt:            (d['createdAt']      as Timestamp).toDate(),
      rating:               (d['rating']         as num?)?.toDouble() ?? 0,
      ratingCount:          d['ratingCount']     as int?    ?? 0,
      rejectionReason:      d['rejectionReason'] as String?,
      forwardedByStaff:     d['forwardedByStaff'] as bool?   ?? false,
      organizerDepartment:  d['organizerDepartment'] as String? ?? '',
      isClubOnly:           d['isClubOnly']          as bool?   ?? false,
    );
  }
}
