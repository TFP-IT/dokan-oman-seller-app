import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_order_detail.dart';
import 'package:flutter/material.dart';

/// Notifies open order screens to refresh after actions.
final ValueNotifier<int> asliOrdersRefreshTick = ValueNotifier(0);

/// Stitch-redesigned `cold_chain_orders_modern` screen.
class AsliOrdersScreen extends StatefulWidget {
  final int initialTab;
  final bool showBack;
  final bool showBottomNav;

  const AsliOrdersScreen({
    super.key,
    this.initialTab = 0,
    this.showBack = true,
    this.showBottomNav = true,
  });

  @override
  State<AsliOrdersScreen> createState() => _AsliOrdersScreenState();
}

class _AsliOrdersScreenState extends State<AsliOrdersScreen> {
  static const _tabs = [
    ("all", "All"),
    ("action_required", "Action Needed"),
    ("in_transit", "In Transit"),
    ("delivered", "Delivered"),
    ("escrow_released", "Completed"),
    ("disputed", "Disputed"),
  ];

  late int _selectedTab;
  int _ordersCount = 0;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, _tabs.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AsliStitch.surfaceContainer,
      body: Column(
        children: [
          // Sticky White Header + Filter Pills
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
                            "Cold-Chain Orders",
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
                            "$_ordersCount order${_ordersCount == 1 ? '' : 's'}",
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
            child: _OrderList(
              key: ValueKey(_tabs[_selectedTab].$1),
              status: _tabs[_selectedTab].$1,
              onCount: (c) {
                if (mounted && _ordersCount != c) {
                  setState(() => _ordersCount = c);
                }
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          widget.showBottomNav ? const AsliBottomNav(currentIndex: 2) : null,
    );
  }
}

class _OrderList extends StatefulWidget {
  final String status;
  final ValueChanged<int> onCount;

  const _OrderList({super.key, required this.status, required this.onCount});

  @override
  State<_OrderList> createState() => _OrderListState();
}

class _OrderListState extends State<_OrderList> {
  final _repo = AsliRepository();
  final _scroll = ScrollController();
  final List<AsliOrder> _items = [];
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
        _loadMore();
      }
    });
    asliOrdersRefreshTick.addListener(_refresh);
  }

  @override
  void dispose() {
    asliOrdersRefreshTick.removeListener(_refresh);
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
      final res = await _repo.orders(status: widget.status, page: _page);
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

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && _loading) {
      return const Center(
        child: CircularProgressIndicator(color: AsliStitch.primary),
      );
    }
    if (_items.isEmpty && _error != null) {
      return AsliErrorView(message: asliErrorText(_error!), onRetry: _refresh);
    }
    return RefreshIndicator(
      color: AsliStitch.primary,
      onRefresh: _refresh,
      child: _items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 80),
                AsliEmptyView(
                  text: "No orders in this stage right now.",
                  icon: Icons.receipt_long_outlined,
                ),
              ],
            )
          : ListView.separated(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _items.length + (_hasMore ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, i) {
                if (i >= _items.length) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AsliStitch.primary,
                      ),
                    ),
                  );
                }
                final o = _items[i];
                return _OrderTile(
                  order: o,
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AsliOrderDetail(orderId: o.orderId, initial: o),
                      ),
                    );
                    _refresh();
                  },
                );
              },
            ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final AsliOrder order;
  final VoidCallback onTap;

  const _OrderTile({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final o = order;
    final isReleased = o.status == "escrow_released" || o.status == "delivered";
    final isBad = o.status == "disputed" ||
        o.status == "refunded" ||
        o.status == "cancelled";
    final actionLabel = o.nextAction == null
        ? ""
        : (o.nextAction!.label.trim() == "Mark Delivered to Customer"
            ? "Mark Delivered"
            : o.nextAction!.label);
    return AsliCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.orderCode,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AsliTextStyles.cardTitle(),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "${o.productTitle} · Qty ${asliFmtQty(o.quantity)} ${o.unit}",
                      style: AsliTextStyles.body(
                        size: AsliFontSize.bodyStrong,
                        weight: AsliFontWeight.semiBold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: isBad
                      ? AsliStitch.error.withValues(alpha: 0.14)
                      : (isReleased
                          ? AsliStitch.success.withValues(alpha: 0.15)
                          : AsliStitch.accent),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  o.statusLabel,
                  style: AsliTextStyles.badge(
                    color: isBad ? AsliStitch.error : AsliStitch.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          if (o.passportTag.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: AsliStitch.surfaceDim,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AsliStitch.borderSubtle),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.qr_code_2_rounded,
                    size: 17,
                    color: AsliStitch.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "Passport: ${o.passportTag}",
                    style: AsliTextStyles.subtitle(
                      weight: AsliFontWeight.bold,
                      color: AsliStitch.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
          if (o.recipientName.isNotEmpty)
            Text(
              "Recipient: ${o.recipientName}",
              style: AsliTextStyles.subtitle(),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AsliStitch.borderSubtle),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: "${o.totalEscrowOmr.toStringAsFixed(3)} OMR ",
                          style: AsliTextStyles.price(),
                        ),
                        TextSpan(
                          text: "(${o.escrowStatus})",
                          style: AsliTextStyles.badge(
                            weight: AsliFontWeight.medium,
                            color: AsliStitch.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (o.nextAction != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 165),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 8),
                      decoration: BoxDecoration(
                        color: AsliStitch.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              actionLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AsliTextStyles.subtitle(
                                weight: AsliFontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  )
                else if (o.createdAt != null)
                  Text(
                    asliDateTime(o.createdAt),
                    style: AsliTextStyles.badge(
                      weight: AsliFontWeight.semiBold,
                      color: AsliStitch.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
