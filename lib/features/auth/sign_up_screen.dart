import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../core/theme/app_colors.dart';
import '../../core/services/community_service.dart' show UserRole;
import '../../web/web_firebase.dart' show webFirebaseReady;
import 'auth_form_widgets.dart';
import 'auth_service.dart';
import 'auth_navigation.dart';

/// Sign-up is intentionally simple: name + email + password only.
///
/// There is no student/teacher role choice at sign-up. New accounts are
/// created as approved students and can sign in immediately; teacher
/// applications and charity verification happen through their own vetted
/// flows (teacher application form, admin-approved donations/requests).
///
/// The Create Account button used to stay disabled after the form was
/// filled: validity was only re-checked when something else rebuilt the
/// screen (typing and browser autofill never did). Every field now has a
/// listener, so the button enables the moment the form is valid.
class SignUpScreen extends StatefulWidget {
  final UserRole initialRole;
  const SignUpScreen({super.key, this.initialRole = UserRole.student});
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  String? _serverError;

  // A field shows its error once the user has left it, or after a submit.
  final Set<String> _touched = {};
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_nameCtrl, _emailCtrl, _passCtrl, _confirmCtrl]) {
      c.addListener(_onChanged);
    }
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() => _serverError = null);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  String? get _nameError =>
      _nameCtrl.text.trim().isEmpty ? 'Enter your full name' : null;
  String? get _emailError => validateEmail(_emailCtrl.text);
  String? get _passError => validateNewPassword(_passCtrl.text);
  String? get _confirmError {
    if (_confirmCtrl.text.isEmpty) return 'Re-enter your password';
    if (_confirmCtrl.text.trim() != _passCtrl.text.trim()) {
      return 'Passwords do not match';
    }
    return null;
  }

  bool get _valid =>
      _nameError == null &&
      _emailError == null &&
      _passError == null &&
      _confirmError == null;

  String? _shown(String key, String? error) =>
      (_submitted || _touched.contains(key)) ? error : null;

  void _touch(String key) {
    if (_touched.add(key) && mounted) setState(() {});
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() => _submitted = true);
    if (!_valid) return;
    if (kIsWeb && !webFirebaseReady) {
      setState(
        () => _serverError =
            'Sign-up is not available right now. Please try again later.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _serverError = null;
    });
    try {
      await AuthService.instance.signUp(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text.trim(),
        name: _nameCtrl.text.trim(),
        role: widget.initialRole,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account created. Welcome to Ask Iman!'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      if (widget.initialRole == UserRole.teacher) {
        showPendingApproval(context, 'teacher');
      } else {
        enterApp(context);
      }
    } catch (e) {
      if (mounted) setState(() => _serverError = friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTeacher = widget.initialRole == UserRole.teacher;
    return AuthScaffold(
      icon: Icons.person_add_alt_1_rounded,
      title: 'Create your account',
      subtitle: 'Free forever. It takes less than a minute.',
      showBack: !kIsWeb,
      children: [
        AuthField(
          label: 'Full name',
          hint: 'e.g. Ahmed Ali',
          controller: _nameCtrl,
          keyboardType: TextInputType.name,
          autofillHints: const [AutofillHints.name],
          error: _shown('name', _nameError),
          onBlur: () => _touch('name'),
        ),
        const SizedBox(height: 14),
        AuthField(
          label: 'Email',
          hint: 'name@mail.com',
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          error: _shown('email', _emailError),
          onBlur: () => _touch('email'),
        ),
        const SizedBox(height: 14),
        AuthField(
          label: 'Password',
          hint: 'At least 6 characters',
          helper: 'Use 6 or more characters. Mixing letters and numbers is '
              'safer.',
          controller: _passCtrl,
          password: true,
          keyboardType: TextInputType.visiblePassword,
          autofillHints: const [AutofillHints.newPassword],
          error: _shown('pass', _passError),
          onBlur: () => _touch('pass'),
        ),
        const SizedBox(height: 14),
        AuthField(
          label: 'Confirm password',
          hint: 'Type the password again',
          controller: _confirmCtrl,
          password: true,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          error: _shown('confirm', _confirmError),
          onBlur: () => _touch('confirm'),
        ),
        if (isTeacher) ...[
          const SizedBox(height: 16),
          const AuthNotice(
            success: true,
            text:
                'Teacher accounts need admin approval. You will be notified '
                'once your application is reviewed.',
          ),
        ],
        const SizedBox(height: 20),
        if (_serverError != null) AuthNotice(text: _serverError!),
        AuthPrimaryButton(
          label: 'Create Account',
          loading: _loading,
          onPressed: _valid ? _submit : null,
        ),
        const SizedBox(height: 12),
        AuthSwitchLink(
          prompt: 'Already have an account?',
          action: 'Sign in',
          onTap: () => openSignIn(context),
        ),
      ],
    );
  }
}
