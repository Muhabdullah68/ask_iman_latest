// lib/shared/widgets/admin_gate.dart
// ─────────────────────────────────────────────────────────────────────────────
// ADMIN ACCESS GATE — shared by the mobile route guard and the web router.
//
// Two layers, both required:
//   1. Firebase Auth: a user must be signed in.
//   2. Firestore: `users/{uid}.role` must be 'admin'.
//
// The website previously had no gate at all: `/secret-admin-dashboard`
// rendered the ordinary Profile page to anyone who typed the URL, and the
// community screen pushed `AdminDashboard` unconditionally. Firestore security
// rules must ALSO enforce the role check — this widget is UX, not a boundary.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../core/services/community_service.dart' show UserRole;
import '../../core/theme/app_colors.dart' as theme;
import '../../features/community/admin/admin_dashboard.dart';
import '../../admin_meta_stub.dart'
    if (dart.library.html) '../../admin_meta_web.dart';

/// Wraps the admin dashboard, rendering it only for a verified administrator.
///
/// [onUnauthorized] lets the host decide where a rejected visitor goes — the
/// web router sends them to the home page, native pops the route.
class AdminGate extends StatefulWidget {
  final Widget? child;
  final void Function(BuildContext context, String reason)? onUnauthorized;

  const AdminGate({super.key, this.child, this.onUnauthorized});

  @override
  State<AdminGate> createState() => _AdminGateState();
}

class _AdminGateState extends State<AdminGate> {
  bool _isLoading = true;
  bool _isAuthorized = false;

  @override
  void initState() {
    super.initState();
    AdminMetaWebGuard.applyNoIndex();
    _verifyAdminAccess();
  }

  @override
  void dispose() {
    AdminMetaWebGuard.restoreIndex();
    super.dispose();
  }

  Future<void> _verifyAdminAccess() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _reject('Sign in required');
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (!doc.exists) {
        _reject('User profile not found');
        return;
      }
      final role = (doc.data()?['role'] as String?) ?? 'student';
      if (role != UserRole.admin.name) {
        _reject('Not authorized');
        return;
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isAuthorized = true;
        });
      }
    } catch (e) {
      debugPrint('ADMIN_GUARD: Firestore check error: $e');
      _reject('Access check failed');
    }
  }

  void _reject(String reason) {
    debugPrint('ADMIN_GUARD: BLOCKED — $reason');
    if (!mounted) return;
    final handler = widget.onUnauthorized;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (handler != null) {
        handler(context, reason);
        return;
      }
      if (kIsWeb) {
        // GoRouter has no `pop` for a deep-entered route; fall back to the
        // shell rather than leaving the visitor on a blank page.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(reason),
            backgroundColor: theme.AppColors.error,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      if (mounted) setState(() => _isLoading = false);
    });
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(theme.AppColors.gold),
          ),
        ),
      );
    }
    if (_isAuthorized) return widget.child ?? const AdminDashboard();
    return const SizedBox.shrink();
  }
}
