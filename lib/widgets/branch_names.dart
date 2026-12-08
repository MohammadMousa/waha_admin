import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';
import '../state/branch_state.dart';

/// Call at the top of a screen's build that shows branch names: loads the
/// branch list and redraws when it arrives.
void watchBranches(BuildContext context) {
  context.watch<BranchState>();
  final auth = context.read<AuthState>();
  final token = auth.token;
  if (token == null) return;
  final owner = '$token|${auth.actingOrganization?.id}';
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) context.read<BranchState>().ensureLoaded(owner, token);
  });
}

/// The branch's full name for the short code the server sent.
String branchName(BuildContext context, String? code) =>
    code == null || code.isEmpty ? '—' : context.read<BranchState>().nameFor(code);
