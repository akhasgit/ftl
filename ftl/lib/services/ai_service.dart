import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/firestore_provider.dart';

class AiService {
  final FirebaseFunctions _functions;
  AiService(this._functions);

  Future<void> generatePlan({required String taskId}) async {
    try {
      await _functions
          .httpsCallable('generatePlan')
          .call<Map<String, dynamic>>({'taskId': taskId});
    } catch (_) {
      // The function itself writes aiState: 'error' on failure; we swallow the
      // network error here so the UI doesn't show a duplicate toast.
    }
  }

  Future<void> retryExecution({required String taskId}) async {
    try {
      await _functions
          .httpsCallable('retryExecution')
          .call<Map<String, dynamic>>({'taskId': taskId});
    } catch (_) {}
  }
}

final aiServiceProvider = Provider<AiService>(
  (ref) => AiService(ref.watch(cloudFunctionsProvider)),
);
