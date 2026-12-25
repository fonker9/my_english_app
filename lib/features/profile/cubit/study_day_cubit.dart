import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_english_app/core/srs/study_day.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';
import 'package:my_english_app/data/repositories/test_day_repository.dart';

/// Управляет временным учебным днём только в сборках для тестирования.
class StudyDayCubit extends Cubit<StudyDay> {
  StudyDayCubit(this._repository, this._auth) : super(_repository.studyDay);

  final TestDayRepository _repository;
  final AuthRepository _auth;

  void advance() {
    final uid = _auth.currentUid;
    if (uid == null) return;
    _repository.advance(uid);
    emit(_repository.studyDay);
  }

  void reset() {
    if (!state.isTesting) return;
    _repository.reset();
    emit(_repository.studyDay);
  }

  @override
  Future<void> close() {
    _repository.reset();
    return super.close();
  }
}
