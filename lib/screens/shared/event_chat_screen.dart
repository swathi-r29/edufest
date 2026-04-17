import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';

class EventChatScreen extends StatefulWidget {
  final String eventId;
  final String eventTitle;
  const EventChatScreen({
    super.key, required this.eventId, required this.eventTitle});

  @override
  State<EventChatScreen> createState() => _EventChatScreenState();
}

class _EventChatScreenState extends State<EventChatScreen> {
  final _msgCtrl    = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _msgCtrl.dispose(); _scrollCtrl.dispose(); super.dispose();
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();

    final user = context.read<AuthProvider>().user;
    await FirebaseFirestore.instance
        .collection('event_chats')
        .doc(widget.eventId)
        .collection('messages')
        .add({
      'text':      text,
      'userId':    user?.uid ?? '',
      'userName':  user?.name ?? 'Anonymous',
      'userRole':  user?.role.name ?? 'student',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Scroll to bottom
    await Future.delayed(const Duration(milliseconds: 100));
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().user;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.eventTitle,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('Event Chat · Q&A',
            style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.people_outline), onPressed: () {}),
        ],
      ),
      body: Column(children: [
        // Chat rules banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
          child: Row(children: [
            Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary, size: 14),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'This chat is for event-related queries only. Be respectful.',
              style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color))),
          ]),
        ),

        // Messages
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('event_chats')
                .doc(widget.eventId)
                .collection('messages')
                .orderBy('createdAt')
                .snapshots(),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final msgs = snap.data?.docs ?? [];
              if (msgs.isEmpty) {
                return Center(child: Column(
                  mainAxisSize: MainAxisSize.min, children: [
                  const Text('💬', style: TextStyle(fontSize: 44)),
                  const SizedBox(height: 12),
                  Text('No messages yet',
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text('Ask questions about the event!',
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12)),
                ]));
              }

              return ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(16),
                itemCount: msgs.length,
                itemBuilder: (_, i) {
                  final data  = msgs[i].data() as Map<String, dynamic>;
                  final isMine= data['userId'] == me?.uid;
                  return _MessageBubble(data: data, isMine: isMine);
                },
              );
            },
          ),
        ),

        // Input bar
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.1)))),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _msgCtrl,
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'Ask a question...',
                  filled: true,
                  fillColor: Theme.of(context).dividerColor.withOpacity(0.05),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none),
                  hintStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _send,
              child: Container(
                width: 46, height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark]),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(
                    color: AppColors.primary.withOpacity(0.4),
                    blurRadius: 12, offset: const Offset(0, 4))]),
                child: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20)),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isMine;
  const _MessageBubble({required this.data, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final name  = data['userName'] ?? '';
    final text  = data['text'] ?? '';
    final role  = data['userRole'] ?? 'student';
    final isOrg = role == 'organizer' || role == 'staff' || role == 'admin';

    final ts = data['createdAt'] as Timestamp?;
    final timeStr = ts != null
        ? '${ts.toDate().hour.toString().padLeft(2,'0')}:'
          '${ts.toDate().minute.toString().padLeft(2,'0')}'
        : '';

    return Padding(
      padding: EdgeInsets.only(
        bottom: 10,
        left: isMine ? 48 : 0,
        right: isMine ? 0 : 48),
      child: Column(
        crossAxisAlignment:
            isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (!isMine) Row(children: [
            Text(name, style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w700,
                color: isOrg ? AppColors.accentOrange : AppColors.primary)),
            if (isOrg) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.accentOrange.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4)),
                child: Text(role.toUpperCase(),
                  style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800,
                      color: AppColors.accentOrange))),
            ],
          ]),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: isMine
                  ? const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark])
                  : null,
              color: isMine ? null : Theme.of(context).dividerColor.withOpacity(0.05),
              borderRadius: BorderRadius.only(
                topLeft:     Radius.circular(isMine ? 16 : 4),
                topRight:    Radius.circular(isMine ? 4 : 16),
                bottomLeft:  const Radius.circular(16),
                bottomRight: const Radius.circular(16)),
              boxShadow: isMine
                  ? [BoxShadow(color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 8, offset: const Offset(0, 2))]
                  : null,
            ),
            child: Text(text, style: TextStyle(
                fontSize: 13, color: isMine ? Colors.white : Colors.white,
                height: 1.4)),
          ),
          const SizedBox(height: 2),
          Text(timeStr, style: TextStyle(
              fontSize: 9, color: Theme.of(context).textTheme.bodySmall?.color)),
        ],
      ),
    );
  }
}
