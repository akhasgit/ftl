import 'package:flutter/material.dart';
import '../theme/colors.dart';

String formatDeadline(DateTime? deadline, {DateTime? now}) {
  if (deadline == null) return 'No deadline';
  final ref = now ?? DateTime.now();
  final diff = deadline.difference(ref);
  if (diff.isNegative) {
    final ago = -diff.inMinutes;
    if (ago < 60) return 'Overdue ${ago}m';
    if (ago < 60 * 24) return 'Overdue ${(ago / 60).floor()}h';
    return 'Overdue ${(ago / (60 * 24)).floor()}d';
  }
  if (diff.inMinutes < 60) return 'in ${diff.inMinutes}m';
  if (diff.inHours < 24) return 'in ${diff.inHours}h';
  if (diff.inDays < 2) return 'tomorrow';
  if (diff.inDays < 7) return 'in ${diff.inDays}d';
  return 'in ${(diff.inDays / 7).floor()}w';
}

class DeadlineLabel extends StatelessWidget {
  final DateTime? deadline;
  final TextStyle? style;
  const DeadlineLabel({super.key, required this.deadline, this.style});

  @override
  Widget build(BuildContext context) {
    final overdue = deadline != null && deadline!.isBefore(DateTime.now());
    final base = style ?? Theme.of(context).textTheme.labelMedium;
    return Text(
      formatDeadline(deadline),
      style: base?.copyWith(color: overdue ? FtlColors.needsYou : base.color),
    );
  }
}
