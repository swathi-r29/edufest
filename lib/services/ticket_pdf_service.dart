import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/registration_model.dart';

class TicketPdfService {
  static Future<Uint8List> generateTicket(RegistrationModel reg) async {
    final pdf = pw.Document();
    final fontBold = await PdfGoogleFonts.plusJakartaSansBold();
    final fontReg  = await PdfGoogleFonts.plusJakartaSansRegular();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5, // Smaller than A4, perfect for tickets
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300, width: 2),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(20)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('EduFest Ticket', style: pw.TextStyle(font: fontBold, fontSize: 18, color: PdfColors.blue700)),
                    pw.Text(reg.ticketId, style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.grey700)),
                  ],
                ),
                pw.Divider(thickness: 1, color: PdfColors.grey300, indent: 0, endIndent: 0),
                pw.SizedBox(height: 10),

                // Event Info
                pw.Text(reg.eventTitle, style: pw.TextStyle(font: fontBold, fontSize: 22, color: PdfColors.black)),
                pw.SizedBox(height: 4),
                pw.Text('Department: ${reg.userDepartment}', style: pw.TextStyle(font: fontReg, fontSize: 13, color: PdfColors.grey700)),
                pw.SizedBox(height: 20),

                // Attendee Info
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _pdfInfoCol('Attendee', reg.userName, fontBold, fontReg),
                    _pdfInfoCol('Year', reg.userYear, fontBold, fontReg),
                    _pdfInfoCol('Type', reg.isPaid ? 'Paid' : 'Free', fontBold, fontReg),
                  ],
                ),
                pw.SizedBox(height: 30),

                // QR Code
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Container(
                        width: 180, height: 180,
                        padding: const pw.EdgeInsets.all(12), // Higher padding from suggestions
                        decoration: pw.BoxDecoration(
                          color: PdfColors.white,
                          border: pw.Border.all(color: PdfColors.grey400, width: 2), // Higher contrast border
                          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                        ),
                        child: pw.BarcodeWidget(
                          barcode: pw.Barcode.qrCode(), // Using default logic for better compatibility
                          data: reg.qrData,
                          width: 160,
                          height: 160,
                          drawText: false,
                        ),
                      ),
                      pw.SizedBox(height: 10),
                      pw.Text('Scan this at the entry gate', style: pw.TextStyle(font: fontReg, fontSize: 10, color: PdfColors.grey600)),
                    ],
                  ),
                ),

                pw.Spacer(),
                // Footer
                pw.Center(
                  child: pw.Text('Registration Date: ${reg.registeredAt.day}/${reg.registeredAt.month}/${reg.registeredAt.year}', 
                    style: pw.TextStyle(font: fontReg, fontSize: 8, color: PdfColors.grey500)),
                ),
              ],
            ),
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _pdfInfoCol(String label, String value, pw.Font bold, pw.Font reg) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: pw.TextStyle(font: reg, fontSize: 10, color: PdfColors.grey600)),
        pw.Text(value, style: pw.TextStyle(font: bold, fontSize: 14)),
      ],
    );
  }

  static Future<void> shareTicket(RegistrationModel reg) async {
    final bytes = await generateTicket(reg);
    await Printing.sharePdf(bytes: bytes, filename: 'Ticket_${reg.ticketId}.pdf');
  }

  static Future<void> printTicket(RegistrationModel reg) async {
    final bytes = await generateTicket(reg);
    await Printing.layoutPdf(onLayout: (format) => bytes);
  }
}
