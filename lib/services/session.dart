import 'package:admissions/utils/provider.dart';
import 'package:shared_database/shared_database.dart';

/// Collection holding app-level key/value state in the shared database.
const sessionCollection = 'app_state';

/// Single record inside [sessionCollection] that stores the session.
const _sessionRecordId = 'session';

final sessionServiceProvider = lazyProvider<SessionService>();

/// Remembers who is signed in across launches, stored as one JSON record in
/// the shared database instead of platform preferences.
class SessionService {
  String? _sessionUserId;

  /// The id read by [load] (null when nobody was signed in). Kept in memory so
  /// startup can restore the session synchronously, before the first frame.
  String? get sessionUserId => _sessionUserId;

  /// Reads the persisted session. Call once before `runApp`.
  Future<void> load() async {
    final record =
        await SharedDatabase.getById(sessionCollection, _sessionRecordId);
    _sessionUserId = record?.data['userId'] as String?;
  }

  /// Remembers [id] as the signed in user, or forgets the session when null.
  Future<void> saveSessionUserId(String? id) async {
    _sessionUserId = id;
    if (id == null) {
      await SharedDatabase.removeById(sessionCollection, _sessionRecordId);
    } else {
      await SharedDatabase.put(
        sessionCollection,
        {'userId': id},
        id: _sessionRecordId,
      );
    }
  }
}