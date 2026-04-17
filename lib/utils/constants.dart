// ============================================================
// CONSTANTS: App-wide constants
// ============================================================
class AppConstants {
  // ── Firestore Collections ──
  static const String usersCol         = 'users';
  static const String eventsCol        = 'events';
  static const String registrationsCol = 'registrations';
  static const String paymentsCol      = 'payments';
  static const String certificatesCol  = 'certificates';
  static const String feedbackCol      = 'feedback';
  static const String announcementsCol = 'announcements';
  static const String chatCol          = 'event_chats';
  static const String clubsCol         = 'clubs';
  static const String clubRequestsCol  = 'club_requests';

  // ── Event Categories ──
  static const List<Map<String, String>> categories = [
    {'key': 'all',        'label': 'All',          'icon': '🔥'},
    {'key': 'hackathon',  'label': 'Hackathon',    'icon': '💻'},
    {'key': 'workshop',   'label': 'Workshop',     'icon': '🛠'},
    {'key': 'seminar',    'label': 'Seminar',      'icon': '🎤'},
    {'key': 'conference', 'label': 'Conference',   'icon': '🏛'},
    {'key': 'club',       'label': 'Club',         'icon': '🎭'},
    {'key': 'technical',  'label': 'Technical',    'icon': '⚙️'},
    {'key': 'cultural',   'label': 'Cultural',     'icon': '🎨'},
    {'key': 'sports',     'label': 'Sports',       'icon': '⚽'},
  ];

  // ── Department List ──
  static const List<String> departments = [
    'Computer Science',
    'Electronics & Communication',
    'Mechanical Engineering',
    'Civil Engineering',
    'Information Technology',
    'Electrical Engineering',
    'Chemical Engineering',
    'Biotechnology',
    'Other',
  ];

  // ── Year List ──
  static const List<String> years = [
    '1st Year', '2nd Year', '3rd Year', '4th Year'
  ];

  // ── Club List ──
  static const List<String> clubs = [
    'IT', 'CSE', 'IEEE', 'CSI', 'AI', 'Other'
  ];

  // ── Points System (for Leaderboard) ──
  static const int pointsRegistration = 2;
  static const int pointsAttendance   = 10;
  static const int pointsFeedback     = 3;
  static const int pointsCertificate  = 5;
}
