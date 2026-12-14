import 'package:admissions/domain/models/programs.dart';
import 'package:admissions/domain/models/user.dart';
import 'package:admissions/utils/provider.dart';
import 'package:shared_database/shared_database.dart';

/// Collection names inside the shared database.
const userCollection = 'users';
const programCollection = 'programs';

final programsRepositoryProvider = provider(
  (ref) => CrudRepository<Program>(
    collection: programCollection,
    fromJson: Program.fromJson,
    toJson: (program) => program.toJson(),
  ),
  name: 'programsRepository',
);
final usersRepositoryProvider = provider(
  (ref) => CrudRepository<User>(
    collection: userCollection,
    fromJson: User.fromJson,
    toJson: (user) => user.toJson(),
  ),
  name: 'usersRepository',
);

/// JSON-document repository on top of static [SharedDatabase].
///
/// Keeps an in-memory snapshot in [_cache], warmed by [ensureLoaded] and kept
/// fresh via [watch]. [main] prefetches both collections before the first
/// frame so [getAll] and [get] stay synchronous for the UI layer.
class CrudRepository<T> {
  CrudRepository({
    required this.collection,
    required this.fromJson,
    required this.toJson,
  });

  final String collection;
  final T Function(Map<String, dynamic> json) fromJson;
  final Map<String, dynamic> Function(T item) toJson;

  List<T> _cache = const [];
  var _loaded = false;

  Stream<List<T>> watch() => SharedDatabase.watchCollection(collection).map(
        (records) {
          final list = records.map((record) => fromJson(record.data)).toList();
          _cache = list;
          _loaded = true;
          return list;
        },
      );

  /// Snapshot from the last [ensureLoaded] or [watch] emission.
  List<T> getAll() {
    if (!_loaded) {
      throw StateError(
        'Collection "$collection" is not loaded yet; call ensureLoaded() in main.',
      );
    }
    return List<T>.unmodifiable(_cache);
  }

  T? get(String id) {
    for (final item in _cache) {
      final recordId = toJson(item)['id'];
      if (recordId == id) return item;
    }
    return null;
  }

  /// Fetches the collection once into [_cache]; call before the first sync read.
  Future<void> ensureLoaded() async {
    final records = await SharedDatabase.getAll(collection);
    _cache = records.map((record) => fromJson(record.data)).toList();
    _loaded = true;
  }

  /// Inserts [item], or replaces the record when its id already exists.
  Future<void> put(T item) async {
    final data = toJson(item);
    final id = data['id'];
    await SharedDatabase.put(
      collection,
      data,
      id: id is String && id.isNotEmpty ? id : null,
    );
  }

  Future<void> remove(String id) => SharedDatabase.removeById(collection, id);

  Future<void> removeAll() => SharedDatabase.removeAll(collection);
}