import 'package:shared_preferences/shared_preferences.dart';

/// Where the app keeps what it remembers between starts (the settings,
/// the recent files), or null when this computer gives it no place: the
/// app then works with the defaults and forgets at the end.
Future<SharedPreferences?> openStore() async {
  try {
    return await SharedPreferences.getInstance();
  } on Exception {
    return null;
  }
}
