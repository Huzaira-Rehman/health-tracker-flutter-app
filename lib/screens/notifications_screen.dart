import 'package:flutter/material.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/app_themes.dart';

class NotificationsScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onOpenWater;
  final VoidCallback onOpenMedicine;
  final VoidCallback onOpenSteps;
  final VoidCallback onOpenSleep;
  final VoidCallback onOpenWorkouts;

  const NotificationsScreen({
    super.key,
    required this.onBack,
    required this.onOpenWater,
    required this.onOpenMedicine,
    required this.onOpenSteps,
    required this.onOpenSleep,
    required this.onOpenWorkouts,
  });

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get grey => AppColors.dynamicMuted(const Color(0xFF84909D));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF7F8FA));
  static Color get peach => AppColors.dynamicPeach(const Color(0xFFFFF1EB));

  bool showUnreadOnly = false;

  @override
  void initState() {
    super.initState();
    // Ensure listeners are active and sync any delivered/due local reminders.
    HealthRepository.instance.ensureBound();
    HealthRepository.instance.syncDeviceNotifications();
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'water':
        return Icons.water_drop_outlined;
      case 'medicine':
        return Icons.medication_outlined;
      case 'sleep':
        return Icons.nightlight_round;
      case 'workout':
        return Icons.fitness_center_rounded;
      default:
        return Icons.directions_walk_rounded;
    }
  }

  List<_HealthNotification> get notifications {
    final sorted = List.of(HealthRepository.instance.notifications)
      ..sort((a, b) {
        final cmp = b.createdAt.compareTo(a.createdAt);
        if (cmp != 0) return cmp;
        return b.id.compareTo(a.id);
      });
    return sorted
        .map(
          (n) => _HealthNotification(
            id: n.id,
            title: n.title,
            message: n.message,
            time: _formatTimestamp(n.createdAt),
            icon: _iconForType(n.type),
            type: n.type,
            unread: n.unread,
          ),
        )
        .toList();
  }

  String _formatTimestamp(DateTime createdAt) {
    if (createdAt.millisecondsSinceEpoch <= 0) {
      return 'Date unavailable';
    }
    final dateTime = HealthDateUtils.formatNotificationDateTime(createdAt);
    final relative = HealthDateUtils.formatRelativeTime(createdAt);
    return '$dateTime · $relative';
  }

  int get unreadCount =>
      notifications.where((item) => item.unread).length;

  List<_HealthNotification> get visibleNotifications {
    if (showUnreadOnly) {
      return notifications.where((item) => item.unread).toList();
    }
    return notifications;
  }

  Future<void> markAllAsRead() async {
    if (unreadCount == 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications are already read.'),
          backgroundColor: orange,
        ),
      );
      return;
    }
    try {
      await HealthRepository.instance.markAllNotificationsRead();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications marked as read.'),
          backgroundColor: orange,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorMessages.fromFirestore(error)),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> markAsRead(_HealthNotification item) async {
    if (!item.unread) return;
    try {
      await HealthRepository.instance.markNotificationRead(item.id);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorMessages.fromFirestore(error)),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<bool> _confirmDeleteNotification(_HealthNotification item) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.dynamicCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Delete notification?',
            style: TextStyle(
              color: dark,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Remove "${item.title}" from your notifications?',
            style: TextStyle(
              color: grey,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                'Cancel',
                style: TextStyle(color: dark),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Delete',
                style: TextStyle(
                  color: orange,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );
    return result == true;
  }

  Future<void> deleteNotification(
    _HealthNotification item, {
    bool alreadyConfirmed = false,
  }) async {
    if (!alreadyConfirmed) {
      final confirmed = await _confirmDeleteNotification(item);
      if (!confirmed || !mounted) return;
    }
    try {
      await HealthRepository.instance.deleteNotification(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification removed.'),
          backgroundColor: orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorMessages.fromFirestore(error)),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void clearAll() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.dynamicCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Clear notifications?',
            style: TextStyle(
              color: dark,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'This will remove all notifications from the list.',
            style: TextStyle(
              color: grey,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancel',
                style: TextStyle(color: dark),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                try {
                  await HealthRepository.instance.clearAllNotifications();
                } catch (error) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ErrorMessages.fromFirestore(error)),
                      backgroundColor: Colors.red.shade700,
                    ),
                  );
                }
              },
              child: const Text(
                'Clear all',
                style: TextStyle(
                  color: orange,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void openNotification(_HealthNotification item) {
    markAsRead(item);

    switch (item.type) {
      case 'water':
        widget.onOpenWater();
        break;
      case 'medicine':
        widget.onOpenMedicine();
        break;
      case 'steps':
        widget.onOpenSteps();
        break;
      case 'sleep':
        widget.onOpenSleep();
        break;
      case 'workout':
        widget.onOpenWorkouts();
        break;
    }
  }

  Widget header() {
    return Row(
      children: [
        InkWell(
          onTap: widget.onBack,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: AppColors.dynamicCard,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.chevron_left_rounded,
              color: dark,
              size: 23,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'STAY IN THE LOOP',
                style: TextStyle(
                  color: grey,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Notifications',
                style: TextStyle(
                  color: dark,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        PopupMenuButton<String>(
          color: AppColors.dynamicCard,
          icon: Icon(
            Icons.more_vert_rounded,
            color: dark,
          ),
          onSelected: (value) {
            if (value == 'read') {
              markAllAsRead();
            } else if (value == 'clear') {
              clearAll();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'read',
              child: Text(
                'Mark all as read',
                style: TextStyle(color: dark),
              ),
            ),
            PopupMenuItem(
              value: 'clear',
              child: Text(
                'Clear all',
                style: TextStyle(color: dark),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget summaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: peach,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFFFE8DD),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.dynamicCard,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.notifications_active_outlined,
              color: orange,
              size: 23,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unreadCount == 0
                      ? "You're all caught up!"
                      : '$unreadCount unread notification${unreadCount == 1 ? '' : 's'}',
                  style: TextStyle(
                    color: dark,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Your daily health updates in one place.',
                  style: TextStyle(
                    color: grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget filterTabs() {
    return Row(
      children: [
        filterButton(
          label: 'All',
          selected: !showUnreadOnly,
          onTap: () {
            setState(() => showUnreadOnly = false);
          },
        ),
        const SizedBox(width: 9),
        filterButton(
          label: 'Unread ($unreadCount)',
          selected: showUnreadOnly,
          onTap: () {
            setState(() => showUnreadOnly = true);
          },
        ),
        const Spacer(),
        if (unreadCount > 0)
          TextButton(
            onPressed: markAllAsRead,
            child: const Text(
              'Mark all as read',
              style: TextStyle(
                color: orange,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }

  Widget filterButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: selected ? orange : AppColors.dynamicCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? orange
                : AppColors.dynamicDivider(const Color(0xFFE9ECEF)),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : grey,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget notificationTile(_HealthNotification item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey(item.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 22),
          decoration: BoxDecoration(
            color: const Color(0xFFFFE4DD),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.delete_outline_rounded,
            color: orange,
            size: 25,
          ),
        ),
        confirmDismiss: (_) => _confirmDeleteNotification(item),
        onDismissed: (_) => deleteNotification(item, alreadyConfirmed: true),
        child: Material(
          color: item.unread
              ? AppColors.dynamicPeach(const Color(0xFFFFFAF7))
              : AppColors.dynamicCard,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: () => openNotification(item),
            borderRadius: BorderRadius.circular(15),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: item.unread
                      ? const Color(0xFFFFD8C4)
                      : AppColors.dynamicDivider(const Color(0xFFEEF0F2)),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: peach,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      item.icon,
                      color: orange,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: TextStyle(
                                  color: dark,
                                  fontSize: 12,
                                  fontWeight: item.unread
                                      ? FontWeight.w800
                                      : FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (item.unread)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: orange.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: orange,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Text(
                                      'Unread',
                                      style: TextStyle(
                                        color: orange,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Text(
                                'Read',
                                style: TextStyle(
                                  color: grey,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.message,
                          style: TextStyle(
                            color: grey,
                            fontSize: 11,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.time,
                                style: TextStyle(
                                  color: item.unread ? orange : grey,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => deleteNotification(item),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Tooltip(
                                  message: 'Delete notification',
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    color: grey,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget loadingState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              color: orange,
              strokeWidth: 2.5,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Loading notifications...',
            style: TextStyle(
              color: dark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget errorState(String errorMessage) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Column(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: Colors.red.shade700,
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            'Unable to load notifications',
            style: TextStyle(
              color: dark,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            errorMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: grey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: HealthRepository.instance.retryNotifications,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: orange,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 48,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.notifications_off_outlined,
            color: orange,
            size: 43,
          ),
          const SizedBox(height: 14),
          Text(
            showUnreadOnly
                ? 'No unread notifications'
                : 'No notifications',
            style: TextStyle(
              color: dark,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Your health updates will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: grey,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HealthRepository.instance,
      builder: (context, _) {
        final repo = HealthRepository.instance;
        final items = visibleNotifications;
        final isLoading = repo.notificationsLoading && notifications.isEmpty;
        final error = repo.notificationsError;

        return ColoredBox(
          color: background,
          child: SafeArea(
            top: false,
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 25),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      header(),
                      const SizedBox(height: 20),
                      summaryCard(),
                      const SizedBox(height: 20),
                      filterTabs(),
                      const SizedBox(height: 14),
                      if (isLoading)
                        loadingState()
                      else if (error != null && notifications.isEmpty)
                        errorState(error)
                      else if (items.isEmpty)
                        emptyState()
                      else
                        ...items.map(notificationTile),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HealthNotification {
  final String id;
  final String title;
  final String message;
  final String time;
  final IconData icon;
  final String type;
  bool unread;

  _HealthNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.icon,
    required this.type,
    required this.unread,
  });
}
