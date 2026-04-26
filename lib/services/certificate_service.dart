import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/certificate_model.dart';

class CertificateService {
  Future<Uint8List> generateCertificate(CertificateModel cert) async {
    final pdf = pw.Document();
    pw.Font font = await PdfGoogleFonts.nunitoExtraBold();
    pw.Font fontRegular = await PdfGoogleFonts.nunitoRegular();
    pw.Font fontSignature;
    try {
      fontSignature = await PdfGoogleFonts.dancingScriptBold();
    } catch (_) {
      fontSignature = font; // Fallback to bold if cursive fails
    }

    final organizerName = cert.organizerName.isNotEmpty ? cert.organizerName : 'Event Organizer';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: const PdfColor.fromInt(0xFF003366), width: 15), // Deep blue border
            ),
            child: pw.Container(
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: const PdfColor.fromInt(0xFF003366), width: 2), // Inner thin border
              ),
              child: pw.Center(
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    // Header Branding
                    pw.Text('EduFest', 
                      style: pw.TextStyle(font: font, fontSize: 32, color: const PdfColor.fromInt(0xFF00AEEF))),
                    pw.SizedBox(height: 20),
                    
                    // Main Title
                    pw.Text('CERTIFICATE OF PARTICIPATION',
                      style: pw.TextStyle(font: font, fontSize: 36, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFF000000))),
                    pw.SizedBox(height: 4),
                    
                    // Sky Blue Divider line
                    pw.Container(width: 300, height: 2, color: const PdfColor.fromInt(0xFF00AEEF)),
                    pw.SizedBox(height: 30),
                    
                    pw.Text('This is to certify that',
                      style: pw.TextStyle(font: fontRegular, fontSize: 18, fontStyle: pw.FontStyle.italic)),
                    pw.SizedBox(height: 20),
                    
                    // User Name in Large Sky Blue
                    pw.Text(cert.userName,
                      style: pw.TextStyle(font: font, fontSize: 48, color: const PdfColor.fromInt(0xFF00AEEF))),
                    pw.SizedBox(height: 20),
                    
                    pw.Text('has successfully participated in the event',
                      style: pw.TextStyle(font: fontRegular, fontSize: 18)),
                    pw.SizedBox(height: 12),
                    
                    // Event Title in Bold
                    pw.Text(cert.eventName,
                      style: pw.TextStyle(font: font, fontSize: 26, color: const PdfColor.fromInt(0xFF333333))),
                    pw.SizedBox(height: 16),
                    
                    pw.Text('Organized by $organizerName on '
                      '${cert.eventDate.day}/${cert.eventDate.month}/${cert.eventDate.year}',
                      style: pw.TextStyle(font: fontRegular, fontSize: 14, color: const PdfColor.fromInt(0xFF555555))),
                    
                    pw.SizedBox(height: 60),
                    
                    // Dual Signature Lines
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                      children: [
                        pw.Column(children: [
                          pw.Container(width: 180, height: 1, color: const PdfColor.fromInt(0xFF333333)),
                          pw.SizedBox(height: 4),
                          pw.Text('Organizer Signature',
                            style: pw.TextStyle(font: fontRegular, fontSize: 12, fontWeight: pw.FontWeight.bold)),
                        ]),
                        
                        pw.Column(children: [
                          pw.Container(width: 180, height: 1, color: const PdfColor.fromInt(0xFF333333)),
                          pw.SizedBox(height: 4),
                          pw.Text('Event Director',
                            style: pw.TextStyle(font: fontRegular, fontSize: 12, fontWeight: pw.FontWeight.bold)),
                        ]),
                      ],
                    ),
                    
                    pw.SizedBox(height: 30),
                    pw.Text('Certificate ID: ${cert.id}',
                      style: pw.TextStyle(font: fontRegular, fontSize: 8, color: const PdfColor.fromInt(0xFFAAAAAA))),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    return pdf.save();
  }

  Future<File> saveCertificateToFile(Uint8List bytes, String fileName) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$fileName.pdf');
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<void> printCertificate(Uint8List bytes) =>
      Printing.layoutPdf(onLayout: (_) => bytes);

  Future<void> shareCertificate(Uint8List bytes, String name) =>
      Printing.sharePdf(bytes: bytes, filename: '$name.pdf');

  // ═══════════ FIRESTORE PERSISTENCE ═══════════
  final _db = FirebaseFirestore.instance;

  Future<CertificateModel?> getCertForEvent(String userId, String eventId) async {
    final q = await _db.collection('certificates')
        .where('userId', isEqualTo: userId)
        .where('eventId', isEqualTo: eventId)
        .limit(1).get();
    if (q.docs.isEmpty) return null;
    return CertificateModel.fromFirestore(q.docs.first);
  }

  Future<void> saveCert(CertificateModel cert) async {
    await _db.collection('certificates').add(cert.toFirestore());
  }
}
