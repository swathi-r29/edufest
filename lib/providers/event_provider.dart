import 'package:flutter/foundation.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../models/feedback_model.dart';
import '../services/event_service.dart';

class EventProvider extends ChangeNotifier {
  final EventService _svc = EventService();

  List<EventModel>        _allEvents       = [];
  List<EventModel>        _filteredEvents  = [];
  List<RegistrationModel> _myRegistrations = [];
  EventModel?             _selectedEvent;
  bool                    _isLoading       = false;
  String?                 _error;
  String                  _searchQuery     = '';
  String                  _selectedCat     = 'all';
  String                  _selectedClub    = 'all';
  String                  _sortBy          = 'date';

  List<EventModel>        get events          => _filteredEvents;
  List<EventModel>        get allEvents       => _allEvents;
  List<RegistrationModel> get myRegistrations => _myRegistrations;
  EventModel?             get selectedEvent   => _selectedEvent;
  bool                    get isLoading       => _isLoading;
  String?                 get error           => _error;
  String                  get selectedCategory => _selectedCat;
  String                  get selectedClub     => _selectedClub; // Added missing getter

  List<EventModel> get featuredEvents =>
      _allEvents.where((e) => e.registeredCount > 30 && e.isUpcoming).take(6).toList();

  List<EventModel> get upcomingEvents =>
      _allEvents.where((e) => e.isUpcoming).take(8).toList();

  List<EventModel> get liveEvents =>
      _allEvents.where((e) => e.isLive).toList();

  List<String> get clubs => [
    'all',
    ..._allEvents
        .map((e) => e.clubName)
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort()
  ];

  void listenToApprovedEvents() {
    _svc.getApprovedEvents().listen((list) {
      _allEvents = list;
      _applyFilters();
      notifyListeners();
    }, onError: (e) {
      _error = e.toString();
      notifyListeners();
    });
  }

  void listenToOrganizerEvents(String orgId) {
    _svc.getOrganizerEvents(orgId).listen((list) {
      _allEvents      = list;
      _filteredEvents = list;
      notifyListeners();
    }, onError: (e) {
      _error = e.toString();
      notifyListeners();
    });
  }

  void listenToMyRegistrations(String userId) {
    _svc.getUserRegistrations(userId).listen((regs) {
      _myRegistrations = regs;
      notifyListeners();
    }, onError: (e) {
      _error = e.toString();
      notifyListeners();
    });
  }

  Stream<List<EventModel>> getAllEventsStream() => _svc.getAllEventsStream();

  void selectCategory(String cat) {
    _selectedCat = cat;
    _applyFilters();
    notifyListeners();
  }

  void selectClub(String club) {
    _selectedClub = club;
    _applyFilters();
    notifyListeners();
  }

  void setSort(String sort) {
    _sortBy = sort;
    _applyFilters();
    notifyListeners();
  }

  void search(String q) {
    _searchQuery = q;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    _filteredEvents = _allEvents.where((e) {
      final catOk   = _selectedCat  == 'all' || e.category.name == _selectedCat;
      final clubOk  = _selectedClub == 'all' || e.clubName == _selectedClub;
      final q       = _searchQuery.toLowerCase();
      final searchOk = q.isEmpty ||
          e.title.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q) ||
          e.organizerName.toLowerCase().contains(q) ||
          e.clubName.toLowerCase().contains(q) ||
          e.venue.toLowerCase().contains(q);
      return catOk && clubOk && searchOk;
    }).toList();

    switch (_sortBy) {
      case 'popularity':
        _filteredEvents
            .sort((a, b) => b.registeredCount.compareTo(a.registeredCount));
        break;
      case 'fee':
        _filteredEvents.sort((a, b) => a.fee.compareTo(b.fee));
        break;
      default:
        _filteredEvents
            .sort((a, b) => a.eventDate.compareTo(b.eventDate));
    }
  }

  Future<void> loadEvent(String eventId) async {
    _isLoading = true;
    notifyListeners();
    _selectedEvent = await _svc.getEventById(eventId);
    _isLoading = false;
    notifyListeners();
  }

  void setSelectedEvent(EventModel? e) {
    _selectedEvent = e;
    notifyListeners();
  }

  Future<String?> createEvent(EventModel event) async {
    try {
      final id = await _svc.createEvent(event);
      final newEvent = event.copyWith(id: id);
      _allEvents.insert(0, newEvent);
      _filteredEvents.insert(0, newEvent);
      notifyListeners();
      return id;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateEvent(String id, Map<String, dynamic> data) async {
    try {
      await _svc.updateEvent(id, data);
      if (_selectedEvent?.id == id) await loadEvent(id);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateEventStatus(String id, EventStatus status,
      {String? rejectionReason}) async {
    try {
      final data = <String, dynamic>{'status': status.name};
      if (rejectionReason != null) data['rejectionReason'] = rejectionReason;
      await _svc.updateEvent(id, data);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> forwardToAdmin(String id) async {
    try {
      await _svc.updateEvent(id, {'forwardedByStaff': true});
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<RegistrationModel?> registerForEvent(RegistrationModel reg) async {
    try {
      return await _svc.registerForEvent(reg);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<bool> isUserRegistered(String userId, String eventId) =>
      _svc.isUserRegistered(userId, eventId);

  Future<RegistrationModel?> getMyRegistration(
      String userId, String eventId) =>
      _svc.getRegistration(userId, eventId);

  Future<bool> cancelRegistration(
      String registrationId, String eventId) async {
    try {
      await _svc.cancelRegistration(registrationId, eventId);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> markAttended(String registrationId) async {
    try {
      await _svc.markAttended(registrationId);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> submitFeedback(FeedbackModel feedback) async {
    try {
      await _svc.submitFeedback(feedback);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
