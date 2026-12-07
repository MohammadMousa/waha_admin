import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waha_admin/utils/device_log_export.dart';

DeviceLog _log(int id, String device, String createdAt, String text) => (
      row: {
        'id': id,
        'deviceId': device.hashCode,
        'deviceName': device,
        'storeName': 'Main',
        'createdAt': createdAt,
        'sizeBytes': utf8.encode(text).length,
      },
      text: text,
    );

void main() {
  final logs = [
    _log(3, 'Kiosk B', '2026-12-02T10:00:00Z', 'b1\n'),
    _log(2, 'Kiosk A', '2026-12-03T10:00:00Z', 'a2'),
    _log(1, 'Kiosk A', '2026-12-01T10:00:00Z', 'a1\n'),
  ];

  test('merged text is grouped by device, oldest first, with headers', () {
    final lines = mergeLogs(logs).split('\n');
    final bodies = lines.where((l) => l.isNotEmpty && !l.startsWith('=====')).toList();
    expect(bodies, ['a1', 'a2', 'b1']);
    expect(lines.where((l) => l.startsWith('===== Device: ')).length, 3);
    expect(lines.first, contains('Device: Kiosk A | Store: Main | Date: 2026-12-0'));
  });

  test('zip holds one file per log and never reuses a name', () {
    final twins = [
      _log(7, 'كشك 1/2', '2026-12-01T10:00:00Z', 'first مرحبا'),
      _log(8, 'كشك 1/2', '2026-12-01T10:00:00Z', 'second'),
    ];
    final files = ZipDecoder().decodeBytes(zipLogs(twins)).files;
    expect(files.length, 2);
    expect(files.map((f) => f.name).toSet().length, 2);
    expect(files.first.name, startsWith('كشك_1_2_2026-12-01_'));
    expect(files.map((f) => utf8.decode(f.content as List<int>)), ['first مرحبا', 'second']);
  });

  test('bundle name carries the count and extension', () {
    expect(logBundleName(3, 'zip', DateTime(2026, 12, 7, 9, 5)),
        'device-logs_3_2026-12-07_0905.zip');
  });
}
