import 'package:admissions/domain/models/user.dart';
import 'package:admissions/domain/api/crud_repository.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';

final configurationProvider = provider(
  (ref) => Configuration(
    usersRepositoryProvider(ref),
  ),
);

/// Read-only reference data shared across screens.
class Configuration {
  Configuration(this.usersRepository) {
    usersRepository.watch().listen(applicants.set);
  }

  final CrudRepository<User> usersRepository;

  final applicants = signal<List<User>>(
    [],
    name: 'configuration.applicants',
  );
}
