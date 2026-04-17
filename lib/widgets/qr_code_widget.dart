import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../utils/theme.dart';

class QrCodeWidget extends StatelessWidget {
  final String data;
  final double size;
  final String? ticketId;

  const QrCodeWidget({
    super.key, required this.data, this.size = 180, this.ticketId,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size + 20, height: size + 20,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [const BoxShadow(
                color: Colors.black26, blurRadius: 20, offset: Offset(0, 8))],
          ),
          child: QrImageView(
            data: data, version: QrVersions.auto,
            size: size - 4, gapless: false,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Color(0xFF6C63FF)),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Color(0xFF1A1926)),
          ),
        ),
        if (ticketId != null) ...[
          const SizedBox(height: 10),
          Text(ticketId!,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodySmall?.color, letterSpacing: 2)),
        ],
      ],
    );
  }
}
