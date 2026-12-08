import 'package:flutter/material.dart';

import 'adaptive_shell.dart';

/// A long name in a table cell: one line in a fixed width on wide screens; on
/// phones narrower and wrapping to two lines, so later columns stay in sight.
Widget tableText(BuildContext context, String text,
    {required double width, required double narrow}) {
  final phone = MediaQuery.sizeOf(context).width < kNarrowWidth;
  return Tooltip(
    message: text,
    child: SizedBox(
      width: phone ? narrow : width,
      child: Text(text,
          maxLines: phone ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: phone ? const TextStyle(fontSize: 12, height: 1.25) : null),
    ),
  );
}
