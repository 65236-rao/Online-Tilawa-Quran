import 'package:flutter/material.dart';

import '../../services/api/api_auth_service.dart';
import '../../services/firebase/fb.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api/api_profile_service.dart';
import '../../services/api/api_progress_service.dart';
import '../../widgets/notifications_sheet.dart';
import '../../widgets/tilawa_ui.dart';
import '../about/quran_sources_screen.dart';
import '../profile/profile_screen.dart';
import '../student/student_progress_screen.dart';

class AccountScreen extends StatefulWidget {
  final String role;
  final Future<void> Function() onSignOut;

  const AccountScreen({super.key, required this.role, required this.onSignOut});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _busy = false;
  String? _profileName;
  String? _profileEmail;
  String _phone = '';
  int _userId = 0;
  int _courses = 0;
  int _lessons = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final me = await Fb.me();
      if (!mounted) return;
      setState(() {
        _profileName = (me['full_name'] ?? '').toString();
        _profileEmail = (me['email'] ?? '').toString();
        _phone = (me['phone'] ?? '').toString();
        _userId = Fb.toInt(me['id']);
      });
    } catch (_) {}
    if (widget.role == 'student') {
      try {
        final p = await apiProgressService.getMyProgress();
        if (!mounted) return;
        setState(() {
          _courses = Fb.toInt(p['course_count']);
          _lessons = Fb.toInt(p['completed_lessons']);
        });
      } catch (_) {}
    }
  }

  Future<void> _editProfile() async {
    final name = TextEditingController(text: _name);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(ctx).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Edit profile',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != true || _userId == 0) return;
    try {
      await ApiProfileService.instance.updateProfile(
        userId: '$_userId',
        fullName: name.text,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('api_user_name', name.text.trim());
      await _loadProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile updated')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  String get _name {
    if ((_profileName ?? '').isNotEmpty) return _profileName!;
    final email = UserStateService.instance.rememberedEmail;
    return email.isNotEmpty ? email.split('@')[0] : 'Quran Student';
  }

  String get _email {
    if ((_profileEmail ?? '').isNotEmpty) return _profileEmail!;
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
    final parts = _name.trim().split(RegExp(r'\s+'));
    final initials = parts
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => String.fromCharCode(p.runes.first).toUpperCase())
        .join();
    final roleLabel = widget.role.isEmpty
        ? 'Student'
        : '${widget.role[0].toUpperCase()}${widget.role.substring(1)}';
    final isStudent = widget.role == 'student';
    void push(Widget page) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => page));

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            if (Navigator.of(context).canPop())
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back, color: AppColors.emerald),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            Center(
              child: Container(
                width: 88,
                height: 88,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.emerald,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.gold, width: 3),
                ),
                child: Text(
                  initials.isEmpty ? 'T' : initials,
                  style: const TextStyle(
                    color: AppColors.goldSoft,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (_email.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                _email,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ],
            const SizedBox(height: 8),
            Center(child: TChip(roleLabel)),
            if (isStudent) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  _stat('$_courses', 'Courses'),
                  const SizedBox(width: 10),
                  _stat('$_lessons', 'Lessons'),
                  const SizedBox(width: 10),
                  _stat(
                    '${UserStateService.instance.readToday}',
                    'Ayahs today',
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            _menu(
              Icons.edit_rounded,
              'Edit profile',
              _phone.isEmpty ? 'Name and details' : 'Name and phone',
              _editProfile,
            ),
            _menu(
              Icons.notifications_rounded,
              'Notifications',
              'Lessons, quizzes and approvals',
              () => showNotificationsSheet(context),
            ),
            if (isStudent)
              _menu(
                Icons.download_rounded,
                'Progress report',
                'Lessons, certificates and summary',
                () => push(const StudentProgressScreen()),
              ),
            if (isStudent)
              _menu(
                Icons.school_rounded,
                'My learning profile',
                'Courses and learning stats',
                () => push(ProfileScreen(studentName: _name, email: _email)),
              ),
            _menu(
              Icons.menu_book_rounded,
              'Reading preferences',
              'Theme: ${switch (UserStateService.instance.themeMode) {
                ThemeMode.light => 'Light',
                ThemeMode.dark => 'Dark',
                ThemeMode.system => 'System',
              }}',
              () => _showThemePicker(context),
            ),
            _menu(
              Icons.info_rounded,
              'About',
              'Sources and licenses',
              () => push(const QuranSourcesScreen()),
            ),
            _menu(
              Icons.logout_rounded,
              'Sign out',
              'Sign out of this device',
              _busy ? null : _signOut,
              danger: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
    child: TCard(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ),
    ),
  );

  Widget _menu(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback? onTap, {
    bool danger = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          TIconBox(
            icon,
            color: danger ? const Color(0xFFC0392B) : AppColors.emerald,
            background: danger ? const Color(0xFFF8E3E0) : AppColors.paleGreen,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: danger ? const Color(0xFFC0392B) : AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    ),
  );
}
