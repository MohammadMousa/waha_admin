import 'package:flutter/material.dart';

/// Sideways scrolling for wide tables, with a bar that stays visible so hidden
/// columns can be seen to exist.
class HScroll extends StatefulWidget {
  final Widget child;
  const HScroll({super.key, required this.child});

  @override
  State<HScroll> createState() => _HScrollState();
}

class _HScrollState extends State<HScroll> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          child: widget.child,
        ),
      );
}
