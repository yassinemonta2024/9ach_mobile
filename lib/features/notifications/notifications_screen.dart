import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/features/activity/activity_screen.dart';
import 'package:nineach/features/favorites/favorites_screen.dart';
import 'package:nineach/features/listings/listing_detail_screen.dart';
import 'package:nineach/features/messages/chat_screen.dart';
import 'package:nineach/features/profile/profile_screen.dart';
import 'package:nineach/features/offers/received_offers_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/state/app_controller.dart';

/// New offers, answers to my offers and unread messages – all live.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final notifications = app.notifications;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: app.markNotificationsRead,
            child: const Text('Tout lire'),
          ),
        ],
      ),
      body: notifications.isEmpty
          ? const Center(child: Text('Aucune notification pour le moment.'))
          : ListView.separated(
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final notification = notifications[index];
                final isNew = notification.createdAt.isAfter(
                  app.notificationsSeenAt,
                );
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isNew
                        ? AppColors.accentSoft
                        : AppColors.field,
                    child: Icon(_iconFor(notification.kind)),
                  ),
                  title: Text(
                    notification.title,
                    style: TextStyle(
                      fontWeight: isNew ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    notification.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    compactTimestamp(notification.createdAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  onTap: () => go(context, _pageFor(app, notification)),
                );
              },
            ),
    );
  }

  static IconData _iconFor(NotificationKind kind) => switch (kind) {
    NotificationKind.offerReceived => Icons.handshake_outlined,
    NotificationKind.offerAnswered => Icons.task_alt_rounded,
    NotificationKind.message => Icons.chat_bubble_outline_rounded,
    NotificationKind.priceDrop => Icons.trending_down_rounded,
    NotificationKind.reviewReceived => Icons.star_outline_rounded,
  };

  static Widget _pageFor(AppController app, AppNotification notification) {
    final thread = notification.thread;
    final listing = notification.listingId == null
        ? null
        : app.listingById(notification.listingId!);
    return switch (notification.kind) {
      NotificationKind.offerReceived => const ReceivedOffersScreen(),
      NotificationKind.offerAnswered => const ActivityScreen(),
      NotificationKind.message => ChatScreen(
        listing: thread!.listing,
        otherUser: thread.otherUser,
      ),
      NotificationKind.priceDrop when listing != null => ListingDetailScreen(
        item: listing,
      ),
      NotificationKind.priceDrop => const FavoritesScreen(),
      NotificationKind.reviewReceived => const ProfileScreen(),
    };
  }
}
