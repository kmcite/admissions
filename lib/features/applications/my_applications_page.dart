import 'package:admissions/business/authentication.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:admissions/utils/widgets.dart';
import 'package:flutter/material.dart';

class MyApplicationsPage extends SignalConsumer {
  const MyApplicationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authentication = context(authenticationProvider);
    final programs = authentication.userPrograms();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My applications')),
      body: programs.isEmpty
          ? const EmptyState(
              icon: Icons.assignment_outlined,
              message: 'You have not applied to any program yet.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: programs.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final program = programs[index];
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
                      child: const Icon(Icons.school_outlined),
                    ),
                    title: Text(program.name),
                    subtitle: Text(
                      program.category.isEmpty
                          ? '${program.fees} / year'
                          : '${program.category} • ${program.fees} / year',
                    ),
                    trailing: IconButton(
                      tooltip: 'Withdraw application',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => authentication.cancelFor(program),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
