import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/features/favorites/favorites_screen.dart';
import 'package:nineach/features/home/home_screen.dart';
import 'package:nineach/features/messages/messages_screen.dart';
import 'package:nineach/features/profile/profile_screen.dart';
import 'package:nineach/features/search/search_screen.dart';
import 'package:nineach/features/sell/create_listing_screen.dart';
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

  late final List<Widget> _pages = [
    HomeScreen(onSearch: () => go(context, const SearchScreen())),
    const FavoritesScreen(),
    const CreateListingScreen(),
    const MessagesScreen(),
    const ProfileScreen(),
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
    final app = context.watch<AppController>();
    final unread = app.conversations.fold<int>(
      0,
      (sum, c) => sum + app.unreadIn(c.id),
    );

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
