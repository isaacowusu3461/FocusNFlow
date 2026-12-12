import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_provider.dart';
import '../../providers/notification_lifecycle_provider.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  bool _isLoading = true;
  bool _isUpdating = false;
  bool _hasPermission = false;
  bool _isRegistered = false;
  bool _notificationsEnabled = false;
  bool _campusAnnouncementsEnabled = false;
  bool _isSupported = false;

  String? _error;
  String? _userId;

  bool get _isBusy => _isLoading || _isUpdating;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadSettings();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && !_isBusy) {
      _loadSettings();
    }
  }

  bool _isCurrentUser() {
    return mounted &&
        _userId != null &&
        ref.read(authServiceProvider).currentUser?.uid == _userId;
  }

  void _showMessage(String message) {
    if (!_isCurrentUser()) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Read the current device registration and saved preferences.
  Future<void> _loadSettings() async {
    if (!mounted || _isUpdating) {
      return;
    }

    final user = ref.read(authServiceProvider).currentUser;

    if (user == null) {
      setState(() {
        _isLoading = false;
        _error = 'Please sign in to manage notifications.';
      });

      return;
    }

    if (_userId != null && _userId != user.uid) {
      return;
    }

    _userId = user.uid;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final lifecycle = ref.read(notificationLifecycleServiceProvider);

    try {
      await lifecycle.initialize();

      await lifecycle.activateUser(user.uid);

      final permission = await lifecycle.hasPermission();

      if (!_isCurrentUser()) {
        return;
      }

      setState(() {
        _isSupported = lifecycle.isSupported;
        _hasPermission = permission;
        _isRegistered = lifecycle.messagingService.isRegistered;
        _notificationsEnabled = lifecycle.notificationsEnabled;
        _campusAnnouncementsEnabled = lifecycle.campusAnnouncementsEnabled;
      });
    } catch (_) {
      if (_isCurrentUser()) {
        setState(() {
          _error =
              'Unable to load notification settings. '
              'Check your connection and try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refreshLocalState() async {
    final lifecycle = ref.read(notificationLifecycleServiceProvider);

    final permission = await lifecycle.hasPermission();

    if (!_isCurrentUser()) {
      return;
    }

    setState(() {
      _hasPermission = permission;
      _isRegistered = lifecycle.messagingService.isRegistered;
      _notificationsEnabled = lifecycle.notificationsEnabled;
      _campusAnnouncementsEnabled = lifecycle.campusAnnouncementsEnabled;
    });
  }

  Future<void> _toggleNotifications(bool enabled) async {
    if (_isBusy || !_isCurrentUser()) {
      return;
    }

    setState(() {
      _isUpdating = true;
      _error = null;
    });

    final lifecycle = ref.read(notificationLifecycleServiceProvider);

    try {
      if (enabled) {
        final registered = await lifecycle.enableNotifications();

        await _refreshLocalState();

        if (registered) {
          _showMessage('Push notifications enabled.');
        } else {
          _showMessage(
            'Notification permission or registration '
            'is unavailable. Check Android settings.',
          );
        }
      } else {
        await lifecycle.disableNotifications();

        await _refreshLocalState();

        _showMessage('Push notifications disabled.');
      }
    } catch (_) {
      if (_isCurrentUser()) {
        setState(() {
          _error =
              'Unable to update notification registration. '
              'Check your connection and try again.';
        });

        try {
          await _refreshLocalState();
        } catch (_) {
          // Preserve the error message if refreshing fails.
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  Future<void> _toggleCampusAnnouncements(bool enabled) async {
    if (_isBusy || !_isCurrentUser()) {
      return;
    }

    setState(() {
      _isUpdating = true;
      _error = null;
    });

    final lifecycle = ref.read(notificationLifecycleServiceProvider);

    try {
      final updated = await lifecycle.setCampusAnnouncementsEnabled(enabled);

      await _refreshLocalState();

      if (!updated) {
        _showMessage('Enable push notifications first.');

        return;
      }

      _showMessage(
        enabled
            ? 'Campus announcements enabled.'
            : 'Campus announcements disabled.',
      );
    } catch (_) {
      if (_isCurrentUser()) {
        setState(() {
          _error =
              'Unable to update campus announcements. '
              'Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2563EB),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.notifications_active_outlined,
            color: Colors.white,
            size: 36,
          ),
          SizedBox(height: 12),
          Text(
            'Stay Connected',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Manage how FocusNFlow delivers '
            'study activity notifications.',
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow({
    required String label,
    required String value,
    required bool successful,
    required Key valueKey,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Icon(
            successful ? Icons.check_circle_outline : Icons.info_outline,
            color: successful ? Colors.green.shade700 : Colors.orange.shade800,
            size: 18,
          ),
          const SizedBox(width: 6),
          Text(
            value,
            key: valueKey,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: successful
                  ? Colors.green.shade700
                  : Colors.orange.shade800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceStatus() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Device Status',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildStatusRow(
              label: 'Android permission',
              value: _hasPermission ? 'Granted' : 'Not granted',
              successful: _hasPermission,
              valueKey: const Key('notification_permission_status'),
            ),
            const Divider(),
            _buildStatusRow(
              label: 'Device registration',
              value: _isRegistered ? 'Registered' : 'Not registered',
              successful: _isRegistered,
              valueKey: const Key('device_registration_status'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreferences() {
    return Card(
      child: Column(
        children: [
          SwitchListTile(
            key: const Key('push_notifications_switch'),
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Push notifications'),
            subtitle: const Text(
              'Receive study session, message '
              'and resource alerts.',
            ),
            value: _notificationsEnabled,
            onChanged: _isBusy || !_isSupported ? null : _toggleNotifications,
          ),
          const Divider(height: 1),
          SwitchListTile(
            key: const Key('campus_announcements_switch'),
            secondary: const Icon(Icons.campaign_outlined),
            title: const Text('Campus announcements'),
            subtitle: const Text('Receive public campus updates.'),
            value: _campusAnnouncementsEnabled,
            onChanged:
                _isBusy ||
                    !_isSupported ||
                    !_notificationsEnabled ||
                    !_isRegistered ||
                    !_hasPermission
                ? null
                : _toggleCampusAnnouncements,
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionNotice() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notification permission required',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Allow FocusNFlow to send notifications '
              'through Android Settings > Apps > '
              'FocusNFlow > Notifications.',
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('request_notification_permission'),
              onPressed: _isBusy ? null : () => _toggleNotifications(true),
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('Enable Notifications'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _error!,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).asData?.value;

    if (user == null || (_userId != null && user.uid != _userId)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notification Settings')),
        body: const Center(
          child: Text('Please sign in to manage notifications.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Settings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildHeader(),
                const SizedBox(height: 16),

                if (_isUpdating) const LinearProgressIndicator(),

                if (_error != null) ...[
                  _buildError(),
                  const SizedBox(height: 16),
                ],

                if (!_isSupported)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Push notifications are currently '
                        'supported on Android devices.',
                      ),
                    ),
                  ),

                if (_isSupported) ...[
                  _buildDeviceStatus(),
                  const SizedBox(height: 12),
                  _buildPreferences(),

                  if (!_hasPermission ||
                      (_notificationsEnabled && !_isRegistered)) ...[
                    const SizedBox(height: 12),
                    _buildPermissionNotice(),
                  ],
                ],

                const SizedBox(height: 16),

                OutlinedButton.icon(
                  key: const Key('refresh_notification_settings'),
                  onPressed: _isBusy ? null : _loadSettings,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh Device Status'),
                ),

                const SizedBox(height: 20),

                const Text(
                  'In-app notifications remain available '
                  'even when push notifications are disabled.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }
}
