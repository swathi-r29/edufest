import 'package:flutter/material.dart';
import '../../utils/theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('About EduFest')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Text('🎓', style: TextStyle(fontSize: 64)),
            ),
            const SizedBox(height: 24),
            const Text('EduFest', 
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1)),
            const Text('Version 1.0.2', 
              style: TextStyle(color: AppColors.textMuted, fontSize: 14)),
            const SizedBox(height: 40),
            
            _buildSection(
              context,
              'Our Mission',
              'EduFest is designed to bridge the gap between students, clubs, and college administration. We aim to streamline event discovery, registration, and participation while providing a seamless digital experience for campus life.',
              Icons.rocket_launch_rounded,
            ),
            const SizedBox(height: 24),
            
            _buildSection(
              context,
              'Key Features',
              '• Real-time event notifications\n• Instant QR-based attendance\n• Digital participation certificates\n• Collaborative event planning\n• Live analytics & reporting',
              Icons.auto_awesome_rounded,
            ),
            const SizedBox(height: 24),
            
            _buildSection(
              context,
              'The Team',
              'Developed with passion by the EduFest Core Team. Built using Flutter and Firebase for performance and reliability.',
              Icons.groups_rounded,
            ),
            const SizedBox(height: 40),
            
            const Text('© 2026 EduFest. All Rights Reserved.', 
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, String content, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 10),
        Text(content, 
          style: TextStyle(
            fontSize: 14, 
            height: 1.6,
            color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.8)
          )),
      ],
    );
  }
}
