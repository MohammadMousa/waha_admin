import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_ext.dart';
import '../state/menu_prefs.dart';

/// Personal settings of this browser; each change applies at once.
Future<void> showPreferencesDialog(BuildContext context) => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l.preferences),
        content: SizedBox(
          width: 380,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(ctx.l.oneMenuGroup),
            subtitle: Text(ctx.l.oneMenuGroupHint),
            value: ctx.watch<MenuPrefs>().oneGroupOpen,
            onChanged: ctx.read<MenuPrefs>().setOneGroupOpen,
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.l.done)),
        ],
      ),
    );
