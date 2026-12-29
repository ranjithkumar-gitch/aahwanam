import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/brochure.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});

  final AuthService auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _hidden = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value?.trim() ?? '')
      ? null
      : 'Enter a valid email address';

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password';
    if (_creating && value.length < 6) return 'Use at least 6 characters';
    return null;
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submit() {
    if (_busy || !_formKey.currentState!.validate()) return;
    final email = _email.text.trim();
    _run(
      () => _creating
          ? widget.auth.signUp(email, _password.text)
          : widget.auth.signIn(email, _password.text),
    );
  }

  void _resetPassword() {
    if (_validateEmail(_email.text) != null) {
      setState(() => _error = 'Enter your email above, then try again.');
      return;
    }
    _run(() async {
      await widget.auth.sendPasswordReset(_email.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'If that email has an account, a reset link is on its way.',
          ),
        ),
      );
    });
  }

  InputDecoration _decoration(String label, IconData icon) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    final error = Theme.of(context).colorScheme.error;
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.goldDeep),
      filled: true,
      fillColor: const Color(0xFFFAF8F4),
      enabledBorder: border(AppColors.brochurePaper),
      focusedBorder: border(AppColors.brochureMaroon, 1.5),
      errorBorder: border(error),
      focusedErrorBorder: border(error, 1.5),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: LayoutBuilder(
      builder: (context, constraints) {
        final form = Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: _form(context),
          ),
        );
        if (constraints.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(flex: 6, child: _Welcome()),
              Expanded(
                flex: 5,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(40),
                    child: form,
                  ),
                ),
              ),
            ],
          );
        }
        // On phones the form is a sheet that overlaps the photo.
        return SingleChildScrollView(
          child: Stack(
            children: [
              const SizedBox(
                height: 300,
                width: double.infinity,
                child: _Welcome(compact: true),
              ),
              Container(
                margin: const EdgeInsets.only(top: 268),
                padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: form,
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _form(BuildContext context) {
    final theme = Theme.of(context);
    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _creating ? 'Create your account' : 'Welcome',
              style: displayStyle.copyWith(
                fontSize: 36,
                color: AppColors.brochureMaroon,
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(width: 56, height: 2, color: AppColors.goldDeep),
            ),
            const SizedBox(height: 14),
            const Text('Plan the menu for your event'),
            const SizedBox(height: 28),
            TextFormField(
              key: const Key('email'),
              controller: _email,
              validator: _validateEmail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: _decoration('Email', Icons.mail_outline),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('password'),
              controller: _password,
              validator: _validatePassword,
              obscureText: _hidden,
              onFieldSubmitted: (_) => _submit(),
              autofillHints: [
                _creating ? AutofillHints.newPassword : AutofillHints.password,
              ],
              decoration: _decoration('Password', Icons.lock_outline).copyWith(
                suffixIcon: IconButton(
                  tooltip: _hidden ? 'Show password' : 'Hide password',
                  icon: Icon(
                    _hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              ),
            ),
            if (!_creating)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : _resetPassword,
                  child: const Text('Forgot password?'),
                ),
              )
            else
              const SizedBox(height: 16),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_creating ? 'Create account' : 'Sign in'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _creating = !_creating;
                      _error = null;
                    }),
              child: Text(
                _creating
                    ? 'Already have an account? Sign in'
                    : 'New here? Create an account',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The brochure's photo, logo and tagline beside or above the form.
class _Welcome extends StatelessWidget {
  const _Welcome({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tagline = Text(
      'We cater for all events…',
      style: displayStyle.copyWith(
        fontSize: compact ? 20 : 46,
        color: Colors.white,
      ),
    );
    return PhotoBackdrop(
      'restaurant',
      child: SafeArea(
        child: compact
            ? Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const BrochureLogo(width: 280, onDark: true),
                    const SizedBox(height: 18),
                    tagline,
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.all(56),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BrochureLogo(width: 340, onDark: true),
                    const Spacer(),
                    tagline,
                    const SizedBox(height: 20),
                    Container(width: 72, height: 2, color: AppColors.gold),
                    const SizedBox(height: 20),
                    const Text(
                      'RESTAURANT   •   BANQUET HALLS   •   LUXURY ROOMS',
                      style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 13,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
