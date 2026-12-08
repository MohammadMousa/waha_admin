import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'preferences_dialog.dart';
import 'theme_icon.dart';
import '../state/theme_state.dart';
import '../state/menu_prefs.dart';
import '../l10n/l10n_ext.dart';
import '../router/routes.dart';
import '../services/api_client.dart';
import '../state/auth_state.dart';
import '../theme/brand.dart';
import '../utils/role_labels.dart';
import 'error_dialog.dart';
import 'about_dialog.dart';
import 'adaptive_shell.dart';
import 'nav_model.dart';

// The shell of every route mounts its own sidebar and each route owns its own
// PageStorageBucket (see Flutter's ModalRoute), so a PageStorageKey alone
// can't carry the nav scroll position across screens. This static offset is
// shared app-wide instead, read on mount and updated as the user scrolls.
double _navScrollOffset = 0;

// Collapsed (icon-only) sidebar on wide screens. App-wide for the same reason,
// and remembered between launches.
final ValueNotifier<bool> sidebarCollapsed = ValueNotifier(false);
bool _collapsedLoaded = false;

/// The button beside the screen title.
Future<void> toggleSidebar() async {
  sidebarCollapsed.value = !sidebarCollapsed.value;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('admin_sidebar_collapsed', sidebarCollapsed.value);
  } catch (_) {}
}
const _kExpandedWidth = 264.0;
const _kCollapsedWidth = 72.0;

/// Tells the nav items whether to draw themselves icon-only.
class _SidebarMode extends InheritedWidget {
  final bool compact;
  const _SidebarMode({required this.compact, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SidebarMode>()?.compact ?? false;

  @override
  bool updateShouldNotify(_SidebarMode old) => old.compact != compact;
}

class AdminSidebar extends StatefulWidget {
  final String currentRoute;

  /// True when shown inside the phone slide-out panel (full width).
  final bool inDrawer;

  /// True for the one the shell pins beside the page. A screen's own
  /// `AdminSidebar` draws nothing; it only names the menu entry to highlight.
  final bool pinned;
  const AdminSidebar(
      {super.key, required this.currentRoute, this.inDrawer = false, this.pinned = false});

  bool get _draws => inDrawer || pinned;

  @override
  State<AdminSidebar> createState() => _AdminSidebarState();
}

/// Screens that make sense without a picked organization.
const _orgFreeRoutes = {
  Routes.organizations,
  Routes.systemConfig,
  Routes.systemAudit,
  Routes.profile,
};

class _AdminSidebarState extends State<AdminSidebar> {
  late final ScrollController _navController;

  @override
  void initState() {
    super.initState();
    _navController = ScrollController(initialScrollOffset: _navScrollOffset);
    _navController.addListener(() => _navScrollOffset = _navController.offset);
    sidebarCollapsed.addListener(_onCollapsedChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget._draws) {
        _loadAvatar();
        _loadOrganizationName();
      }
    });
    if (!_collapsedLoaded) {
      _collapsedLoaded = true;
      SharedPreferences.getInstance().then((prefs) {
        sidebarCollapsed.value = prefs.getBool('admin_sidebar_collapsed') ?? false;
      }).catchError((_) {});
    }
  }

  /// The organization as a flat badge. The arrows show only when the person can
  /// switch to another one.
  Widget _organizationBadge(BuildContext context, String name, {bool switchable = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 9, 10, 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.business_outlined, size: 16, color: AppColors.gold),
          const SizedBox(width: 8),
          Expanded(
            child: Text(name,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurface)),
          ),
          if (switchable)
            Icon(Icons.unfold_more, size: 16, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }

  /// Own picture for the user card (api level 5), fetched once per sign-in.
  Future<void> _loadAvatar() async {
    if (!mounted) return;
    final auth = context.read<AuthState>();
    final token = auth.token;
    if (token == null || auth.apiLevel < 5 || auth.avatarLoaded) return;
    try {
      final p = await ApiClient().getProfile(token);
      if (mounted) auth.setAvatar((p['avatarResourceId'] as num?)?.toInt());
    } catch (_) {
      // The initial letter stays; nothing else depends on it.
    }
  }

  /// The badge's name for those who cannot switch organization; others keep
  /// the app name, as the server only tells store managers.
  Future<void> _loadOrganizationName() async {
    if (!mounted) return;
    final auth = context.read<AuthState>();
    final token = auth.token;
    if (token == null ||
        auth.isSuperAdmin ||
        auth.organizationNameLoaded ||
        !auth.hasPermission('MANAGE_STORES')) {
      return;
    }
    try {
      final info = await ApiClient().getOrganizationInfo(token);
      if (mounted && auth.token == token) auth.setOrganizationName(info['name']?.toString());
    } catch (_) {
      // The app name stays.
    }
  }

  /// The menu route whose group was last opened by itself.
  String? _openedFor;

  /// Opens the current page's group once per page, and keeps to a single open
  /// group when the person prefers that.
  void _syncGroups(List<NavSection> sections, bool onlyOne) {
    final holder = sections
        .where((s) => s.pages.length > 1 && s.pages.any((p) => p.route == widget.currentRoute))
        .map((s) => s.title)
        .firstOrNull;
    if (_openedFor != widget.currentRoute) {
      _openedFor = widget.currentRoute;
      if (holder != null) {
        if (onlyOne) _openGroups.clear();
        _openGroups.add(holder);
      }
    }
    if (onlyOne && _openGroups.length > 1) {
      final keep = _openGroups.contains(holder) ? holder! : _openGroups.last;
      _openGroups
        ..clear()
        ..add(keep);
    }
  }

  void _toggleGroup(String title, bool onlyOne) => setState(() {
        if (_openGroups.remove(title)) return;
        if (onlyOne) _openGroups.clear();
        _openGroups.add(title);
      });

  void _onCollapsedChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _pickOrganization(AuthState auth, int? id) {
    if (id == null || id == auth.actingOrganization?.id) return;
    context.read<AuthState>().selectOrganization(
        auth.organizations.firstWhere((o) => o.id == id));
    // Reload the current screen for the new organization; from the
    // Organizations screen go on to the dashboard.
    Navigator.of(context).pushReplacementNamed(
        widget.currentRoute == Routes.organizations ? Routes.dashboard : widget.currentRoute);
  }

  @override
  void dispose() {
    sidebarCollapsed.removeListener(_onCollapsedChanged);
    _navController.dispose();
    super.dispose();
  }

  /// Reloads role and permissions from the server; a gone session signs out.
  Future<void> _refreshSession(BuildContext context) async {
    final auth = context.read<AuthState>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l;
    try {
      await auth.refreshSession();
      messenger.showSnackBar(SnackBar(content: Text(l.sessionRefreshed)));
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        auth.logout();
        nav.pushReplacementNamed(Routes.login);
      } else if (context.mounted) {
        showErrorDialog(context, e.message);
      }
    } catch (e) {
      if (context.mounted) showErrorDialog(context, l.sessionRefreshFailed('$e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget._draws) {
      ShellScope.maybeOf(context)?.reportRoute(widget.currentRoute);
      return const SizedBox.shrink();
    }
    final auth = context.watch<AuthState>();
    // A super-admin with several organizations and none picked would only see
    // empty data on org-scoped screens: send them to pick one first.
    if (auth.needsOrganizationPick && !_orgFreeRoutes.contains(widget.currentRoute)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && context.read<AuthState>().needsOrganizationPick) {
          Navigator.of(context).pushReplacementNamed(Routes.organizations);
        }
      });
    }
    return Theme(
      data: sidebarTheme(Theme.of(context)),
      child: Builder(builder: (themed) => _panel(themed, auth)),
    );
  }

  Widget _panel(BuildContext context, AuthState auth) {
    final app = Theme.of(this.context);
    final currentRoute = widget.currentRoute;
    final scheme = Theme.of(context).colorScheme;
    final canSwitch = auth.isSuperAdmin && auth.organizations.isNotEmpty;
    final orgName = auth.organizationName ?? auth.appName;
    final prefs = this.context.watch<MenuPrefs>();
    final username = auth.username;
    if (username != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) this.context.read<MenuPrefs>().ensureLoaded(username);
      });
    }
    final sections = buildNav(auth, this.context.l);
    _syncGroups(sections, prefs.oneGroupOpen);
    final collapsedWanted = !widget.inDrawer && sidebarCollapsed.value;
    return Material(
      color: scheme.surface,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        clipBehavior: Clip.hardEdge,
        decoration: const BoxDecoration(),
        width: widget.inDrawer
            ? double.infinity
            : (collapsedWanted ? _kCollapsedWidth : _kExpandedWidth),
        // The icon-only layout takes over once the width is small enough, so
        // nothing overflows while the width animates.
        child: LayoutBuilder(builder: (context, box) {
          final compact = !widget.inDrawer && box.maxWidth < 150;
          final mark = Container(
            width: 42,
            height: 42,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(11)),
            child: Image.asset('assets/brand/mark.png', filterQuality: FilterQuality.medium),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (compact) ...[
                Padding(padding: const EdgeInsets.fromLTRB(0, 14, 0, 6), child: Center(child: mark)),
                if (canSwitch)
                  Theme(
                    data: app,
                    child: PopupMenuButton<int>(
                      tooltip: auth.actingOrganization?.name ?? context.l.pickOrganization,
                      icon: Icon(Icons.business, color: scheme.onSurface),
                      onSelected: (id) => _pickOrganization(auth, id),
                      itemBuilder: (_) => [
                        for (final o in auth.organizations)
                          CheckedPopupMenuItem<int>(
                            value: o.id,
                            checked: o.id == auth.actingOrganization?.id,
                            child: Text(o.name),
                          ),
                      ],
                    ),
                  )
                else
                  Tooltip(
                    message: orgName,
                    child: SizedBox(
                      height: 40,
                      child: Icon(Icons.business_outlined, color: scheme.onSurfaceVariant),
                    ),
                  ),
              ] else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Row(children: [
                    mark,
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Waha',
                            style: TextStyle(
                                fontSize: 17,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface)),
                        const Text('ADMIN',
                            style: TextStyle(
                                fontSize: 10,
                                letterSpacing: 1.6,
                                fontWeight: FontWeight.w600,
                                color: AppColors.gold)),
                      ],
                    ),
                    if (widget.inDrawer) ...[
                      const Spacer(),
                      LanguageButton(style: _drawerButton(scheme)),
                      const SizedBox(width: 8),
                      IconButton(
                        style: _drawerButton(scheme),
                        tooltip: app.brightness == Brightness.dark
                            ? context.l.lightMode
                            : context.l.darkMode,
                        icon: const ThemeIcon(),
                        onPressed: () => this.context.read<ThemeState>().toggle(app.brightness),
                      ),
                    ],
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                  child: canSwitch
                      ? Theme(
                          data: app,
                          child: PopupMenuButton<int>(
                            tooltip: context.l.pickOrganization,
                            position: PopupMenuPosition.under,
                            borderRadius: BorderRadius.circular(10),
                            onSelected: (id) => _pickOrganization(auth, id),
                            itemBuilder: (_) => [
                              for (final o in auth.organizations)
                                CheckedPopupMenuItem<int>(
                                  value: o.id,
                                  checked: o.id == auth.actingOrganization?.id,
                                  child: Text(o.name),
                                ),
                            ],
                            // Drawn in the sidebar's colours, not the menu's.
                            child: Theme(
                              data: Theme.of(context),
                              child: _organizationBadge(context,
                                  auth.actingOrganization?.name ?? context.l.pickOrganization,
                                  switchable: true),
                            ),
                          ),
                        )
                      : orgName.isEmpty
                          ? const SizedBox.shrink()
                          : _organizationBadge(context, orgName),
                ),
              ],
              Expanded(
                child: _SidebarMode(
                  compact: compact,
                  child: ListView(
                    controller: _navController,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      for (final s in sections)
                        _NavGroup(s.title, s.icon,
                            current: currentRoute,
                            open: _openGroups.contains(s.title),
                            onToggle: () => _toggleGroup(s.title, prefs.oneGroupOpen),
                            children: [
                          for (final p in s.pages)
                            _NavItem(
                              icon: p.icon,
                              label: p.label,
                              route: p.route,
                              current: currentRoute,
                              indent: true,
                            ),
                        ]),
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: scheme.outlineVariant),
              _userMenu(context, compact, auth.username ?? '', auth.roleName, currentRoute),
            ],
          );
        }),
      ),
    );
  }

  /// Language and light/dark buttons at the top of the phone menu.
  ButtonStyle _drawerButton(ColorScheme scheme) => IconButton.styleFrom(
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        fixedSize: const Size.square(kTopBarControl),
        minimumSize: const Size.square(kTopBarControl),
        padding: EdgeInsets.zero,
      );

  /// Signed-in user at the bottom; tapping opens profile, about, refresh and sign out.
  Widget _userMenu(
      BuildContext context, bool compact, String username, String? roleName, String currentRoute) {
    final scheme = Theme.of(context).colorScheme;
    final initial = username.isEmpty ? '' : username.characters.first.toUpperCase();
    final avatarId = context.watch<AuthState>().avatarResourceId;
    final avatar = CircleAvatar(
      radius: 16,
      backgroundColor: AppColors.gold,
      foregroundImage:
          avatarId == null ? null : NetworkImage(ApiClient().resourceUrl(avatarId)),
      onForegroundImageError: avatarId == null ? null : (_, _) {},
      child: initial.isEmpty
          ? const Icon(Icons.person_outline, size: 18, color: AppColors.seed)
          : Text(initial,
              style: const TextStyle(color: AppColors.seed, fontWeight: FontWeight.w700)),
    );
    final side = Theme.of(context);
    final app = Theme.of(this.context);
    final menu = PopupMenuButton<String>(
      tooltip: compact ? '$username · ${roleDisplayName(context.l, roleName)}' : '',
      // Opens above the card (beside it when collapsed) so the pointer never
      // lands on an item, Sign out in particular.
      position: PopupMenuPosition.over,
      offset: Offset(
          (compact ? _kCollapsedWidth : 8) * (Directionality.of(context) == TextDirection.rtl ? -1 : 1),
          -300),
      onSelected: (v) {
        switch (v) {
          case 'profile':
            if (currentRoute != Routes.profile) {
              Navigator.of(context).pushNamed(Routes.profile);
            }
          case 'preferences':
            showPreferencesDialog(this.context);
          case 'about':
            showAboutInfoDialog(this.context);
          case 'refresh':
            _refreshSession(this.context);
          case 'signout':
            context.read<AuthState>().logout();
            Navigator.of(context).pushReplacementNamed(Routes.login);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
            value: 'profile',
            child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline, size: 20),
                title: Text(context.l.navProfile))),
        PopupMenuItem(
            value: 'preferences',
            child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune, size: 20),
                title: Text(context.l.preferences))),
        PopupMenuItem(
            value: 'about',
            child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.info_outline, size: 20),
                title: Text(context.l.about))),
        PopupMenuItem(
            value: 'refresh',
            child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.sync, size: 20),
                title: Text(context.l.refreshPermissions))),
        const PopupMenuDivider(),
        PopupMenuItem(
            value: 'signout',
            child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.logout_outlined, size: 20, color: app.colorScheme.error),
                title: Text(context.l.signOut, style: TextStyle(color: app.colorScheme.error)))),
      ],
      child: Theme(
        data: side,
        child: compact
          ? SizedBox(height: 56, width: double.infinity, child: Center(child: avatar))
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  avatar,
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(username,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        Text(roleDisplayName(context.l, roleName),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  Icon(Icons.unfold_more, size: 18, color: scheme.outline),
                ],
              ),
            ),
      ),
    );
    return Theme(data: app, child: menu);
  }
}

/// Groups that are open, kept app-wide for the same reason as the nav
/// scroll offset: every screen mounts its own sidebar.
final Set<String> _openGroups = {};

/// Collapsible sidebar section; the sidebar decides which ones are open.
class _NavGroup extends StatelessWidget {
  final String title;
  final IconData icon;
  final String current;
  final bool open;
  final VoidCallback onToggle;
  final List<Widget> children;
  const _NavGroup(this.title, this.icon,
      {required this.current,
      required this.open,
      required this.onToggle,
      required this.children});

  bool get _holdsCurrent => children.any((c) => c is _NavItem && c.route == current);

  @override
  Widget build(BuildContext context) {
    // A group whose items are all hidden by permissions is not shown at all.
    if (children.isEmpty) return const SizedBox.shrink();
    // A group left with a single item is just a link: no extra nesting.
    if (children.length == 1 && children.first is _NavItem) {
      final only = children.first as _NavItem;
      return _NavItem(
        icon: only.icon,
        label: only.label,
        route: only.route,
        current: only.current,
        topLevel: true,
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final active = _holdsCurrent;
    final color = active ? scheme.primary : scheme.onSurface;
    if (_SidebarMode.of(context)) {
      // Icon only; the items open in a floating menu beside the sidebar, drawn
      // in the app's colours rather than the sidebar's.
      final items = children.whereType<_NavItem>().toList();
      final app = Theme.of(Navigator.of(context).context);
      return Material(
        color: active ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: Theme(
          data: app,
          child: PopupMenuButton<String>(
            tooltip: title,
            position: PopupMenuPosition.over,
            offset: Offset(
                Directionality.of(context) == TextDirection.rtl ? -_kCollapsedWidth : _kCollapsedWidth, 0),
            onSelected: (route) {
              if (route != current) {
                Navigator.of(context).pushReplacementNamed(route);
              }
            },
            itemBuilder: (_) => [
              for (final i in items)
                PopupMenuItem<String>(
                  value: i.route,
                  child: Row(children: [
                    Icon(i.icon,
                        size: 18,
                        color: i.route == current
                            ? app.colorScheme.primary
                            : app.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Text(i.label,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                i.route == current ? FontWeight.w600 : FontWeight.normal)),
                  ]),
                ),
            ],
            child: SizedBox(
              height: 48,
              width: double.infinity,
              child: Icon(icon,
                  size: 22, color: active ? scheme.primary : scheme.onSurfaceVariant),
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          child: Material(
          // A closed section holding the current page stays marked.
          color: active && !open ? scheme.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onToggle,
            child: Container(
              decoration: _selectedEdge(active && !open),
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(title,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: color)),
                  ),
                  Icon(open ? Icons.expand_more : Icons.chevron_right,
                      size: 18, color: active ? scheme.primary : scheme.outline),
                ],
              ),
            ),
          ),
        ),
        ),
        if (open) ...children,
      ],
    );
  }
}

/// The gold line on the leading side of the selected entry.
BoxDecoration? _selectedEdge(bool selected) => selected
    ? const BoxDecoration(
        border: BorderDirectional(start: BorderSide(color: AppColors.gold, width: 3)))
    : null;

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String route;
  final String current;
  final bool indent;

  /// Top-level link (not inside a group): drawn like a group header.
  final bool topLevel;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.route,
    required this.current,
    this.indent = false,
    this.topLevel = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selected = current == route;
    if (_SidebarMode.of(context)) {
      return Material(
        color: selected ? scheme.primaryContainer : Colors.transparent,
        child: Tooltip(
          message: label,
          child: InkWell(
            onTap: () {
              if (!selected) {
                Navigator.of(context).pushReplacementNamed(route);
              }
            },
            child: SizedBox(
              height: 48,
              width: double.infinity,
              child: Icon(icon,
                  size: 22, color: selected ? scheme.primary : scheme.onSurfaceVariant),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      child: Material(
        color: selected ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: _selectedEdge(selected),
          child: ListTile(
          contentPadding: EdgeInsetsDirectional.only(start: indent ? 18 : 8, end: 8),
          leading: Icon(icon,
              color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant, size: 20),
          minLeadingWidth: 20,
          horizontalTitleGap: 12,
          title: Text(label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: topLevel ? 14 : 13,
                  fontWeight: topLevel
                      ? FontWeight.w700
                      : (selected ? FontWeight.w600 : FontWeight.normal),
                  color: selected ? scheme.onPrimaryContainer : scheme.onSurface)),
          dense: true,
          onTap: () {
            if (!selected) Navigator.of(context).pushReplacementNamed(route);
          },
        ),
        ),
      ),
    );
  }
}
