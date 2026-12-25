import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';
import 'package:my_english_app/data/repositories/progress_repository.dart';
import 'package:my_english_app/data/repositories/words_repository.dart';

class ReviewSchedule extends Equatable {
  final int remaining;
  final DateTime? nextReview;

  const ReviewSchedule({this.remaining = 0, this.nextReview});

  factory ReviewSchedule.calculate(
    Iterable<Word> words,
    Map<int, WordProgress> progress,
    DateTime now,
  ) {
    var remaining = 0;
    DateTime? nextReview;
    for (final word in words) {
      final entry = progress[word.id];
      if (entry == null) continue;
      if (ProgressRepositoryImpl.isWordDueForReview(entry, now)) {
        remaining++;
      } else if (entry.status == WordStatus.learning ||
          entry.status == WordStatus.review) {
        final date = entry.nextReview;
        if (date != null && (nextReview == null || date.isBefore(nextReview))) {
          nextReview = date;
        }
      }
    }
    return ReviewSchedule(remaining: remaining, nextReview: nextReview);
  }

  @override
  List<Object?> get props => [remaining, nextReview];
}

/// На экране итогов очередь может измениться после синхронизации или по времени.
class ReviewScheduleCubit extends Cubit<ReviewSchedule> {
  ReviewScheduleCubit(WordsRepository words, this._progress, this._auth)
    : _words = words.getFilteredWords(),
      super(const ReviewSchedule()) {
    // К моменту завершения занятия словарь уже загружен в кэш.
    refresh();
    _updates = _progress.cloudUpdates.listen((uid) {
      if (uid == _auth.currentUid) refresh();
    });
  }

  final List<Word> _words;
  final ProgressRepository _progress;
  final AuthRepository _auth;
  late final StreamSubscription<String> _updates;
  Timer? _timer;

  void refresh() {
    _timer?.cancel();
    final uid = _auth.currentUid;
    if (uid == null) return;
    final now = _progress.studyDay.now();
    final schedule = ReviewSchedule.calculate(
      _words,
      _progress.getLocalProgress(uid),
      now,
    );
    emit(schedule);
    final next = schedule.nextReview;
    if (next != null) _timer = Timer(next.difference(now), refresh);
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _updates.cancel();
    return super.close();
  }
}
