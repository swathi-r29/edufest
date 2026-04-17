import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import '../../utils/theme.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});
  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  String _filter   = 'all';   // all | student | organizer | staff | admin
  String _search   = '';
  final _searchCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Manage Users 👥')),
      body: Column(children: [
        // Search + filter
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(children: [
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search by name or email...',
                prefixIcon: Icon(Icons.search_rounded, color: Theme.of(context).textTheme.bodySmall?.color)),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final f in [
                  ['all','All'],['student','Students'],['organizer','Organizers'],
                  ['staff','Staff'],['admin','Admins'],
                ]) _filterChip(context, f[0], f[1]),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 8),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .snapshots(),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              var docs = snap.data?.docs ?? [];
              // filter by role
              if (_filter != 'all') {
                docs = docs.where((d) =>
                    (d.data() as Map)['role'] == _filter).toList();
              }
              // search
              if (_search.isNotEmpty) {
                docs = docs.where((d) {
                  final data = d.data() as Map<String, dynamic>;
                  return (data['name'] ?? '').toString().toLowerCase().contains(_search) ||
                         (data['email'] ?? '').toString().toLowerCase().contains(_search);
                }).toList();
              }

              if (docs.isEmpty) {
                return Center(
                  child: Text('No users found',
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)));
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final data = docs[i].data() as Map<String, dynamic>;
                  return _UserCard(data: data, docId: docs[i].id);
                },
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _filterChip(BuildContext context, String key, String label) => GestureDetector(
    onTap: () => setState(() => _filter = key),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        gradient: _filter == key
            ? const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark])
            : null,
        color: _filter == key ? null : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: _filter == key ? Colors.transparent : Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Text(label, style: TextStyle(
          fontSize: 11, fontWeight: FontWeight.w700,
          color: _filter == key ? Colors.white : Theme.of(context).textTheme.bodySmall?.color)),
    ),
  );
}

class _UserCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String docId;
  const _UserCard({required this.data, required this.docId});

  @override
  Widget build(BuildContext context) {
    final role  = data['role'] ?? 'student';
    final name  = data['name'] ?? 'Unknown';
    final email = data['email'] ?? '';
    final dept  = data['department'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Row(children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: _roleColor(role),
          backgroundImage: data['photoUrl'] != null
              ? NetworkImage(data['photoUrl']) : null,
          child: data['photoUrl'] == null
              ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          Text(email, style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          if (dept.isNotEmpty)
            Text(dept, style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          _roleBadge(role),
          const SizedBox(height: 6),
          PopupMenuButton<String>(
            color: Theme.of(context).colorScheme.surface,
            icon: Icon(Icons.more_vert_rounded, color: Theme.of(context).textTheme.bodySmall?.color, size: 18),
            onSelected: (action) => _handleAction(context, action, docId, role),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit',   child: Text('Edit Role')),
              const PopupMenuItem(value: 'block',  child: Text('Block User')),
              const PopupMenuItem(value: 'delete', child: Text('Delete',
                style: TextStyle(color: AppColors.secondary))),
            ],
          ),
        ]),
      ]),
    );
  }

  void _handleAction(BuildContext ctx, String action, String id, String role) async {
    if (action == 'delete') {
      await FirebaseFirestore.instance.collection('users').doc(id).delete();
    } else if (action == 'block') {
      await FirebaseFirestore.instance.collection('users').doc(id)
          .update({'blocked': true});
    } else if (action == 'edit') {
      _showRoleDialog(ctx, id, role);
    }
  }

  void _showRoleDialog(BuildContext ctx, String id, String currentRole) {
    String selected = currentRole;
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Theme.of(dialogCtx).colorScheme.surface,
        title: const Text('Change Role'),
        content: StatefulBuilder(
          builder: (ctx, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: ['student','organizer','staff','admin'].map((r) =>
              RadioListTile<String>(
                title: Text(r, style: const TextStyle(fontSize: 13)),
                value: r, groupValue: selected,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => selected = v!),
              )).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('users').doc(id)
                  .update({'role': selected});
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'admin':     return AppColors.secondary;
      case 'staff':     return AppColors.accentOrange;
      case 'organizer': return AppColors.accent;
      default:          return AppColors.primary;
    }
  }

  Widget _roleBadge(String role) {
    final color = _roleColor(role);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3))),
      child: Text(role.toUpperCase(),
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color)),
    );
  }
}
