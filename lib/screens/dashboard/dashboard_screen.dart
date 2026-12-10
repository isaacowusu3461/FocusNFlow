
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/feature_placeholder.dart';
import '../groups/groups_screen.dart';
import '../profile/profile_screen.dart';
import '../rooms/rooms_screen.dart';
import 'home_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() =>
      _DashboardScreenState();
}

class _DashboardScreenState
    extends ConsumerState<DashboardScreen> {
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

  void _navigate(int index) {
    setState(() {
      _selectedIndex = index;
    });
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
          SnackBar(
            content: Text(AuthService.errorMessage(error)),
          ),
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
          content: const Text(
            'Are you sure you want to sign out?',
          ),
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
          SnackBar(
            content: Text(AuthService.errorMessage(error)),
          ),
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
                subtitle: const Text(
                  'Manage focused study time',
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _navigate(4);
                },
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome),
                title: const Text('AI Study Planner'),
                subtitle: const Text(
                  'Build a personalized study schedule',
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _navigate(5);
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('My Profile'),
                subtitle: const Text(
                  'Manage courses and preferences',
                ),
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

  void _showNotifications() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.notifications_none,
                  size: 48,
                ),
                SizedBox(height: 16),
                Text(
                  'Notifications',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Notifications will be available '
                  'after messaging integration.',
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildApplication(AppUser user) {
    final pages = [
      HomeScreen(
        user: user,
        onNavigate: _navigate,
      ),

      const RoomsScreen(),

      // Course-based study group discovery.
      const GroupsScreen(),

      const FeaturePlaceholder(
        title: 'Study Calendar',
        description: 'Schedule study sessions and '
            'manage your academic commitments.',
        icon: Icons.calendar_month_outlined,
      ),
      const FeaturePlaceholder(
        title: 'Focus Timer',
        description: 'Start individual or shared '
            'focus sessions with your study group.',
        icon: Icons.timer_outlined,
      ),
      const FeaturePlaceholder(
        title: 'AI Study Planner',
        description: 'Generate personalized study schedules '
            'based on deadlines and availability.',
        icon: Icons.auto_awesome,
      ),
      ProfileScreen(
        key: ValueKey(user.uid),
        user: user,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: _showNotifications,
            icon: const Icon(
              Icons.notifications_outlined,
            ),
          ),
          IconButton(
            tooltip: 'My Profile',
            onPressed: () => _navigate(6),
            icon: const Icon(
              Icons.account_circle_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _isLoggingOut ? null : _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex:
            _selectedIndex >= 4 ? 4 : _selectedIndex,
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
          NavigationDestination(
            icon: Icon(Icons.menu),
            label: 'More',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);

    return profile.when(
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      ),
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
                const Icon(
                  Icons.error_outline,
                  size: 48,
                ),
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
                      onPressed: _isRecovering
                          ? null
                          : _recoverProfile,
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
