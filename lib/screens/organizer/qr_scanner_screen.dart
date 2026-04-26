import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/event_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/event_model.dart';
import '../../models/registration_model.dart';
import '../../services/qr_service.dart';
import '../../services/event_service.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class QrScannerScreen extends StatefulWidget {
  final String eventId;
  const QrScannerScreen({super.key, required this.eventId});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _ctrl = QrService.createScannerController();
  final EventService _service = EventService();

  String? _selectedEventId;
  String? _lastScannedName;
  String? _lastScanStatus;
  bool _processing = false;
  int _checkedIn = 0;
  int _total = 0;
  bool _scanSuccess = false;
  bool _alreadyScanned = false;

  @override
  void initState() {
    super.initState();
    _selectedEventId = widget.eventId;
    _updateStats();
  }

  void _updateStats() async {
    if (_selectedEventId == null || _selectedEventId == 'select') return;
    
    // Fetch real-time stats for the selected event
    final snap = await FirebaseFirestore.instance
        .collection('registrations')
        .where('eventId', isEqualTo: _selectedEventId)
        .get();
    
    if (mounted) {
      final activeDocs = snap.docs.where((d) => d.data()['status'] != 'cancelled').toList();
      setState(() {
        _total = activeDocs.length;
        _checkedIn = activeDocs.where((d) => d.data()['status'] == 'attended').length;
      });
    }
  }

  @override
  void dispose() { 
    _ctrl.dispose(); 
    super.dispose(); 
  }

  void _resumeScanning() {
    if (mounted) {
      setState(() {
        _processing = false;
        _lastScannedName = null;
        _lastScanStatus = null;
        _scanSuccess = false;
        _alreadyScanned = false;
      });
      _ctrl.start();
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing || !mounted) return;
    
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    // Immediately set processing and stop camera to prevent duplicate scans
    setState(() => _processing = true);
    await _ctrl.stop();

    final qrData = QrService.decodeQrData(barcode!.rawValue!);
    if (qrData == null) {
      if (mounted) {
        setState(() { _processing = false; _scanSuccess = false; });
        AppHelpers.showSnackBar(context, '❌ Could not read QR data', isError: true);
        _ctrl.start();
      }
      return;
    }

    final scannedEventId = (qrData['eid'] ?? qrData['eventId'])?.toString();
    
    // SMART MATCH: If on 'select', try to identify event automatically
    if (_selectedEventId == 'select' || _selectedEventId == null) {
      final user = context.read<AuthProvider>().user;
      final prov = context.read<EventProvider>();
      final myEvents = prov.allEvents.where((e) => e.organizerId == user?.uid).toList();
      
      if (myEvents.any((e) => e.id == scannedEventId)) {
        setState(() {
          _selectedEventId = scannedEventId;
        });
        _updateStats();
      } else {
        setState(() { _processing = false; _scanSuccess = false; });
        AppHelpers.showSnackBar(context, '❌ Event mismatch & not found in your events list.', isError: true);
        _ctrl.start();
        return;
      }
    }

    if (scannedEventId != _selectedEventId) {
      setState(() { _processing = false; _scanSuccess = false; });
      AppHelpers.showSnackBar(
        context, 
        '❌ Wrong Event!\nQR Event: $scannedEventId', 
        isError: true
      );
      _ctrl.start();
      return;
    }

    // Check if player is already attended in Firestore
    final regId = qrData['rid'] ?? qrData['registrationId'];
    if (regId != null) {
      final doc = await FirebaseFirestore.instance.collection('registrations').doc(regId as String).get();
      final currentStatus = doc.data()?['status'];
      
      // 🛑 TIME CHECK: Only allow check-in AFTER the event has started
      final prov = context.read<EventProvider>();
      final ev = prov.allEvents.firstWhere((e) => e.id == _selectedEventId);
      
      if (DateTime.now().isBefore(ev.eventDate)) {
        setState(() { _processing = false; _scanSuccess = false; });
        
        final now = DateTime.now();
        final isToday = ev.eventDate.year == now.year && 
                        ev.eventDate.month == now.month && 
                        ev.eventDate.day == now.day;
        
        final timeStr = isToday 
            ? 'at ${AppHelpers.formatTime(ev.eventDate)}'
            : 'on ${AppHelpers.formatShort(ev.eventDate)} at ${AppHelpers.formatTime(ev.eventDate)}';

        if (mounted) {
          ScaffoldMessenger.of(context).clearSnackBars();
          AppHelpers.showSnackBar(
            context, 
            '❌ Event hasn\'t started yet!\nAttendance opens $timeStr', 
            isError: true
          );
        }
        _ctrl.start();
        return;
      }

      if (currentStatus == 'attended') {
        setState(() {
          _lastScannedName = qrData['name'] as String? ?? 'Participant';
          _lastScanStatus = 'Already Checked In!';
          _scanSuccess = false;
          _alreadyScanned = true;
          // Stay processing so "Scan Next" button shows
        });
        return;
      }

      // Mark as attended
      await _service.markAttended(regId as String);
      _updateStats();
    }

    setState(() {
      final name = qrData['name'] as String?;
      _lastScannedName = name ?? 'Participant';
      _lastScanStatus = 'Attendance Marked!';
      _scanSuccess = true;
      _alreadyScanned = false;
      // We do NOT set _processing = false here, because we want the UI
      // to stay on the success card until "Scan Next" is clicked.
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        // Camera
        MobileScanner(controller: _ctrl, onDetect: _onDetect),

        // Scanner overlay
        Positioned.fill(child: CustomPaint(painter: _ScannerOverlayPainter())),

        // Header
        Positioned(top: 0, left: 0, right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Row(children: [
                  const BackButton(color: Colors.white),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.flash_on_rounded, color: Colors.white),
                    onPressed: () => _ctrl.toggleTorch()),
                ]),
                const Text('QR Entry Scanner',
                  style: TextStyle(color: Colors.white, fontSize: 18,
                      fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                
                // EVENT SELECTOR DROPDOWN
                Consumer2<EventProvider, AuthProvider>(
                  builder: (context, prov, auth, _) {
                    final uid = auth.user?.uid;
                    final myEvents = prov.allEvents.where((e) => 
                      (e.status == EventStatus.approved || e.status == EventStatus.live) &&
                      (e.organizerId == uid || uid == null) // Filter by organizer
                    ).toList();
                    
                    // Auto-select first event if it's 'select' and events are available
                    if (_selectedEventId == 'select' && myEvents.isNotEmpty) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _selectedEventId = myEvents.first.id);
                      });
                    }
                    
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white24)),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: myEvents.any((e) => e.id == _selectedEventId) ? _selectedEventId : null,
                          hint: const Text('Select Event to Scan', style: TextStyle(color: Colors.white60, fontSize: 13)),
                          dropdownColor: AppColors.surface,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
                          isExpanded: true,
                          items: myEvents.map((e) => DropdownMenuItem(
                            value: e.id,
                            child: Text(e.title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                          )).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedEventId = val;
                                _lastScannedName = null;
                                _scanSuccess = false;
                              });
                              _updateStats();
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 12),
                const Text('Point camera at attendee\'s QR ticket',
                  style: TextStyle(color: Colors.white60, fontSize: 11)),
              ]),
            ),
          ),
        ),

        // Bottom panel
        Positioned(bottom: 0, left: 0, right: 0,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black])),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              
              // SUCCESS/WARNING FEEDBACK CARD
              if (_lastScannedName != null) Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (_scanSuccess ? AppColors.accent : (_alreadyScanned ? AppColors.accentOrange : AppColors.secondary)).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: (_scanSuccess ? AppColors.accent : (_alreadyScanned ? AppColors.accentOrange : AppColors.secondary)).withOpacity(0.4))),
                child: Row(children: [
                  Icon(_scanSuccess ? Icons.check_circle : (_alreadyScanned ? Icons.warning_rounded : Icons.cancel),
                    color: _scanSuccess ? AppColors.accent : (_alreadyScanned ? AppColors.accentOrange : AppColors.secondary), size: 24),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_lastScannedName!,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                          color: _scanSuccess ? AppColors.accent : (_alreadyScanned ? AppColors.accentOrange : AppColors.secondary))),
                    Text(_lastScanStatus ?? 'Scan Info',
                      style: const TextStyle(fontSize: 11, color: Colors.white60)),
                  ])),
                ]),
              ),

              // LIVE STATS STREAM
              StreamBuilder<QuerySnapshot>(
                stream: (_selectedEventId != null && _selectedEventId != 'select')
                  ? FirebaseFirestore.instance.collection('registrations')
                      .where('eventId', isEqualTo: _selectedEventId).snapshots()
                  : null,
                builder: (context, snapshot) {
                  final docs = snapshot.data?.docs ?? [];
                  // Filter out cancelled registrations
                  final activeDocs = docs.where((d) {
                    final data = d.data() as Map;
                    return data['status'] != 'cancelled';
                  }).toList();
                  
                  final total = activeDocs.length;
                  final checkedIn = activeDocs.where((d) => (d.data() as Map)['status'] == 'attended').length;
                  final remaining = (total - checkedIn).clamp(0, 9999);
                  
                  return Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      _stat('$checkedIn', 'Checked In', AppColors.accent),
                      _stat('$total', 'Registered', Colors.white),
                      _stat('$remaining', 'Expectant', AppColors.secondary),
                    ]),
                    
                    const SizedBox(height: 20),
                    
                    // RECENT ATTENDEES LIST
                    if (docs.any((d) => (d.data() as Map)['status'] == 'attended')) ...[
                      const Align(alignment: Alignment.centerLeft,
                        child: Text('RECENT SCANS', style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1))),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: docs.where((d) => (d.data() as Map)['status'] == 'attended')
                            .take(5).map((d) {
                              final data = d.data() as Map;
                              return Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white10)),
                                child: Row(children: [
                                  const Icon(Icons.person_outline_rounded, color: AppColors.accent, size: 14),
                                  const SizedBox(width: 6),
                                  Text(data['userName'] ?? 'User', style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
                                ]),
                              );
                            }).toList(),
                        ),
                      ),
                    ],
                  ]);
                }
              ),
              
              if (_processing && _lastScannedName != null) 
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ElevatedButton(
                    onPressed: _resumeScanning,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 45),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Scan Next Ticket', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),

              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => _selectedEventId != null && _selectedEventId != 'select' 
                  ? context.push('/organizer/participants/$_selectedEventId') : null,
                icon: const Icon(Icons.list_alt_rounded, size: 16),
                label: const Text('View Full Participant List', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _stat(String num, String label, Color color) => Column(children: [
    Text(num, style: TextStyle(
        fontSize: 22, fontWeight: FontWeight.w900, color: color)),
    Text(label, style: const TextStyle(fontSize: 10, color: Colors.white38)),
  ]);
}

class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black54;
    final frame = Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2), width: 240, height: 240);
    canvas.drawPath(
      Path.combine(PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addRRect(RRect.fromRectXY(frame, 16, 16))),
      paint);
    // Corner brackets
    final linePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const len = 30.0;
    // TL
    canvas.drawLine(frame.topLeft, frame.topLeft.translate(len, 0), linePaint);
    canvas.drawLine(frame.topLeft, frame.topLeft.translate(0, len), linePaint);
    // TR
    canvas.drawLine(frame.topRight, frame.topRight.translate(-len, 0), linePaint);
    canvas.drawLine(frame.topRight, frame.topRight.translate(0, len), linePaint);
    // BL
    canvas.drawLine(frame.bottomLeft, frame.bottomLeft.translate(len, 0), linePaint);
    canvas.drawLine(frame.bottomLeft, frame.bottomLeft.translate(0, -len), linePaint);
    // BR
    canvas.drawLine(frame.bottomRight, frame.bottomRight.translate(-len, 0), linePaint);
    canvas.drawLine(frame.bottomRight, frame.bottomRight.translate(0, -len), linePaint);
  }
  @override
  bool shouldRepaint(_) => false;
}
