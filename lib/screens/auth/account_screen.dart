import 'package:flutter/material.dart';

import '../../services/api/api_auth_service.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
import '../profile/profile_screen.dart';

class AccountScreen extends StatefulWidget {
  final String role;
  final Future<void> Function() onSignOut;

  const AccountScreen({
    super.key,
    required this.role,
    required this.onSignOut,
  });

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _busy = false;

  String get _name {
    final email = UserStateService.instance.rememberedEmail;
    return email.isNotEmpty ? email.split('@')[0] : 'Quran Student';
  }

  String get _email {
    return UserStateService.instance.rememberedEmail;
  }

  Future<void> _signOut() async {
    final confirmed = await _confirmSignOutDialog();

    if (confirmed != true || !mounted) return;

    try {
      setState(() => _busy = true);
      await ApiAuthService.instance.logout();

      if (!mounted) return;

      await widget.onSignOut();
    } catch (e) {
      if (!mounted) return;

      setState(() => _busy = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Please try again.')),
      );
    }
  }

  Future<bool?> _confirmSignOutDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Are you sure you want to sign out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  Future<void> _showThemePicker(BuildContext context) async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<ThemeMode>(
              title: const Text('Light'),
              value: ThemeMode.light,
              groupValue: UserStateService.instance.themeMode,
              onChanged: (value) => Navigator.pop(ctx, value),
            ),
            RadioListTile<ThemeMode>(
              title: const Text('Dark'),
              value: ThemeMode.dark,
              groupValue: UserStateService.instance.themeMode,
              onChanged: (value) => Navigator.pop(ctx, value),
            ),
            RadioListTile<ThemeMode>(
              title: const Text('System'),
              value: ThemeMode.system,
              groupValue: UserStateService.instance.themeMode,
              onChanged: (value) => Navigator.pop(ctx, value),
            ),
          ],
        ),
      ),
    );
    if (selected != null) {
      UserStateService.instance.setThemeMode(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = _name.isNotEmpty ? String.fromCharCode(_name.runes.first).toUpperCase() : 'Q';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: CircleAvatar(
                radius: 44,
                backgroundColor: scheme.primaryContainer,
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: 36,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (_email.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(_email, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 8),
            Text(
              'Role: ${widget.role[0].toUpperCase()}${widget.role.substring(1)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                leading: const Icon(Icons.school_outlined),
                title: const Text('My learning profile'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProfileScreen(
                      studentName: _name,
                      email: _email,
                    ),
                  ),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('Theme'),
                subtitle: Text(switch (UserStateService.instance.themeMode) {
                  ThemeMode.light => 'Light',
                  ThemeMode.dark => 'Dark',
                  ThemeMode.system => 'System',
                }),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showThemePicker(context),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Sign out'),
                onTap: _busy ? null : _signOut,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
