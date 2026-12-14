import 'package:admissions/business/authentication.dart';
import 'package:admissions/domain/api/apis.dart';
import 'package:admissions/domain/api/crud_repository.dart';
import 'package:admissions/domain/models/user.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:flutter/foundation.dart';

final profileProvider = provider(
  (ref) => ProfileEditor(
    authenticationProvider(ref),
    usersRepositoryProvider(ref),
  ),
);

/// The editable parts of a profile, in the order the form asks for them.
///
/// The completion meter walks these values, and the screen uses them as keys
/// when it looks up the message a field should show.
enum ProfileField {
  name,
  email,
  phoneNumber,
  dateOfBirth,
  highSchool,
  gpa,
  educations,
  experiences,
}

/// A snapshot of the fields the profile screen edits.
///
/// The draft keeps the text exactly as it was typed, so the form never fights
/// the keyboard, while [==] compares meaning instead: surrounding spaces,
/// e-mail casing and "4" versus "4.0" describe the same profile. Without that,
/// a profile could look saved and still be reported as changed.
@immutable
class ProfileDraft {
  const ProfileDraft({
    this.name = '',
    this.email = '',
    this.phoneNumber = '',
    this.highSchool = '',
    this.gpa = '',
    this.educations = '',
    this.experiences = '',
    this.dateOfBirth,
  });

  /// Reads the saved row into a draft. A missing user yields a blank draft.
  factory ProfileDraft.from(User? user) {
    if (user == null) return const ProfileDraft();
    return ProfileDraft(
      name: user.name,
      email: user.email,
      phoneNumber: user.phoneNumber,
      highSchool: user.highSchool,
      gpa: _gpaText(user.gpa),
      educations: user.educations,
      experiences: user.experiences,
      dateOfBirth: user.dateOfBirth,
    );
  }

  final String name;
  final String email;
  final String phoneNumber;
  final String highSchool;

  /// Held as text so a half typed number never overwrites the saved GPA.
  final String gpa;

  final String educations;
  final String experiences;
  final DateTime? dateOfBirth;

  /// The parsed GPA, or null while the field is empty or not a number.
  double? get gpaValue => double.tryParse(gpa.trim());

  /// Whether [field] holds something worth counting towards completion.
  bool has(ProfileField field) => switch (field) {
    ProfileField.name => name.trim().isNotEmpty,
    ProfileField.email => email.trim().isNotEmpty,
    ProfileField.phoneNumber => phoneNumber.trim().isNotEmpty,
    ProfileField.dateOfBirth => dateOfBirth != null,
    ProfileField.highSchool => highSchool.trim().isNotEmpty,
    ProfileField.gpa => (gpaValue ?? 0) > 0,
    ProfileField.educations => educations.trim().isNotEmpty,
    ProfileField.experiences => experiences.trim().isNotEmpty,
  };

  ProfileDraft copyWith({
    String? name,
    String? email,
    String? phoneNumber,
    String? highSchool,
    String? gpa,
    String? educations,
    String? experiences,
    DateTime? dateOfBirth,
  }) => ProfileDraft(
    name: name ?? this.name,
    email: email ?? this.email,
    phoneNumber: phoneNumber ?? this.phoneNumber,
    highSchool: highSchool ?? this.highSchool,
    gpa: gpa ?? this.gpa,
    educations: educations ?? this.educations,
    experiences: experiences ?? this.experiences,
    dateOfBirth: dateOfBirth ?? this.dateOfBirth,
  );

  @override
  bool operator ==(Object other) =>
      other is ProfileDraft &&
      other.name.trim() == name.trim() &&
      other.email.trim().toLowerCase() == email.trim().toLowerCase() &&
      other.phoneNumber.trim() == phoneNumber.trim() &&
      other.highSchool.trim() == highSchool.trim() &&
      other.gpaValue == gpaValue &&
      other.educations.trim() == educations.trim() &&
      other.experiences.trim() == experiences.trim() &&
      _sameDay(other.dateOfBirth, dateOfBirth);

  @override
  int get hashCode => Object.hash(
    name.trim(),
    email.trim().toLowerCase(),
    phoneNumber.trim(),
    highSchool.trim(),
    gpaValue,
    educations.trim(),
    experiences.trim(),
    dateOfBirth == null
        ? 0
        : dateOfBirth!.year * 10000 +
              dateOfBirth!.month * 100 +
              dateOfBirth!.day,
  );
}

/// Owns everything the profile screen changes.
///
/// Edits live in a local draft until [save] writes them, so the signed in user
/// (and every screen reading it) only moves when the store does. That keeps a
/// half typed form from leaking into the rest of the app.
class ProfileEditor {
  ProfileEditor(this.authentication, this.usersRepository);

  final AuthenticationSystem authentication;
  final CrudRepository<User> usersRepository;

  /// Local edits stacked on the saved row; null means "show what was saved".
  final _local = nullSignal<ProfileDraft>(name: 'profile.local');

  /// Id the local edits belong to, so a draft never carries over to the next
  /// account that signs in on this device.
  final _owner = nullSignal<String>(name: 'profile.localOwner');

  /// Counts drafts that were discarded or written, so the form fields know to
  /// rebuild from [draft] instead of keeping their own text.
  final revision = signal(0, name: 'profile.revision');

  /// Field messages stay hidden until the first save attempt, so a form fresh
  /// from registration does not open covered in red.
  final _attempted = signal(false, name: 'profile.attempted');

  /// A problem the store reported, e.g. an e-mail already in use.
  final error = signal<String?>(null, name: 'profile.error');

  /// The signed in row, normalised to the editable fields.
  ProfileDraft get _saved => ProfileDraft.from(authentication.user());

  /// What the form shows: the local draft while it belongs to the signed in
  /// user, the saved row otherwise.
  late final draft = computed(() {
    final current = authentication.user();
    if (current == null) return const ProfileDraft();
    if (_owner() != current.id) return ProfileDraft.from(current);
    return _local() ?? ProfileDraft.from(current);
  }, name: 'profile.draft');

  /// Whether the form holds edits that are not in the store yet.
  late final dirty = computed(() => draft() != _saved, name: 'profile.dirty');

  /// Everything a save would reject, keyed by field.
  late final _issues = computed(
    () {
      final value = draft();
      final gpa = value.gpaValue;
      return <ProfileField, String>{
        if (value.name.trim().isEmpty)
          ProfileField.name: 'Enter your full name.',
        if (value.email.trim().isEmpty)
          ProfileField.email: 'Enter your email address.'
        else if (!_isEmail(value.email))
          ProfileField.email: 'This does not look like an email address.',
        if (value.phoneNumber.trim().isNotEmpty && !_isPhone(value.phoneNumber))
          ProfileField.phoneNumber: 'Use digits, spaces, +, - or ().',
        if (value.gpa.trim().isNotEmpty && gpa == null)
          ProfileField.gpa: 'Enter a number, for example 3.8.'
        else if (gpa != null && gpa < 0)
          ProfileField.gpa: 'A GPA cannot be negative.',
      };
    },
    name: 'profile.issues',
    equals: mapEquals,
  );

  /// Messages to show under the inputs; empty until a save was attempted.
  late final issues = computed(
    () => _attempted() ? _issues() : const <ProfileField, String>{},
    name: 'profile.issuesShown',
    equals: mapEquals,
  );

  /// Details that are still empty, in form order.
  late final missing = computed(
    () {
      final value = draft();
      return [
        for (final field in ProfileField.values)
          if (!value.has(field)) field,
      ];
    },
    name: 'profile.missing',
    equals: listEquals,
  );

  /// 0..1 share of the profile details that are filled in.
  late final completion = computed(
    () => 1 - missing().length / ProfileField.values.length,
    name: 'profile.completion',
  );

  /// The first field a save would reject, or null when everything is valid.
  ProfileField? get firstIssue {
    for (final field in ProfileField.values) {
      if (_issues().containsKey(field)) return field;
    }
    return null;
  }

  void editName(String value) => _edit((draft) => draft.copyWith(name: value));

  void editEmail(String value) =>
      _edit((draft) => draft.copyWith(email: value));

  void editPhoneNumber(String value) =>
      _edit((draft) => draft.copyWith(phoneNumber: value));

  void editDateOfBirth(DateTime value) =>
      _edit((draft) => draft.copyWith(dateOfBirth: value));

  void editHighSchool(String value) =>
      _edit((draft) => draft.copyWith(highSchool: value));

  void editGpa(String value) => _edit((draft) => draft.copyWith(gpa: value));

  void editEducations(String value) =>
      _edit((draft) => draft.copyWith(educations: value));

  void editExperiences(String value) =>
      _edit((draft) => draft.copyWith(experiences: value));

  /// Stores one local edit on top of the saved row.
  void _edit(ProfileDraft Function(ProfileDraft draft) update) {
    final current = authentication.user();
    if (current == null) return;
    // Base the edit on this user's draft only, never on one left behind by a
    // previous session on the same device.
    final base = _owner() == current.id ? draft() : ProfileDraft.from(current);
    _owner.set(current.id);
    _local.set(update(base));
  }

  /// Throws the local edits away and re-seeds the form.
  void revert() {
    if (_local() == null) return;
    _local.set(null);
    _owner.set(null);
    _attempted.set(false);
    error.set(null);
    revision.set(revision() + 1);
  }

  /// Writes the draft, returning false when a field or the store rejected it.
  Future<bool> save() async {
    _attempted.set(true);
    final current = authentication.user();
    if (current == null) {
      error.set('Sign in again to update your profile.');
      return false;
    }
    if (_issues().isNotEmpty) {
      error.set(null);
      return false;
    }
    final value = draft();
    final email = value.email.trim().toLowerCase();
    if (usersRepository.emailTakenByOther(email, current.id)) {
      error.set('That email is already used by another applicant.');
      return false;
    }
    // Read a fresh record so the write cannot clobber applications another
    // screen touched after this draft started.
    final stored = usersRepository.byId(current.id);
    if (stored == null) {
      error.set('This account is no longer available.');
      return false;
    }
    stored
      ..name = value.name.trim()
      ..email = email
      ..phoneNumber = value.phoneNumber.trim()
      ..dateOfBirth = value.dateOfBirth
      ..highSchool = value.highSchool.trim()
      ..gpa = value.gpaValue ?? 0
      ..educations = value.educations.trim()
      ..experiences = value.experiences.trim();
    await usersRepository.save(stored);
    error.set(null);
    _attempted.set(false);
    _local.set(null);
    _owner.set(null);
    revision.set(revision() + 1);
    authentication.refreshUser();
    return true;
  }

  /// Verifies and writes a new password, returning the reason it failed.
  Future<String?> changePassword({
    required String current,
    required String next,
    required String confirmation,
  }) async {
    final user = authentication.user();
    if (user == null) return 'Sign in again to change your password.';
    final stored = usersRepository.byId(user.id);
    if (stored == null) return 'This account is no longer available.';
    if (current != stored.password) return 'That is not your current password.';
    if (next.length < 4) return 'Use at least 4 characters.';
    if (next != confirmation) return 'The new passwords do not match.';
    stored.password = next;
    await usersRepository.save(stored);
    authentication.refreshUser();
    return null;
  }
}

/// Mirrors the rule the sign in screen already applies.
bool _isEmail(String value) {
  final email = value.trim();
  return email.length > 2 && email.contains('@');
}

final _phoneCharacters = RegExp(r'^[0-9+\-() .]*$');

bool _isPhone(String value) => _phoneCharacters.hasMatch(value.trim());

/// "4.0" reads better as "4" in a form field, and an unset GPA stays empty
/// instead of showing the "0.0" the entity defaults to.
String _gpaText(double value) {
  if (value <= 0) return '';
  final text = value.toString();
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

bool _sameDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return a == b;
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
