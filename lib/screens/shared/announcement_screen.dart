import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';

class AnnouncementScreen extends StatefulWidget {
  const AnnouncementScreen({super.key});

  @override
  State<AnnouncementScreen> createState() => _AnnouncementScreenState();
}

class _AnnouncementScreenState extends State<AnnouncementScreen> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl  = TextEditingController();
  String _target   = 'all';   // all | students | organizers
  String _type     = 'info';  // info | warning | event
  bool _sending    = false;

  Future<void> _send() async {
    if (_titleCtrl.text.isEmpty || _bodyCtrl.text.isEmpty) return;
    setState(() => _sending = true);

    final user = context.read<AuthProvider>().user;
    await FirebaseFirestore.instance.collection('announcements').add({
      'title':     _titleCtrl.text.trim(),
      'body':      _bodyCtrl.text.trim(),
      'target':    _target,
      'type':      _type,
      'sentBy':    user?.uid ?? '',
      'senderName':user?.name ?? 'Admin',
      'senderRole':user?.role.name ?? 'admin',
      'createdAt': FieldValue.serverTimestamp(),
    });

    _titleCtrl.clear();
    _bodyCtrl.clear();
    setState(() => _sending = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Announcement sent! ✅'),
        backgroundColor: AppColors.accent,
        behavior: SnackBarBehavior.floating));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Announcements 📢')),
      body: Column(children: [
        Expanded(
          child: DefaultTabController(
            length: 2,
            child: Column(children: [
              TabBar(
                labelColor: AppColors.primary,
                unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
                indicatorColor: AppColors.primary,
                tabs: [Tab(text: 'Send New'), Tab(text: 'History')],
              ),
              Expanded(child: TabBarView(children: [
                _ComposeTab(
                  titleCtrl: _titleCtrl, bodyCtrl: _bodyCtrl,
                  target: _target, type: _type,
                  onTargetChanged: (v) => setState(() => _target = v),
                  onTypeChanged:   (v) => setState(() => _type   = v),
                  sending: _sending, onSend: _send),
                _HistoryTab(),
              ])),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _ComposeTab extends StatelessWidget {
  final TextEditingController titleCtrl, bodyCtrl;
  final String target, type;
  final ValueChanged<String> onTargetChanged, onTypeChanged;
  final bool sending;
  final VoidCallback onSend;

  const _ComposeTab({
    required this.titleCtrl, required this.bodyCtrl,
    required this.target, required this.type,
    required this.onTargetChanged, required this.onTypeChanged,
    required this.sending, required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Audience
        const Text('Audience', style: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(children: [
          for (final opt in [
            ['all','👥 Everyone'],['students','🎓 Students'],
            ['organizers','🏆 Organizers'],
          ]) _chip(context, opt[0], opt[1]),
        ]),
        const SizedBox(height: 20),

        // Type
        const Text('Type', style: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(children: [
          for (final opt in [
            ['info','ℹ️ Info'],['warning','⚠️ Warning'],['event','🎉 Event'],
          ]) _typeChip(context, opt[0], opt[1]),
        ]),
        const SizedBox(height: 20),

        // Title
        TextField(
          controller: titleCtrl,
          decoration: InputDecoration(
            labelText: 'Announcement Title',
            prefixIcon: Icon(Icons.title_rounded, color: Theme.of(context).textTheme.bodySmall?.color)),
        ),
        const SizedBox(height: 14),

        // Body
        TextField(
          controller: bodyCtrl, maxLines: 5,
          decoration: InputDecoration(
            labelText: 'Message',
            alignLabelWithHint: true,
            prefixIcon: Padding(
              padding: const EdgeInsets.only(bottom: 64),
              child: Icon(Icons.message_outlined, color: Theme.of(context).textTheme.bodySmall?.color))),
        ),
        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.send_rounded),
            label: const Text('Send Announcement'),
            onPressed: sending ? null : onSend),
        ),
      ]),
    );
  }

  Widget _chip(BuildContext context, String val, String label) => Expanded(
    child: GestureDetector(
      onTap: () => onTargetChanged(val),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          gradient: target == val
              ? const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark])
              : null,
          color: target == val ? null : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: target == val ? Colors.transparent : Theme.of(context).dividerColor.withOpacity(0.1))),
        child: Text(label, textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
              color: target == val ? Colors.white : Theme.of(context).textTheme.bodySmall?.color)),
      ),
    ),
  );

  Widget _typeChip(BuildContext context, String val, String label) => Expanded(
    child: GestureDetector(
      onTap: () => onTypeChanged(val),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: type == val
              ? AppColors.accent.withOpacity(0.15) : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: type == val
                  ? AppColors.accent.withOpacity(0.4) : Theme.of(context).dividerColor.withOpacity(0.1))),
        child: Text(label, textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
              color: type == val ? AppColors.accent : Theme.of(context).textTheme.bodySmall?.color)),
      ),
    ),
  );
}

class _HistoryTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('announcements')
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots(),
      builder: (ctx, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(child: Text('No announcements yet',
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final d     = docs[i].data() as Map<String, dynamic>;
            final atype = d['type'] ?? 'info';
            final color = atype == 'warning' ? AppColors.accentOrange
                : atype == 'event' ? AppColors.secondary : AppColors.primary;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color.withOpacity(0.2))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(atype == 'warning' ? '⚠️'
                    : atype == 'event' ? '🎉' : 'ℹ️',
                    style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(d['title'] ?? '', style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(d['body'] ?? '', style: TextStyle(
                      fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.5)),
                  const SizedBox(height: 5),
                  Text('By ${d['senderName'] ?? ''} · ${d['target'] ?? 'all'}',
                    style: TextStyle(
                        fontSize: 9, color: Theme.of(context).textTheme.bodySmall?.color)),
                ])),
              ]),
            );
          },
        );
      },
    );
  }
}
