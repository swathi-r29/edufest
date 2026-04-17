import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../models/user_model.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user  = context.watch<AuthProvider>().user;
    final theme = context.watch<ThemeProvider>();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            // Avatar
            Center(child: Stack(children: [
              CircleAvatar(radius: 50,
                backgroundImage: user?.photoUrl != null
                    ? NetworkImage(user!.photoUrl!) : null,
                backgroundColor: AppColors.primary,
                child: user?.photoUrl == null
                    ? Text(user?.name.isNotEmpty == true
                        ? user!.name[0].toUpperCase() : '🎓',
                        style: const TextStyle(fontSize: 36, color: Colors.white))
                    : null,
              ),
              Positioned(bottom: 0, right: 0, child: Container(
                width: 32, height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primary, shape: BoxShape.circle,
                  border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2)),
                child: const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
              )),
            ])),
            const SizedBox(height: 12),
            Text(user?.name ?? 'Student',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(user?.email ?? '',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: AppColors.primary.withOpacity(0.3))),
              child: Text(
                user?.role == UserRole.student 
                  ? '${user?.department ?? ''} · ${user?.year ?? ''}'
                  : '${user?.department ?? 'Event Organizer'}',
                style: const TextStyle(fontSize: 11, color: AppColors.primary,
                    fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 32),

            // Edit Profile Button
            SizedBox(
              width: 140,
              child: ElevatedButton.icon(
                onPressed: () => _editProfile(context),
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: const Text('Edit Profile'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  foregroundColor: AppColors.primary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              ),
            ),
            const SizedBox(height: 32),

            // Menu items
            _sectionHeader('ACCOUNT SETTINGS'),
            if (user?.isStudent == true) ...[
              _menuItem(context, Icons.event_note_rounded, 'My Events',
                  () => context.push('/student/my-events')),
              _menuItem(context, Icons.notifications_outlined, 'Notifications',
                  () => context.push('/student/notifications')),
              _menuItem(context, Icons.workspace_premium_rounded, 'My Certificates',
                  () => context.push('/student/certificates')),
              _menuItem(context, Icons.payment_rounded, 'Payment History', 
                  () => context.push('/student/payments')),
            ],
            if (user?.isOrganizer == true) ...[
              _sectionHeader('ORGANIZER TOOLS'),
              _menuItem(context, Icons.dashboard_rounded, 'Organizer Dashboard',
                  () => context.go('/organizer')),
              _menuItem(context, Icons.event_available_rounded, 'Manage My Events',
                  () => context.push('/organizer/manage')),
            ],
            const SizedBox(height: 20),
            Divider(color: Theme.of(context).dividerColor.withOpacity(0.1), height: 1),
            const SizedBox(height: 10),
            _menuItem(context, Icons.dark_mode_outlined,
                theme.isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                theme.toggleTheme),
            _menuItem(context, Icons.help_outline_rounded, 'Help & Support', 
                () => context.push('/${user?.role.name}/support')),
            if (user?.isStudent == true)
              _menuItem(context, Icons.admin_panel_settings_rounded, 'Switch to Staff (Dev Only)', () async {
                final ok = await context.read<AuthProvider>().updateProfile(role: UserRole.staff);
                if (ok && context.mounted) {
                  AppHelpers.showSnackBar(context, '✅ Role updated to Staff!');
                  context.go('/staff'); // Force redirect
                }
              }, color: AppColors.primary),
            _menuItem(context, Icons.info_outline_rounded, 'About EduFest', 
                () => context.push('/${user?.role.name}/about')),
            const SizedBox(height: 10),
            Divider(color: Theme.of(context).dividerColor.withOpacity(0.1), height: 1),
            const SizedBox(height: 10),
            _menuItem(context, Icons.logout_rounded, 'Sign Out', () async {
              await context.read<AuthProvider>().signOut();
              if (context.mounted) context.go('/welcome');
            }, color: AppColors.secondary),
          ]),
        ),
      ),
    );
  }

  void _editProfile(BuildContext context) {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final nameCtrl = TextEditingController(text: user.name);
    final deptCtrl = TextEditingController(text: user.department);
    final phoneCtrl = TextEditingController(text: user.phone);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.w900)),
        content: SizedBox(
          width: 340, // Ensure enough width
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(height: 8),
              _editField(nameCtrl, 'Full Name', Icons.person_outline),
              const SizedBox(height: 20),
              _editField(deptCtrl, user.isOrganizer ? 'Club / Institute' : 'Department', Icons.business_outlined),
              const SizedBox(height: 20),
              _editField(phoneCtrl, 'Phone Number', Icons.phone_android_rounded, keyboardType: TextInputType.phone),
              const SizedBox(height: 8),
            ]),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(0, 0, 16, 16),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), 
              child: const Text('Cancel', style: TextStyle(color: AppColors.textDim))),
          ElevatedButton(
            onPressed: () async {
              final ok = await context.read<AuthProvider>().updateProfile(
                name: nameCtrl.text.trim(),
                department: deptCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
              );
              if (ok && ctx.mounted) {
                Navigator.pop(ctx);
                AppHelpers.showSnackBar(context, 'Profile updated successfully! ✨');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 0, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(title, style: const TextStyle(
            fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textDim,
            letterSpacing: 1.2)),
      ),
    );
  }

  Widget _editField(TextEditingController ctrl, String label, IconData icon, 
      {TextInputType? keyboardType}) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Widget _menuItem(BuildContext context, IconData icon, String label,
      VoidCallback onTap, {Color? color}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: (color ?? AppColors.primary).withOpacity(0.12),
          borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color ?? AppColors.primary, size: 20),
      ),
      title: Text(label, style: TextStyle(
          fontSize: 14, fontWeight: FontWeight.w600,
          color: color ?? Theme.of(context).textTheme.bodyLarge?.color)),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textDim),
      onTap: onTap,
    );
  }
}
