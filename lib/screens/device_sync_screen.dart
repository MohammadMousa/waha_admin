import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../router/routes.dart';
import '../services/api_client.dart';
import '../state/auth_state.dart';
import '../utils/number_format.dart';
import '../widgets/adaptive_shell.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/error_dialog.dart';
import '../widgets/framed_card.dart';

/// Per-organization settings of the tables devices pull (api level 7): each
/// can be switched off, and/or given an expiration period (how long a device
/// may go without checking it again). Reset removes a table's settings.
class DeviceSyncScreen extends StatefulWidget {
  const DeviceSyncScreen({super.key});

  @override
  State<DeviceSyncScreen> createState() => _DeviceSyncScreenState();
}

class _TableText {
  final String name;
  final String description;

  /// What goes wrong while the table is off or checked late.
  final String? risk;
  const _TableText(this.name, this.description, [this.risk]);
}

const _tableTexts = <String, _TableText>{
  'products': _TableText('Products', 'Items sold on devices, with their prices.',
      'New items and price changes reach devices late.'),
  'barcodes': _TableText('Barcodes', 'The barcodes devices use to find products.',
      'New barcodes reach devices late, so new items may not scan.'),
  'categories': _TableText('Categories', 'The groups products are listed under.'),
  'payment-methods': _TableText('Payment methods', 'The ways a customer can pay.',
      'A payment method you switch off on the server stays offered on devices.'),
  'store-payment-methods': _TableText(
      'Store payment methods',
      'Which payment methods each store offers.',
      'A payment method you switch off for a store stays offered on devices.'),
  'product-images': _TableText('Product images', 'Pictures of the products.'),
  'removals': _TableText(
      'Removals',
      'The list of deleted records, so devices delete them too.',
      'Deleted products and barcodes stay on devices.'),
};

_TableText _textFor(String table) => _tableTexts[table] ?? _TableText(table, '');

/// Whether Reset would change anything: off, an expiration period, or an own note.
bool _canReset(Map<String, dynamic> item) =>
    item['active'] == false ||
    '${item['expirationPeriod'] ?? ''}'.isNotEmpty ||
    item['customDescription'] == true;

// ── Expiration period: "30S", "5M", "2H", "1D" ──────────────────────────────

const _unitSeconds = {'S': 1, 'M': 60, 'H': 3600, 'D': 86400};
const _unitNames = {'S': 'second', 'M': 'minute', 'H': 'hour', 'D': 'day'};
const _minPeriodSeconds = 10;

int _maxPeriodDays(String table) => table == 'removals' ? 7 : 30;

(int, String)? _parsePeriod(String? period) {
  final m = RegExp(r'^(\d+)([SMHD])$').firstMatch((period ?? '').trim().toUpperCase());
  if (m == null) return null;
  final n = int.tryParse(m.group(1)!);
  return n == null ? null : (n, m.group(2)!);
}

String _periodWords(int n, String unit) =>
    '${fmtCount(n)} ${_unitNames[unit]}${n == 1 ? '' : 's'}';

class _DeviceSyncScreenState extends State<DeviceSyncScreen> {
  List<Map<String, dynamic>> _items = [];

  /// Minutes between device pulls; null when it could not be read.
  int? _intervalMinutes;
  final Set<String> _saving = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  String? get _token => context.read<AuthState>().token;

  void _redirectLogin() {
    context.read<AuthState>().logout();
    Navigator.of(context).pushReplacementNamed(Routes.login);
  }

  Future<void> _load() async {
    final token = _token;
    if (token == null) { _redirectLogin(); return; }
    setState(() { _loading = true; _error = null; });
    try {
      final items = await ApiClient().getSyncTables(token);
      final interval = await _readInterval(token);
      if (!mounted) return;
      setState(() {
        _items = items;
        _intervalMinutes = interval;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) { _redirectLogin(); return; }
      setState(() { _error = e.message; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  /// The organization's sync_pull_interval_minutes, or the server's default.
  /// Only a hint on this page, so a failure is not reported.
  Future<int?> _readInterval(String token) async {
    const key = 'sync_pull_interval_minutes';
    try {
      final own = await ApiClient().getOrganizationProperties(token);
      var value = own.where((p) => p['key'] == key).firstOrNull?['value'];
      if (value == null) {
        final known = await ApiClient().getOrganizationPropertyKeys(token);
        value = known.where((p) => p['key'] == key).firstOrNull?['default'];
      }
      return int.tryParse('${value ?? ''}');
    } catch (_) {
      return null;
    }
  }

  Future<void> _save(String table, Map<String, dynamic> changes) async {
    final token = _token;
    if (token == null) { _redirectLogin(); return; }
    setState(() => _saving.add(table));
    try {
      await ApiClient().putSyncTable(token, table, changes);
      if (!mounted) return;
      setState(() {
        _items = [
          for (final item in _items)
            if (item['table'] == table)
              {
                ...item,
                ...changes,
                if (changes.containsKey('description'))
                  'customDescription': '${changes['description'] ?? ''}'.isNotEmpty,
              }
            else
              item,
        ];
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) { _redirectLogin(); return; }
      await showErrorDialog(context, e.message);
    } catch (e) {
      if (mounted) await showErrorDialog(context, 'Save failed: $e');
    } finally {
      if (mounted) setState(() => _saving.remove(table));
    }
  }

  Future<bool> _confirm(
      {required String title, required String message, required String action}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded,
            color: Theme.of(ctx).colorScheme.error, size: 32),
        title: Text(title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Text(message),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true && mounted;
  }

  Future<void> _reset(List<Map<String, dynamic>> items) async {
    final tables = [for (final item in items) item['table'] as String];
    final names = tables.map((t) => _textFor(t).name).toList();
    final losesNote = items.any((i) => i['customDescription'] == true);
    final ok = await _confirm(
      title: tables.length == 1 ? 'Reset ${names.first}?' : 'Reset all?',
      message: '${tables.length == 1 ? '' : '${names.join(', ')}\n\n'}'
          'Switched on and checked at every sync again.'
          '${losesNote ? ' Your description is removed too.' : ''}',
      action: 'Reset',
    );
    if (!ok) return;
    final token = _token;
    if (token == null) { _redirectLogin(); return; }
    setState(() => _saving.addAll(tables));
    var done = 0;
    String? failure;
    try {
      for (final table in tables) {
        await ApiClient().deleteSyncTable(token, table);
        done++;
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) { _redirectLogin(); return; }
      failure = e.statusCode == 405 ? 'This server does not support Reset yet.' : e.message;
    } catch (e) {
      failure = 'Reset failed: $e';
    }
    // Read again: the server supplies the default descriptions.
    try {
      final fresh = await ApiClient().getSyncTables(token);
      if (mounted) setState(() => _items = fresh);
    } catch (e) {
      failure ??= 'Could not reload the settings: $e';
    }
    if (!mounted) return;
    setState(() => _saving.removeAll(tables));
    if (failure != null) {
      await showErrorDialog(
          context,
          tables.length == 1
              ? failure
              : '${fmtCount(done)} of ${fmtCount(tables.length)} tables were reset. $failure');
    }
  }

  Future<void> _toggle(Map<String, dynamic> item, bool active) async {
    final table = item['table'] as String;
    final text = _textFor(table);
    if (!active && item['sensitive'] == true) {
      final ok = await _confirm(
        title: 'Switch off ${text.name}?',
        message: '${text.risk ?? 'Changes stop reaching devices.'}\n\n'
            'This lasts as long as the table is off.',
        action: 'Switch off',
      );
      if (!ok) return;
    }
    await _save(table, {'active': active});
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final table = item['table'] as String;
    final text = _textFor(table);
    final changes = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _SyncTableDialog(item: item),
    );
    if (changes == null || changes.isEmpty || !mounted) return;
    if (item['sensitive'] == true && changes['expirationPeriod'] != null) {
      final ok = await _confirm(
        title: 'Check ${text.name} less often?',
        message: '${text.risk ?? 'Changes reach devices late.'}\n\n'
            'A change can wait until the expiration period has passed.',
        action: 'Save',
      );
      if (!ok) return;
    }
    await _save(table, changes);
  }

  Widget _tableCard(Map<String, dynamic> item, ColorScheme scheme) {
    final table = item['table'] as String;
    final text = _textFor(table);
    final active = item['active'] != false;
    final note = '${item['description'] ?? ''}'.trim();
    final raw = item['expirationPeriod'] as String?;
    final period = _parsePeriod(raw);
    final interval = _intervalMinutes;
    final noEffect = period != null &&
        interval != null &&
        period.$1 * _unitSeconds[period.$2]! <= interval * 60;
    final String schedule;
    if (!active) {
      schedule = 'Off: devices get no new changes';
    } else if (raw == null || raw.isEmpty) {
      schedule = 'Checked at every sync';
    } else {
      schedule = 'Expiration period: '
          '${period == null ? raw : _periodWords(period.$1, period.$2)}';
    }
    final small = TextStyle(fontSize: 12, color: scheme.onSurfaceVariant);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FramedCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text.name,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 3),
                  Text(note.isEmpty ? text.description : note, style: small),
                  const SizedBox(height: 8),
                  Text(schedule,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: active ? scheme.primary : scheme.error)),
                  if (active && noEffect) ...[
                    const SizedBox(height: 3),
                    Text(
                        'No effect: it is not longer than the sync interval '
                        '(${_periodWords(interval, 'M')}).',
                        style: small),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (_saving.contains(table))
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else ...[
              if (_canReset(item))
                IconButton(
                  icon: const Icon(Icons.restart_alt, size: 20),
                  tooltip: 'Reset',
                  onPressed: () => _reset([item]),
                ),
              Switch(value: active, onChanged: (v) => _toggle(item, v)),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                tooltip: 'Edit',
                onPressed: () => _edit(item),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      showErrorDialogLater(context, _error!);
      _error = null;
    }
    final scheme = Theme.of(context).colorScheme;
    final interval = _intervalMinutes;
    final resettable = _items.where(_canReset).toList();
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AdminSidebar(currentRoute: Routes.deviceSync),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: EdgeInsets.fromLTRB(pagePad(context), 24, pagePad(context), 100),
                    children: [
                      Text('Device Sync',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(
                        'Devices pick up a change here at their next sync'
                        '${interval == null ? '' : ' (every ${_periodWords(interval, 'M')})'}. '
                        'An expiration period only matters when it is longer than the sync interval.',
                        style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),
                      if (resettable.isNotEmpty) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.restart_alt, size: 18),
                            label: const Text('Reset all'),
                            onPressed: _saving.isEmpty ? () => _reset(resettable) : null,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (_items.isEmpty)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('Try again'),
                            onPressed: _load,
                          ),
                        )
                      else
                        for (final item in _items) _tableCard(item, scheme),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Edits one table's expiration period and note. Returns only what changed.
class _SyncTableDialog extends StatefulWidget {
  final Map<String, dynamic> item;
  const _SyncTableDialog({required this.item});

  @override
  State<_SyncTableDialog> createState() => _SyncTableDialogState();
}

class _SyncTableDialogState extends State<_SyncTableDialog> {
  late final String _table = widget.item['table'] as String;
  late final String? _oldPeriod = widget.item['expirationPeriod'] as String?;
  late final String _oldNote = '${widget.item['description'] ?? ''}'.trim();
  late final _periodCtrl =
      TextEditingController(text: _parsePeriod(_oldPeriod)?.$1.toString() ?? '');
  late final _noteCtrl = TextEditingController(text: _oldNote);
  late String _unit = _parsePeriod(_oldPeriod)?.$2 ?? 'H';

  @override
  void dispose() {
    _periodCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final number = _periodCtrl.text.trim();
    String? period;
    if (number.isNotEmpty) {
      final n = int.tryParse(number);
      final maxDays = _maxPeriodDays(_table);
      final seconds = n == null ? null : n * _unitSeconds[_unit]!;
      if (seconds == null || seconds < _minPeriodSeconds || seconds > maxDays * 86400) {
        showErrorDialog(
            context,
            'The expiration period must be between $_minPeriodSeconds seconds and $maxDays days.'
            '${_table == 'removals' ? '\n\nRemovals have a shorter limit, so that devices do not miss deletions.' : ''}');
        return;
      }
      period = '$n$_unit';
    }
    final note = _noteCtrl.text.trim();
    // A stored value this screen cannot read is left alone unless replaced.
    final keepUnreadable = number.isEmpty && _parsePeriod(_oldPeriod) == null;
    Navigator.pop(context, <String, dynamic>{
      if (!keepUnreadable && period != _oldPeriod?.toUpperCase()) 'expirationPeriod': period,
      if (note != _oldNote) 'description': note,
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = _textFor(_table);
    return AlertDialog(
      title: Text('Edit ${text.name}'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _periodCtrl,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(7),
                      ],
                      decoration: const InputDecoration(
                          labelText: 'Expiration period', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 130,
                    child: DropdownButtonFormField<String>(
                      value: _unit,
                      decoration: const InputDecoration(isDense: true),
                      items: const [
                        DropdownMenuItem(value: 'S', child: Text('Seconds')),
                        DropdownMenuItem(value: 'M', child: Text('Minutes')),
                        DropdownMenuItem(value: 'H', child: Text('Hours')),
                        DropdownMenuItem(value: 'D', child: Text('Days')),
                      ],
                      onChanged: (v) => setState(() => _unit = v ?? _unit),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'How long a device can go without checking this table again. '
                'Leave empty to check at every sync. '
                'From $_minPeriodSeconds seconds to ${_maxPeriodDays(_table)} days.',
                style: TextStyle(fontSize: 12, color: scheme.outline),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _noteCtrl,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: text.description,
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
