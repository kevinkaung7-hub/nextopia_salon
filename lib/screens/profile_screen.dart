import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../models/app_user.dart';
import '../services/api_service.dart';
import '../services/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'admin/admin_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppUser?>(
      valueListenable: Session.user,
      builder: (context, user, _) {
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Account',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink)),
            const SizedBox(height: 20),
            if (user == null) _loggedOut(context) else _loggedIn(context, user),
            const SizedBox(height: 32),
            const Center(
              child: Text(
                ApiConfig.useMockData
                    ? 'Data source: mock data (no database)'
                    : 'Data source: ${ApiConfig.baseUrl}',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _loggedOut(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.sand,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(
            children: [
              Icon(Icons.face_retouching_natural,
                  size: 56, color: AppColors.clay),
              SizedBox(height: 12),
              Text('A little time for you.',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 4),
              Text('Sign in to book appointments and see your history.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () => ensureLoggedIn(context),
          child: const Text('Sign In'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const RegisterScreen()),
          ),
          child: const Text('Create Account'),
        ),
      ],
    );
  }

  Widget _loggedIn(BuildContext context, AppUser user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.sand),
          ),
          child: Row(
            children: [
              SalonAvatar(url: '', name: user.fullName, size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.fullName,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(user.email,
                        style: const TextStyle(color: AppColors.muted)),
                    Text(user.phone,
                        style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.sand,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(user.isAdmin ? 'Admin' : 'Customer',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.clay)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit profile'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _editProfile(context, user),
              ),
              ListTile(
                leading: const Icon(Icons.event_note_outlined),
                title: const Text('My Booking'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => DefaultTabController.of(context).animateTo(2),
              ),
              if (user.isAdmin)
                ListTile(
                  leading: const Icon(Icons.admin_panel_settings_outlined,
                      color: AppColors.clay),
                  title: const Text('Admin portal',
                      style: TextStyle(color: AppColors.clay)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const AdminScreen()),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: () async {
            Session.logout();
            await ApiService.logout();
            if (!context.mounted) return;
            showMessage(context, 'Signed out');
          },
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
          style: TextButton.styleFrom(foregroundColor: Colors.red),
        ),
      ],
    );
  }

  /// Dialog with "Cancel" / "Save changes" — PUT /users
  Future<void> _editProfile(BuildContext context, AppUser user) async {
    final fname = TextEditingController(text: user.fname);
    final lname = TextEditingController(text: user.lname);
    final phone = TextEditingController(text: user.phone);

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: fname,
                decoration: const InputDecoration(labelText: 'First Name')),
            const SizedBox(height: 8),
            TextField(
                controller: lname,
                decoration: const InputDecoration(labelText: 'Last Name')),
            const SizedBox(height: 8),
            TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save changes')),
        ],
      ),
    );

    if (save != true) return;
    try {
      final updated = await ApiService.updateProfile(AppUser(
        id: user.id,
        fname: fname.text.trim(),
        lname: lname.text.trim(),
        email: user.email,
        phone: phone.text.trim(),
        role: user.role,
      ));
      Session.login(updated);
      if (context.mounted) showMessage(context, 'Profile updated');
    } catch (e) {
      if (context.mounted) showMessage(context, e.toString());
    }
  }
}
