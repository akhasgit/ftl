import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/user_settings.dart';
import '../../providers/tasks_provider.dart';
import '../../services/notifications_service.dart';

enum PomodoroPhase { idle, work, break_, done }

class PomodoroState {
  final PomodoroPhase phase;
  final int remainingSeconds;
  final int sessionsCompletedThisRun;
  final int queuedSessions;

  const PomodoroState({
    this.phase = PomodoroPhase.idle,
    this.remainingSeconds = 0,
    this.sessionsCompletedThisRun = 0,
    this.queuedSessions = 1,
  });

  PomodoroState copyWith({
    PomodoroPhase? phase,
    int? remainingSeconds,
    int? sessionsCompletedThisRun,
    int? queuedSessions,
  }) =>
      PomodoroState(
        phase: phase ?? this.phase,
        remainingSeconds: remainingSeconds ?? this.remainingSeconds,
        sessionsCompletedThisRun: sessionsCompletedThisRun ?? this.sessionsCompletedThisRun,
        queuedSessions: queuedSessions ?? this.queuedSessions,
      );
}

class PomodoroController extends FamilyNotifier<PomodoroState, String> {
  Timer? _timer;
  UserSettings _settings = const UserSettings();
  int _focusSecondsAccum = 0;
  int _baselineSessions = 0;
  int _baselineFocusSeconds = 0;
  late String _taskId;

  @override
  PomodoroState build(String taskId) {
    _taskId = taskId;
    _settings = ref.watch(settingsProvider).asData?.value ?? const UserSettings();
    final task = ref.read(taskByIdProvider(taskId)).asData?.value;
    if (task != null) {
      _baselineSessions = task.pomodoro.sessionsCompleted;
      _baselineFocusSeconds = task.pomodoro.totalFocusSeconds;
    }
    ref.onDispose(() {
      _timer?.cancel();
    });
    return PomodoroState(remainingSeconds: _settings.pomodoroWorkMin * 60);
  }

  void start() {
    if (state.phase == PomodoroPhase.idle || state.phase == PomodoroPhase.done) {
      state = state.copyWith(
        phase: PomodoroPhase.work,
        remainingSeconds: _settings.pomodoroWorkMin * 60,
      );
      _scheduleEndNotification(state.remainingSeconds, work: true);
    } else {
      // resume
      _scheduleEndNotification(state.remainingSeconds, work: state.phase == PomodoroPhase.work);
    }
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    ref.read(notificationsServiceProvider).cancelPomodoroFor(_taskId);
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    ref.read(notificationsServiceProvider).cancelPomodoroFor(_taskId);
    _persist();
    state = PomodoroState(
      remainingSeconds: _settings.pomodoroWorkMin * 60,
      queuedSessions: state.queuedSessions,
    );
  }

  void addSession() {
    state = state.copyWith(queuedSessions: state.queuedSessions + 1);
  }

  void _tick() {
    final remaining = state.remainingSeconds - 1;
    if (state.phase == PomodoroPhase.work) {
      _focusSecondsAccum += 1;
    }
    if (remaining <= 0) {
      _onPhaseEnd();
    } else {
      state = state.copyWith(remainingSeconds: remaining);
    }
  }

  void _onPhaseEnd() {
    final notifs = ref.read(notificationsServiceProvider);
    notifs.firePomodoroDone(_taskId, work: state.phase == PomodoroPhase.work);
    if (state.phase == PomodoroPhase.work) {
      final newSessions = state.sessionsCompletedThisRun + 1;
      _persist();
      // Run break or queue next work
      if (state.queuedSessions > newSessions) {
        state = state.copyWith(
          phase: PomodoroPhase.break_,
          remainingSeconds: _settings.pomodoroBreakMin * 60,
          sessionsCompletedThisRun: newSessions,
        );
        _scheduleEndNotification(state.remainingSeconds, work: false);
      } else {
        _timer?.cancel();
        state = state.copyWith(
          phase: PomodoroPhase.done,
          remainingSeconds: 0,
          sessionsCompletedThisRun: newSessions,
        );
      }
    } else if (state.phase == PomodoroPhase.break_) {
      state = state.copyWith(
        phase: PomodoroPhase.work,
        remainingSeconds: _settings.pomodoroWorkMin * 60,
      );
      _scheduleEndNotification(state.remainingSeconds, work: true);
    }
  }

  void _scheduleEndNotification(int seconds, {required bool work}) {
    ref
        .read(notificationsServiceProvider)
        .schedulePomodoroEnd(taskId: _taskId, seconds: seconds, work: work);
  }

  void _persist() {
    final repo = ref.read(taskRepositoryProvider);
    if (repo == null) return;
    final sessions = _baselineSessions + state.sessionsCompletedThisRun + 1;
    final focus = _baselineFocusSeconds + _focusSecondsAccum;
    repo.updatePomodoro(_taskId, sessions, focus);
    _baselineSessions = sessions;
    _baselineFocusSeconds = focus;
    _focusSecondsAccum = 0;
  }
}

final pomodoroProvider =
    NotifierProvider.family<PomodoroController, PomodoroState, String>(
  PomodoroController.new,
);
