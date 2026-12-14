import 'package:admissions/business/authentication.dart';
import 'package:admissions/business/programs.dart';
import 'package:admissions/domain/models/programs.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:admissions/utils/widgets.dart';
import 'package:flutter/material.dart';

class ApplyScreen extends SignalConsumer {
  const ApplyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final programsSystem = context(programsProvider);
    final authentication = context(authenticationProvider);
    final programs = programsSystem.programs();
    // Read the reactive value here, while the element is collecting
    // dependencies. `itemBuilder` runs after this build, so reading it there
    // would leave the page unobserved and it would never rebuild.
    final appliedIds = authentication.appliedIds();

    return Scaffold(
      appBar: AppBar(title: const Text('Apply')),
      body: programs.isEmpty
          ? const EmptyState(
              icon: Icons.menu_book_outlined,
              message: 'No programs are available yet.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: programs.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final program = programs[index];
                final applied = appliedIds.contains(program.id);
                return _ProgramCard(
                  program: program,
                  applied: applied,
                  onApply: applied
                      ? null
                      : () => authentication.applyFor(program),
                );
              },
            ),
    );
  }
}

class _ProgramCard extends SignalConsumer {
  const _ProgramCard({
    required this.program,
    required this.applied,
    required this.onApply,
  });

  final Program program;
  final bool applied;
  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    program.name,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (applied)
                  Chip(
                    avatar: Icon(
                      Icons.check_circle,
                      size: 18,
                      color: scheme.onSecondaryContainer,
                    ),
                    label: const Text('Applied'),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: scheme.secondaryContainer,
                    side: BorderSide.none,
                  ),
              ],
            ),
            if (program.description.isNotEmpty)
              Text(
                program.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  '${program.fees} / year',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                  ),
                ),
                const Spacer(),
                FilledButton.tonal(
                  onPressed: onApply,
                  child: Text(applied ? 'Applied' : 'Apply'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
