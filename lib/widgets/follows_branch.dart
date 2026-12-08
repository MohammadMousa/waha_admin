import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../state/branch_state.dart';

/// For screens filtered by the top bar's branch picker: [applyBranch] stores the
/// choice (called before the first load too) and [reloadForBranch] fetches again.
mixin FollowsBranch<T extends StatefulWidget> on State<T> {
  bool _branchSeen = false;
  int? _branchSeenId;

  void applyBranch(int? id);
  void reloadForBranch();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id = Provider.of<BranchState>(context).storeId;
    if (!_branchSeen) {
      _branchSeen = true;
      _branchSeenId = id;
      applyBranch(id);
    } else if (id != _branchSeenId) {
      _branchSeenId = id;
      applyBranch(id);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) reloadForBranch();
      });
    }
  }
}
