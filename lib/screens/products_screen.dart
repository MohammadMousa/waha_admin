import 'dart:async';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/waha_pagination_bar.dart';
import '../l10n/l10n_ext.dart';
import '../models/category.dart';
import '../models/store.dart';
import '../router/routes.dart';
import '../services/api_client.dart';
import '../state/auth_state.dart';
import '../utils/localized_name.dart';
import '../utils/number_format.dart';
import '../widgets/adaptive_shell.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/product_image.dart';
import '../widgets/waha_filter_controls.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/error_dialog.dart';
import '../widgets/product_view_settings.dart';

// Global parent store id — products are always scoped to this.
const _kRootStoreId = 1;

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  ProductViewSettings _view = const ProductViewSettings();

  bool _transferring = false;

  Future<void> _export(String format) async {
    final token = context.read<AuthState>().token;
    if (token == null) return;
    setState(() => _transferring = true);
    try {
      final bytes = await ApiClient().exportProducts(token, format);
      final mime = format == 'xlsx'
          ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
          : 'text/csv;charset=utf-8';
      final url = html.Url.createObjectUrlFromBlob(html.Blob([bytes], mime));
      html.AnchorElement(href: url)
        ..setAttribute('download', 'products.$format')
        ..click();
      html.Url.revokeObjectUrl(url);
    } on ApiException catch (e) {
      if (mounted) showErrorDialog(context, e.message);
    } catch (e) {
      if (mounted) showErrorDialog(context, e.toString());
    } finally {
      if (mounted) setState(() => _transferring = false);
    }
  }

  /// Pick a file, have the server check it, show what would change, then apply on confirm.
  Future<void> _import() async {
    final token = context.read<AuthState>().token;
    if (token == null) return;
    final picked = await FilePicker.platform
        .pickFiles(type: FileType.custom, allowedExtensions: ['csv', 'xlsx'], withData: true);
    final file = picked?.files.firstOrNull;
    final bytes = file?.bytes;
    if (file == null || bytes == null || !mounted) return;
    setState(() => _transferring = true);
    try {
      final api = ApiClient();
      final check = await api.importProducts(token, bytes, file.name, 'validate');
      if (!mounted) return;
      final errors = (check['errors'] as List? ?? []).cast<Map<String, dynamic>>();
      final confirmed = await _showImportPreview(file.name, check, errors);
      if (confirmed != true || !mounted) return;
      final done = await api.importProducts(token, bytes, file.name, 'apply');
      if (!mounted) return;
      final left = (done['errors'] as List? ?? []).cast<Map<String, dynamic>>();
      if (left.isNotEmpty) {
        await _showImportPreview(file.name, done, left);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.l.importDone(fmtCount(done['created']), fmtCount(done['updated'])))));
      }
      await _loadPage(0);
    } on ApiException catch (e) {
      if (mounted) showErrorDialog(context, e.message);
    } catch (e) {
      if (mounted) showErrorDialog(context, e.toString());
    } finally {
      if (mounted) setState(() => _transferring = false);
    }
  }

  /// Summary of a validate (or failed apply) result; true when the user chooses Import.
  Future<bool?> _showImportPreview(
      String name, Map<String, dynamic> r, List<Map<String, dynamic>> errors) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(errors.isEmpty ? context.l.importName(name) : context.l.importHasErrors),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l.importPlan(fmtCount(r['created']), fmtCount(r['updated']), fmtCount(r['unchanged']))),
              if (errors.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(context.l.importErrors('${errors.length}'),
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final e in errors)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('${context.l.rowLabel('${e['row']}')}${e['field'] != null ? ' · ${e['field']}' : ''}: ${e['message']}'),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(errors.isEmpty ? context.l.cancel : context.l.close)),
          if (errors.isEmpty)
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.l.import)),
        ],
      ),
    );
  }

  Future<void> _openViewSettings() async {
    final r = await showProductViewSettingsDialog(context, _view);
    if (r == null || !mounted) return;
    setState(() => _view = r);
    await r.save();
  }

  List<Category> _categories = [];
  Category? _selectedCategory;
  bool? _activeFilter;
  bool? _publicFilter;
  int? _totalCount;

  List<Map<String, dynamic>> _products = [];
  int _page = 0;
  static const _pageSize = 24;
  bool _hasMore = false;

  bool _loading = true;
  bool _loadingProducts = false;
  String? _error;

  List<Store>? _stores;
  // Org-wide asset bucket for the image picker — real org slug, same
  // mechanism landing pages use for global (no-branch) resource scope.
  String? get _orgSlug => _stores?.firstOrNull?.orgSlug;

  final _scrollCtrl = ScrollController();
  // Product just saved: kept in place and shown with a short highlight.
  int? _highlightId;
  Timer? _highlightTimer;

  final _searchCtrl = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_onSearchChanged);
    ProductViewSettings.load().then((v) { if (mounted) setState(() => _view = v); });
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    _searchTimer?.cancel();
    _highlightTimer?.cancel();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 400), () => _loadPage(0));
  }

  Future<void> _init() async {
    final token = context.read<AuthState>().token;
    if (token == null) { _logout(); return; }
    try {
      final results = await Future.wait([
        ApiClient().getCategories(storeId: _kRootStoreId, token: token)
            .catchError((_) => <Category>[]),
        _fetch(token, 0),
        ApiClient().getStoresForPicker(token).catchError((_) => <Store>[]),
      ]);
      if (!mounted) return;
      final cats = results[0] as List<Category>;
      final data  = results[1] as Map<String, dynamic>;
      final stores = results[2] as List<Store>;
      setState(() {
        _categories = cats;
        _products   = (data['products'] as List? ?? []).cast<Map<String, dynamic>>();
        _hasMore    = data['hasMore'] == true;
        _totalCount = (data['totalCount'] as num?)?.toInt();
        _stores     = stores;
        _loading    = false;
      });
    } on ApiException catch (e) {
      if (e.statusCode == 401) { _logout(); return; }
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  // The server's admin list searches name and barcodes; old servers fall back to
  // the public list with local filtering of the loaded page.
  bool _legacyList = false;

  Future<Map<String, dynamic>> _fetch(String token, int page) async {
    final q = _searchCtrl.text.trim();
    if (!_legacyList) {
      try {
        return await ApiClient().getAdminProductList(token,
            search: q, categoryId: _selectedCategory?.id, active: _activeFilter, publicListed: _publicFilter, page: page, size: _pageSize);
      } on ApiException catch (e) {
        if (e.statusCode != 404 && e.statusCode != 405) rethrow;
        _legacyList = true;
      }
    }
    final data = await ApiClient().getProducts(
        storeId: _kRootStoreId, categoryId: _selectedCategory?.id, page: page, size: _pageSize, token: token);
    var items = (data['products'] as List? ?? []).cast<Map<String, dynamic>>();
    if (_activeFilter != null) items = items.where((p) => p['active'] == _activeFilter).toList();
    if (q.isNotEmpty) {
      final ql = q.toLowerCase();
      items = items.where((p) =>
          _flatName(p['name']).toLowerCase().contains(ql) ||
          (p['barcode'] ?? '').toString().toLowerCase().contains(ql)).toList();
    }
    return {...data, 'products': items};
  }

  /// Enter in the search box (a scanner sends Enter): search now, no waiting for the pause.
  Future<void> _submitSearch() async {
    _searchTimer?.cancel();
    await _loadPage(0);
  }

  bool get _hasFilters =>
      _selectedCategory != null || _activeFilter != null || _publicFilter != null || _searchCtrl.text.trim().isNotEmpty;

  void _clearFilters() {
    _searchTimer?.cancel();
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.clear();
    _searchCtrl.addListener(_onSearchChanged);
    setState(() { _selectedCategory = null; _activeFilter = null; _publicFilter = null; });
    _loadPage(0);
  }

  Future<void> _loadPage(int page) async {
    final token = context.read<AuthState>().token;
    if (token == null) return;
    setState(() { _loadingProducts = true; _error = null; });
    try {
      final data = await _fetch(token, page);
      if (!mounted) return;
      final items = (data['products'] as List? ?? []).cast<Map<String, dynamic>>();

      setState(() {
        _products = items;
        _page     = page;
        _hasMore  = data['hasMore'] == true;
        _totalCount = (data['totalCount'] as num?)?.toInt();
        _loadingProducts = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loadingProducts = false; });
    }
  }

  String _flatName(dynamic name) => parseLocalizedName(name, fallback: '');

  void _logout() {
    context.read<AuthState>().logout();
    Navigator.of(context).pushReplacementNamed(Routes.login);
  }

  /// After the edit screen saves: keep the page as it is, put the new values
  /// in the same spot (a new product goes first on this page), and highlight it.
  Future<void> _deleteProduct(Map<String, dynamic> p) async {
    final token = context.read<AuthState>().token!;
    final name = parseLocalizedName(p['name'], fallback: '');
    final done = await confirmAndDelete(
      context,
      title: context.l.deleteProduct,
      message: context.l.deletePermanently(name),
      action: () => ApiClient().deleteProduct((p['id'] as num).toInt(), token),
    );
    if (done && mounted) _loadPage(_page);
  }

  Future<void> _afterSave(Object? result, {required bool created}) async {
    if (result is! int) return; // closed without saving
    try {
      final fresh = await ApiClient().getProductDetail(result);
      if (!mounted) return;
      setState(() {
        final i = _products.indexWhere((p) => p['id'] == result);
        if (i >= 0) {
          _products[i] = {..._products[i], ...fresh};
        } else if (created) {
          _products.insert(0, fresh);
        }
        _highlightId = result;
      });
      if (created && _scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(0,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
      _highlightTimer?.cancel();
      _highlightTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _highlightId = null);
      });
    } on ApiException {
      if (mounted) _loadPage(_page);
    }
  }

  void _openCreate() {
    final orgSlug = _orgSlug;
    if (orgSlug == null) {
      showErrorDialog(context, context.l.noOrganization);
      return;
    }
    Navigator.of(context)
        .pushNamed(Routes.productEdit, arguments: {
          'productId': null,
          'storeSlug': orgSlug,
        })
        .then((r) => _afterSave(r, created: true));
  }

  void _openEdit(Map<String, dynamic> p) {
    final orgSlug = _orgSlug;
    if (orgSlug == null) {
      showErrorDialog(context, context.l.noOrganization);
      return;
    }
    Navigator.of(context)
        .pushNamed(Routes.productEdit, arguments: {
          'productId': p['id'] as int,
          'storeSlug': orgSlug,
        })
        .then((r) => _afterSave(r, created: false));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AdminSidebar(currentRoute: Routes.products),
          Expanded(child: _buildContent(scheme)),
        ],
      ),
    );
  }

  Widget _buildContent(ColorScheme scheme) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(scheme),
        Expanded(child: _buildBody(scheme)),
        if (_products.isNotEmpty || _page > 0) _buildPagination(scheme),
      ],
    );
  }

  Widget _buildHeader(ColorScheme scheme) {
    return Padding(
      padding: EdgeInsets.fromLTRB(pagePad(context), 12, pagePad(context), 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          adaptiveRow(context,
            children: [
              PageTitle(context.l.navProducts),
              const Spacer(),
              if (_loadingProducts)
                const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 12),
              IconButton(
                icon: const Icon(Icons.tune),
                tooltip: context.l.displaySettings,
                onPressed: _openViewSettings,
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                tooltip: context.l.exportProducts,
                enabled: !_transferring,
                onSelected: _export,
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'csv', child: Text(context.l.exportAsCsv)),
                  PopupMenuItem(value: 'xlsx', child: Text(context.l.exportAsXlsx)),
                ],
                child: IgnorePointer(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: Text(context.l.export),
                    onPressed: _transferring ? null : () {},
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.file_upload_outlined, size: 18),
                label: Text(context.l.import),
                onPressed: _transferring ? null : _import,
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: Text(context.l.newProduct),
                onPressed: _openCreate,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Category filter
              if (_categories.isNotEmpty)
                WahaFilterDropdown<Category?>(
                  value: _selectedCategory,
                  hint: context.l.selectCategory,
                  items: [
                    DropdownMenuItem(value: null, child: Text(context.l.selectCategory)),
                    ..._categories.map((c) {
                      final name = parseLocalizedName(c.name, fallback: '');
                      return DropdownMenuItem(value: c, child: Text(name));
                    }),
                  ],
                  onChanged: (c) {
                    setState(() => _selectedCategory = c);
                    _loadPage(0);
                  },
                ),
              // Status filter
              WahaFilterDropdown<bool?>(
                value: _activeFilter,
                hint: context.l.selectStatus,
                items: [
                  DropdownMenuItem(value: null, child: Text(context.l.selectStatus)),
                  DropdownMenuItem(value: true, child: Text(context.l.enabled)),
                  DropdownMenuItem(value: false, child: Text(context.l.disabled)),
                ],
                onChanged: (v) {
                  setState(() => _activeFilter = v);
                  _loadPage(0);
                },
              ),
              WahaFilterDropdown<bool?>(
                value: _publicFilter,
                hint: context.l.selectVisibility,
                items: [
                  DropdownMenuItem(value: null, child: Text(context.l.selectVisibility)),
                  DropdownMenuItem(value: true, child: Text(context.l.public)),
                  DropdownMenuItem(value: false, child: Text(context.l.notPublic)),
                ],
                onChanged: (v) {
                  setState(() => _publicFilter = v);
                  _loadPage(0);
                },
              ),
              // Search
              WahaSearchField(
                controller: _searchCtrl,
                hintText: context.l.scanOrSearch,
                width: 300,
                icon: Icons.qr_code_scanner,
                onSubmitted: _submitSearch,
                onClear: () {
                  _searchTimer?.cancel();
                  _loadPage(0);
                },
              ),
              if (_hasFilters)
                TextButton.icon(
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                  label: Text(context.l.clearFilters),
                  onPressed: _clearFilters,
                ),
              if (_totalCount != null)
                Text(
                  _hasFilters
                      ? context.l.productsMatching(fmtCount(_totalCount))
                      : context.l.productsCount(fmtCount(_totalCount)),
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
        ],
      ),
    );
  }

  Widget _buildBody(ColorScheme scheme) {
    if (_error != null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_error!, style: TextStyle(color: scheme.error)),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => _loadPage(_page), child: Text(context.l.retry)),
      ]));
    }
    if (!_loadingProducts && _products.isEmpty) {
      return Center(child: Text(context.l.noProductsFound,
          style: TextStyle(color: scheme.outline)));
    }

    return LayoutBuilder(builder: (context, box) {
      const pad = 20.0, gap = 10.0;
      final avail = box.maxWidth - pad * 2;
      final cols = _view.columns > 0
          ? _view.columns
          : (avail / (210 + gap)).ceil().clamp(1, 20);
      final itemW = (avail - gap * (cols - 1)) / cols;
      // image square-ish, then room for 2 name lines + price + category + badge
      final textH = _nameHeight(_view) + _view.priceSize * 1.6 + 10 * 1.6 + 4 + 20 + 16;
      // One note for all cards: the list shows prices with VAT unless the
      // organization turned that off, in which case they differ.
      final priced = _products.where((p) => p['priceWithVat'] != null);
      final note = priced.isEmpty
          ? null
          : priced.any((p) => p['price'] != p['priceWithVat'])
              ? context.l.allPricesExclVat
              : context.l.allPricesInclVat;
      final grid = GridView.builder(
        controller: _scrollCtrl,
        padding: const EdgeInsets.all(pad),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisExtent: itemW * (_view.imagePercent / 100) + textH,
          crossAxisSpacing: gap,
          mainAxisSpacing: gap,
        ),
        itemCount: _products.length,
        itemBuilder: (_, i) {
          final p = _products[i];
          final catId = p['categoryId'];
          final catName = catId == null
              ? null
              : _categories
                  .where((c) => c.id == catId)
                  .map((c) => parseLocalizedName(c.name, fallback: ''))
                  .firstOrNull;
          return _ProductCard(
            product: p,
            highlighted: p['id'] == _highlightId,
            categoryName: catName,
            view: _view,
            onEdit: () => _openEdit(p),
            onDelete: context.read<AuthState>().hasPermission('EDIT_PRODUCTS')
                ? () => _deleteProduct(p)
                : null,
          );
        },
      );
      if (note == null) return grid;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(pad, 10, pad, 0),
            child: Text(note,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
          ),
          Expanded(child: grid),
        ],
      );
    });
  }

  Widget _buildPagination(ColorScheme scheme) {
    final total = _totalCount;
    if (total != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: adaptiveRow(context, children: [
          Text(showingText(context, _page, _pageSize, total),
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
          const Spacer(),
          WahaPaginationBar(
            page: _page,
            totalCount: total,
            pageSize: _pageSize,
            onPage: (p) { if (!_loadingProducts) _loadPage(p); },
          ),
        ]),
      );
    }
    // An older server sends no total: step through the pages instead.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Row(
        children: [
          Text(context.l.pageNumber('${_page + 1}'),
              style: TextStyle(color: scheme.outline, fontSize: 13)),
          const Spacer(),
          TextButton(
            onPressed:
                _page > 0 && !_loadingProducts ? () => _loadPage(_page - 1) : null,
            child: Text(context.l.previousPage),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed:
                _hasMore && !_loadingProducts ? () => _loadPage(_page + 1) : null,
            child: Text(context.l.nextPage),
          ),
        ],
      ),
    );
  }
}

// ── Product card ──────────────────────────────────────────────────────────────

/// Two lines of the name, or the height of the buttons beside it if taller.
double _nameHeight(ProductViewSettings view) =>
    view.nameSize * 1.3 * 2 > 28 ? view.nameSize * 1.3 * 2 : 28;

class _ProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final bool highlighted;
  final String? categoryName;
  final ProductViewSettings view;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  const _ProductCard({
    required this.product,
    this.highlighted = false,
    this.categoryName,
    required this.view,
    required this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name   = _flatName(product['name']);
    final price  = product['price'];
    final active = product['active'] != false;
    final imageId = product['imageResourceId'] as int?;

    final (statusBg, statusFg, statusLabel) = active
        ? (Colors.green.shade50, Colors.green.shade700, context.l.enabled)
        : (Colors.red.shade50, Colors.red.shade700, context.l.disabled);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: highlighted
            ? [BoxShadow(color: scheme.primary.withValues(alpha: 0.55), blurRadius: 12, spreadRadius: 2)]
            : const [],
      ),
      child: Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ProductImage(imageResourceId: imageId, fit: BoxFit.cover),
                if (!active)
                  Container(color: Colors.black12),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: _nameHeight(view),
                  child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: view.nameSize,
                              height: 1.3)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      tooltip: context.l.edit,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 28, minHeight: 28),
                      onPressed: onEdit,
                    ),
                    if (onDelete != null)
                      IconButton(
                        icon: Icon(Icons.delete_outline, size: 16, color: scheme.error),
                        tooltip: context.l.delete,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 28, minHeight: 28),
                        onPressed: onDelete,
                      ),
                  ],
                ),
                ),
                // Price and category keep their lines even when empty, so
                // every card gives its image the same height.
                SizedBox(
                  height: view.priceSize * 1.6,
                  child: Text(price == null ? '' : fmtCurrency(price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: view.priceSize,
                          color: scheme.primary,
                          fontWeight: FontWeight.w600)),
                ),
                SizedBox(
                  height: 10 * 1.6,
                  child: Text(categoryName ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10, color: scheme.outline)),
                ),
                const SizedBox(height: 4),
                // Status badge — always shown
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(statusLabel,
                      style: TextStyle(
                          fontSize: 10,
                          color: statusFg,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  String _flatName(dynamic name) => parseLocalizedName(name, fallback: '');
}
