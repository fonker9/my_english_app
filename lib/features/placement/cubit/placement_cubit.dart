import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_english_app/data/models/card_plan.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';
import 'package:my_english_app/data/repositories/progress_repository.dart';
import 'package:my_english_app/data/repositories/settings_repository.dart';
import 'package:my_english_app/data/repositories/words_repository.dart';
import '../placement_test.dart';
import 'placement_state.dart';

class PlacementCubit extends Cubit<PlacementState> {
  final WordsRepository _words;
  final SettingsRepository _settings;
  final ProgressRepository _progress;
  final AuthRepository _auth;
  final String? _uid;
  final Random _random;
  PlacementTest? _test;
  List<Word> _all = const [];

  PlacementCubit(
    this._words,
    this._settings,
    this._progress,
    this._auth, [
    Random? random,
  ]) : _uid = _auth.currentUid,
       _random = random ?? Random(),
       super(const PlacementWelcome());

  bool get _active => !isClosed && _uid != null && _auth.currentUid == _uid;
  CardPlan? get savedPlan => _active ? _settings.cardPlan(_uid!) : null;

  void restart() {
    _test = null;
    emit(const PlacementWelcome());
  }

  Future<void> start({bool manual = false}) async {
    if (!_active || state is PlacementBusy) return;
    emit(const PlacementBusy());
    try {
      _all = await _words.getAllWords();
      if (!_active) return;
      if (manual) {
        _test = null;
        _preview(savedPlan ?? const CardPlan.beginner());
      } else {
        _test = PlacementTest(_all, _random);
        _ask();
      }
    } catch (_) {
      if (!_active) return;
      emit(
        const PlacementFailure(
          'Не удалось загрузить задания. Попробуйте ещё раз или начните с A1.',
        ),
      );
      restart();
    }
  }

  void _ask([int? choice]) {
    final test = _test!;
    emit(
      PlacementAsking(
        test.question,
        test.total + 1,
        test.numberInStage,
        choice,
      ),
    );
  }

  void select(int choice) {
    final current = state;
    if (current is PlacementAsking &&
        choice >= 0 &&
        choice < current.question.options.length) {
      _ask(choice);
    }
  }

  void next({bool unknown = false}) {
    final current = state;
    if (!_active ||
        current is! PlacementAsking ||
        (!unknown && current.choice == null)) {
      return;
    }
    final test = _test!;
    test.answer(unknown ? null : current.choice);
    if (test.finished) {
      _preview(test.result);
    } else {
      _ask();
    }
  }

  void chooseLevel(String level) {
    final current = state;
    if (!_active ||
        current is! PlacementResult ||
        !CardPlan.levels.contains(level)) {
      return;
    }
    _preview(CardPlan(level, current.plan.missed));
  }

  void _preview(CardPlan plan) {
    final progress = _progress.getLocalProgress(_uid!);
    var skipped = 0;
    var gaps = 0;
    for (final word in _all) {
      if ((progress[word.id]?.status ?? WordStatus.unseen) !=
          WordStatus.unseen) {
        continue;
      }
      if (!plan.includes(word)) skipped++;
      if (plan.prioritize(word)) gaps++;
    }
    emit(
      PlacementResult(
        plan,
        _test?.result.level,
        skipped,
        gaps,
        _test?.scores ?? const [],
      ),
    );
  }

  Future<void> save() async {
    final current = state;
    if (!_active ||
        (current is! PlacementResult && current is! PlacementWelcome)) {
      return;
    }
    final plan = current is PlacementResult
        ? current.plan
        : const CardPlan.beginner();
    final oldPlan = savedPlan;
    final fromTest = current is PlacementResult && current.recommended != null
        ? current.recommended == plan.level
        : oldPlan != null && oldPlan.level == plan.level && oldPlan.fromTest;
    emit(const PlacementBusy());
    try {
      await _settings.saveCardPlan(
        _uid!,
        plan.withOptions(autoChecks: oldPlan?.autoChecks, fromTest: fromTest),
      );
      if (_active) emit(const PlacementSaved());
    } catch (_) {
      if (!_active) return;
      emit(
        const PlacementFailure(
          'Не удалось сохранить уровень. Попробуйте ещё раз.',
        ),
      );
      emit(current);
    }
  }
}
