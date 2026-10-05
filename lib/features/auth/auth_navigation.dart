// lib/features/auth/auth_navigation.dart
// ─────────────────────────────────────────────────────────────────────────────
// Platform-aware navigation for the auth flow.
//
// On the website the app's navigator *is* the GoRouter root navigator, so the
// imperative `Navigator.pushAndRemoveUntil(MaterialPageRoute(...), (r) => false)`
// calls these screens used to make were actively harmful: the pushed route was
// invisible to GoRouter's tree, the `(r) => false` predicate deleted every page
// GoRouter had created, and the URL stayed on `/sign-in` while the mobile
// `MainShell` filled the screen. From there the navbar was gone and
// back/forward/refresh were broken.
//
// So on web we navigate by URL; native keeps the imperative push, which is
// correct there because there is no URL to keep in sync.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/community_service.dart' show UserRole;
import '../../shared/widgets/admin_gate.dart';
import '../../shared/widgets/main_shell.dart';
import '../../web/web_router.dart';
import 'pending_approval_screen.dart';
import 'sign_in_screen.dart';
import 'sign_up_screen.dart';

/// Enters the signed-in experience after a successful sign-in.
void enterApp(BuildContext context) {
  if (kIsWeb) {
    context.go(WebRoutes.home);
    return;
  }
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const MainShell()),
    (route) => false,
  );
}

/// Shows the approval waiting room for a newly registered [role].
void showPendingApproval(BuildContext context, String role) {
  if (kIsWeb) {
    context.go(WebRoutes.pendingApprovalFor(role));
    return;
  }
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => PendingApprovalScreen(role: role)),
    (route) => false,
  );
}

/// Opens the sign-in screen, replacing the current web page.
void openSignIn(BuildContext context) {
  if (kIsWeb) {
    context.go(WebRoutes.signIn);
    return;
  }
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const SignInScreen()));
}

/// Opens sign-up, optionally preselecting a role on the web wizard.
void openSignUp(BuildContext context, {UserRole? role}) {
  if (kIsWeb) {
    context.go(
      role == null ? WebRoutes.signUp : WebRoutes.signUpRole(role.name),
    );
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => SignUpScreen(initialRole: role ?? UserRole.student),
    ),
  );
}

/// Opens the admin dashboard behind the shared auth gate.
///
/// On web this navigates by URL so the address bar matches the destination.
/// Pushing the dashboard imperatively would put a mobile screen on the
/// GoRouter navigator and leave the URL pointing where it came from.
void openAdminDashboard(BuildContext context) {
  if (kIsWeb) {
    context.go(WebRoutes.adminDashboard);
    return;
  }
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const AdminGate()));
}
