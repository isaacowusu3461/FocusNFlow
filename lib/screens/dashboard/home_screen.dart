import '../../widgets/campus_announcement_banner.dart';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../widgets/dashboard_action_card.dart';

class HomeScreen extends StatelessWidget {
  final AppUser user;
  final ValueChanged<int> onNavigate;

  const HomeScreen({super.key, required this.user, required this.onNavigate});

  String get greeting {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return 'Good morning';
    }

    if (hour < 18) {
      return 'Good afternoon';
    }

    return 'Good evening';
  }

  String get firstName {
    final name = user.displayName.trim();

    if (name.isEmpty) {
      return 'Student';
    }

    return name.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const PageStorageKey('home_scroll'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$greeting, $firstName!',
            style: const TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Ready to make today productive?',
            style: TextStyle(color: Color(0xFF64748B), fontSize: 15),
          ),
          const SizedBox(height: 24),

          // Live announcement from Firebase Remote Config.
          const CampusAnnouncementBanner(),

          // Main dashboard banner.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2563EB), Color(0xFF4338CA)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_awesome, color: Colors.white, size: 32),
                const SizedBox(height: 16),
                const Text(
                  'Study smarter, not harder.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Organize your assignments and build '
                  'a personalized study schedule.',
                  style: TextStyle(color: Color(0xFFE0E7FF), fontSize: 14),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () => onNavigate(5),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF2563EB),
                  ),
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Open AI Planner'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),
          const Text(
            'Your Overview',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          Card(
            elevation: 0,
            color: Colors.white,
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.menu_book_outlined),
              ),
              title: const Text('Enrolled Courses'),
              subtitle: Text(
                user.courses.isEmpty
                    ? 'Add your courses to get started'
                    : '${user.courses.length} courses added',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onNavigate(6),
            ),
          ),

          const SizedBox(height: 24),
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 800 ? 4 : 2;

              final width =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: DashboardActionCard(
                      title: 'Study Rooms',
                      description: 'Find available campus spaces',
                      icon: Icons.meeting_room_outlined,
                      color: const Color(0xFF2563EB),
                      onTap: () => onNavigate(1),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: DashboardActionCard(
                      title: 'Study Groups',
                      description: 'Connect with your classmates',
                      icon: Icons.groups_outlined,
                      color: const Color(0xFF7C3AED),
                      onTap: () => onNavigate(2),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: DashboardActionCard(
                      title: 'Calendar',
                      description: 'Manage your study sessions',
                      icon: Icons.calendar_month_outlined,
                      color: const Color(0xFF059669),
                      onTap: () => onNavigate(3),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: DashboardActionCard(
                      title: 'Focus Timer',
                      description: 'Stay focused while studying',
                      icon: Icons.timer_outlined,
                      color: const Color(0xFFEA580C),
                      onTap: () => onNavigate(4),
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 24),
          const Text(
            'My Courses',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          if (user.courses.isEmpty)
            Card(
              elevation: 0,
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(Icons.school_outlined, size: 40),
                    const SizedBox(height: 12),
                    const Text(
                      'No courses added yet',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Add your courses to personalize '
                      'your study experience.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => onNavigate(6),
                      child: const Text('Add Courses'),
                    ),
                  ],
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: user.courses.map((course) {
                return Chip(
                  avatar: const Icon(Icons.menu_book_outlined, size: 18),
                  label: Text(course),
                );
              }).toList(),
            ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
