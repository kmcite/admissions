import 'package:admissions/business/authentication.dart';
import 'package:admissions/business/config.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:admissions/utils/widgets.dart';
import 'package:flutter/material.dart';

class OtherApplicantsScreen extends SignalConsumer {
  const OtherApplicantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final config = context(configurationProvider);
    final authentication = context(authenticationProvider);
    final applicants = config.applicants();
    final current = authentication.user();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Applicants')),
      body: applicants.isEmpty
          ? const EmptyState(
              icon: Icons.people_outline,
              message: 'No applicants have registered yet.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: applicants.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final applicant = applicants[index];
                final isCurrentUser = applicant.id == current?.id;
                return Card(
                  elevation: 0,
                  color: theme.colorScheme.surfaceContainerHigh,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: theme.colorScheme.onPrimaryContainer,
                      child: Text(initialsOf(applicant.name)),
                    ),
                    title: Text(
                      applicant.name.isEmpty
                          ? applicant.email
                          : applicant.name,
                    ),
                    subtitle: Text(
                      '${applicant.programIds.length} application(s)',
                    ),
                    trailing: isCurrentUser
                        ? Chip(
                            label: const Text('You'),
                            visualDensity: VisualDensity.compact,
                            side: BorderSide.none,
                            backgroundColor:
                                theme.colorScheme.secondaryContainer,
                          )
                        : null,
                  ),
                );
              },
            ),
    );
  }
}
