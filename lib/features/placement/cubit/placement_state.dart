import 'package:equatable/equatable.dart';
import 'package:my_english_app/data/models/card_plan.dart';
import '../placement_test.dart';

sealed class PlacementState extends Equatable {
  const PlacementState();
  @override
  List<Object?> get props => [];
}

class PlacementWelcome extends PlacementState {
  const PlacementWelcome();
}

class PlacementBusy extends PlacementState {
  const PlacementBusy();
}

class PlacementAsking extends PlacementState {
  final PlacementQuestion question;
  final int number;
  final int inStage;
  final int? choice;
  const PlacementAsking(this.question, this.number, this.inStage, this.choice);

  @override
  List<Object?> get props => [question, number, inStage, choice];
}

class PlacementResult extends PlacementState {
  final CardPlan plan;
  final String? recommended;
  final int skipped;
  final int gaps;
  final List<({int correct, int total})> scores;
  const PlacementResult(
    this.plan,
    this.recommended,
    this.skipped,
    this.gaps,
    this.scores,
  );

  @override
  List<Object?> get props => [plan, recommended, skipped, gaps, scores];
}

class PlacementSaved extends PlacementState {
  const PlacementSaved();
}

class PlacementFailure extends PlacementState {
  final String message;
  const PlacementFailure(this.message);

  @override
  List<Object?> get props => [message];
}
