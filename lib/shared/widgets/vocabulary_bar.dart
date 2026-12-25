import 'package:flutter/material.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/data/models/vocabulary_counts.dart';

/// Сегменты используют общий знаменатель, включая незнакомые слова.
class VocabularyBar extends StatelessWidget {
  final VocabularyCounts counts;
  final String familiarLabel;
  final double height;

  const VocabularyBar({
    super.key,
    required this.counts,
    required this.familiarLabel,
    this.height = 7,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Изучено ${counts.mastered}, $familiarLabel ${counts.familiar}, всего ${counts.total}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (counts.mastered > 0)
                Expanded(
                  flex: counts.mastered,
                  child: const ColoredBox(color: AppColors.success),
                ),
              if (counts.familiar > 0)
                Expanded(
                  flex: counts.familiar,
                  child: const ColoredBox(color: AppColors.familiar),
                ),
              if (counts.known < counts.total || counts.total == 0)
                Expanded(
                  flex: counts.total == 0 ? 1 : counts.total - counts.known,
                  child: const ColoredBox(color: AppColors.background),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class VocabularyLabel extends StatelessWidget {
  final String text;
  final Color color;
  const VocabularyLabel(this.text, {super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 12, color: color),
        const SizedBox(width: 7),
        Flexible(child: Text(text, style: AppTextStyles.profileStatLabel)),
      ],
    );
  }
}
