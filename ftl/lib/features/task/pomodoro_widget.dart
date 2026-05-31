import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/user_settings.dart';
import '../../providers/tasks_provider.dart';
import 'pomodoro_controller.dart';

class PomodoroWidget extends ConsumerWidget {
  final String taskId;
  const PomodoroWidget({super.key, required this.taskId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pomodoroProvider(taskId));
    final controller = ref.read(pomodoroProvider(taskId).notifier);
    final settings = ref.watch(settingsProvider).asData?.value ?? const UserSettings();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final totalForPhase = state.phase == PomodoroPhase.break_
        ? settings.pomodoroBreakMin * 60
        : settings.pomodoroWorkMin * 60;
    final progress = state.remainingSeconds == 0 || totalForPhase == 0
        ? 0.0
        : 1 - (state.remainingSeconds / totalForPhase);

    return Column(
      children: [
        SizedBox(
          width: 220,
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 6,
                  backgroundColor: cs.outline.withValues(alpha: 0.4),
                  valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_label(state.phase), style: tt.labelMedium),
                  const SizedBox(height: 6),
                  Text(_formatTime(state.remainingSeconds),
                      style: tt.displayMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                  const SizedBox(height: 6),
                  Text(
                    'Session ${math.min(state.sessionsCompletedThisRun + 1, state.queuedSessions)} / ${state.queuedSessions}',
                    style: tt.labelSmall,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (state.phase == PomodoroPhase.idle || state.phase == PomodoroPhase.done)
              FilledButton.icon(
                onPressed: controller.start,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start'),
              )
            else ...[
              FilledButton.tonalIcon(
                onPressed: controller.pause,
                icon: const Icon(Icons.pause),
                label: const Text('Pause'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: controller.stop,
                icon: const Icon(Icons.stop),
                label: const Text('Stop'),
              ),
            ],
            const SizedBox(width: 12),
            TextButton.icon(
              onPressed: controller.addSession,
              icon: const Icon(Icons.add),
              label: const Text('Add session'),
            ),
          ],
        ),
      ],
    );
  }

  String _label(PomodoroPhase p) {
    switch (p) {
      case PomodoroPhase.idle:
        return 'READY';
      case PomodoroPhase.work:
        return 'FOCUS';
      case PomodoroPhase.break_:
        return 'BREAK';
      case PomodoroPhase.done:
        return 'DONE';
    }
  }

  String _formatTime(int seconds) {
    final s = seconds < 0 ? 0 : seconds;
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final r = (s % 60).toString().padLeft(2, '0');
    return '$m:$r';
  }
}
