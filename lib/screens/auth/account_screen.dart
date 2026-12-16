import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/api/api_auth_service.dart';
import '../../services/user_state_service.dart';
import '../profile/profile_screen.dart';
import 'auth_screen.dart';

class AccountScreen extends StatefulWidget {
  final VoidCallback? onRoleChanged;

  const AccountScreen({super.key, this.onRoleChanged});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late Future<String?> _roleFuture;

  @override
  void initState() {
    super.initState();
    _roleFuture = ApiAuthService.instance.getCurrentRole();
  }

  Future<void> _openAuth(bool register) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthScreen(startOnRegister: register),
      ),
    );

    if (mounted) {
      setState(() {
        _roleFuture = ApiAuthService.instance.getCurrentRole();
      });

      widget.onRoleChanged?.call();
    }
  }

  Future<void> _signOut() async {
    final confirmed = await _confirmSignOutDialog();

    if (confirmed != true || !mounted) return;

    try {
      await AuthService.instance.signOut();

      if (!mounted) return;

      setState(() {
        _roleFuture = ApiAuthService.instance.getCurrentRole();
      });

      widget.onRoleChanged?.call();

      await _openAuth(false);
    } catch (e) {
      if (!mounted) return;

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

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.instance.userChanges,
      initialData: AuthService.instance.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;

        if (user != null) {
          return _SignedInView(
            user: user,
            onRoleChanged: widget.onRoleChanged,
            onSignOut: _signOut,
          );
        }

        return FutureBuilder<String?>(
          future: _roleFuture,
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final role = roleSnapshot.data;

            if (role != null && role.isNotEmpty) {
              return _MySqlSignedInView(role: role, onSignOut: _signOut);
            }

            return _SignedOutView(
              onSignIn: () => _openAuth(false),
              onRegister: () => _openAuth(true),
            );
          },
        );
      },
    );
  }
}

class _MySqlSignedInView extends StatelessWidget {
  final String role;
  final VoidCallback onSignOut;

  const _MySqlSignedInView({required this.role, required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CircleAvatar(
            radius: 44,
            backgroundColor: scheme.primaryContainer,
            child: Icon(Icons.account_circle, size: 60, color: scheme.primary),
          ),
          const SizedBox(height: 16),
          const Text(
            'Welcome to Tilawa',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Account type: ${role.toUpperCase()}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Sign out'),
              onTap: onSignOut,
            ),
          ),
        ],
      ),
    );
  }
}

class _SignedOutView extends StatelessWidget {
  final VoidCallback onSignIn;
  final VoidCallback onRegister;

  const _SignedOutView({required this.onSignIn, required this.onRegister});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.account_circle, size: 88, color: scheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Sign in to your account',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'You can read the Quran without an account. '
                    'Sign in to follow courses and keep your learning profile.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: onSignIn,
                    child: const Text('Sign in'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: onRegister,
                    child: const Text('Create account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SignedInView extends StatelessWidget {
  final User user;
  final VoidCallback? onRoleChanged;
  final VoidCallback onSignOut;

  const _SignedInView({
    required this.user,
    this.onRoleChanged,
    required this.onSignOut,
  });

  String get _name {
    final n = user.displayName;
    return (n == null || n.trim().isEmpty) ? 'Quran Student' : n.trim();
  }

  Future<void> _showThemePicker(BuildContext context) async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      builder: (ctx) => SafeArea(
        child: RadioGroup<ThemeMode>(
          groupValue: UserStateService.instance.themeMode,
          onChanged: (value) => Navigator.pop(ctx, value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              RadioListTile<ThemeMode>(
                value: ThemeMode.light,
                title: Text('Light'),
              ),
              RadioListTile<ThemeMode>(
                value: ThemeMode.dark,
                title: Text('Dark'),
              ),
              RadioListTile<ThemeMode>(
                value: ThemeMode.system,
                title: Text('System'),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) {
      UserStateService.instance.setThemeMode(selected);
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final controller = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This permanently deletes your account. This cannot be undone. '
              'Enter your password to confirm.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    final password = controller.text;
    controller.dispose();

    if (confirmed != true || !context.mounted) return;

    final result = await AuthService.instance.deleteAccount(password);

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.ok
              ? 'Your account has been deleted.'
              : (result.message ?? 'Could not delete the account.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = String.fromCharCode(_name.runes.first).toUpperCase();

    return Scaffold(
      appBar: AppBar(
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
            Text(user.email ?? '', textAlign: TextAlign.center),
            if (!user.emailVerified) ...[
              const SizedBox(height: 12),
              Card(
                color: scheme.tertiaryContainer,
                child: ListTile(
                  leading: const Icon(Icons.mark_email_unread_outlined),
                  title: const Text('Email not verified'),
                  subtitle: const Text('Check your inbox for the link.'),
                  trailing: TextButton(
                    onPressed: () async {
                      final result = await AuthService.instance
                          .resendVerification();

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            result.ok
                                ? 'Verification email sent.'
                                : (result.message ?? 'Could not send email.'),
                          ),
                        ),
                      );
                    },
                    child: const Text('Resend'),
                  ),
                ),
              ),
            ],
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
                      email: user.email ?? '',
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
                onTap: onSignOut,
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(Icons.delete_forever, color: scheme.error),
                title: Text(
                  'Delete account',
                  style: TextStyle(color: scheme.error),
                ),
                onTap: () => _confirmDelete(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
