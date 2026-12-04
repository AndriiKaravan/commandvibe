import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Revokes the organizer's Sign in with Apple grant before their account is deleted.
///
/// Apple hands out the one-time authorization code only at sign-in, so the person
/// confirms with Apple once more. Firebase exchanges the code with the Sign in with
/// Apple key set in Firebase → Authentication → Apple; until that key is there the
/// call fails and the caller goes on with the deletion.
Future<void> revokeAppleSignIn() async {
  // Only the iOS app signs in natively, where Apple requires the revoke.
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
    return;
  }
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null ||
      !user.providerData.any((info) => info.providerId == 'apple.com')) {
    return;
  }
  final confirmed = await user.reauthenticateWithProvider(AppleAuthProvider());
  final code = confirmed.additionalUserInfo?.authorizationCode;
  if (code == null) {
    return;
  }
  await auth.revokeTokenWithAuthorizationCode(code);
}
