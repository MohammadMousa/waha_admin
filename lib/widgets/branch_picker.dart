import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_ext.dart';
import '../state/auth_state.dart';
import '../state/branch_state.dart';
import '../utils/localized_name.dart';
import 'adaptive_shell.dart';

/// The branch filter in the top bar; an icon with a menu on phones.
class BranchPicker extends StatelessWidget {
  final bool narrow;
  const BranchPicker({super.key, required this.narrow});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final branch = context.watch<BranchState>();
    final token = auth.token;
    if (token != null) {
      final owner = '$token|${auth.actingOrganization?.id}';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.read<BranchState>().ensureLoaded(owner, token);
      });
    }
    final choices = <(int?, String)>[
      (null, context.l.allBranches),
      for (final s in branch.stores)
        (s.id, parseLocalizedName(s.displayName, fallback: s.name)),
    ];
    final scheme = Theme.of(context).colorScheme;
    final label = choices.firstWhere((c) => c.$1 == branch.storeId, orElse: () => choices.first).$2;
    return PopupMenuButton<int>(
      style: narrow ? topBarButtonStyle(scheme) : null,
      tooltip: context.l.selectBranch,
      position: PopupMenuPosition.under,
      borderRadius: BorderRadius.circular(10),
      // -1 stands for "all": a menu cannot return null.
      onSelected: (id) => branch.select(id < 0 ? null : id),
      itemBuilder: (_) => [
        for (final (id, name) in choices)
          CheckedPopupMenuItem<int>(
              value: id ?? -1, checked: id == branch.storeId, child: Text(name)),
      ],
      icon: narrow
          ? Icon(branch.storeId == null ? Icons.store_outlined : Icons.store, size: 20)
          : null,
      child: narrow
          ? null
          : Container(
              height: kTopBarControl,
              constraints: const BoxConstraints(maxWidth: 230),
              padding: const EdgeInsetsDirectional.only(start: 12, end: 6),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                ),
                Icon(Icons.arrow_drop_down, size: 18, color: scheme.onSurfaceVariant),
              ]),
            ),
    );
  }
}
