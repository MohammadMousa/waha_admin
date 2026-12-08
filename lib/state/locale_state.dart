import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/localized_name.dart';

/// The language the dashboard is shown in. Arabic switches the whole layout to
/// right-to-left (Flutter derives text direction from the locale). The choice
/// is a per-browser preference only; nothing is sent to the server.
class LocaleState extends ChangeNotifier {
  static const supported = [Locale('en'), Locale('ar')];
  Locale _locale = const Locale('en');

  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';

  Future<void> init() async {
    try {
      final code = (await SharedPreferences.getInstance()).getString('ui_locale');
      if (code == 'ar' || code == 'en') _locale = Locale(code!);
    } catch (_) {}
    uiLanguage = _locale.languageCode;
  }

  Future<void> toggle() async {
    _locale = Locale(isArabic ? 'en' : 'ar');
    uiLanguage = _locale.languageCode;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance())
          .setString('ui_locale', _locale.languageCode);
    } catch (_) {}
  }
}
