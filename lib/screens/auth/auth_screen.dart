
import 'package:flutter/material.dart';

import '../../services/api/api_auth_service.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/brand_mark.dart';
import 'pending_approval_screen.dart';

class AuthScreen extends StatefulWidget {
  final bool startOnRegister;

  const AuthScreen({super.key, this.startOnRegister = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _loginKey = GlobalKey<FormState>();
  final _registerKey = GlobalKey<FormState>();

  late bool _register = widget.startOnRegister;

  final _email = TextEditingController(
    text: UserStateService.instance.rememberedEmail,
  );
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _regEmail = TextEditingController();
  final _regPassword = TextEditingController();
  final _regConfirm = TextEditingController();

  bool _remember = UserStateService.instance.rememberedEmail.isNotEmpty;
  bool _hide = true;
  bool _busy = false;
  String? _error;
  String _selectedRole = 'student';

  String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value.trim())) {
      return 'Please enter a valid email';
    }
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  @override
  void dispose() {
    for (final c in [
      _email,
      _password,
      _name,
      _phone,
      _regEmail,
      _regPassword,
      _regConfirm,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _login() async {
    if (!_loginKey.currentState!.validate()) return;

    debugPrint('🔐 [AuthScreen] _login called, _email=${_email.text.trim()}');

    setState(() {
      _busy = true;
      _error = null;
    });

    final r = await ApiAuthService.instance.login(
      email: _email.text.trim(),
      password: _password.text,
    );

    if (!mounted) return;

    if (r.ok) {
      debugPrint('🔐 [AuthScreen] Login successful, popping with true');
      UserStateService.instance.setRememberedEmail(
        _remember ? _email.text.trim() : '',
      );
      Navigator.of(context).pop(true);
    } else if (r.message.contains('pending')) {
      setState(() => _busy = false);
      await _showPending(
        email: _email.text.trim(),
        password: _password.text,
        role: r.role ?? 'student',
        name: r.name,
      );
    } else {
      debugPrint('🔐 [AuthScreen] Login failed: ${r.message}');
      setState(() {
        _busy = false;
        _error = r.message;
      });
    }
  }

  /// Shows "Awaiting approval"; "Check again" retries the sign-in and
  /// enters the app as soon as the admin has approved the account.
  Future<void> _showPending({
    required String email,
    required String password,
    required String role,
    String? name,
  }) async {
    final approved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PendingApprovalScreen(
          email: email,
          role: role,
          name: name,
          onCheckAgain: () async =>
              (await ApiAuthService.instance.login(
                email: email,
                password: password,
              )).ok,
        ),
      ),
    );
    if (approved == true && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _signUp() async {
    if (!_registerKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    final r = await ApiAuthService.instance.register(
      name: _name.text.trim(),
      email: _regEmail.text.trim(),
      password: _regPassword.text,
      phone: _phone.text.trim(),
      role: _selectedRole,
    );

    if (!mounted) return;

    if (r.ok) {
      await _showPending(
        email: _regEmail.text.trim(),
        password: _regPassword.text,
        role: _selectedRole,
        name: _name.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _busy = false;
        _register = false;
      });
    } else {
      setState(() {
        _busy = false;
        _error = r.message;
      });
    }
  }

  Future<void> _forgot() async {
    final email = _register
        ? _regEmail.text.trim()
        : _email.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email first.')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Password reset is not available. Please contact support.',
        ),
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon, {Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.muted),
        suffixIcon: suffix,
      );

  Widget _tab(String text, bool selected, VoidCallback onTap) => Expanded(
    child: GestureDetector(
      onTap: _busy ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: selected ? AppColors.emerald : AppColors.muted,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );

  Widget _visibilityButton() => IconButton(
    tooltip: _hide ? 'Show password' : 'Hide password',
    icon: Icon(
      _hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
    ),
    onPressed: () => setState(() => _hide = !_hide),
  );

  Widget _accountTypeCard({
    required String role,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final selected = _selectedRole == role;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: '$title account. $description',
        child: InkWell(
          onTap: _busy ? null : () => setState(() => _selectedRole = role),
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 116),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected ? AppColors.paleYellow : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? AppColors.emerald : AppColors.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: AppColors.emerald, size: 24),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _loginForm() => Form(
    key: _loginKey,
    child: Column(
      children: [
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: _dec('Email Address', Icons.mail_outline),
          validator: validateEmail,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _password,
          obscureText: _hide,
          autofillHints: const [AutofillHints.password],
          decoration: _dec(
            'Password',
            Icons.lock_outline,
            suffix: _visibilityButton(),
          ),
          validator: (v) =>
              (v == null || v.isEmpty) ? 'Please enter your password' : null,
          onFieldSubmitted: (_) => _login(),
        ),
        Row(
          children: [
            Checkbox(
              value: _remember,
              activeColor: AppColors.emerald,
              onChanged: (v) => setState(() => _remember = v ?? false),
            ),
            const Text('Remember me'),
            const Spacer(),
            TextButton(
              onPressed: _forgot,
              child: const Text('Forgot Password?'),
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _busy ? null : _login,
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Login',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.paleGreen,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Icon(Icons.shield, size: 22, color: AppColors.emerald),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No need to pick a role — Student, Teacher or Admin is '
                  'detected automatically from your account.',
                  style: TextStyle(
                    color: AppColors.emerald,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _registerForm() => Form(
    key: _registerKey,
    child: Column(
      children: [
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          decoration: _dec('Full Name', Icons.person_outline),
          validator: (v) => (v == null || v.trim().length < 2)
              ? 'Please enter your name'
              : null,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Choose account type',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _accountTypeCard(
              role: 'student',
              title: 'Student',
              description: 'Learn and track progress',
              icon: Icons.school_outlined,
            ),
            const SizedBox(width: 10),
            _accountTypeCard(
              role: 'teacher',
              title: 'Teacher',
              description: 'Teach and guide learners',
              icon: Icons.co_present_outlined,
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _regEmail,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: _dec('Email Address', Icons.mail_outline),
          validator: validateEmail,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          decoration: _dec('Phone number (optional)', Icons.phone_outlined),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _regPassword,
          obscureText: _hide,
          autofillHints: const [AutofillHints.newPassword],
          decoration: _dec(
            'Password (8+ characters)',
            Icons.lock_outline,
            suffix: _visibilityButton(),
          ),
          validator: validatePassword,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _regConfirm,
          obscureText: _hide,
          decoration: _dec('Confirm password', Icons.lock_outline),
          validator: (v) =>
              v != _regPassword.text ? 'Passwords do not match' : null,
          onFieldSubmitted: (_) => _signUp(),
        ),
        const SizedBox(height: 12),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _busy ? null : _signUp,
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Create account',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      backgroundColor: AppColors.ivory,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  sliver: SliverList.list(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Back',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(Icons.arrow_back,
                                color: AppColors.emerald),
                            onPressed: () => Navigator.of(context).pop(false),
                          ),
                          if (_register) ...[
                            const SizedBox(width: 12),
                            const Text(
                              'Create account',
                              style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_register)
                        const Text(
                          'Join Tilawa to read, learn and track your progress.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 14,
                            height: 1.45,
                          ),
                        )
                      else ...[
                        if (!keyboardOpen) ...[
                          const Center(
                            child: TilawaLogo(markSize: 72, showTagline: true),
                          ),
                          const SizedBox(height: 14),
                        ],
                        const Text(
                          'Welcome back',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Sign in to continue your Quran journey',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.paleGreen,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            _tab(
                              'Login',
                              !_register,
                              () => setState(() {
                                _register = false;
                                _error = null;
                              }),
                            ),
                            _tab(
                              'Register',
                              _register,
                              () => setState(() {
                                _register = true;
                                _error = null;
                              }),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _register ? _registerForm() : _loginForm(),
                    ],
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (!_register)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                "Don't have an account?",
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 14,
                                ),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() {
                                        _register = true;
                                        _error = null;
                                      }),
                                child: const Text(
                                  'Register',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('Maybe later'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
