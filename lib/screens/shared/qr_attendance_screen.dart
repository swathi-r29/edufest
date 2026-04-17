import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/qr_service.dart';
import '../../utils/theme.dart';

enum _ScanState { idle, success, invalid, alreadyScanned }

class QrAttendanceScreen extends StatefulWidget {
  final String eventId;
  final String eventTitle;
  const QrAttendanceScreen({
    super.key, required this.eventId, required this.eventTitle});

  @override
  State<QrAttendanceScreen> createState() => _QrAttendanceScreenState();
}

class _QrAttendanceScreenState extends State<QrAttendanceScreen> {
  final MobileScannerController _ctrl = QrService.createScannerController();
  _ScanState _state = _ScanState.idle;
  String _lastName  = '';
  int _checkedIn    = 0;
  int _total        = 0;
  bool _busy        = false;

  @override
  void initState() {
    super.initState();
    _loadTotal();
  }

  Future<void> _loadTotal() async {
    final snap = await FirebaseFirestore.instance
        .collection('registrations')
        .where('eventId', isEqualTo: widget.eventId)
        .get();
    final attended = snap.docs
        .where((d) => (d.data())['status'] == 'attended').length;
    setState(() { _total = snap.docs.length; _checkedIn = attended; });
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null) return;
    setState(() => _busy = true);

    final qr = QrService.decodeQrData(raw);

    if (qr == null || qr['eventId'] != widget.eventId) {
      setState(() { _state = _ScanState.invalid; _busy = false; });
      await Future.delayed(const Duration(seconds: 2));
      setState(() { _state = _ScanState.idle; }); return;
    }

    final regId = qr['registrationId'] as String;
    final regDoc = await FirebaseFirestore.instance
        .collection('registrations').doc(regId).get();

    if (!regDoc.exists) {
      setState(() { _state = _ScanState.invalid; _busy = false; });
      await Future.delayed(const Duration(seconds: 2));
      setState(() { _state = _ScanState.idle; }); return;
    }

    final data   = regDoc.data()!;
    final status = data['status'] as String;

    if (status == 'attended') {
      setState(() {
        _state    = _ScanState.alreadyScanned;
        _lastName = data['userName'] ?? '';
        _busy     = false;
      });
      await Future.delayed(const Duration(seconds: 2));
      setState(() { _state = _ScanState.idle; }); return;
    }

    await FirebaseFirestore.instance
        .collection('registrations').doc(regId)
        .update({'status': 'attended'});

    setState(() {
      _state     = _ScanState.success;
      _lastName  = data['userName'] ?? '';
      _checkedIn++;
      _busy      = false;
    });
    await Future.delayed(const Duration(seconds: 2));
    setState(() { _state = _ScanState.idle; });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [

        // Camera feed
        MobileScanner(controller: _ctrl, onDetect: _onDetect),

        // Overlay cutout
        Positioned.fill(child: CustomPaint(painter: _OverlayPainter(_state))),

        // Header bar
        Positioned(top: 0, left: 0, right: 0,
          child: SafeArea(child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(children: [
              const BackButton(color: Colors.white),
              Expanded(child: Column(children: [
                Text(widget.eventTitle,
                  style: const TextStyle(color: Colors.white,
                      fontSize: 14, fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                const Text('QR Attendance Scanner',
                  style: TextStyle(color: Colors.white54, fontSize: 11)),
              ])),
              IconButton(
                icon: const Icon(Icons.flash_on_rounded, color: Colors.white),
                onPressed: () => _ctrl.toggleTorch()),
            ]),
          )),
        ),

        // Bottom result panel
        Positioned(bottom: 0, left: 0, right: 0,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black87])),
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
            child: Column(mainAxisSize: MainAxisSize.min, children: [

              // Result card
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _resultCard(),
              ),
              const SizedBox(height: 16),

              // Stats row
              Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _statCol('$_checkedIn', 'Checked In', AppColors.accent),
                    _divider(),
                    _statCol('$_total',                'Registered', Colors.white),
                    _divider(),
                    _statCol('${_total - _checkedIn}', 'Pending',   AppColors.secondary),
                    _divider(),
                    _statCol(
                      _total > 0 ? '${((_checkedIn / _total) * 100).toInt()}%' : '0%',
                      'Rate', AppColors.accentOrange),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _resultCard() {
    switch (_state) {
      case _ScanState.success:
        return _feedbackCard(AppColors.accent, Icons.check_circle_rounded,
            '$_lastName', 'Entry Granted ✓');
      case _ScanState.invalid:
        return _feedbackCard(AppColors.secondary, Icons.cancel_rounded,
            'Invalid Ticket', 'Not registered for this event');
      case _ScanState.alreadyScanned:
        return _feedbackCard(AppColors.accentOrange, Icons.warning_rounded,
            '$_lastName', 'Already checked in!');
      case _ScanState.idle:
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.qr_code_scanner, color: Colors.white38, size: 20),
            SizedBox(width: 8),
            Text('Point at attendee\'s QR code',
              style: TextStyle(color: Colors.white38, fontSize: 13)),
          ]),
        );
    }
  }

  Widget _feedbackCard(Color color, IconData icon, String title, String sub) =>
      Container(
        key: ValueKey(title),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.4))),
        child: Row(children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w800, color: color)),
            Text(sub, style: const TextStyle(
                fontSize: 11, color: Colors.white60)),
          ]),
        ]),
      );

  Widget _statCol(String val, String label, Color color) => Column(children: [
    Text(val, style: TextStyle(
        fontSize: 18, fontWeight: FontWeight.w900, color: color)),
    Text(label, style: const TextStyle(
        fontSize: 9, color: Colors.white38, letterSpacing: 0.3)),
  ]);

  Widget _divider() => Container(
    width: 1, height: 32, color: Colors.white12);
}

class _OverlayPainter extends CustomPainter {
  final _ScanState state;
  _OverlayPainter(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Paint()..color = Colors.black54;
    final frame = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2 - 40),
      width: 260, height: 260);
    canvas.drawPath(
      Path.combine(PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addRRect(RRect.fromRectXY(frame, 20, 20))),
      dim);

    final color = switch (state) {
      _ScanState.success       => AppColors.accent,
      _ScanState.invalid       => AppColors.secondary,
      _ScanState.alreadyScanned=> AppColors.accentOrange,
      _ScanState.idle          => AppColors.primary,
    };

    final lp = Paint()
      ..color = color ..strokeWidth = 4
      ..strokeCap = StrokeCap.round ..style = PaintingStyle.stroke;
    const len = 36.0;
    canvas.drawLine(frame.topLeft, frame.topLeft.translate(len, 0), lp);
    canvas.drawLine(frame.topLeft, frame.topLeft.translate(0, len), lp);
    canvas.drawLine(frame.topRight, frame.topRight.translate(-len, 0), lp);
    canvas.drawLine(frame.topRight, frame.topRight.translate(0, len), lp);
    canvas.drawLine(frame.bottomLeft, frame.bottomLeft.translate(len, 0), lp);
    canvas.drawLine(frame.bottomLeft, frame.bottomLeft.translate(0, -len), lp);
    canvas.drawLine(frame.bottomRight, frame.bottomRight.translate(-len, 0), lp);
    canvas.drawLine(frame.bottomRight, frame.bottomRight.translate(0, -len), lp);
  }

  @override
  bool shouldRepaint(_OverlayPainter old) => old.state != state;
}
