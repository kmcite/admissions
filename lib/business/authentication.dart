import 'package:admissions/business/programs.dart';
import 'package:admissions/domain/api/apis.dart';
import 'package:admissions/domain/api/crud_repository.dart';
import 'package:admissions/domain/models/programs.dart';
import 'package:admissions/domain/models/user.dart';
import 'package:admissions/services/session.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:flutter/foundation.dart';

final authenticationProvider = provider(
  (ref) => AuthenticationSystem(
    usersRepositoryProvider(ref),
    programsProvider(ref),
    sessionServiceProvider(ref),
  ),
);

class AuthenticationSystem {
  // shared_database returns a fresh decode on each fetch, so keep the signed-in
  // user in sync whenever their record changes (e.g. applications added elsewhere).
  AuthenticationSystem(
    this.usersRepository,
    this.programs,
    this.session,
  ) {
    _restoreSession();
    usersRepository.watch().listen(_syncUser);
  }

  final CrudRepository<User> usersRepository;

  /// Resolves the ids stored on a user into live program records.
  final ProgramsSystem programs;

  /// Remembers who is signed in, so a restart lands back on their account.
  final SessionService session;

  /// Picks up the user persisted by the previous run, when the record still
  /// exists. Runs before the first build so routing already knows about it.
  void _restoreSession() {
    final storedId = session.sessionUserId;
    if (storedId == null) return;
    final restored = usersRepository.byId(storedId);
    if (restored == null) {
      session.saveSessionUserId(null);
      return;
    }
    user.set(restored);
  }

  void _syncUser(List<User> users) {
    final current = user();
    if (current == null) return;
    final updated = users.where((other) => other.id == current.id).firstOrNull;
    if (updated != null) user.set(updated);
  }

  /// Re-reads the signed in record, so a write made by another business object
  /// (the profile editor) reaches every screen that reads [user].
  void refreshUser() {
    final current = user();
    if (current == null) return;
    final fresh = usersRepository.byId(current.id);
    if (fresh != null) user.set(fresh);
  }

  /// AUTH
  final user = nullSignal<User>(name: 'authentication.user');
  bool get authenticated => user() != null;

  final name = signal('', name: 'authentication.name');
  final email = signal('', name: 'authentication.email');
  final password = signal('', name: 'authentication.password');
  final error = signal<String?>(null, name: 'authentication.error');

  bool get isEmailValid =>
      email().trim().length > 2 && email().trim().contains('@');
  bool get isPasswordValid => password().length >= 4;
  bool get isLoginValid => isEmailValid && isPasswordValid;
  bool get isRegisterValid => name().trim().isNotEmpty && isLoginValid;

  bool login() {
    final found = usersRepository.authenticate(email(), password());
    if (found == null) {
      error.set('Invalid email or password.');
      return false;
    }
    error.set(null);
    password.set('');
    user.set(found);
    session.saveSessionUserId(found.id);
    return true;
  }

  Future<bool> register() async {
    if (!isRegisterValid) {
      error.set('Enter a name, a valid email and a password of 4+ characters.');
      return false;
    }
    if (usersRepository.exists(email())) {
      error.set('That email is already registered.');
      return false;
    }
    error.set(null);
    final registered = await usersRepository.register(
      name(),
      email(),
      password(),
    );
    password.set('');
    user.set(registered);
    session.saveSessionUserId(registered.id);
    return true;
  }

  void logout() {
    session.saveSessionUserId(null);
    user.set(null);
    name.set('');
    email.set('');
    password.set('');
    error.set(null);
  }

  /// APPLICATIONS
  /// Ids of the programs the signed in user applied to. Read it while building
  /// and use the result inside `itemBuilder`; a signal read from `itemBuilder`
  /// itself happens after the build, so no widget would ever observe it.
  late final appliedIds = computed(
    () => {for (final id in user()?.programIds ?? const <String>[]) id},
    name: 'authentication.appliedIds',
    // A fresh set is built on every run, so compare the contents: an equal set
    // keeps the old version and the pages reading it stay put.
    equals: setEquals,
  );

  /// One-off check for event handlers; it observes nothing on its own.
  bool isAlreadyApplied(Program program) =>
      user()?.programIds.contains(program.id) ?? false;

  /// The programs the signed in user applied to, resolved against the live
  /// catalogue so edits to a program show up here too.
  late final userPrograms = computed(() {
    final ids = user()?.programIds ?? const <String>[];
    final byId = {
      for (final program in programs.programs()) program.id: program,
    };
    final applied = <Program>[];
    for (final id in ids) {
      final program = byId[id];
      if (program != null) applied.add(program);
    }
    return List<Program>.unmodifiable(applied);
  }, name: 'authentication.userPrograms');

  Future<void> applyFor(Program program) async {
    final current = user();
    if (current == null || isAlreadyApplied(program)) return;
    current.apply(program);
    await _persist(current);
  }

  Future<void> cancelFor(Program program) async {
    final current = user();
    if (current == null) return;
    if (!current.programIds.contains(program.id)) return;
    current.cancel(program);
    await _persist(current);
  }

  /// Writes [updated] and refreshes the cached user so the UI rebuilds.
  Future<void> _persist(User updated) async {
    await usersRepository.save(updated);
    refreshUser();
  }
}
