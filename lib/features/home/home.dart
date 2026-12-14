import 'package:admissions/features/applications/my_applications_page.dart';
import 'package:admissions/features/authentication/authentication_screen.dart';
import 'package:admissions/business/authentication.dart';
import 'package:admissions/domain/models/user.dart';
import 'package:admissions/main.dart';
import 'package:admissions/utils/navigation.dart';
import 'package:admissions/features/programs/programs.dart';
import 'package:admissions/features/users/other_applicants.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:admissions/utils/widgets.dart';
import 'package:flutter/material.dart';
import 'package:admissions/features/users/user_profile.dart';

import 'package:admissions/features/home/apply.dart';

class HomeScreen extends SignalConsumer {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authentication = context(authenticationProvider);
    final user = authentication.user();
    final programs = authentication.userPrograms();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admissions'),
        actions: [
          IconButton(
            tooltip: dark() ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: () => dark.set(!dark()),
            icon: Icon(
              dark() ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push(const UserProfileScreen()),
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () {
              authentication.logout();
              context.clearAndPush(const AuthenticationScreen());
            },
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _UserSummary(user: user, applicationCount: programs.length),
          const SizedBox(height: 16),
          _ActionTile(
            icon: Icons.add_circle_outline,
            title: 'Apply now',
            subtitle: 'Browse the catalogue and submit an application',
            // The main call to action carries a green hue of its own.
            accent: Colors.green,
            onTap: () => context.push(const ApplyScreen()),
          ),
          _ActionTile(
            icon: Icons.assignment_outlined,
            title: 'My applications',
            subtitle: programs.isEmpty
                ? 'You have not applied yet'
                : '${programs.length} application(s) submitted',
            onTap: () => context.push(const MyApplicationsPage()),
          ),
          _ActionTile(
            icon: Icons.menu_book_outlined,
            title: 'Programs and courses',
            subtitle: 'Manage the course catalogue',
            onTap: () => context.push(const ProgramsScreen()),
          ),
          _ActionTile(
            icon: Icons.people_outline,
            title: 'Other applicants',
            subtitle: 'See who else is applying',
            onTap: () => context.push(const OtherApplicantsScreen()),
          ),
        ],
      ),
    );
  }
}

class _UserSummary extends StatelessWidget {
  const _UserSummary({required this.user, required this.applicationCount});

  final User? user;
  final int applicationCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = user?.name.trim() ?? '';

    return Card(
      elevation: 0,
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              child: Text(
                initialsOf(name),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    name.isEmpty ? 'Applicant' : name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    user?.email ?? '',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                    ),
                  ),
                  Text(
                    '$applicationCount program(s) applied',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Tints the tile and its icon; tiles without one use the primary color.
  final MaterialColor? accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final Color accentColor;
    if (accent == null) {
      accentColor = scheme.primary;
    } else {
      // Tones that stay readable on the surface of the active brightness.
      accentColor = theme.brightness == Brightness.dark
          ? accent!.shade300
          : accent!.shade700;
    }

    return Card(
      elevation: 0,
      color: accent == null
          ? scheme.surfaceContainerHigh
          : Color.alphaBlend(
              accentColor.withValues(alpha: 0.10),
              scheme.surfaceContainerHigh,
            ),
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 8,
        ),
        leading: CircleAvatar(
          backgroundColor: accentColor.withValues(
            alpha: accent == null ? 0.12 : 0.18,
          ),
          foregroundColor: accentColor,
          child: Icon(icon),
        ),
        title: Text(title, style: theme.textTheme.titleMedium),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
