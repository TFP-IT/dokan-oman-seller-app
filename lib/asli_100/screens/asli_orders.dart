import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_order_detail.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';

/// Notifies open order screens to refresh after actions.
final ValueNotifier<int> asliOrdersRefreshTick = ValueNotifier(0);

/// Cold-chain order fulfillment list with status tabs (`HmBookingsScreen` pattern).
class AsliOrdersScreen extends StatelessWidget {
  final int initialTab;
  final bool showBack;

  const AsliOrdersScreen({
    super.key,
    this.initialTab = 0,
    this.showBack = true,
  });

  static const _tabs = [
    ("all", "All"),
    ("action_required", "Action Needed"),
    ("in_transit", "In Transit"),
    ("delivered", "Delivered"),
    ("escrow_released", "Completed"),
    ("disputed", "Disputed"),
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
          "Cold-Chain Orders",
          showBack: showBack,
          bottom: TabBar(
            isScrollable: true,
            labelColor: MyTheme.navy,
            unselectedLabelColor: MyTheme.medium_grey,
            indicatorColor: MyTheme.navy,
            tabs: _tabs.map((t) => Tab(text: t.$2)).toList(),
          ),
        ),
        body: TabBarView(
          children: _tabs.map((t) => _OrderList(status: t.$1)).toList(),
        ),
      ),
    );
  }
}

class _OrderList extends StatefulWidget {
  final String status;

  const _OrderList({required this.status});

  @override
  State<_OrderList> createState() => _OrderListState();
}

class _OrderListState extends State<_OrderList>
    with AutomaticKeepAliveClientMixin {
  final _repo = AsliRepository();
  final _scroll = ScrollController();
  final List<AsliOrder> _items = [];
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  bool get wantKeepAlive => true;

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
              text: "No orders in this stage right now.",
              icon: Icons.receipt_long_outlined,
            )
          : ListView.separated(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _items.length + (_hasMore ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                if (i >= _items.length) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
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
    return AsliCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  o.orderCode,
                  style: AppTheme.body(
                    size: 15,
                    weight: FontWeight.w700,
                    color: MyTheme.ink,
                  ),
                ),
              ),
              AsliPill.status(o.status, o.statusLabel),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "${o.productTitle} · Qty ${o.quantity % 1 == 0 ? o.quantity.toInt() : o.quantity} ${o.unit}",
            style: AppTheme.body(size: 14, color: MyTheme.font_grey),
          ),
          if (o.passportTag.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              "Passport: ${o.passportTag}",
              style: AppTheme.body(
                size: 12,
                weight: FontWeight.w600,
                color: MyTheme.royal,
              ),
            ),
          ],
          if (o.recipientName.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              "Recipient: ${o.recipientName}",
              style: AppTheme.body(size: 12.5, color: MyTheme.medium_grey),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                "${asliMoney(o.totalEscrowOmr)} (${o.escrowStatus})",
                style: AppTheme.body(
                  size: 13.5,
                  weight: FontWeight.w700,
                  color: MyTheme.navy,
                ),
              ),
              const Spacer(),
              if (o.nextAction != null)
                Text(
                  "${o.nextAction!.label} →",
                  style: AppTheme.body(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: MyTheme.royal,
                  ),
                )
              else if (o.createdAt != null)
                Text(
                  asliDateTime(o.createdAt),
                  style: AppTheme.body(size: 12, color: MyTheme.medium_grey),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

