import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/pill_tabs.dart';
import '../widgets/follows_branch.dart';
import '../l10n/l10n_ext.dart';
import '../router/routes.dart';
import '../services/api_client.dart';
import '../state/auth_state.dart';
import '../theme/brand.dart';
import '../widgets/adaptive_shell.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/kpi_card.dart';
import '../widgets/revenue_chart.dart';
import '../widgets/orders_chart.dart';
import '../widgets/monthly_bar_chart.dart';
import '../utils/number_format.dart';
import '../widgets/recent_orders_table.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with FollowsBranch {
  Map<String, dynamic>? _kpis;
  List<Map<String, dynamic>> _revenueSeries = [];
  List<Map<String, dynamic>> _ordersSeries = [];
  List<Map<String, dynamic>> _monthlyRevenue = [];
  List<Map<String, dynamic>> _recentOrders = [];
  int? _storeId;

  bool _loading = true;
  String? _error;

  String _revenuePeriod = '1m';
  String _ordersPeriod = '1m';
  String _monthlyPeriod = '6m';

  @override
  void applyBranch(int? id) => _storeId = id;

  @override
  void reloadForBranch() {
    _load();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final token = context.read<AuthState>().token;
    if (token == null) { _logout(); return; }
    final api = ApiClient();
    try {
      final results = await Future.wait([
        api.getDashboardKpis(token, storeId: _storeId),
        api.getDashboardSeries(token, 'revenue', _revenuePeriod, storeId: _storeId),
        api.getDashboardSeries(token, 'orders', _ordersPeriod, storeId: _storeId),
        api.getDashboardMonthly(token, _monthlyPeriod, storeId: _storeId),
        api.getRecentOrders(token, storeId: _storeId),
      ]);
      if (!mounted) return;
      // ignore: unnecessary_cast
      setState(() {
        _kpis = results[0] as Map<String, dynamic>;
        _revenueSeries = (results[1] as List).cast<Map<String, dynamic>>();
        _ordersSeries = (results[2] as List).cast<Map<String, dynamic>>();
        _monthlyRevenue = (results[3] as List).cast<Map<String, dynamic>>();
        _recentOrders = (results[4] as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (e.statusCode == 401) { _logout(); return; }
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _loadSeries() async {
    final token = context.read<AuthState>().token;
    if (token == null) return;
    final api = ApiClient();
    final results = await Future.wait([
      api.getDashboardSeries(token, 'revenue', _revenuePeriod, storeId: _storeId),
      api.getDashboardSeries(token, 'orders', _ordersPeriod, storeId: _storeId),
      api.getDashboardMonthly(token, _monthlyPeriod, storeId: _storeId),
    ]);
    if (!mounted) return;
    setState(() {
      _revenueSeries = (results[0] as List).cast<Map<String, dynamic>>();
      _ordersSeries = (results[1] as List).cast<Map<String, dynamic>>();
      _monthlyRevenue = (results[2] as List).cast<Map<String, dynamic>>();
    });
  }

  void _logout() {
    context.read<AuthState>().logout();
    Navigator.of(context).pushReplacementNamed(Routes.login);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final narrow = MediaQuery.sizeOf(context).width < kNarrowWidth;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: Row(
        children: [
          // ── Sidebar ───────────────────────────────────────────────────────
          const AdminSidebar(currentRoute: Routes.dashboard),

          // ── Main content ──────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, style: TextStyle(color: scheme.error)),
                            const SizedBox(height: 16),
                            FilledButton(onPressed: _load, child: Text(context.l.retry)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(narrow ? 12 : 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Header(onRefresh: _load),

                              // ── KPI cards ───────────────────────────────
                              _KpiRow(
                                kpis: _kpis ?? {},
                                revenueSeries: _revenueSeries,
                                ordersSeries:  _ordersSeries,
                              ),
                              const SizedBox(height: 24),

                              // ── Overview + Revenue line chart ────────────
                              _pair(
                                narrow,
                                _OverviewCard(kpis: _kpis ?? {}),
                                _ChartCard(
                                  title: context.l.revenue,
                                  periods: const ['7d', '15d', '1m', '3m'],
                                  selected: _revenuePeriod,
                                  onPeriod: (p) {
                                    setState(() => _revenuePeriod = p);
                                    _loadSeries();
                                  },
                                  child: _ltr(RevenueChart(series: _revenueSeries)),
                                ),
                                aFlex: 1,
                                bFlex: 3,
                              ),
                              const SizedBox(height: 20),

                              // ── Revenue by months bar chart ──────────────
                              _ChartCard(
                                title: context.l.revenueByMonths,
                                unit: riyalSign,
                                periods: const ['6m', '1y', '2y'],
                                selected: _monthlyPeriod,
                                onPeriod: (p) {
                                  setState(() => _monthlyPeriod = p);
                                  _loadSeries();
                                },
                                child: _ltr(MonthlyBarChart(series: _monthlyRevenue)),
                              ),
                              const SizedBox(height: 20),

                              // ── Orders chart + Recent orders ─────────────
                              _pair(
                                narrow,
                                _ChartCard(
                                  title: context.l.orders,
                                  periods: const ['7d', '15d', '1m', '3m'],
                                  selected: _ordersPeriod,
                                  onPeriod: (p) {
                                    setState(() => _ordersPeriod = p);
                                    _loadSeries();
                                  },
                                  child: _ltr(OrdersChart(series: _ordersSeries)),
                                ),
                                RecentOrdersTable(
                                  orders: _recentOrders.take(5).toList(),
                                ),
                                aFlex: 2,
                                // The orders table is a third of the row and
                                // needs about 530px for its five columns.
                                minWidth: 1600,
                              ),

                              const SizedBox(height: 40),
                            ],
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

String _periodLabel(AppLocalizations l, String period) => switch (period) {
      '7d' => l.period7d,
      '15d' => l.period15d,
      '1m' => l.period1m,
      '3m' => l.period3m,
      '6m' => l.period6m,
      '1y' => l.period1y,
      '2y' => l.period2y,
      _ => period,
    };

/// Charts keep their time axis left to right in Arabic too.
Widget _ltr(Widget chart) => Directionality(textDirection: TextDirection.ltr, child: chart);

/// Two cards side by side when the row is at least [minWidth] wide; otherwise
/// stacked, each at full width.
Widget _pair(bool narrow, Widget a, Widget b,
    {int aFlex = 1, int bFlex = 1, double minWidth = 800}) {
  return LayoutBuilder(builder: (_, box) {
    if (narrow || box.maxWidth < minWidth) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [a, const SizedBox(height: 16), b],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: aFlex, child: a),
          const SizedBox(width: 20),
          Expanded(flex: bFlex, child: b),
        ],
      ),
    );
  });
}

// ── Header ────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final VoidCallback onRefresh;
  const _Header({required this.onRefresh});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          PageTitle(context.l.navDashboard),
          const Spacer(),
          PageRefresh(onPressed: onRefresh),
        ],
      );
}

// ── KPI row ───────────────────────────────────────────────────────────────────

class _KpiRow extends StatelessWidget {
  final Map<String, dynamic> kpis;
  final List<Map<String, dynamic>> revenueSeries;
  final List<Map<String, dynamic>> ordersSeries;

  const _KpiRow({
    required this.kpis,
    required this.revenueSeries,
    required this.ordersSeries,
  });

  List<double> _spark(List<Map<String, dynamic>> series) =>
      series.map((e) => (e['value'] as num?)?.toDouble() ?? 0.0).toList();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, box) {
          final w = box.maxWidth;
          final narrow = w < 560;
          final revSpark = _spark(revenueSeries);
          final ordSpark = _spark(ordersSeries);

          final cards = [
            KpiCard(
              label: context.l.todayRevenue,
              value: fmtCurrency(kpis['todayRevenue']),
              pctChange:  (kpis['todayRevenuePct']  as num?)?.toDouble(),
              sparkline:  revSpark,
            ),
            KpiCard(
              label: context.l.totalRevenue,
              value: fmtCurrency(kpis['totalRevenue']),
              icon: Icons.shopping_bag_outlined,
            ),
            KpiCard(
              label: context.l.todayOrders,
              value: fmtCount(kpis['todayOrders']),
              pctChange: (kpis['todayOrdersPct'] as num?)?.toDouble(),
              sparkline: ordSpark,
            ),
            KpiCard(
              label: context.l.totalOrders,
              value: fmtCount(kpis['totalOrders']),
              icon: Icons.shopping_bag_outlined,
            ),
          ];
          if (narrow) {
            return Column(children: cards.map((c) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: c,
            )).toList());
          }
          if (w < 900) {
            // Medium width: two cards per row.
            return Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                for (final c in cards) SizedBox(width: (w - 16) / 2, child: c),
              ],
            );
          }
          return Row(
            children: cards
                .map((c) => Expanded(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 16),
                        child: c,
                      ),
                    ))
                .toList(),
          );
        },
      );

}

// ── Overview card ─────────────────────────────────────────────────────────────

class _OverviewCard extends StatelessWidget {
  final Map<String, dynamic> kpis;
  const _OverviewCard({required this.kpis});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l.overview,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            _OverviewRow(
              icon: Icons.tablet_outlined,
              value: fmtCount(kpis['totalKiosks']),
              label: context.l.totalKiosks,
              scheme: scheme,
            ),
            const SizedBox(height: 20),
            _OverviewRow(
              icon: Icons.track_changes_outlined,
              value: fmtCurrency(kpis['avgRevenuePerKiosk']),
              label: context.l.avgRevenuePerKiosk,
              scheme: scheme,
            ),
            const SizedBox(height: 20),
            _OverviewRow(
              icon: Icons.track_changes_outlined,
              value: fmtAvg(kpis['avgOrdersPerKiosk']),
              label: context.l.avgOrdersPerKiosk,
              scheme: scheme,
            ),
          ],
        ),
      ),
    );
  }


}

class _OverviewRow extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final ColorScheme scheme;
  const _OverviewRow(
      {required this.icon,
      required this.value,
      required this.label,
      required this.scheme});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(label,
                    style: TextStyle(
                        fontSize: 12, color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
          Icon(icon, color: scheme.outline, size: 24),
        ],
      );
}

// ── Chart card wrapper ────────────────────────────────────────────────────────

class _ChartCard extends StatelessWidget {
  final String title;
  final String? unit;
  final List<String> periods;
  final String selected;
  final ValueChanged<String> onPeriod;
  final Widget child;

  const _ChartCard({
    required this.title,
    this.unit,
    required this.periods,
    required this.selected,
    required this.onPeriod,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(
                      child: Text(title,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                    if (unit != null) ...[
                      const SizedBox(width: 8),
                      Text(unit!, style: TextStyle(fontSize: 13, color: scheme.outline)),
                    ],
                  ]),
                  PillTabs<String>(
                    tabs: [for (final p in periods) (p, _periodLabel(context.l, p))],
                    selected: selected,
                    onSelected: onPeriod,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(height: 220, child: child),
          ],
        ),
      ),
    );
  }
}
