import 'package:admissions/domain/models/programs.dart';
import 'package:admissions/domain/models/user.dart';
import 'package:admissions/domain/api/crud_repository.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

extension UsersRepository on CrudRepository<User> {
  /// Reads the cache so credentials are checked against persisted data.
  List<User> get all => getAll();

  /// Re-reads a user so listeners receive a fresh instance after a write.
  User? byId(String id) => get(id);

  User? byEmail(String email) {
    final normalized = email.trim().toLowerCase();
    return all
        .where((user) => user.email.trim().toLowerCase() == normalized)
        .firstOrNull;
  }

  bool exists(String email) => byEmail(email) != null;

  bool emailTakenByOther(String email, String id) {
    final normalized = email.trim().toLowerCase();
    return all.any(
      (user) => user.id != id && user.email.trim().toLowerCase() == normalized,
    );
  }

  /// Returns the matching user only when both credentials are correct.
  User? authenticate(String email, String password) {
    final user = byEmail(email);
    if (user == null || user.password != password) return null;
    return user;
  }

  Future<User> register(String name, String email, String password) async {
    final user = User(
      id: _uuid.v4(),
      name: name.trim(),
      email: email.trim(),
      password: password,
    );
    await put(user);
    return user;
  }

  Future<void> save(User user) => put(user);

  /// Clears a program from every applicant before the program is deleted so
  /// no record keeps a dangling reference.
  Future<void> removeProgramFromAll(Program program) async {
    for (final user in all) {
      if (!user.programIds.contains(program.id)) continue;
      user.programIds.remove(program.id);
      await put(user);
    }
  }
}

extension ProgramsRepository on CrudRepository<Program> {
  Future<Program> create({
    String name = 'New program',
    String description = '',
  }) async {
    final program = Program(
      id: _uuid.v4(),
      name: name,
      description: description,
    );
    await put(program);
    return program;
  }

  Future<void> save(Program program) => put(program);

  Future<void> delete(Program program) => remove(program.id);
}
