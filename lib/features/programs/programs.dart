import 'package:admissions/business/programs.dart';
import 'package:admissions/domain/models/programs.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:admissions/utils/widgets.dart';
import 'package:flutter/material.dart';

class ProgramsScreen extends SignalConsumer {
  const ProgramsScreen({super.key});

  /// Width a tile aims for; the column count follows the viewport, so phones
  /// get a single column and wide windows a small grid.
  static const _tileWidth = 320.0;
  static const _tileHeight = 196.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final programsSystem = context(programsProvider);
    final programs = programsSystem.programs();
    final applicantCounts = programsSystem.applicantCounts();

    return Scaffold(
      appBar: AppBar(title: const Text('Programs')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: programsSystem.create,
        icon: const Icon(Icons.add),
        label: const Text('New program'),
      ),
      body: programs.isEmpty
          ? const EmptyState(
              icon: Icons.menu_book_outlined,
              message: 'No programs yet. Create the first one.',
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final available = constraints.maxWidth - 32;
                final columns = (available / _tileWidth).floor().clamp(1, 4);
                final width = (available - _gap * (columns - 1)) / columns;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  child: Wrap(
                    spacing: _gap,
                    runSpacing: _gap,
                    children: [
                      for (final program in programs)
                        SizedBox(
                          // Editing needs room for the fields, so the program
                          // takes the whole row instead of a single tile.
                          width: program.editing ? available : width,
                          height: program.editing ? null : _tileHeight,
                          child: program.editing
                              ? _ProgramEditorCard(
                                  program: program,
                                  onSave: () => programsSystem.save(program),
                                  onDone: () {
                                    program.editing = false;
                                    programsSystem.save(program);
                                  },
                                  onDelete: () =>
                                      programsSystem.delete(program),
                                )
                              : _ProgramTile(
                                  program: program,
                                  applicantCount:
                                      applicantCounts[program.id] ?? 0,
                                  onEdit: () {
                                    program.editing = true;
                                    programsSystem.save(program);
                                  },
                                ),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

/// Read-only card: a compact visual summary of one program.
class _ProgramTile extends StatelessWidget {
  const _ProgramTile({
    required this.program,
    required this.applicantCount,
    required this.onEdit,
  });

  final Program program;
  final int applicantCount;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = _accentFor(scheme, program.id);
    final name = program.name.trim().isEmpty
        ? 'Untitled program'
        : program.name.trim();
    final category = program.category.trim();

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerHigh,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Row(
                spacing: 12,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.container,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.school_outlined,
                      size: 22,
                      color: accent.onContainer,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          category.isEmpty ? 'General' : category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: accent.onContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit program',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                ],
              ),
              Expanded(
                child: Text(
                  program.description.trim().isEmpty
                      ? 'No description yet.'
                      : program.description.trim(),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Row(
                spacing: 4,
                children: [
                  Icon(
                    Icons.payments_outlined,
                    size: 16,
                    color: accent.onContainer,
                  ),
                  Text(
                    '${program.fees}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  Text(
                    '/ year',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.people_outline,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  Text(
                    '$applicantCount',
                    style: theme.textTheme.labelLarge,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Editable form for a single program, shown instead of the tile while
/// [Program.editing] is on.
class _ProgramEditorCard extends StatelessWidget {
  const _ProgramEditorCard({
    required this.program,
    required this.onSave,
    required this.onDone,
    required this.onDelete,
  });

  final Program program;
  final VoidCallback onSave;
  final VoidCallback onDone;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = program.name.trim().isEmpty
        ? 'untitled program'
        : program.name.trim();

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Row(
              spacing: 8,
              children: [
                Icon(Icons.edit_note, color: scheme.primary),
                Expanded(
                  child: Text(
                    'Editing $name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete program',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onDelete,
                ),
                FilledButton.tonal(
                  onPressed: onDone,
                  child: const Text('Done'),
                ),
              ],
            ),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 240,
                  child: TextFormField(
                    initialValue: program.name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Name'),
                    onChanged: (value) {
                      program.name = value;
                      onSave();
                    },
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: TextFormField(
                    initialValue: program.category,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Category'),
                    onChanged: (value) {
                      program.category = value;
                      onSave();
                    },
                  ),
                ),
                SizedBox(
                  width: 160,
                  child: TextFormField(
                    initialValue: program.fees.toString(),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Fees / year'),
                    onChanged: (value) {
                      final fees = int.tryParse(value);
                      if (fees == null) return;
                      program.fees = fees;
                      onSave();
                    },
                  ),
                ),
              ],
            ),
            TextFormField(
              initialValue: program.description,
              decoration: const InputDecoration(labelText: 'Description'),
              minLines: 1,
              maxLines: 3,
              onChanged: (value) {
                program.description = value;
                onSave();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Theme-toned accent cycling per program, so neighbouring tiles read as
/// distinct cards in both light and dark mode.
({Color container, Color onContainer}) _accentFor(
  ColorScheme scheme,
  String id,
) {
  final tones = <({Color container, Color onContainer})>[
    (
      container: scheme.primaryContainer,
      onContainer: scheme.onPrimaryContainer,
    ),
    (
      container: scheme.secondaryContainer,
      onContainer: scheme.onSecondaryContainer,
    ),
    (
      container: scheme.tertiaryContainer,
      onContainer: scheme.onTertiaryContainer,
    ),
  ];
  final hash = id.codeUnits.fold(0, (sum, unit) => sum + unit);
  return tones[hash.abs() % tones.length];
}
