import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/features/account/suspended_account_screen.dart';
import 'package:nineach/features/moderation/moderation_screen.dart';
import 'package:nineach/features/notifications/notifications_screen.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/features/activity/activity_screen.dart';
import 'package:nineach/features/home/home_screen.dart';
import 'package:nineach/features/messages/messages_screen.dart';
import 'package:nineach/features/profile/profile_screen.dart';
import 'package:nineach/features/listings/create_listing_screen.dart';
import 'package:nineach/features/shell/widgets/marketplace_navigation_bar.dart';
import 'package:nineach/state/app_controller.dart';

/// Root of the signed-in app: five tabs that keep their state, with a short
/// fade-and-rise when switching between them.
class MarketplaceShell extends StatefulWidget {
  const MarketplaceShell({super.key});
  @override
  State<MarketplaceShell> createState() => _MarketplaceShellState();
}

class _MarketplaceShellState extends State<MarketplaceShell>
    with SingleTickerProviderStateMixin {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Start the live data (listings, favorites, messages, offers) once the
    // first frame is drawn. Nothing to do when nobody is logged in.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _firebaseUserOrNull() != null) {
        context.read<AppController>().startFirestoreStreams();
      }
    });
  }

  late final AnimationController _switch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _switch,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _rise = Tween(
    begin: const Offset(0, .025),
    end: Offset.zero,
  ).animate(_fade);

  final List<Widget> _pages = const [
    HomeScreen(), // 0 – Explorer
    ActivityScreen(), // 1 – Activité
    CreateListingScreen(), // 2 – Vendre
    MessagesScreen(), // 3 – Messages
    ProfileScreen(), // 4 – Profil
  ];

  void _select(int index) {
    if (index == _tab) return;
    setState(() => _tab = index);
    if (MediaQuery.disableAnimationsOf(context)) return;
    _switch.forward(from: 0);
  }

  @override
  void dispose() {
    _switch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // My account status is kept live by AppController (users/{uid}).
    final app = context.watch<AppController>();
    final access = app.access;
    // Wait for the role before choosing the member or the admin app, so an
    // administrator never sees the member navigation flash by.
    if (!app.accessLoaded && _firebaseUserOrNull() != null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!access.canUseMarketplace) return const SuspendedAccountScreen();
    // Administrators get their own app and bottom bar (no buying/selling).
    if (access.isModerator) return const AdminShell();
    return _buildMarketplace(context);
  }

  User? _firebaseUserOrNull() {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  /// Ids of the notifications already known, to announce only new ones.
  Set<String>? _knownNotifications;

  /// In-app alert: when a message, offer, price drop or review arrives while
  /// the app is open, a banner offers to open the notifications.
  void _announceNewNotifications(AppController app) {
    if (!app.threadsLoaded) return; // wait for the first real data
    final current = app.notifications;
    final ids = {for (final n in current) n.id};
    final known = _knownNotifications;
    _knownNotifications = ids;
    if (known == null) return;
    final fresh = current.where(
      (n) =>
          !known.contains(n.id) &&
          n.createdAt.isAfter(
            DateTime.now().subtract(const Duration(minutes: 5)),
          ),
    );
    if (fresh.isEmpty || !app.inAppAlerts) return;
    final first = fresh.first;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: '${first.title} — ${first.body}',
        tone: ActionFeedbackTone.info,
        actionLabel: 'Voir',
        onAction: () => go(context, const NotificationsScreen()),
      );
    });
  }

  Widget _buildMarketplace(BuildContext context) {
    final app = context.watch<AppController>();
    _announceNewNotifications(app);
    final unread = app.unreadMessages;
    return Scaffold(
      extendBody: true,
      body: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _rise,
          child: IndexedStack(
            index: _tab,
            children: [
              for (var i = 0; i < _pages.length; i++)
                HeroMode(enabled: i == _tab, child: _pages[i]),
            ],
          ),
        ),
      ),
      bottomNavigationBar: MarketplaceNavigationBar(
        selectedIndex: _tab,
        onSelected: _select,
        badges: {3: unread},
      ),
    );
  }
}
