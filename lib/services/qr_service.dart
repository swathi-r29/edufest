import 'dart:convert';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/registration_model.dart';

class QrService {
  // Generate QR data string for a registration
  static String generateQrData(RegistrationModel reg) {
    final payload = {
      'rid': reg.id,
      'eid': reg.eventId,
    };
    final data = jsonEncode(payload);
    print('DEBUG: Generated QR Data -> $data'); // Added for debugging
    return data;
  }

  // Decode scanned QR string
  static Map<String, dynamic>? decodeQrData(String raw) {
    try {
      print('DEBUG: Decoding Raw QR -> $raw');
      // Support both raw JSON (new) and Base64 JSON (old) for safety
      if (raw.trim().startsWith('{')) {
        return jsonDecode(raw) as Map<String, dynamic>;
      }
      final decoded = utf8.decode(base64Decode(raw));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (e) {
      print('DEBUG: QR Decode Error -> $e');
      return null;
    }
  }

  // Validate that scanned QR belongs to this event
  static bool validateForEvent(Map<String, dynamic> qrData, String eventId) {
    final eid = qrData['eid'] ?? qrData['eventId'];
    return eid == eventId;
  }

  // Scanner controller helper
  static MobileScannerController createScannerController() =>
      MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
        torchEnabled: false,
      );
}
