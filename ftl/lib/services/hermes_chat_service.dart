import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/firestore_provider.dart';

class HermesChatResult {
  final String response;
  final String? hermesSessionId;
  const HermesChatResult({required this.response, this.hermesSessionId});
}

class HermesChatService {
  final FirebaseFunctions _functions;
  HermesChatService(this._functions);

  Future<HermesChatResult> sendMessage({
    required String message,
    String? hermesSessionId,
  }) async {
    try {
      final result = await _functions
          .httpsCallable('hermesChatProxy',
              options: HttpsCallableOptions(timeout: const Duration(minutes: 5)))
          .call<Map<String, dynamic>>({
        'message': message,
        'hermesSessionId': hermesSessionId,
      });
      final data = result.data;
      return HermesChatResult(
        response: (data['response'] ?? '') as String,
        hermesSessionId: data['hermesSessionId'] as String?,
      );
    } catch (e) {
      return HermesChatResult(
        response: 'Sorry, I couldn\'t process that request. Please try again.',
        hermesSessionId: hermesSessionId,
      );
    }
  }
}

final hermesChatServiceProvider = Provider<HermesChatService>(
  (ref) => HermesChatService(ref.watch(cloudFunctionsProvider)),
);
