import 'package:admissions/domain/api/apis.dart';
import 'package:admissions/domain/api/crud_repository.dart';
import 'package:admissions/domain/models/programs.dart';
import 'package:admissions/domain/models/user.dart';
import 'package:admissions/utils/collections.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:flutter/foundation.dart';

final programsProvider = provider(
  (f) => ProgramsSystem(
    programsRepositoryProvider(f),
    usersRepositoryProvider(f),
  ),
);

class ProgramsSystem {
  ProgramsSystem(this.programsRepository, this.usersRepository) {
    programsRepository.watch().listen(programs.set);
    usersRepository.watch().listen(users.set);
  }

  final CrudRepository<Program> programsRepository;
  final CrudRepository<User> usersRepository;
  final programs = listSignal<Program>();
  final users = listSignal<User>();

  /// How many applicants applied to each program id.
  late final applicantCounts = computed(() {
    final counts = <String, int>{};
    for (final user in users()) {
      for (final id in user.programIds) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }
    return counts;
  }, name: 'programs.applicantCounts', equals: mapEquals);

  /// Adds a program and opens its editor, so the blank fields can be filled
  /// in straight away.
  Future<Program> create() async {
    final program = await programsRepository.create();
    program.editing = true;
    await programsRepository.save(program);
    programs.add(program);
    return program;
  }

  /// Writes [program] and refreshes the list right away, so edits and the
  /// edit/summary switch show without waiting for the watch to emit.
  Future<void> save(Program program) async {
    await programsRepository.save(program);
    programs.notifyListeners();
  }

  Future<void> delete(Program program) async {
    await usersRepository.removeProgramFromAll(program);
    await programsRepository.delete(program);
    programs.removeWhere((entry) => entry.id == program.id);
  }
}
