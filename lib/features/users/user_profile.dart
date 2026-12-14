import 'package:admissions/business/authentication.dart';
import 'package:admissions/business/profile.dart';
import 'package:admissions/domain/models/programs.dart';
import 'package:admissions/features/home/apply.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/navigation.dart';
import 'package:admissions/utils/provider.dart';
import 'package:admissions/utils/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// The header keeps its own palette in both brightnesses (heroTop/heroMiddle/
// heroBottom and the aurora accents live in utils/widgets.dart), so the
// profile reads like a cover image instead of another tinted surface.
const _warning = Color(0xFFF59E0B);

/// One corner radius for every input on the page. The theme's default outline
/// is nearly square, which fights the rounded cards around it; supplying only
/// the shape keeps the state colours Material resolves on its own.
const _fieldBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(14)),
);

/// Sections the page switches between. The order matches the indexes used by
/// [_sectionOf], so a missing detail can send the user to the right form.
const _sections = [
  (icon: Icons.person_outline_rounded, label: 'Details'),
  (icon: Icons.school_outlined, label: 'Background'),
  (icon: Icons.assignment_outlined, label: 'Applications'),
];

class UserProfileScreen extends SignalConsumer {
  const UserProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final editor = context(profileProvider);
    final authentication = context(authenticationProvider);
    if (authentication.user() == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const EmptyState(
          icon: Icons.person_off_outlined,
          message: 'Sign in to view your profile.',
        ),
      );
    }
    return _ProfileShell(editor: editor, authentication: authentication);
  }
}

/// Keeps the visible section, the only state the business layer has no opinion
/// about, and hands it to the sections that read the editor themselves.
class _ProfileShell extends StatefulWidget {
  const _ProfileShell({required this.editor, required this.authentication});

  final ProfileEditor editor;
  final AuthenticationSystem authentication;

  @override
  State<_ProfileShell> createState() => _ProfileShellState();
}

class _ProfileShellState extends State<_ProfileShell> {
  int _section = 0;

  void _showSection(int section) {
    if (section == _section) return;
    setState(() => _section = section);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // The bar sits on the artwork and travels with it, so it never
          // hovers over the form.
          _ProfileAppBar(editor: widget.editor),
          SliverToBoxAdapter(
            // Hero and form share one sliver on purpose: slivers paint
            // first-is-top, so a separate hero sliver would draw over the
            // card that overlaps it. Inside one column the card paints last
            // and stays whole.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Hero(editor: widget.editor),
                Transform.translate(
                  // Lifts the card over the rounded header, so the two read as
                  // one stacked composition rather than two separate blocks.
                  offset: const Offset(0, -40),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Insights(
                              editor: widget.editor,
                              onOpenSection: _showSection,
                            ),
                            const SizedBox(height: 16),
                            _SectionRail(
                              selected: _section,
                              onSelect: _showSection,
                            ),
                            const SizedBox(height: 16),
                            _SectionBody(
                              section: _section,
                              editor: widget.editor,
                              authentication: widget.authentication,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
        ],
      ),
      bottomNavigationBar: _SaveBar(
        editor: widget.editor,
        onInvalidField: (field) => _showSection(_sectionOf(field)),
      ),
    );
  }
}

class _ProfileAppBar extends SignalConsumer {
  const _ProfileAppBar({required this.editor});

  final ProfileEditor editor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dirty = editor.dirty();
    return SliverAppBar(
      // The bar rides on top of the hero instead of hovering over the form, so
      // the strength card is never cut in half by a pinned header.
      pinned: false,
      toolbarHeight: 64,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: heroTop,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      leadingWidth: 56,
      leading: Center(
        child: _GlassButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back',
          onPressed: () => context.pop(),
        ),
      ),
      titleSpacing: 8,
      title: Text(
        'YOUR PROFILE',
        style: theme.textTheme.labelSmall?.copyWith(
          color: Colors.white.withValues(alpha: 0.72),
          letterSpacing: 1.4,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: dirty
              ? _GlassButton(
                  key: const ValueKey('discard'),
                  icon: Icons.undo_rounded,
                  tooltip: 'Discard changes',
                  onPressed: editor.revert,
                )
              : const SizedBox(
                  key: ValueKey('discard-idle'),
                  width: 48,
                  height: 48,
                ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _Hero extends SignalConsumer {
  const _Hero({required this.editor});

  final ProfileEditor editor;

  @override
  Widget build(BuildContext context) {
    final authentication = context(authenticationProvider);
    final theme = Theme.of(context);
    final draft = editor.draft();
    final completion = editor.completion();
    final applications = authentication.userPrograms().length;
    final name = draft.name.trim();
    final email = draft.email.trim();

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      // The drifting artwork repaints every frame, so it gets its own layer
      // instead of dragging the form below it along.
      child: RepaintBoundary(
        child: AuroraBackground(
          child: Padding(
            // The extra bottom space is the air the floating card overlaps.
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 66),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Avatar(name: name),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.isEmpty ? 'Your name' : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            email.isEmpty ? 'Add your email address' : email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HeroStat(
                      icon: Icons.assignment_turned_in_outlined,
                      label: applications == 1
                          ? '1 application'
                          : '$applications applications',
                    ),
                    _HeroStat(
                      icon: Icons.auto_awesome_outlined,
                      label: '${(completion * 100).round()}% complete',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.9)),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(
          colors: [
            Color(0xFF67E8F9),
            Color(0xFFC084FC),
            Color(0xFFFDE68A),
            Color(0xFF67E8F9),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: CircleAvatar(
        radius: 34,
        backgroundColor: heroTop,
        child: Text(
          initialsOf(name),
          style: theme.textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        // A fixed square keeps the tile from being stretched by the app bar's
        // leading slot, which hands its child the full toolbar height.
        fixedSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        foregroundColor: Colors.white,
        backgroundColor: Colors.white.withValues(alpha: 0.14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
      ),
    );
  }
}

class _Insights extends SignalConsumer {
  const _Insights({required this.editor, required this.onOpenSection});

  final ProfileEditor editor;
  final ValueChanged<int> onOpenSection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final completion = editor.completion();
    final missing = editor.missing();
    final complete = missing.isEmpty;

    return _Surface(
      padding: const EdgeInsets.all(18),
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CompletionRing(value: completion),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    Text(
                      complete ? 'Profile complete' : 'Profile strength',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      complete
                          ? 'Every detail is filled in. Admissions sees the full picture.'
                          : missing.length == 1
                          ? 'One detail left to finish your profile.'
                          : '${missing.length} details left to finish your profile.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!complete) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final field in missing.take(4))
                  ActionChip(
                    onPressed: () => onOpenSection(_sectionOf(field)),
                    avatar: Icon(
                      _iconFor(field),
                      size: 16,
                      color: scheme.primary,
                    ),
                    label: Text(_labelFor(field)),
                    labelStyle: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: scheme.primary.withValues(alpha: 0.08),
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CompletionRing extends StatelessWidget {
  const _CompletionRing({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, animated, child) => SizedBox(
        width: 66,
        height: 66,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: animated,
                strokeWidth: 7,
                strokeCap: StrokeCap.round,
                backgroundColor: scheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation(scheme.primary),
              ),
            ),
            child!,
          ],
        ),
      ),
      child: Text(
        '${(value * 100).round()}%',
        style: theme.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SectionRail extends StatelessWidget {
  const _SectionRail({required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (var index = 0; index < _sections.length; index++)
            Expanded(
              child: _RailItem(
                section: _sections[index],
                selected: index == selected,
                onTap: () => onSelect(index),
              ),
            ),
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.section,
    required this.selected,
    required this.onTap,
  });

  final ({IconData icon, String label}) section;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? scheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: scheme.shadow.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Icon(
                    section.icon,
                    size: 20,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  Text(
                    section.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: selected
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionBody extends SignalConsumer {
  const _SectionBody({
    required this.section,
    required this.editor,
    required this.authentication,
  });

  final int section;
  final ProfileEditor editor;
  final AuthenticationSystem authentication;

  @override
  Widget build(BuildContext context) {
    // Read the form values here, while the element is collecting dependencies.
    // The fields receive plain values, so typing rebuilds this one section.
    final draft = editor.draft();
    final issues = editor.issues();
    final revision = editor.revision();

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(
        // The revision in the key reseeds the fields after a discard or save.
        key: ValueKey('section-$section-revision-$revision'),
        child: switch (section) {
          1 => _BackgroundSection(
            editor: editor,
            draft: draft,
            issues: issues,
          ),
          2 => _ApplicationsSection(authentication: authentication),
          _ => _DetailsSection(
            editor: editor,
            draft: draft,
            issues: issues,
          ),
        },
      ),
    );
  }
}

class _DetailsSection extends StatelessWidget {
  const _DetailsSection({
    required this.editor,
    required this.draft,
    required this.issues,
  });

  final ProfileEditor editor;
  final ProfileDraft draft;
  final Map<ProfileField, String> issues;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _SectionCard(
          icon: Icons.badge_outlined,
          title: 'Personal details',
          subtitle: 'How admissions can reach you',
          child: Column(
            spacing: 12,
            children: [
              TextFormField(
                initialValue: draft.name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: _decoration(
                  'Full name',
                  _iconFor(ProfileField.name),
                  error: issues[ProfileField.name],
                ),
                onChanged: editor.editName,
              ),
              TextFormField(
                initialValue: draft.email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: _decoration(
                  'Email',
                  _iconFor(ProfileField.email),
                  error: issues[ProfileField.email],
                ),
                onChanged: editor.editEmail,
              ),
              TextFormField(
                initialValue: draft.phoneNumber,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumber],
                decoration: _decoration(
                  'Phone number',
                  _iconFor(ProfileField.phoneNumber),
                  error: issues[ProfileField.phoneNumber],
                ),
                onChanged: editor.editPhoneNumber,
              ),
              _DateOfBirthField(
                draft: draft,
                onTap: () => _pickDateOfBirth(context, editor, draft),
              ),
            ],
          ),
        ),
        _SectionCard(
          icon: Icons.shield_outlined,
          title: 'Security',
          subtitle: 'Used every time you sign in',
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text('Password', style: theme.textTheme.titleSmall),
                    Text(
                      'Change it whenever you like.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => _openPasswordSheet(context, editor),
                icon: const Icon(Icons.key_rounded, size: 18),
                label: const Text('Change'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DateOfBirthField extends StatelessWidget {
  const _DateOfBirthField({required this.draft, required this.onTap});

  final ProfileDraft draft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = draft.dateOfBirth;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Date of birth',
          prefixIcon: Icon(_iconFor(ProfileField.dateOfBirth)),
          suffixIcon: const Icon(Icons.expand_more_rounded),
          border: _fieldBorder,
        ),
        child: Text(
          value == null ? 'Not set' : formatDate(value),
          style: theme.textTheme.bodyLarge?.copyWith(
            color: value == null
                ? theme.colorScheme.onSurfaceVariant
                : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _BackgroundSection extends StatelessWidget {
  const _BackgroundSection({
    required this.editor,
    required this.draft,
    required this.issues,
  });

  final ProfileEditor editor;
  final ProfileDraft draft;
  final Map<ProfileField, String> issues;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _SectionCard(
          icon: Icons.school_outlined,
          title: 'School record',
          subtitle: 'Where you studied and how you did',
          child: Column(
            spacing: 12,
            children: [
              TextFormField(
                initialValue: draft.highSchool,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  'High school',
                  _iconFor(ProfileField.highSchool),
                  error: issues[ProfileField.highSchool],
                ),
                onChanged: editor.editHighSchool,
              ),
              TextFormField(
                initialValue: draft.gpa,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  'GPA',
                  _iconFor(ProfileField.gpa),
                  error: issues[ProfileField.gpa],
                  helper: 'A number such as 3.8',
                ),
                onChanged: editor.editGpa,
              ),
            ],
          ),
        ),
        _SectionCard(
          icon: Icons.auto_stories_outlined,
          title: 'Your story',
          subtitle: 'One line per entry reads best',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              TextFormField(
                initialValue: draft.educations,
                textCapitalization: TextCapitalization.sentences,
                minLines: 4,
                maxLines: 8,
                decoration: _decoration(
                  'Education history',
                  _iconFor(ProfileField.educations),
                  error: issues[ProfileField.educations],
                  hint: 'Schools, degrees and graduation years',
                ),
                onChanged: editor.editEducations,
              ),
              TextFormField(
                initialValue: draft.experiences,
                textCapitalization: TextCapitalization.sentences,
                minLines: 4,
                maxLines: 8,
                decoration: _decoration(
                  'Work experience',
                  _iconFor(ProfileField.experiences),
                  error: issues[ProfileField.experiences],
                  hint: 'Jobs, internships and volunteering',
                ),
                onChanged: editor.editExperiences,
              ),
              Row(
                spacing: 8,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 16,
                    color: scheme.tertiary,
                  ),
                  Expanded(
                    child: Text(
                      'Details here show up on every application you submit.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ApplicationsSection extends SignalConsumer {
  const _ApplicationsSection({required this.authentication});

  final AuthenticationSystem authentication;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final programs = authentication.userPrograms();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _Surface(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.assignment_turned_in_outlined,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      programs.isEmpty
                          ? 'No applications yet'
                          : programs.length == 1
                          ? '1 application on file'
                          : '${programs.length} applications on file',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      programs.isEmpty
                          ? 'Find a program that fits you.'
                          : 'Withdraw an application any time.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: () => context.push(const ApplyScreen()),
                icon: const Icon(Icons.explore_outlined, size: 18),
                label: const Text('Browse'),
              ),
            ],
          ),
        ),
        for (final program in programs)
          _ApplicationCard(
            program: program,
            onWithdraw: () => _withdraw(context, authentication, program),
          ),
      ],
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.program, required this.onWithdraw});

  final Program program;
  final VoidCallback onWithdraw;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = program.name.trim();
    final category = program.category.trim();

    return _Surface(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: scheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.school_rounded,
              size: 22,
              color: scheme.onTertiaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  name.isEmpty ? 'Untitled program' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  '${category.isEmpty ? 'General' : category} · ${program.fees} / year',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Withdraw application',
            onPressed: onWithdraw,
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            color: scheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _Surface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// The card surface shared by the page. A real [Material] keeps ink splashes
/// and ripples visible above the fill colour.
class _Surface extends StatelessWidget {
  const _Surface({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.elevated = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Header cards float over the artwork, so they carry a little more lift.
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHigh,
      elevation: elevated ? 6 : 0,
      shadowColor: scheme.shadow.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class _SaveBar extends SignalConsumer {
  const _SaveBar({required this.editor, required this.onInvalidField});

  final ProfileEditor editor;
  final ValueChanged<ProfileField> onInvalidField;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dirty = editor.dirty();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      child: SafeArea(
        top: false,
        // Scaffold hands the bar the whole screen height, so the row has to
        // size itself instead of letting Center claim all of it and starve
        // the scroll view above.
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(child: _DraftStatus(dirty: dirty)),
                  const SizedBox(width: 12),
                  _SaveButton(
                    enabled: dirty,
                    onPressed: () => _save(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final saved = await editor.save();
    if (!context.mounted) return;
    if (saved) {
      _notify(
        context,
        'Your profile is up to date.',
        icon: Icons.check_circle_outline,
      );
      return;
    }
    final issue = editor.firstIssue;
    if (issue != null) onInvalidField(issue);
    _notify(context, editor.error() ?? 'Check the highlighted details.');
  }
}

class _DraftStatus extends StatelessWidget {
  const _DraftStatus({required this.dirty});

  final bool dirty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = dirty ? _warning : theme.colorScheme.onSurfaceVariant;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: Row(
        key: ValueKey(dirty),
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          Flexible(
            child: Text(
              dirty ? 'Unsaved changes' : 'All changes saved',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = enabled ? Colors.white : scheme.onSurfaceVariant;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: enabled
            ? const LinearGradient(colors: [heroMiddle, heroBottom])
            : null,
        color: enabled ? null : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: heroMiddle.withValues(alpha: 0.36),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : const [],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(Icons.check_rounded, size: 18, color: foreground),
                Text(
                  'Save changes',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordSheet extends StatefulWidget {
  const _PasswordSheet({required this.editor});

  final ProfileEditor editor;

  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirmation = TextEditingController();

  String? _error;
  bool _reveal = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final error = await widget.editor.changePassword(
      current: _current.text,
      next: _next.text,
      confirmation: _confirmation.text,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop('Password updated');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.lock_reset_rounded,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          'Change password',
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          'Choose something you have not used here before.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _current,
                obscureText: true,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(
                  labelText: 'Current password',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: _fieldBorder,
                ),
              ),
              TextField(
                controller: _next,
                obscureText: !_reveal,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: 'New password',
                  prefixIcon: const Icon(Icons.password_rounded),
                  border: _fieldBorder,
                  suffixIcon: IconButton(
                    tooltip: _reveal ? 'Hide password' : 'Show password',
                    onPressed: () => setState(() => _reveal = !_reveal),
                    icon: Icon(
                      _reveal
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
              ),
              TextField(
                controller: _confirmation,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Repeat new password',
                  prefixIcon: Icon(Icons.check_circle_outline),
                  border: _fieldBorder,
                ),
              ),
              if (_error != null) ErrorMessage(_error!),
              const SizedBox(height: 4),
              FilledButton(
                onPressed: _submit,
                child: const Text('Update password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration _decoration(
  String label,
  IconData icon, {
  String? error,
  String? helper,
  String? hint,
}) => InputDecoration(
  labelText: label,
  prefixIcon: Icon(icon),
  errorText: error,
  helperText: helper,
  hintText: hint,
  alignLabelWithHint: hint != null,
  border: _fieldBorder,
);

IconData _iconFor(ProfileField field) => switch (field) {
  ProfileField.name => Icons.person_outline_rounded,
  ProfileField.email => Icons.alternate_email_rounded,
  ProfileField.phoneNumber => Icons.phone_outlined,
  ProfileField.dateOfBirth => Icons.cake_outlined,
  ProfileField.highSchool => Icons.location_city_rounded,
  ProfileField.gpa => Icons.grade_outlined,
  ProfileField.educations => Icons.workspace_premium_outlined,
  ProfileField.experiences => Icons.work_outline_rounded,
};

String _labelFor(ProfileField field) => switch (field) {
  ProfileField.name => 'Full name',
  ProfileField.email => 'Email',
  ProfileField.phoneNumber => 'Phone number',
  ProfileField.dateOfBirth => 'Date of birth',
  ProfileField.highSchool => 'High school',
  ProfileField.gpa => 'GPA',
  ProfileField.educations => 'Education',
  ProfileField.experiences => 'Experience',
};

int _sectionOf(ProfileField field) => switch (field) {
  ProfileField.name ||
  ProfileField.email ||
  ProfileField.phoneNumber ||
  ProfileField.dateOfBirth => 0,
  ProfileField.highSchool ||
  ProfileField.gpa ||
  ProfileField.educations ||
  ProfileField.experiences => 1,
};

void _notify(
  BuildContext context,
  String message, {
  IconData icon = Icons.info_outline,
}) {
  final scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        content: Row(
          spacing: 10,
          children: [
            Icon(icon, size: 20, color: scheme.onInverseSurface),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onInverseSurface),
              ),
            ),
          ],
        ),
      ),
    );
}

Future<void> _pickDateOfBirth(
  BuildContext context,
  ProfileEditor editor,
  ProfileDraft draft,
) async {
  final selected = await showDatePicker(
    context: context,
    initialDate: draft.dateOfBirth ?? DateTime(2004),
    firstDate: DateTime(1900),
    lastDate: DateTime.now(),
    helpText: 'Select your date of birth',
  );
  if (selected == null) return;
  editor.editDateOfBirth(selected);
}

Future<void> _openPasswordSheet(
  BuildContext context,
  ProfileEditor editor,
) async {
  final message = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PasswordSheet(editor: editor),
  );
  if (message == null || !context.mounted) return;
  _notify(context, message, icon: Icons.check_circle_outline);
}

Future<void> _withdraw(
  BuildContext context,
  AuthenticationSystem authentication,
  Program program,
) async {
  final name = program.name.trim();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.remove_circle_outline),
      title: const Text('Withdraw application?'),
      content: Text(
        'Your application to ${name.isEmpty ? 'this program' : name} will be '
        'removed. You can apply again later.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Keep it'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Withdraw'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await authentication.cancelFor(program);
  if (!context.mounted) return;
  _notify(
    context,
    'Application withdrawn.',
    icon: Icons.check_circle_outline,
  );
}
