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
    final font = await PdfGoogleFonts.nunitoExtraBold();
    final fontRegular = await PdfGoogleFonts.nunitoRegular();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (pw.Context context) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: const PdfColor.fromInt(0xFF1976D2), width: 12),
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.all(40),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text('EduFest', style: pw.TextStyle(font: font, fontSize: 18,
                    color: const PdfColor.fromInt(0xFF1976D2))),
                pw.SizedBox(height: 24),
                pw.Text('CERTIFICATE OF PARTICIPATION',
                  style: pw.TextStyle(font: font, fontSize: 26,
                      color: const PdfColor.fromInt(0xFF1A1926),
                      letterSpacing: 2)),
                pw.SizedBox(height: 16),
                pw.Container(height: 2, width: 200,
                  color: const PdfColor.fromInt(0xFF1976D2)),
                pw.SizedBox(height: 24),
                pw.Text('This is to certify that',
                  style: pw.TextStyle(font: fontRegular, fontSize: 14)),
                pw.SizedBox(height: 12),
                pw.Text(cert.userName,
                  style: pw.TextStyle(font: font, fontSize: 32,
                      color: const PdfColor.fromInt(0xFF1976D2))),
                pw.SizedBox(height: 12),
                pw.Text('has successfully participated in',
                  style: pw.TextStyle(font: fontRegular, fontSize: 14)),
                pw.SizedBox(height: 8),
                pw.Text(cert.eventName,
                  style: pw.TextStyle(font: font, fontSize: 22)),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Organized by ${cert.organizerName} on '
                  '${cert.eventDate.day}/${cert.eventDate.month}/${cert.eventDate.year}',
                  style: pw.TextStyle(font: fontRegular, fontSize: 12,
                      color: const PdfColor.fromInt(0xFF888888))),
                pw.SizedBox(height: 40),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                  children: [
                    pw.Column(children: [
                      pw.Container(height: 1, width: 120,
                        color: const PdfColor.fromInt(0xFF333333)),
                      pw.SizedBox(height: 4),
                      pw.Text('Organizer Signature',
                        style: pw.TextStyle(font: fontRegular, fontSize: 10)),
                    ]),
                    pw.Column(children: [
                      pw.Container(height: 1, width: 120,
                        color: const PdfColor.fromInt(0xFF333333)),
                      pw.SizedBox(height: 4),
                      pw.Text('Event Director',
                        style: pw.TextStyle(font: fontRegular, fontSize: 10)),
                    ]),
                  ],
                ),
                pw.SizedBox(height: 16),
                pw.Text('Certificate ID: ${cert.id}',
                  style: pw.TextStyle(font: fontRegular, fontSize: 8,
                      color: const PdfColor.fromInt(0xFFAAAAAA))),
              ],
            ),
          ),
        ),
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
