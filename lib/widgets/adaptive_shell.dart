import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';
import '../state/theme_state.dart';
import 'admin_sidebar.dart';
import 'command_palette.dart';
import 'nav_model.dart';

/// Below this width the admin uses its phone layout.
const double kNarrowWidth = 700;

/// What a screen tells the shell around it: its title and its menu entry.
class ShellScope extends InheritedWidget {
  final ValueNotifier<String?> title;
  final ValueNotifier<String?> route;
  const ShellScope(
      {super.key, required this.title, required this.route, required super.child});

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  // Both are called while the screen builds, so the change waits for the frame.
  void reportTitle(String value) => _set(title, value);
  void reportRoute(String value) => _set(route, value);

  void _set(ValueNotifier<String?> target, String value) {
    if (target.value == value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => target.value = value);
  }

  @override
  bool updateShouldNotify(ShellScope old) => false;
}

/// A screen's heading. Inside the shell it is shown in the top bar, beside the
/// menu button; outside it (no shell) it is drawn in place.
class PageTitle extends StatelessWidget {
  final String text;
  const PageTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final shell = ShellScope.maybeOf(context);
    if (shell == null) {
      return Text(text,
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700));
    }
    shell.reportTitle(text);
    return const SizedBox.shrink();
  }
}

/// Wraps every signed-in screen: the maroon menu (pinned on wide screens, a
/// slide-out panel on phones) and the top bar.
class AdaptiveShell extends StatefulWidget {
  final String currentRoute;
  final Widget child;
  const AdaptiveShell({super.key, required this.currentRoute, required this.child});

  @override
  State<AdaptiveShell> createState() => _AdaptiveShellState();
}

class _AdaptiveShellState extends State<AdaptiveShell> {
  final _title = ValueNotifier<String?>(null);
  final _route = ValueNotifier<String?>(null);
  final _scaffold = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _title.dispose();
    _route.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    final keys = HardwareKeyboard.instance;
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.keyK ||
        !(keys.isControlPressed || keys.isMetaPressed) ||
        ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }
    showCommandPalette(context);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < kNarrowWidth;
    Widget menu({bool inDrawer = false}) => ValueListenableBuilder<String?>(
          valueListenable: _route,
          builder: (_, route, _) => AdminSidebar(
            currentRoute: route ?? widget.currentRoute,
            inDrawer: inDrawer,
            pinned: !inDrawer,
          ),
        );
    final page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TopBar(
          narrow: narrow,
          title: _title,
          route: _route,
          fallbackRoute: widget.currentRoute,
          onMenu: narrow ? () => _scaffold.currentState?.openDrawer() : toggleSidebar,
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: ShellScope(title: _title, route: _route, child: widget.child),
          ),
        ),
      ],
    );
    return Scaffold(
      key: _scaffold,
      drawer: narrow
          ? Drawer(width: 290, child: SafeArea(child: menu(inDrawer: true)))
          : null,
      body: narrow
          ? page
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [menu(), Expanded(child: page)],
            ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final bool narrow;
  final ValueNotifier<String?> title;
  final ValueNotifier<String?> route;
  final String fallbackRoute;
  final VoidCallback onMenu;
  const _TopBar({
    required this.narrow,
    required this.title,
    required this.route,
    required this.fallbackRoute,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final auth = context.watch<AuthState>();
    final dark = theme.brightness == Brightness.dark;
    final outlined = IconButton.styleFrom(
      side: BorderSide(color: scheme.outlineVariant),
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
    return Material(
      color: scheme.surfaceContainerLowest,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 60,
          padding: EdgeInsets.symmetric(horizontal: narrow ? 8 : 20),
          decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: scheme.outlineVariant))),
          child: Row(children: [
            ValueListenableBuilder<bool>(
              valueListenable: sidebarCollapsed,
              builder: (_, collapsed, _) => IconButton(
                style: outlined,
                tooltip: narrow
                    ? 'Menu'
                    : (collapsed ? 'Expand menu' : 'Collapse menu'),
                icon: narrow
                    ? const Icon(Icons.menu, size: 20)
                    : _PanelIcon(collapsed: collapsed, color: scheme.onSurfaceVariant),
                onPressed: onMenu,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([title, route]),
                builder: (_, _) => Text(
                  title.value ?? navLabel(auth, route.value ?? fallbackRoute) ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: narrow ? 16 : 19, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (narrow)
              IconButton(
                tooltip: 'Search pages',
                icon: const Icon(Icons.search, size: 20),
                onPressed: () => showCommandPalette(context),
              )
            else
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: scheme.onSurfaceVariant,
                  backgroundColor: scheme.surface,
                  side: BorderSide(color: scheme.outlineVariant),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Search…   Ctrl K'),
                onPressed: () => showCommandPalette(context),
              ),
            const SizedBox(width: 8),
            IconButton(
              style: outlined,
              tooltip: dark ? 'Light mode' : 'Dark mode',
              icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  size: 20),
              onPressed: () => context.read<ThemeState>().toggle(theme.brightness),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The menu button on wide screens: a window with its side panel, and an arrow
/// showing which way the panel will go. Mirrored for right-to-left.
class _PanelIcon extends StatelessWidget {
  final bool collapsed;
  final Color color;
  const _PanelIcon({required this.collapsed, required this.color});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size(20, 20),
        painter: _PanelPainter(
            collapsed, color, Directionality.of(context) == TextDirection.rtl),
      );
}

class _PanelPainter extends CustomPainter {
  final bool collapsed;
  final Color color;
  final bool rtl;
  const _PanelPainter(this.collapsed, this.color, this.rtl);

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
        RRect.fromLTRBR(1.5, 2.5, 18.5, 17.5, const Radius.circular(4)), line);
    canvas.drawLine(const Offset(7.5, 2.5), const Offset(7.5, 17.5), line);
    final tip = collapsed ? 14.5 : 11.0;
    final tail = collapsed ? 11.0 : 14.5;
    canvas.drawPath(
        Path()
          ..moveTo(tail, 7)
          ..lineTo(tip, 10)
          ..lineTo(tail, 13),
        line);
  }

  @override
  bool shouldRepaint(_PanelPainter old) =>
      old.collapsed != collapsed || old.color != color || old.rtl != rtl;
}

/// Outer side padding of a page: tighter on phones.
double pagePad(BuildContext context) =>
    MediaQuery.sizeOf(context).width < kNarrowWidth ? 12 : 24;

/// A row on wide screens; on phones the same children wrap onto several lines
/// (spacers and fixed gaps are dropped, the wrap supplies the spacing).
Widget adaptiveRow(BuildContext context, {required List<Widget> children}) {
  if (MediaQuery.sizeOf(context).width >= kNarrowWidth) return Row(children: children);
  return Wrap(
    alignment: WrapAlignment.start,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final w in children)
        if (w is! Spacer && !(w is SizedBox && w.child == null)) w,
    ],
  );
}
