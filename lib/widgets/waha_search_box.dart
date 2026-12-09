import 'package:flutter/material.dart';

import 'waha_filter_controls.dart';

/// The one search box every toolbar uses: border, height, magnifier, text
/// field and trailing widget (clear ×, spinner). [WahaSearchField] and
/// [ProductSearchField] are thin wrappers over it, so the look and the
/// vertical centering are fixed in a single place.
class WahaSearchBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hintText;
  final double width;
  final IconData icon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;

  /// Shown at the end of the box (clear button, spinner); null for nothing.
  final Widget? trailing;

  const WahaSearchBox({
    super.key,
    required this.controller,
    required this.hintText,
    this.focusNode,
    this.width = 220,
    this.icon = Icons.search,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
        fontSize: kWahaFilterControlFontSize, color: scheme.onSurface);
    // The border is drawn here, not by the TextField, so the height matches
    // WahaFilterDropdown exactly. The TextField fills the box height and
    // centres its single line itself (expands + zero padding) instead of
    // relying on the line box of the font, which sat low.
    return Container(
      width: width,
      height: kWahaFilterControlHeight,
      padding: kWahaFilterControlPadding,
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline),
        borderRadius: kWahaFilterControlRadius,
        color: scheme.surface,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: scheme.outline),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              onTap: onTap,
              expands: true,
              maxLines: null,
              minLines: null,
              textAlignVertical: TextAlignVertical.center,
              style: style,
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.only(bottom: 4),
                hintText: hintText,
                hintStyle: style.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
