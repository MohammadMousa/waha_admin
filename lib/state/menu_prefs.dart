import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How the side menu behaves for the signed-in person. Saved in this browser
/// only, separately for each username.
class MenuPrefs extends ChangeNotifier {
  bool _oneGroupOpen = true;
  String? _user;

  /// Opening a menu group closes the others.
  bool get oneGroupOpen => _oneGroupOpen;

  static String _key(String user) => 'menu_one_group_$user';

  Future<void> ensureLoaded(String user) async {
    if (user == _user) return;
    _user = user;
    var value = true;
    try {
      value = (await SharedPreferences.getInstance()).getBool(_key(user)) ?? true;
    } catch (_) {}
    if (_user != user || value == _oneGroupOpen) return;
    _oneGroupOpen = value;
    notifyListeners();
  }

  Future<void> setOneGroupOpen(bool value) async {
    _oneGroupOpen = value;
    notifyListeners();
    final user = _user;
    if (user == null) return;
    try {
      await (await SharedPreferences.getInstance()).setBool(_key(user), value);
    } catch (_) {}
  }
}
