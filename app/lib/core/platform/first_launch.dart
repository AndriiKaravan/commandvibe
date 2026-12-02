import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _marker = 'cv_installed';

/// On iOS the Keychain, with our session and the Firebase user in it, survives deleting the app, while
/// the preferences do not: empty preferences therefore mean a new install, which starts signed out.
/// An update keeps its preferences and its session.
Future<void> forgetLeftoverSession(
  SharedPreferences preferences,
  SessionStore sessions,
  OrganizerSignIn signIn,
) async {
  if (preferences.getKeys().isNotEmpty) {
    return;
  }
  await sessions.clear();
  try {
    await signIn.signOut();
  } on Object {
    // Without a Firebase user there is nothing left to sign out of.
  }
  await preferences.setBool(_marker, true);
}
