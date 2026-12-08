import 'package:flutter/foundation.dart';

import '../models/store.dart';
import '../services/api_client.dart';
import '../utils/localized_name.dart';

/// The branch picked in the top bar, shared by every screen that filters by
/// branch; null means all branches. Kept for the visit only, and forgotten when
/// the person or the organization changes.
class BranchState extends ChangeNotifier {
  int? _storeId;
  List<Store> _stores = const [];
  String? _owner;

  int? get storeId => _storeId;
  List<Store> get stores => _stores;

  void select(int? id) {
    if (id == _storeId) return;
    _storeId = id;
    notifyListeners();
  }

  /// Loads the branch list once for [owner] (sign-in plus organization).
  Future<void> ensureLoaded(String owner, String token) async {
    if (owner == _owner) return;
    final switched = _owner != null;
    _owner = owner;
    _stores = const [];
    if (switched) _storeId = null;
    notifyListeners();
    try {
      final stores = await ApiClient().getStoresForPicker(token);
      if (_owner != owner) return;
      _stores = stores;
      notifyListeners();
    } catch (_) {
      // The picker stays at "all branches"; the next screen asks again.
      if (_owner == owner) _owner = null;
    }
  }

  /// The full branch name for a short code (or any name) the server sent;
  /// the code itself when the branch is unknown.
  String nameFor(String? code, [int? id]) {
    for (final s in _stores) {
      if (s.id == id || (id == null && s.name == code)) {
        return parseLocalizedName(s.displayName, fallback: s.name);
      }
    }
    return code ?? '';
  }
}
