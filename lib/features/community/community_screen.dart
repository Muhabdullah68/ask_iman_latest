// lib/features/community/community_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Community hub (app tab and website /community).
//
// Layout: one NestedScrollView. A compact header (greeting, role, quick
// actions, lantern artwork) scrolls away, the tab bar stays pinned, and each
// tab's own scroll view is coordinated with it. Previously a fixed header sat
// above an Expanded TabBarView (and on the website a 400px hero above that),
// so the tabs got a small strip of screen with its own trapped scroll.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/services/community_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/ask_iman_app_bar.dart';
import '../auth/auth_navigation.dart';
import 'streaks/streaks_tab.dart';
import 'classes/classes_tab.dart';
import 'friends/family_and_friends_tab.dart';
import 'groups/groups_tab.dart';
import '../charity/charity_list_screen.dart';

const _kTabs = <({String label, IconData icon})>[
  (label: 'Streaks', icon: Icons.local_fire_department_rounded),
  (label: 'Classes', icon: Icons.school_rounded),
  (label: 'Family & Friends', icon: Icons.diversity_3_rounded),
  (label: 'Groups', icon: Icons.groups_rounded),
  (label: 'Charity', icon: Icons.volunteer_activism_rounded),
];

/// Content width on wide screens (website), so cards do not stretch edge to
/// edge on a 1920px monitor.
const double _kMaxWidth = 1100;

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen>
    with SingleTickerProviderStateMixin {
  final _svc = CommunityService.instance;
  // Cached so a parent rebuild does not re-subscribe and flash every tab.
  late final Stream<AppUser?> _user = _svc.watchCurrentUser();
  late final TabController _tabController = TabController(
    length: _kTabs.length,
    vsync: this,
  );

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: widget.embedded ? null : const AskImanAppBar(),
      body: uid == null
          ? _GuestView(onSignIn: () => openSignIn(context))
          : StreamBuilder<AppUser?>(
              stream: _user,
              builder: (context, snapshot) {
                if (snapshot.hasData) return _content(snapshot.data!);
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.gold),
                  );
                }
                final authUser = FirebaseAuth.instance.currentUser!;
                return _content(
                  AppUser(
                    uid: authUser.uid,
                    name: authUser.email?.split('@').first ?? 'User',
                    email: authUser.email ?? '',
                    role: UserRole.student,
                    isApproved: false,
                  ),
                );
              },
            ),
    );
  }

  Widget _content(AppUser user) {
    return NestedScrollView(
      headerSliverBuilder: (context, _) => [
        SliverToBoxAdapter(
          child: _Constrained(
            child: _CommunityHeader(
              user: user,
              onJump: (i) => _tabController.animateTo(i),
              onAdmin: user.role == UserRole.admin
                  ? () => openAdminDashboard(context)
                  : null,
            ),
          ),
        ),
      ],
      // The tab bar is the top of the body, not a pinned sliver: once the
      // header has scrolled away it stays in view, and it can never cover
      // the start of a tab's content.
      body: Column(
        children: [
          _TabStrip(controller: _tabController),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _Constrained(child: StreaksTab(currentUser: user)),
                _Constrained(child: ClassesTab(currentUser: user)),
                _Constrained(child: FamilyAndFriendsTab(currentUser: user)),
                _Constrained(child: GroupsTab(currentUser: user)),
                const _Constrained(
                  child: CharityListScreen(showScaffold: false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Constrained extends StatelessWidget {
  const _Constrained({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _kMaxWidth),
        child: child,
      ),
    );
  }
}

class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader({
    required this.user,
    required this.onJump,
    this.onAdmin,
  });

  final AppUser user;
  final ValueChanged<int> onJump;
  final VoidCallback? onAdmin;

  @override
  Widget build(BuildContext context) {
    final first = user.name.trim().isEmpty
        ? 'friend'
        : user.name.trim().split(RegExp(r'\s+')).first;
    final narrow = MediaQuery.sizeOf(context).width < 520;
    final role = switch (user.role) {
      UserRole.teacher => 'Teacher',
      UserRole.admin => 'Admin',
      _ => 'Student',
    };
    return Padding(
      padding: EdgeInsets.fromLTRB(16, narrow ? 12 : 20, 16, 8),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryDark, Color(0xFF16523D)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: narrow ? -26 : 12,
              top: narrow ? -6 : 0,
              bottom: 0,
              width: narrow ? 120 : 150,
              child: Opacity(
                opacity: narrow ? 0.3 : 0.9,
                child: Image.asset(
                  'assets/images/islamic lanterns.png',
                  fit: BoxFit.contain,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(18, 16, narrow ? 18 : 176, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Assalamu alaikum, $first',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _Pill(text: role),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.role == UserRole.teacher
                        ? 'Manage your classes and stay connected.'
                        : 'Learn, connect and give together.',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13.5,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _QuickAction(
                        icon: Icons.school_rounded,
                        label: 'Classes',
                        onTap: () => onJump(1),
                      ),
                      _QuickAction(
                        icon: Icons.diversity_3_rounded,
                        label: 'Family',
                        onTap: () => onJump(2),
                      ),
                      _QuickAction(
                        icon: Icons.volunteer_activism_rounded,
                        label: 'Give',
                        onTap: () => onJump(4),
                      ),
                      if (onAdmin != null)
                        _QuickAction(
                          icon: Icons.admin_panel_settings_rounded,
                          label: 'Admin',
                          onTap: onAdmin!,
                          gold: true,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Color(0xFFF3D58A),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.gold = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    final fg = gold ? AppColors.primaryDarkest : Colors.white;
    return Material(
      color: gold
          ? const Color(0xFFF3D58A)
          : Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: fg,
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

class _TabStrip extends StatelessWidget {
  const _TabStrip({required this.controller});
  final TabController controller;

  static const double _height = 52;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgCream,
      child: _Constrained(
        child: TabBar(
          controller: controller,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          labelColor: AppColors.primaryDark,
          unselectedLabelColor: AppColors.textGrey,
          indicatorColor: AppColors.gold,
          indicatorWeight: 3,
          dividerColor: const Color(0xFFE6DFCC),
          labelStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
          unselectedLabelStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          tabs: [
            for (final t in _kTabs)
              Tab(
                height: _height - 4,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(t.icon, size: 18),
                    const SizedBox(width: 6),
                    Text(t.label),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

}

class _GuestView extends StatelessWidget {
  const _GuestView({required this.onSignIn});
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/islamic lanterns.png',
                height: 120,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.people_outline,
                  size: 80,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Community Hub',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryDarkest,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Join classes, keep streaks with family and friends, find '
                'mosque groups and support verified causes.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textGrey,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: onSignIn,
                  icon: const Icon(Icons.login_rounded),
                  label: const Text(
                    'Sign in to join',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: AppColors.gold,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
