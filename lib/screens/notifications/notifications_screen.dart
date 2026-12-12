import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_notification.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_navigation_provider.dart';
import '../../services/notification_navigation_service.dart';
import '../../services/notification_router.dart';
import 'notification_settings_screen.dart';
import '../../providers/notification_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/notification_card.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final TextEditingController _searchController = TextEditingController();

  final Set<String> _processingIds = {};

  String _search = '';
  bool _unreadOnly = false;
  bool _isMarkingAll = false;
  bool _isNavigating = false;

  String? _screenUserId;

  bool _isCurrentUser() {
    return mounted &&
        _screenUserId != null &&
        ref.read(authServiceProvider).currentUser?.uid == _screenUserId;
  }

  bool _ownsNotification(AppNotification notification) {
    return _isCurrentUser() && notification.belongsTo(_screenUserId!);
  }

  AppNotificationType? _selectedType;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _clearFilters() {
    _searchController.clear();

    setState(() {
      _search = '';
      _unreadOnly = false;
      _selectedType = null;
    });
  }

  Future<void> _markAsRead(AppNotification notification) async {
    if (!_ownsNotification(notification) ||
        notification.isRead ||
        _processingIds.contains(notification.id) ||
        _isMarkingAll) {
      return;
    }

    setState(() {
      _processingIds.add(notification.id);
    });

    try {
      await ref.read(notificationServiceProvider).markAsRead(notification.id);
    } catch (error) {
      _showMessage(NotificationService.errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _processingIds.remove(notification.id);
        });
      }
    }
  }

  Future<void> _markAllAsRead() async {
    if (!_isCurrentUser() || _isMarkingAll || _processingIds.isNotEmpty) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Mark All as Read'),
          content: const Text(
            'Do you want to mark all your unread '
            'notifications as read?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Mark All as Read'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !_isCurrentUser()) {
      return;
    }

    setState(() {
      _isMarkingAll = true;
    });

    try {
      final count = await ref.read(notificationServiceProvider).markAllAsRead();

      _showMessage(
        count == 0
            ? 'You have no unread notifications.'
            : '$count notifications marked as read.',
      );
    } catch (error) {
      _showMessage(NotificationService.errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _isMarkingAll = false;
        });
      }
    }
  }

  void _openSettings() {
    if (!_isCurrentUser()) return;

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const NotificationSettingsScreen(),
      ),
    );
  }

  Future<void> _navigateToNotification(AppNotification notification) async {
    if (_isNavigating || !_ownsNotification(notification)) {
      return;
    }

    setState(() {
      _isNavigating = true;
    });

    try {
      final destination = await ref
          .read(notificationNavigationServiceProvider)
          .resolveNotification(
            notification.id,
            expectedRecipientId: _screenUserId!,
          );

      if (!mounted || !_ownsNotification(notification)) return;

      final screen = NotificationRouter.screenForDestination(destination);

      if (screen == null) {
        _showMessage('This notification destination is unavailable.');
        return;
      }

      await Navigator.of(context)
          .push<void>(MaterialPageRoute<void>(builder: (_) => screen));
    } catch (error) {
      if (_isCurrentUser()) {
        _showMessage(NotificationNavigationService.errorMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isNavigating = false;
        });
      }
    }
  }

  Future<void> _openNotification(AppNotification notification) async {
    if (_isNavigating || !_ownsNotification(notification)) {
      return;
    }

    await _markAsRead(notification);

    if (!mounted || !_ownsNotification(notification)) return;

    // Preserve notification details and offer secure
    // navigation to the related application feature.
    final shouldNavigate = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  NotificationCard.iconForType(notification.type),
                  color: NotificationCard.colorForType(notification.type),
                  size: 40,
                ),
                const SizedBox(height: 16),
                Text(
                  notification.typeLabel,
                  style: Theme.of(sheetContext).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  notification.title,
                  style: Theme.of(sheetContext).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(notification.body),
                if (notification.groupName.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Study group: ${notification.groupName}'),
                ],
                const SizedBox(height: 12),
                Text(
                  NotificationCard.formatTimestamp(notification.createdAt),
                  style: Theme.of(sheetContext).textTheme.bodySmall,
                ),
                const SizedBox(height: 24),
                if (notification.canNavigate) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('open_notification_destination'),
                      onPressed: () {
                        Navigator.pop(sheetContext, true);
                      },
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Open Related Activity'),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(sheetContext, false);
                    },
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (shouldNavigate == true && _ownsNotification(notification)) {
      await _navigateToNotification(notification);
    }
  }

  Widget _buildSummary(int? unreadCount) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.notifications_active_outlined,
            color: theme.colorScheme.onPrimary,
            size: 32,
          ),
          const SizedBox(height: 12),
          Text(
            'Stay Connected',
            style: TextStyle(
              color: theme.colorScheme.onPrimary,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Keep track of study sessions, group messages '
            'and shared resources.',
            style: TextStyle(color: theme.colorScheme.onPrimary),
          ),
          const SizedBox(height: 18),
          Text(
            unreadCount == null
                ? 'Checking unread notifications...'
                : '$unreadCount unread notifications',
            key: const Key('unread_notification_summary'),
            style: TextStyle(
              color: theme.colorScheme.onPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment<bool>(
              value: false,
              label: Text('All'),
              icon: Icon(Icons.notifications_outlined),
            ),
            ButtonSegment<bool>(
              value: true,
              label: Text('Unread'),
              icon: Icon(Icons.mark_email_unread_outlined),
            ),
          ],
          selected: {_unreadOnly},
          onSelectionChanged: (selection) {
            setState(() {
              _unreadOnly = selection.first;
            });
          },
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('notification_search'),
          controller: _searchController,
          decoration: InputDecoration(
            labelText: 'Search notifications',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _search.isNotEmpty
                ? IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();

                      setState(() {
                        _search = '';
                      });
                    },
                    icon: const Icon(Icons.close),
                  )
                : null,
          ),
          onChanged: (value) {
            setState(() {
              _search = value;
            });
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<AppNotificationType?>(
          key: ValueKey(_selectedType),
          initialValue: _selectedType,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Notification category',
            prefixIcon: Icon(Icons.filter_list),
          ),
          items: const [
            DropdownMenuItem(value: null, child: Text('All categories')),
            DropdownMenuItem(
              value: AppNotificationType.sessionInvitation,
              child: Text('Session Invitations'),
            ),
            DropdownMenuItem(
              value: AppNotificationType.sessionRevised,
              child: Text('Session Revisions'),
            ),
            DropdownMenuItem(
              value: AppNotificationType.sessionCancelled,
              child: Text('Session Cancellations'),
            ),
            DropdownMenuItem(
              value: AppNotificationType.groupMessage,
              child: Text('Group Messages'),
            ),
            DropdownMenuItem(
              value: AppNotificationType.resourceShared,
              child: Text('Shared Resources'),
            ),
            DropdownMenuItem(
              value: AppNotificationType.campusAnnouncement,
              child: Text('Campus Announcements'),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _selectedType = value;
            });
          },
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _clearFilters,
            child: const Text('Clear Filters'),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(bool hasNotifications) {
    final String title;
    final String description;

    if (!hasNotifications) {
      title = 'No Notifications Yet';
      description = 'New study activity will appear here.';
    } else if (_unreadOnly && _search.isEmpty && _selectedType == null) {
      title = 'You Are All Caught Up';
      description = 'There are no unread notifications in this list.';
    } else {
      title = 'No Matching Notifications';
      description = 'Try changing your search or filters.';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          Icon(
            Icons.notifications_none,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(description, textAlign: TextAlign.center),
          if (hasNotifications)
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Clear Filters'),
            ),
        ],
      ),
    );
  }

  Widget _buildNotifications(
    List<AppNotification> notifications,
    int? unreadCount,
  ) {
    final filtered = NotificationService.filterNotifications(
      notifications,
      unreadOnly: _unreadOnly,
      type: _selectedType,
      search: _search,
    );

    return RefreshIndicator(
      onRefresh: () {
        ref.invalidate(unreadNotificationCountProvider);

        return ref.refresh(notificationsProvider.future);
      },
      child: ListView(
        key: const Key('notifications_scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildSummary(unreadCount),
          const SizedBox(height: 20),
          _buildFilters(),
          const SizedBox(height: 8),
          Text(
            '${filtered.length} notifications',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            _buildEmptyState(notifications.isNotEmpty)
          else
            ...filtered.map(
              (notification) => NotificationCard(
                notification: notification,
                onTap: () {
                  _openNotification(notification);
                },
                onMarkAsRead:
                    _isMarkingAll || _processingIds.contains(notification.id)
                    ? null
                    : () {
                        _markAsRead(notification);
                      },
              ),
            ),
          if (notifications.length >= NotificationService.notificationLimit)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Showing the latest 100 notifications.',
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).asData?.value;

    _screenUserId ??= user?.uid;

    if (user == null || user.uid != _screenUserId) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: const Center(
          child: Text('Please sign in to view your notifications.'),
        ),
      );
    }

    final notificationsState = ref.watch(notificationsProvider);

    final unreadState = ref.watch(unreadNotificationCountProvider);

    final unreadCount = unreadState.asData?.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            key: const Key('notification_settings_button'),
            tooltip: 'Notification Settings',
            onPressed: _isNavigating ? null : _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          if (_isMarkingAll)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              key: const Key('mark_all_notifications_read'),
              tooltip: 'Mark all as read',
              onPressed:
                  unreadCount != null &&
                      unreadCount > 0 &&
                      _processingIds.isEmpty
                  ? _markAllAsRead
                  : null,
              icon: const Icon(Icons.done_all),
            ),
        ],
      ),
      body: notificationsState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'Unable to Load Notifications',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    NotificationService.errorMessage(error),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      ref.invalidate(notificationsProvider);
                      ref.invalidate(unreadNotificationCountProvider);
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (notifications) {
          final ownedNotifications = notifications
              .where((notification) => notification.belongsTo(user.uid))
              .toList();

          return _buildNotifications(ownedNotifications, unreadCount);
        },
      ),
    );
  }
}
