import '../../core/srs/srs_engine.dart';
import '../../core/srs/study_day.dart';
import '../models/user_stats.dart';
import '../models/word_progress.dart';
import 'progress_repository.dart';

/// В тестовой сборке до первого переключения все операции идут как обычно.
/// После него работаем только с копией неизменяемых записей текущего аккаунта.
class TestDayRepository implements ProgressRepository {
  TestDayRepository(this._real);

  final ProgressRepository _real;
  String? _owner;
  Map<int, WordProgress> _words = {};
  UserStats _stats = const UserStats();
  StudyDay _day = const StudyDay();

  @override
  StudyDay get studyDay => _day;

  void advance(String uid) {
    if (_owner != uid) {
      final words = Map.of(_real.getLocalProgress(uid));
      final stats = _real.getLocalStats(uid);
      _words = words;
      _stats = stats;
      _owner = uid;
      _day = const StudyDay();
    }
    _day = StudyDay(_day.offset + 1);
    _stats = SrsEngine.resetDailyCountersIfNeeded(_stats, _day.now());
  }

  void reset() {
    _day = const StudyDay();
    _owner = null;
    _words = {};
    _stats = const UserStats();
  }

  // При смене аккаунта до сброса режима не читаем и не записываем чужие данные.
  bool _testing(String uid) {
    if (_owner == null) return false;
    if (_owner != uid) throw StateError('Изменился аккаунт тестирования');
    return true;
  }

  @override
  Stream<String> get cloudUpdates =>
      _real.cloudUpdates.where((_) => !_day.isTesting);

  @override
  Map<int, WordProgress> getLocalProgress(String uid) =>
      _testing(uid) ? Map.of(_words) : _real.getLocalProgress(uid);

  @override
  WordProgress? getLocalWordProgress(String uid, int wordId) =>
      _testing(uid) ? _words[wordId] : _real.getLocalWordProgress(uid, wordId);

  @override
  UserStats getLocalStats(String uid) =>
      _testing(uid) ? _stats : _real.getLocalStats(uid);

  @override
  Future<Map<int, WordProgress>> loadAllProgress(String uid) =>
      _testing(uid) ? Future.value(Map.of(_words)) : _real.loadAllProgress(uid);

  @override
  Future<UserStats> loadStats(String uid) =>
      _testing(uid) ? Future.value(_stats) : _real.loadStats(uid);

  @override
  Future<void> updateWordProgress(String uid, WordProgress progress) {
    if (!_testing(uid)) return _real.updateWordProgress(uid, progress);
    _words[progress.wordId] = progress;
    return Future.value();
  }

  @override
  Future<void> updateStats(String uid, UserStats stats) {
    if (!_testing(uid)) return _real.updateStats(uid, stats);
    _stats = stats;
    return Future.value();
  }

  @override
  Future<List<int>> getWordsDueForReview(String uid) {
    if (!_testing(uid)) return _real.getWordsDueForReview(uid);
    final now = _day.now();
    return Future.value(
      _words.values
          .where((p) => ProgressRepositoryImpl.isWordDueForReview(p, now))
          .map((p) => p.wordId)
          .toList(),
    );
  }

  @override
  Future<void> syncWithCloud(String uid) =>
      _testing(uid) ? Future.value() : _real.syncWithCloud(uid);
}
