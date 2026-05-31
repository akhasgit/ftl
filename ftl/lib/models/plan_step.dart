enum PlanStepOwner { ai, user }

class PlanStep {
  final String id;
  final String text;
  final PlanStepOwner owner;
  final bool done;

  const PlanStep({
    required this.id,
    required this.text,
    required this.owner,
    this.done = false,
  });

  PlanStep copyWith({String? id, String? text, PlanStepOwner? owner, bool? done}) =>
      PlanStep(
        id: id ?? this.id,
        text: text ?? this.text,
        owner: owner ?? this.owner,
        done: done ?? this.done,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'text': text,
        'owner': owner.name,
        'done': done,
      };

  factory PlanStep.fromMap(Map<String, dynamic> m) => PlanStep(
        id: (m['id'] ?? '') as String,
        text: (m['text'] ?? '') as String,
        owner: (m['owner'] == 'ai') ? PlanStepOwner.ai : PlanStepOwner.user,
        done: (m['done'] ?? false) as bool,
      );
}
