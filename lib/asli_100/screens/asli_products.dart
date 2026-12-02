import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_product_form.dart';
import 'package:flutter/material.dart';

/// Stitch-redesigned `products_list_modern` screen with pill filters, restock & visibility toggle.
class AsliProductsScreen extends StatefulWidget {
  final int initialTab;
  final bool showBack;
  final bool showBottomNav;

  const AsliProductsScreen({
    super.key,
    this.initialTab = 0,
    this.showBack = true,
    this.showBottomNav = true,
  });

  @override
  State<AsliProductsScreen> createState() => _AsliProductsScreenState();
}

class _AsliProductsScreenState extends State<AsliProductsScreen> {
  static const _tabs = [
    ("all", "All"),
    ("live", "Live"),
    ("hidden", "Hidden"),
    ("out_of_stock", "Out of Stock"),
    ("low_stock", "Low Stock"),
    ("pending", "Pending"),
    ("rejected", "Needs Changes"),
  ];

  late int _selectedTab;
  int _listingCount = 0;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, _tabs.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AsliStitch.surfaceContainer,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AsliStitch.primary,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add_rounded, size: 22),
        label: Text(
          "New Product",
          style: AsliTextStyles.button(color: Colors.white),
        ),
        onPressed: () async {
          final saved = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const AsliProductForm()),
          );
          if (saved == true) _ProductListState.refreshAll();
        },
      ),
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AsliStitch.surface,
              border: Border(
                bottom: BorderSide(color: AsliStitch.borderSubtle),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: Row(
                      children: [
                        if (widget.showBack) ...[
                          InkWell(
                            onTap: () => Navigator.maybePop(context),
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                color: AsliStitch.surfaceContainer,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                size: 20,
                                color: AsliStitch.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            "Products",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AsliTextStyles.headline(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 5),
                          decoration: BoxDecoration(
                            color: AsliStitch.surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            "$_listingCount listing${_listingCount == 1 ? '' : 's'}",
                            style: AsliTextStyles.badge(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Row(
                      children: List.generate(_tabs.length, (i) {
                        final active = i == _selectedTab;
                        return Padding(
                          padding: EdgeInsets.only(
                              right: i == _tabs.length - 1 ? 0 : 7),
                          child: InkWell(
                            onTap: () => setState(() => _selectedTab = i),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 15, vertical: 8),
                              decoration: BoxDecoration(
                                color: active
                                    ? AsliStitch.primary
                                    : AsliStitch.surfaceContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                _tabs[i].$2,
                                style: AsliTextStyles.subtitle(
                                  weight: active
                                      ? AsliFontWeight.bold
                                      : AsliFontWeight.semiBold,
                                  color: active
                                      ? AsliStitch.onPrimary
                                      : AsliStitch.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _ProductList(
              key: ValueKey(_tabs[_selectedTab].$1),
              status: _tabs[_selectedTab].$1,
              onCount: (c) {
                if (mounted && _listingCount != c) {
                  setState(() => _listingCount = c);
                }
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          widget.showBottomNav ? const AsliBottomNav(currentIndex: 1) : null,
    );
  }
}

class _ProductList extends StatefulWidget {
  final String status;
  final ValueChanged<int> onCount;

  const _ProductList({super.key, required this.status, required this.onCount});

  @override
  State<_ProductList> createState() => _ProductListState();
}

class _ProductListState extends State<_ProductList> {
  static final Set<_ProductListState> _live = {};

  static void refreshAll() {
    for (final s in _live.toList()) {
      s._refresh();
    }
  }

  final _repo = AsliRepository();
  final _scroll = ScrollController();
  final List<AsliProduct> _items = [];
  final Set<int> _busyIds = {};
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _live.add(this);
    _refresh();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
        _loadMore();
      }
    });
  }

  @override
  void dispose() {
    _live.remove(this);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    _page = 1;
    _hasMore = true;
    _error = null;
    await _fetch(reset: true);
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    _page++;
    await _fetch();
  }

  Future<void> _fetch({bool reset = false}) async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final res = await _repo.products(status: widget.status, page: _page);
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(res.page.items);
        _hasMore = res.page.hasMore;
      });
      widget.onCount(res.page.total > 0 ? res.page.total : _items.length);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleVisibility(AsliProduct p, bool visible) async {
    if (_busyIds.contains(p.id)) return;
    setState(() => _busyIds.add(p.id));
    try {
      final res =
          await _repo.updateProductVisibility(p.id, isPublished: visible);
      if (!mounted) return;
      asliToast(res.message);
      refreshAll();
    } catch (e) {
      asliToastError(e);
    } finally {
      if (mounted) setState(() => _busyIds.remove(p.id));
    }
  }

  Future<void> _openRestockSheet(AsliProduct p) async {
    final stockCtrl = TextEditingController(text: asliFmtQty(p.stockQty));
    final minCtrl = TextEditingController(text: asliFmtQty(p.minOrderQty));
    final stepCtrl = TextEditingController(text: asliFmtQty(p.qtyStep));
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: AsliStitch.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            asliModalHeader(
              ctx,
              icon: Icons.inventory_2_outlined,
              title: "Update Stock",
              subtitle: p.name,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              child: Column(
                children: [
                  TextField(
                    controller: stockCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: asliInput(
                        "Available Stock (${p.unitLabel}) *",
                        hint: "10"),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: minCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration:
                              asliInput("Min Order Qty *", hint: "0.5"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: stepCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: asliInput("Order Step *", hint: "0.5"),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AsliButton(
                    icon: Icons.check_circle_outline,
                    label: "Save Stock",
                    onPressed: () {
                      final s = double.tryParse(stockCtrl.text.trim());
                      final m = double.tryParse(minCtrl.text.trim());
                      final st = double.tryParse(stepCtrl.text.trim());
                      if (s == null || s < 0) {
                        asliToast("Enter a valid stock quantity.");
                        return;
                      }
                      if (m == null || m <= 0 || st == null || st <= 0) {
                        asliToast(
                            "Min order qty and step must be greater than 0.");
                        return;
                      }
                      Navigator.pop(ctx, true);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      setState(() => _busyIds.add(p.id));
      try {
        final res = await _repo.updateProductStock(
          p.id,
          stockQty: double.parse(stockCtrl.text.trim()),
          minOrderQty: double.parse(minCtrl.text.trim()),
          qtyStep: double.parse(stepCtrl.text.trim()),
        );
        if (!mounted) return;
        asliToast(res.message);
        refreshAll();
      } catch (e) {
        asliToastError(e);
      } finally {
        if (mounted) setState(() => _busyIds.remove(p.id));
      }
    }
    stockCtrl.dispose();
    minCtrl.dispose();
    stepCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty && _error != null) {
      return AsliErrorView(message: asliErrorText(_error!), onRetry: _refresh);
    }
    return RefreshIndicator(
      color: AsliStitch.primary,
      onRefresh: _refresh,
      child: _items.isEmpty
          ? const AsliEmptyView(
              text:
                  "No products here yet.\nTap '+ New Product' to add a product & upload video proof.",
            )
          : ListView.separated(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: _items.length + (_hasMore ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                if (i >= _items.length) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final p = _items[i];
                return _ProductCard(
                  product: p,
                  busy: _busyIds.contains(p.id),
                  onTap: () async {
                    final saved = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AsliProductForm(productId: p.id, initial: p),
                      ),
                    );
                    if (saved == true) refreshAll();
                  },
                  onQr: () => AsliQrPreviewSheet.show(context, p),
                  onRestock: () => _openRestockSheet(p),
                  onToggleVisibility: (v) => _toggleVisibility(p, v),
                );
              },
            ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final AsliProduct product;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onQr;
  final VoidCallback onRestock;
  final ValueChanged<bool> onToggleVisibility;

  const _ProductCard({
    required this.product,
    required this.busy,
    required this.onTap,
    required this.onQr,
    required this.onRestock,
    required this.onToggleVisibility,
  });

  @override
  Widget build(BuildContext context) {
    final p = product;
    final visible = !p.isHiddenBySeller;
    return AsliCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Image + Title + Authentic Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AsliNetImage(url: p.imageUrl, size: 64),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AsliTextStyles.cardTitle(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: p.approvalState == "approved"
                                ? AsliStitch.success.withValues(alpha: 0.15)
                                : (p.approvalState == "rejected" ||
                                        p.approvalState == "changes_requested"
                                    ? AsliStitch.error.withValues(alpha: 0.15)
                                    : AsliStitch.accent),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (p.approvalState == "approved") ...[
                                const Icon(Icons.verified_rounded,
                                    size: 14, color: AsliStitch.success),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                p.status,
                                style: AsliTextStyles.badge(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (p.categoryName.isNotEmpty) p.categoryName,
                        if (p.batchId.isNotEmpty) p.batchId,
                        "Min ${asliFmtQty(p.minOrderQty)} ${p.unitLabel}",
                      ].join(" · "),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AsliTextStyles.subtitle(),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Middle Row: Price + Stock + QR
          Row(
            children: [
              Expanded(
                child: Text(
                  "${p.price} ${p.unit}",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AsliTextStyles.price(),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: p.isOutOfStock
                      ? AsliStitch.error.withValues(alpha: 0.14)
                      : (p.isLowStock
                          ? AsliStitch.secondary.withValues(alpha: 0.14)
                          : AsliStitch.success.withValues(alpha: 0.15)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  p.isOutOfStock
                      ? "Out of Stock"
                      : (p.isLowStock ? "Low: ${p.formattedStock}" : p.formattedStock),
                  style: AsliTextStyles.badge(
                    color: p.isOutOfStock
                        ? AsliStitch.error
                        : (p.isLowStock
                            ? AsliStitch.secondary
                            : AsliStitch.primary),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: onQr,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AsliStitch.surfaceContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.qr_code_2_rounded,
                          size: 16, color: AsliStitch.primary),
                      const SizedBox(width: 4),
                      Text(
                        "QR",
                        style: AsliTextStyles.badge(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const Divider(height: 20, color: AsliStitch.borderSubtle),

          // Bottom Row: Restock + Visibility Toggle
          Row(
            children: [
              InkWell(
                onTap: busy ? null : onRestock,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                  decoration: BoxDecoration(
                    color: AsliStitch.surfaceDim,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AsliStitch.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.inventory_2_outlined,
                          size: 17, color: AsliStitch.primary),
                      const SizedBox(width: 6),
                      Text(
                        "Restock",
                        style: AsliTextStyles.subtitle(
                          weight: AsliFontWeight.bold,
                          color: AsliStitch.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Text(
                visible ? "Visible" : "Hidden",
                style: AsliTextStyles.subtitle(
                  weight: AsliFontWeight.semiBold,
                  color: visible
                      ? AsliStitch.primary
                      : AsliStitch.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                height: 28,
                child: Switch.adaptive(
                  value: visible,
                  activeTrackColor: AsliStitch.primary,
                  onChanged: busy ? null : onToggleVisibility,
                ),
              ),
            ],
          ),

          if (p.adminNotes != null && p.adminNotes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AsliStitch.error.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "Admin note: ${p.adminNotes}",
                style: AsliTextStyles.subtitle(
                  weight: AsliFontWeight.semiBold,
                  color: AsliStitch.error,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
