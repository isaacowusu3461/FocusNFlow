import '../../services/crashlytics_service.dart';
import '../diagnostics/crashlytics_test_screen.dart';
import '../../providers/remote_config_provider.dart';
import '../../providers/analytics_provider.dart';

import 'dart:async';

import '../optimization/graduate_optimizer_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/notification_badge.dart';
import '../calendar/calendar_screen.dart';
import '../groups/groups_screen.dart';
import '../notifications/notifications_screen.dart';
import '../planner/ai_planner_screen.dart';
import '../profile/profile_screen.dart';
import '../rooms/rooms_screen.dart';
import '../timer/focus_timer_screen.dart';
import 'home_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedIndex = 0;

  bool _isRecovering = false;
  bool _isLoggingOut = false;

  static const _titles = [
    'FocusNFlow',
    'Study Rooms',
    'Study Groups',
    'Study Calendar',
    'Focus Timer',
    'AI Study Planner',
    'My Profile',
  ];

  bool _dashboardAnalyticsRecorded = false;

  void _navigate(int index) {
    if (_selectedIndex == index) return;

    setState(() {
      _selectedIndex = index;
    });

    final analytics = ref.read(analyticsServiceProvider);

    switch (index) {
      case 0:
        unawaited(analytics.dashboardViewed());
        break;
      case 1:
        unawaited(analytics.studyRoomsViewed());
        break;
      case 2:
        unawaited(analytics.studyGroupsViewed());
        break;
      case 5:
        if (ref.read(appConfigProvider).aiPlannerEnabled) {
          unawaited(analytics.aiPlannerViewed());
        }
        break;
    }
  }

  Future<void> _recoverProfile() async {
    if (_isRecovering) return;

    final authService = ref.read(authServiceProvider);
    final user = authService.currentUser;

    if (user == null) return;

    setState(() {
      _isRecovering = true;
    });

    try {
      await authService.ensureUserProfile(user);

      if (mounted) {
        ref.invalidate(userProfileProvider);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AuthService.errorMessage(error))),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRecovering = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Sign Out'),
          content: const Text('Are you sure you want to sign out?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await ref.read(authServiceProvider).logout();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AuthService.errorMessage(error))),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  void _showMoreMenu() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('Focus Timer'),
                subtitle: const Text('Manage focused study time'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _navigate(4);
                },
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome),
                title: const Text('AI Study Planner'),
                subtitle: const Text('Build a personalized study schedule'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _navigate(5);
                },
              ),

              if (CrashlyticsService.testCrashEnabled)
                ListTile(
                  leading: const Icon(Icons.monitor_heart_outlined),
                  title: const Text('Crashlytics Diagnostics'),
                  subtitle: const Text('Controlled error reporting tests'),
                  onTap: () {
                    Navigator.pop(sheetContext);

                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CrashlyticsTestScreen(),
                      ),
                    );
                  },
                ),
              ListTile(
                leading: const Icon(Icons.analytics_outlined),
                title: const Text('Graduate Study Optimizer'),
                subtitle: const Text(
                  'Optimize schedules and compare research results',
                ),
                onTap: () {
                  if (ref.read(appConfigProvider).graduateOptimizerEnabled) {
                    unawaited(
                      ref
                          .read(analyticsServiceProvider)
                          .graduateOptimizerViewed(),
                    );
                  }

                  Navigator.of(sheetContext).pop();

                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const GraduateOptimizerScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('My Profile'),
                subtitle: const Text('Manage courses and preferences'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _navigate(6);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  // Open the notification center instead of the old placeholder.
  void _showNotifications() {
    if (_isLoggingOut) return;

    unawaited(ref.read(analyticsServiceProvider).notificationCenterViewed());

    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
    );
  }

  Widget _buildApplication(AppUser user) {
    // Record the initial authenticated dashboard only once.
    if (!_dashboardAnalyticsRecorded) {
      _dashboardAnalyticsRecorded = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        unawaited(ref.read(analyticsServiceProvider).dashboardViewed());
      });
    }

    // Listen for unread notifications so the badge updates
    // automatically whenever a notification is received or read.
    final unreadCount =
        ref.watch(unreadNotificationCountProvider).asData?.value ?? 0;

    final pages = [
      HomeScreen(user: user, onNavigate: _navigate),

      const RoomsScreen(),

      // Course-based study group discovery.
      const GroupsScreen(),

      // Real-time study sessions from the student's groups.
      const CalendarScreen(),

      // Individual and shared focus sessions.
      const FocusTimerScreen(),

      // Personalized AI study planning and assignment management.
      // The user-specific key resets the screen when accounts change.
      AIPlannerScreen(key: ValueKey('planner_${user.uid}')),

      ProfileScreen(key: ValueKey(user.uid), user: user),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          // Display the current unread notification count.
          NotificationBadge(
            unreadCount: unreadCount,
            onPressed: _showNotifications,
          ),
          IconButton(
            tooltip: 'My Profile',
            onPressed: () => _navigate(6),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _isLoggingOut ? null : _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: IndexedStack(index: _selectedIndex, children: pages),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex >= 4 ? 4 : _selectedIndex,
        onDestinationSelected: (index) {
          if (index == 4) {
            _showMoreMenu();
          } else {
            _navigate(index);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            selectedIcon: Icon(Icons.meeting_room),
            label: 'Rooms',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Groups',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Calendar',
          ),
          NavigationDestination(icon: Icon(Icons.menu), label: 'More'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);

    return profile.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(
          title: const Text('FocusNFlow'),
          actions: [
            IconButton(
              tooltip: 'Logout',
              onPressed: _logout,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 16),
                Text(
                  AuthService.errorMessage(error),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    ref.invalidate(userProfileProvider);
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (user) {
        if (user == null) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('FocusNFlow'),
              actions: [
                IconButton(
                  tooltip: 'Logout',
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Your account is ready, but your '
                      'profile setup is incomplete.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _isRecovering ? null : _recoverProfile,
                      child: Text(
                        _isRecovering
                            ? 'Setting up...'
                            : 'Complete Profile Setup',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return _buildApplication(user);
      },
    );
  }
}
