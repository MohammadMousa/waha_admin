import 'package:flutter_test/flutter_test.dart';
import 'package:waha_admin/utils/localized_name.dart';

void main() {
  tearDown(() => uiLanguage = 'en');

  test('shows the name in the current language, else the other one', () {
    const names = {'en': 'Main', 'ar': 'الرئيسي'};
    expect(parseLocalizedName(names), 'Main');
    uiLanguage = 'ar';
    expect(parseLocalizedName(names), 'الرئيسي');
    expect(parseLocalizedName('{"en":"Only","ar":" "}'), 'Only');
    expect(parseLocalizedName(null, fallback: 'x'), 'x');
  });
}
