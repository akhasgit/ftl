import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../providers/auth_provider.dart';

class AuthUpgradeResult {
  final bool linked;
  final bool switched;
  final String? message;
  const AuthUpgradeResult({this.linked = false, this.switched = false, this.message});
}

class AuthUpgradeService {
  final FirebaseAuth _auth;
  AuthUpgradeService(this._auth);

  Future<AuthUpgradeResult> linkGoogle() async {
    final google = GoogleSignIn();
    final account = await google.signIn();
    if (account == null) return const AuthUpgradeResult(message: 'Cancelled');
    final googleAuth = await account.authentication;
    final cred = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    return _link(cred);
  }

  Future<AuthUpgradeResult> linkApple() async {
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: const [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
    );
    final cred = OAuthProvider('apple.com').credential(
      idToken: credential.identityToken,
      accessToken: credential.authorizationCode,
    );
    return _link(cred);
  }

  Future<AuthUpgradeResult> _link(AuthCredential cred) async {
    final user = _auth.currentUser;
    if (user == null) {
      await _auth.signInWithCredential(cred);
      return const AuthUpgradeResult(switched: true);
    }
    try {
      await user.linkWithCredential(cred);
      return const AuthUpgradeResult(linked: true);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use' || e.code == 'email-already-in-use') {
        // The credential already belongs to another account; sign in to it.
        // Note: anonymous-user data does NOT migrate. This is documented in SETUP.md.
        await _auth.signInWithCredential(cred);
        return const AuthUpgradeResult(
          switched: true,
          message:
              'Signed in to existing account. Tasks created while signed out aren\'t migrated.',
        );
      }
      rethrow;
    }
  }
}

final authUpgradeServiceProvider = Provider<AuthUpgradeService>(
  (ref) => AuthUpgradeService(ref.watch(firebaseAuthProvider)),
);
