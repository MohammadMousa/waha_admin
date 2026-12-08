import 'package:flutter/material.dart';

/// A row of choices in a soft pill, the chosen one filled.
class PillTabs<T> extends StatelessWidget {
  final List<(T, String)> tabs;
  final T selected;
  final ValueChanged<T> onSelected;
  const PillTabs(
      {super.key, required this.tabs, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
          color: scheme.primaryContainer, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (value, label) in tabs)
            Material(
              color: value == selected ? scheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(99),
              child: InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: () => onSelected(value),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  child: Text(label,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: value == selected ? scheme.onPrimary : scheme.primary)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
