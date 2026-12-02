import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_product_form.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';

/// Organic Batches & Products list with status tabs (`ChDishes` pattern).
class AsliProductsScreen extends StatelessWidget {
  final int initialTab;
  final bool showBack;

  const AsliProductsScreen({
    super.key,
    this.initialTab = 0,
    this.showBack = true,
  });

  static const _tabs = [
    ("all", "All"),
    ("live", "Live"),
    ("hidden", "Hidden"),
    ("out_of_stock", "Out of Stock"),
    ("low_stock", "Low Stock"),
    ("pending", "Pending"),
    ("rejected", "Needs Changes"),
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      initialIndex: initialTab.clamp(0, _tabs.length - 1),
      child: Scaffold(
        backgroundColor: MyTheme.paper,
        appBar: asliAppBar(
          context,
          "Products",
          showBack: showBack,
          bottom: TabBar(
            isScrollable: true,
            labelColor: MyTheme.navy,
            unselectedLabelColor: MyTheme.medium_grey,
            indicatorColor: MyTheme.navy,
            tabs: _tabs.map((t) => Tab(text: t.$2)).toList(),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: MyTheme.navy,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text("New Product"),
          onPressed: () async {
            final saved = await Navigator.push<bool>(
              context,
              MaterialPageRoute(builder: (_) => const AsliProductForm()),
            );
            if (saved == true) _BatchListState.refreshAll();
          },
        ),
        body: TabBarView(
          children: _tabs.map((t) => _BatchList(status: t.$1)).toList(),
        ),
      ),
    );
  }
}

class _BatchList extends StatefulWidget {
  final String status;

  const _BatchList({required this.status});

  @override
  State<_BatchList> createState() => _BatchListState();
}

class _BatchListState extends State<_BatchList>
    with AutomaticKeepAliveClientMixin {
  static final Set<_BatchListState> _live = {};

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
  bool get wantKeepAlive => true;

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

  Future<void> _toggleVisibility(AsliProduct p, bool visible) async {
    if (_busyIds.contains(p.id)) return;
    setState(() => _busyIds.add(p.id));
    try {
      final res = await _repo.updateProductVisibility(p.id, isPublished: visible);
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
      backgroundColor: MyTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            18, 14, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Restock · ${p.name}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(size: 16, weight: FontWeight.w700, color: MyTheme.navy),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: stockCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: asliInput("Available Stock (${p.unitLabel}) *", hint: "10"),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: minCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: asliInput("Min Order Qty", hint: "0.5"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: stepCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: asliInput("Qty Step", hint: "0.5"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AsliButton(
              label: "Update Stock",
              onPressed: () {
                final s = double.tryParse(stockCtrl.text.trim());
                final m = double.tryParse(minCtrl.text.trim());
                final st = double.tryParse(stepCtrl.text.trim());
                if (s == null || s < 0) {
                  asliToast("Enter a valid stock quantity.");
                  return;
                }
                if (m == null || m <= 0 || st == null || st <= 0) {
                  asliToast("Min order qty and step must be greater than 0.");
                  return;
                }
                Navigator.pop(ctx, true);
              },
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
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty && _error != null) {
      return AsliErrorView(message: asliErrorText(_error!), onRetry: _refresh);
    }
    return RefreshIndicator(
      color: MyTheme.navy,
      onRefresh: _refresh,
      child: _items.isEmpty
          ? const AsliEmptyView(
              text: "No products here yet.\nTap '+ New Product' to add a product & upload video proof.",
            )
          : ListView.separated(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: _items.length + (_hasMore ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                if (i >= _items.length) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final p = _items[i];
                return _BatchTile(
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

class _BatchTile extends StatelessWidget {
  final AsliProduct product;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onQr;
  final VoidCallback onRestock;
  final ValueChanged<bool> onToggleVisibility;

  const _BatchTile({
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
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AsliNetImage(url: p.imageUrl, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 15.5,
                        weight: FontWeight.w700,
                        color: MyTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (p.categoryName.isNotEmpty) p.categoryName,
                        if (p.batchId.isNotEmpty) p.batchId,
                        "Min ${asliFmtQty(p.minOrderQty)} ${p.unitLabel}",
                      ].join(" · "),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 12.5,
                        color: MyTheme.medium_grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          "${p.price} ${p.unit}",
                          style: AppTheme.body(
                            size: 14,
                            weight: FontWeight.w700,
                            color: MyTheme.navy,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.isOutOfStock
                                ? const Color(0xFFFBE7E4)
                                : (p.isLowStock
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0xFFE2F3EC)),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            p.isOutOfStock
                                ? "Out of Stock"
                                : (p.isLowStock
                                    ? "Low: ${p.formattedStock}"
                                    : "Stock: ${p.formattedStock}"),
                            style: AppTheme.body(
                              size: 11,
                              weight: FontWeight.w700,
                              color: p.isOutOfStock
                                  ? MyTheme.red
                                  : (p.isLowStock
                                      ? MyTheme.amber
                                      : MyTheme.green),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AsliPill.status(p.approvalState, p.status),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: onQr,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: MyTheme.blue_tint,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.qr_code_2_rounded,
                              size: 15, color: MyTheme.navy),
                          const SizedBox(width: 4),
                          Text(
                            "QR",
                            style: AppTheme.body(
                              size: 11.5,
                              weight: FontWeight.w700,
                              color: MyTheme.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 16, color: MyTheme.hairline),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: busy ? null : onRestock,
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: const Size(0, 32),
                  side: const BorderSide(color: MyTheme.hairline),
                ),
                icon: const Icon(Icons.inventory_2_outlined,
                    size: 15, color: MyTheme.navy),
                label: Text(
                  "Restock",
                  style: AppTheme.body(
                      size: 12, weight: FontWeight.w700, color: MyTheme.navy),
                ),
              ),
              const SizedBox(width: 8),
              if (p.reviewsCount > 0)
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 15, color: MyTheme.amber),
                    const SizedBox(width: 2),
                    Text(
                      "${p.averageRating.toStringAsFixed(1)} (${p.reviewsCount})",
                      style: AppTheme.body(
                          size: 12,
                          weight: FontWeight.w600,
                          color: MyTheme.dark_grey),
                    ),
                  ],
                ),
              const Spacer(),
              Text(
                visible ? "Visible" : "Hidden",
                style: AppTheme.body(
                  size: 12,
                  weight: FontWeight.w700,
                  color: visible ? MyTheme.green : MyTheme.medium_grey,
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                height: 28,
                child: Switch.adaptive(
                  value: visible,
                  activeTrackColor: MyTheme.navy,
                  onChanged: busy ? null : onToggleVisibility,
                ),
              ),
            ],
          ),
          if (p.adminNotes != null && p.adminNotes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFBE7E4),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "Admin note: ${p.adminNotes}",
                style: AppTheme.body(
                  size: 12,
                  weight: FontWeight.w500,
                  color: MyTheme.red,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

