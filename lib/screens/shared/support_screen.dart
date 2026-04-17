import 'package:flutter/material.dart';
import '../../utils/theme.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Help & Support')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('How can we help you?', 
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const Text('Search for answers or contact our support team.',
              style: TextStyle(color: AppColors.textDim, fontSize: 14)),
            const SizedBox(height: 32),
            
            _buildContactCard(
              context,
              'Email Support',
              'support@edufest.edu',
              Icons.email_outlined,
              AppColors.primary,
            ),
            const SizedBox(height: 16),
            _buildContactCard(
              context,
              'Phone Support',
              '+91 93450 39570',
              Icons.phone_android_rounded,
              AppColors.accentOrange,
            ),
            
            const SizedBox(height: 48),
            const Text('Frequently Asked Questions', 
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            
            _buildFaq(context, 
              'How do I get my participation certificate?', 
              'Once you are marked as attended for an event and the event is completed, a "Get" button will appear in the Feedback screen for that event. You can also find all your certificates in the "My Certificates" section of your Profile tab.'
            ),
            _buildFaq(context, 
              'Why can\'t I register for an event?', 
              'Registration may be blocked if: 1. The registration deadline has passed. 2. The event is already full. 3. The event is exclusive to a specific club you are not a member of.'
            ),
            _buildFaq(context, 
              'How to mark my attendance?', 
              'For every event you register, you will receive a digital ticket with a QR code. At the event venue, present this QR code to the organizer who will scan it to mark your presence.'
            ),
            _buildFaq(context, 
              'Contacting the event organizer?', 
              'You can use the "Event Chat" feature within the event details screen to communicate with proponents and other participants.'
            ),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildContactCard(BuildContext context, String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 16),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color)),
        ]),
      ]),
    );
  }

  Widget _buildFaq(BuildContext context, String question, String answer) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(question, 
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(answer, 
              style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textDim)),
          ),
        ],
      ),
    );
  }
}
