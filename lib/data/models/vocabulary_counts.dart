/// Словарный запас в выбранном наборе. Оценка не включает подтверждённые слова.
class VocabularyCounts {
  final int total;
  final int mastered;
  final int familiar;

  int get known => mastered + familiar;

  const VocabularyCounts({
    required this.total,
    required this.mastered,
    required this.familiar,
  });
}
