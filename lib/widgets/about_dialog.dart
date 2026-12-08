import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n_ext.dart';
import '../config/app_config.dart';
import '../services/app_info.dart';

/// "About" pop-up: version, build number, build time and API host, with a
/// Copy button.
Future<void> showAboutInfoDialog(BuildContext context) async {
  final text = 'app:     Waha Admin\n'
      'version: ${AppInfo.version}\n'
      'build:   ${AppInfo.buildNumber}\n'
      'built:   ${AppInfo.buildTime}\n'
      'host:    ${AppConfig.apiBaseUrl}';
  var copied = false;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => AlertDialog(
        title: Text(ctx.l.about),
        content: SelectableText(
          text,
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              setSt(() => copied = true);
            },
            child: Text(copied ? ctx.l.copied : ctx.l.copy),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.l.close)),
        ],
      ),
    ),
  );
}
