import 'package:equatable/equatable.dart';

/// Календарный сдвиг применяется только к занятиям, без изменения часов устройства.
class StudyDay extends Equatable {
  const StudyDay([this.offset = 0]);

  final int offset;

  bool get isTesting => offset > 0;
  DateTime now() => shift(DateTime.now());

  DateTime shift(DateTime local) {
    if (!isTesting) return local;
    return DateTime(
      local.year,
      local.month,
      local.day + offset,
      local.hour,
      local.minute,
      local.second,
      local.millisecond,
      local.microsecond,
    );
  }

  @override
  List<Object> get props => [offset];
}
