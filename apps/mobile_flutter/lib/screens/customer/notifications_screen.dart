import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:gifts_and_more/widgets/curved_header.dart';

enum _NotificationType { order, promo, system }

class _NotificationItem {
  final String id;
  final _NotificationType type;
  final String title;
  final String message;
  final String time;
  final bool read;

  const _NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.time,
    required this.read,
  });
}

const List<_NotificationItem> _mockNotifications = [
  _NotificationItem(
    id: '1',
    type: _NotificationType.order,
    title: 'Order Delivered',
    message: 'Your order #1023 has been delivered successfully. Enjoy!',
    time: '2 hours ago',
    read: false,
  ),
  _NotificationItem(
    id: '2',
    type: _NotificationType.promo,
    title: "Valentine's Special",
    message: 'Get 20% off all romantic gift sets. Limited time offer!',
    time: '1 day ago',
    read: true,
  ),
  _NotificationItem(
    id: '3',
    type: _NotificationType.system,
    title: 'Welcome!',
    message: 'Thanks for joining Gifts & More. Start exploring our curations.',
    time: '3 days ago',
    read: true,
  ),
  _NotificationItem(
    id: '4',
    type: _NotificationType.order,
    title: 'Order Shipped',
    message: 'Order #1023 is on its way to you.',
    time: '4 days ago',
    read: true,
  ),
];

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  IconData _icon(_NotificationType type) {
    switch (type) {
      case _NotificationType.order:
        return Icons.inventory_2_outlined;
      case _NotificationType.promo:
        return Icons.favorite_outline;
      case _NotificationType.system:
        return Icons.notifications_active_outlined;
    }
  }

  Color _color(_NotificationType type) {
    switch (type) {
      case _NotificationType.order:
        return const Color(0xFF3B82F6);
      case _NotificationType.promo:
        return const Color(0xFFEC4899);
      case _NotificationType.system:
        return const Color(0xFFF59E0B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: Column(
        children: [
          CurvedHeader(
            radius: 32,
            padding: const EdgeInsets.fromLTRB(12, 10, 20, 22),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => context.pop(),
                ),
                const SizedBox(width: 4),
                Text(
                  'Notifications',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _mockNotifications.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.notifications_off_outlined,
                            size: 64, color: scheme.onSurfaceVariant),
                        const SizedBox(height: 12),
                        Text('No notifications yet',
                            style: TextStyle(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _mockNotifications.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final item = _mockNotifications[i];
                      final color = _color(item.type);
                      return Card(
                        color: item.read
                            ? scheme.surface
                            : scheme.surfaceContainerHighest,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: color.withValues(alpha: 0.14),
                                child: Icon(_icon(item.type), color: color),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.title,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              fontWeight: item.read
                                                  ? FontWeight.normal
                                                  : FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          item.time,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                  color:
                                                      scheme.onSurfaceVariant),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.message,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                              color: scheme.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                              if (!item.read) ...[
                                const SizedBox(width: 8),
                                Container(
                                  width: 10,
                                  height: 10,
                                  margin: const EdgeInsets.only(top: 6),
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
