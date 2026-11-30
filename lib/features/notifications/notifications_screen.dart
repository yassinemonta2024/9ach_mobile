import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/listing/listing_detail_screen.dart';
import 'package:nineach/state/app_controller.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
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
      body: app.notifications.isEmpty
          ? const Center(child: Text('Aucune notification pour le moment.'))
          : ListView.separated(
              itemCount: app.notifications.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final notification = app.notifications[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: notification.read
                        ? Theme.of(context).colorScheme.surfaceContainerHighest
                        : AppColors.field,
                    child: Icon(
                      notification.listingId == null
                          ? Icons.notifications_outlined
                          : Icons.handshake_outlined,
                    ),
                  ),
                  title: Text(notification.title),
                  subtitle: Text(notification.body),
                  onTap: notification.listingId == null
                      ? null
                      : () {
                          final listing = app.listingById(
                            notification.listingId!,
                          );
                          if (listing != null) {
                            go(context, ListingDetailScreen(item: listing));
                          }
                        },
                );
              },
            ),
    );
  }
}
