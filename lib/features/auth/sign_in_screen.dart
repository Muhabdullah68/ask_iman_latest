import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/theme/app_colors.dart';
import '../../web/web_firebase.dart' show webFirebaseReady;
import 'auth_form_widgets.dart';
import 'auth_service.dart';
import 'auth_navigation.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _submitted = false;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    for (final c in [_emailCtrl, _passCtrl]) {
      c.addListener(() {
        if (mounted) setState(() => _serverError = null);
      });
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  String? get _emailError => validateEmail(_emailCtrl.text);
  String? get _passError =>
      _passCtrl.text.trim().isEmpty ? 'Enter your password' : null;

  Future<void> _signIn() async {
    if (_loading) return;
    setState(() => _submitted = true);
    if (_emailError != null || _passError != null) return;
    if (kIsWeb && !webFirebaseReady) {
      setState(
        () => _serverError =
            'Sign-in is not available right now. Please try again later.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _serverError = null;
    });
    try {
      await AuthService.instance.signIn(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text.trim(),
      );
      if (!mounted) return;
      final uid = AuthService.instance.currentUser?.uid;
      if (uid == null) {
        enterApp(context);
        return;
      }
      final userData = await AuthService.instance.getUserDoc(uid);
      if (!mounted) return;
      if (userData != null && userData['isApproved'] == false) {
        showPendingApproval(context, userData['role'] ?? 'student');
      } else {
        enterApp(context);
      }
    } catch (e) {
      if (mounted) setState(() => _serverError = friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(initialEmail: _emailCtrl.text),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'If an account exists for that email, a reset link is on its way.',
          ),
          backgroundColor: AppColors.primaryDark,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      icon: Icons.mosque_rounded,
      title: 'Welcome back',
      subtitle: 'Sign in to continue',
      showBack: !kIsWeb,
      children: [
        AuthField(
          label: 'Email',
          hint: 'name@mail.com',
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          error: _submitted ? _emailError : null,
        ),
        const SizedBox(height: 14),
        AuthField(
          label: 'Password',
          hint: 'Your password',
          controller: _passCtrl,
          password: true,
          keyboardType: TextInputType.visiblePassword,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _signIn(),
          error: _submitted ? _passError : null,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _forgotPassword,
            style: TextButton.styleFrom(minimumSize: const Size(44, 40)),
            child: const Text(
              'Forgot password?',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (_serverError != null) AuthNotice(text: _serverError!),
        AuthPrimaryButton(
          label: 'Sign In',
          loading: _loading,
          onPressed: _signIn,
        ),
        const SizedBox(height: 12),
        AuthSwitchLink(
          prompt: 'New to Ask Iman?',
          action: 'Create an account',
          onTap: () => openSignUp(context),
        ),
      ],
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});
  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.initialEmail.trim(),
  )..addListener(_clearError);
  bool _sending = false;
  bool _tried = false;
  String? _error;

  void _clearError() {
    // Rebuild on every keystroke so the email check updates live.
    if (mounted) setState(() => _error = null);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _tried = true);
    if (validateEmail(_ctrl.text) != null || _sending) return;
    setState(() => _sending = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _ctrl.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on FirebaseAuthException catch (e) {
      // Never reveal whether an account exists for this email.
      if (e.code == 'user-not-found') {
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      if (mounted) setState(() => _error = friendlyAuthError(e));
    } catch (e) {
      if (mounted) setState(() => _error = friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Reset your password',
        style: TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w900,
          color: AppColors.primaryDarkest,
        ),
      ),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Enter the email you signed up with and we will send you a '
              'link to set a new password.',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13.5,
                color: AppColors.textGrey,
              ),
            ),
            const SizedBox(height: 16),
            AuthField(
              label: 'Email',
              hint: 'name@mail.com',
              controller: _ctrl,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _send(),
              error: _error ?? (_tried ? validateEmail(_ctrl.text) : null),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        SizedBox(
          width: 150,
          child: AuthPrimaryButton(
            label: 'Send link',
            loading: _sending,
            onPressed: _send,
          ),
        ),
      ],
    );
  }
}
