import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';

/// Screen 3: emerald backdrop with the arch logo and an ivory form sheet with
/// Login / Register tabs. Pops with `true` after a successful sign-in/sign-up.
/// Google/Apple buttons are intentionally absent: they are not configured.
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
  final _regEmail = TextEditingController();
  final _regPassword = TextEditingController();
  final _regConfirm = TextEditingController();

  bool _remember = UserStateService.instance.rememberedEmail.isNotEmpty;
  bool _hide = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _email,
      _password,
      _name,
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
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await AuthService.instance.signIn(
      email: _email.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (r.ok) {
      UserStateService.instance.setRememberedEmail(
        _remember ? _email.text.trim() : '',
      );
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = r.message;
    });
  }

  Future<void> _signUp() async {
    if (!_registerKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await AuthService.instance.signUp(
      name: _name.text,
      email: _regEmail.text,
      password: _regPassword.text,
    );
    if (!mounted) return;
    if (r.ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = r.message;
    });
  }

  Future<void> _forgot() async {
    final controller = TextEditingController(text: _email.text.trim());
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset password'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send link'),
          ),
        ],
      ),
    );
    final email = controller.text;
    controller.dispose();
    if (send != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (validateEmail(email) != null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please enter a valid email.')),
      );
      return;
    }
    final r = await AuthService.instance.sendPasswordReset(email);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          r.ok
              ? 'If an account exists for that email, a reset link was sent.'
              : (r.message ?? 'Could not send the reset link.'),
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
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.emerald : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.ink,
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
        _error == null
            ? const SizedBox.shrink()
            : Padding(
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
        TextFormField(
          controller: _regEmail,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: _dec('Email Address', Icons.mail_outline),
          validator: validateEmail,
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
        _error == null
            ? const SizedBox.shrink()
            : Padding(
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
    return Scaffold(
      backgroundColor: AppColors.emeraldDark,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.6),
                  radius: 1.1,
                  colors: [AppColors.emerald, AppColors.emeraldDeep],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                if (MediaQuery.viewInsetsOf(context).bottom == 0)
                  const ArchLogo(width: 150),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.ivory,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(30),
                      ),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppColors.ivoryLight,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.border),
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
                              const SizedBox(height: 18),
                              _register ? _registerForm() : _loginForm(),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _register
                                        ? 'Already have an account?'
                                        : "Don't have an account?",
                                  ),
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => setState(() {
                                            _register = !_register;
                                            _error = null;
                                          }),
                                    child: Text(
                                      _register ? 'Login' : 'Sign Up',
                                    ),
                                  ),
                                ],
                              ),
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(false),
                                child: const Text('Maybe later'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
