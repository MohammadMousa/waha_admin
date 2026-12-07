import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:intl/intl.dart';

import 'number_format.dart';

/// Builds the files offered on the Device logs page.

/// Most logs that can be merged into one text file; a zip has no such limit.
const kMaxMergedLogs = 5;

/// One log row of `GET /api/logs` together with its text.
typedef DeviceLog = ({Map<String, dynamic> row, String text});

final _headerDate = DateFormat('yyyy-MM-dd HH:mm');
final _fileDate = DateFormat('yyyy-MM-dd_HHmm');

String _device(Map<String, dynamic> row) =>
    '${row['deviceName'] ?? row['deviceId'] ?? 'device'}';

DateTime? _createdAt(Map<String, dynamic> row) =>
    DateTime.tryParse('${row['createdAt']}')?.toLocal();

/// Device name and date, safe as a file name (non-Latin names are kept).
String _baseName(Map<String, dynamic> row) {
  final device = _device(row).trim().replaceAll(RegExp(r'[\\/:*?"<>|\s\x00-\x1F]+'), '_');
  final date = _createdAt(row);
  return '${device}_${date == null ? row['id'] : _fileDate.format(date)}';
}

String logFileName(Map<String, dynamic> row) => '${_baseName(row)}.txt';

/// Name of a merged file or a zip holding [count] logs.
String logBundleName(int count, String extension, DateTime now) =>
    'device-logs_${count}_${_fileDate.format(now)}.$extension';

/// Grouped by device, oldest first, so each device reads in time order.
List<DeviceLog> _sorted(List<DeviceLog> logs) => [...logs]..sort((a, b) {
    var c = _device(a.row).compareTo(_device(b.row));
    if (c != 0) return c;
    c = '${a.row['deviceId']}'.compareTo('${b.row['deviceId']}');
    if (c != 0) return c;
    final x = _createdAt(a.row), y = _createdAt(b.row);
    c = x == null || y == null ? 0 : x.compareTo(y);
    if (c != 0) return c;
    return ((a.row['id'] as num?) ?? 0).compareTo((b.row['id'] as num?) ?? 0);
  });

/// All logs in one text, each under a header line.
String mergeLogs(List<DeviceLog> logs) {
  final out = StringBuffer();
  for (final log in _sorted(logs)) {
    final row = log.row;
    final date = _createdAt(row);
    if (out.isNotEmpty) out.write('\n');
    out.writeln('===== Device: ${_device(row)} | Store: ${row['storeName'] ?? '—'}'
        ' | Date: ${date == null ? '—' : _headerDate.format(date)}'
        ' | Size: ${fmtSize(row['sizeBytes'])} =====');
    out.write(log.text);
    if (!log.text.endsWith('\n')) out.write('\n');
  }
  return out.toString();
}

/// One .txt file per log. Logs that would share a name get their id added.
List<int> zipLogs(List<DeviceLog> logs) {
  final archive = Archive();
  final used = <String>{};
  for (final log in _sorted(logs)) {
    var name = logFileName(log.row);
    if (!used.add(name)) {
      name = '${_baseName(log.row)}_${log.row['id']}.txt';
      used.add(name);
    }
    archive.addFile(ArchiveFile.bytes(name, utf8.encode(log.text)));
  }
  return ZipEncoder().encode(archive);
}
