import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/theme.dart';
import '../../models/user_model.dart';

class MemberDirectoryScreen extends StatefulWidget {
  const MemberDirectoryScreen({super.key});

  @override
  State<MemberDirectoryScreen> createState() => _MemberDirectoryScreenState();
}

class _MemberDirectoryScreenState extends State<MemberDirectoryScreen> {
  final _search = TextEditingController();
  UserRole _filter = UserRole.student;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            _searchBar(),
            _filterChips(),
            Expanded(child: _userList()),
          ],
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.all(24),
    child: Row(
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            padding: const EdgeInsets.all(12),
          ),
        ),
        const SizedBox(width: 16),
        const Text('Participants', 
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
      ],
    ),
  );

  Widget _searchBar() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: TextField(
      controller: _search,
      onChanged: (v) => setState(() => _query = v.toLowerCase()),
      decoration: InputDecoration(
        hintText: 'Search by name or email...',
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textDim),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );

  Widget _filterChips() => Padding(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
    child: Row(
      children: [
        _chip('Students', UserRole.student),
        const SizedBox(width: 8),
        _chip('Organizers', UserRole.organizer),
        const SizedBox(width: 8),
        _chip('Staff', UserRole.staff),
      ],
    ),
  );

  Widget _chip(String label, UserRole role) {
    final active = _filter == role;
    return GestureDetector(
      onTap: () => setState(() => _filter = role),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: active ? AppColors.primary : AppColors.surface3),
        ),
        child: Text(label, style: TextStyle(
          color: active ? Colors.white : AppColors.textDim,
          fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _userList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: _filter.name)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final docs = snapshot.data?.docs ?? [];
        final filtered = docs.where((d) {
          final data = d.data() as Map<String, dynamic>;
          final name = (data['name'] ?? '').toLowerCase();
          final email = (data['email'] ?? '').toLowerCase();
          return name.contains(_query) || email.contains(_query);
        }).toList();

        if (filtered.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.person_search_rounded, size: 64, color: AppColors.surface3),
                const SizedBox(height: 16),
                Text(_query.isEmpty ? 'No results found.' : 'No match for "$_query"', 
                  style: const TextStyle(color: AppColors.textDim)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          itemBuilder: (context, i) {
            final data = filtered[i].data() as Map<String, dynamic>;
            final name = data['name'] ?? '';
            final email = data['email'] ?? '';
            final dept = data['department'] ?? '';
            final year = data['year'] ?? '';
            final club = data['assignedClub'] ?? '';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.surface3),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  child: Text(name.isNotEmpty ? name.substring(0, 1) : '?', 
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                ),
                title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${year.isNotEmpty ? "$year | " : ""}$dept', 
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    if (club.isNotEmpty && club != 'Other') ...[
                      const SizedBox(height: 4),
                      Text('Club: $club', style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                    const SizedBox(height: 4),
                    Text(email, style: const TextStyle(color: AppColors.textDim, fontSize: 11)),
                  ],
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surface3,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(data['role'].toString().toUpperCase(), 
                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
