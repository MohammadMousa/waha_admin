import 'package:flutter_test/flutter_test.dart';
import 'package:waha_admin/utils/page_search.dart';

void main() {
  const pages = [
    ('Products Sales', 'Reporting'),
    ('Products', 'Catalog'),
    ('Missing Products', 'Catalog'),
    ('Categories', 'Catalog'),
  ];
  List<String> find(String q) =>
      [for (final p in searchPages(pages, q, label: (p) => p.$1, section: (p) => p.$2)) p.$1];

  test('the exact name comes first', () {
    expect(find('products'), ['Products', 'Products Sales', 'Missing Products']);
  });

  test('a section name lists its pages, and an empty query lists all', () {
    expect(find('catalog'), ['Products', 'Missing Products', 'Categories']);
    expect(find('  ').length, 4);
  });

  test('Arabic is found without the hamza or the dotted ta marbuta', () {
    List<String> ar(String q) =>
        searchPages(['الأجهزة', 'الفئات'], q, label: (p) => p, section: (_) => '');
    expect(ar('اجهزه'), ['الأجهزة']);
  });
}
