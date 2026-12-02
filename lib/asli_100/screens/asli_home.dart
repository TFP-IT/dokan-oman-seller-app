import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_order_detail.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_orders.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_product_form.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_products.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_profile_screen.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';

/// Asli 100% Producer Dashboard matching `HmHome` & `ChKitchenHome` visual design.
class AsliHome extends StatefulWidget {
  final ValueChanged<int>? onSwitchTab;

  const AsliHome({super.key, this.onSwitchTab});

  @override
  State<AsliHome> createState() => _AsliHomeState();
}

class _AsliHomeState extends State<AsliHome> {
  final _repo = AsliRepository();
  AsliProfile? _profile;
  AsliProductKpis _prodKpis = const AsliProductKpis();
  AsliOrderKpis _orderKpis = const AsliOrderKpis();
  List<AsliProduct> _recentBatches = [];
  List<AsliOrder> _actionOrders = [];
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _repo.profile(),
        _repo.products(status: "all", page: 1, perPage: 5),
        _repo.orders(status: "all", page: 1, perPage: 5),
      ]);
      if (!mounted) return;
      final prodRes =
          results[1] as ({AsliProductKpis kpis, dynamic page});
      final ordRes =
          results[2] as ({AsliOrderKpis kpis, dynamic page});
      setState(() {
        _profile = results[0] as AsliProfile;
        _prodKpis = prodRes.kpis;
        _recentBatches = List<AsliProduct>.from(prodRes.page.items);
        _orderKpis = ordRes.kpis;
        _actionOrders = List<AsliOrder>.from(ordRes.page.items);
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _load();
  }

  void _tabOrPush(int index, Widget fallback) {
    if (widget.onSwitchTab != null) {
      widget.onSwitchTab!(index);
    } else {
      _go(fallback);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: MyTheme.navy,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          _hero(),
          if (_error != null && _profile == null) ...[
            const SizedBox(height: 16),
            _errorCard(),
          ],
          if (_orderKpis.actionRequired > 0) ...[
            const SizedBox(height: 16),
            _actionRequiredCard(_orderKpis.actionRequired),
          ],
          if (_prodKpis.changesRequested > 0) ...[
            const SizedBox(height: 12),
            _changesRequestedCard(_prodKpis.changesRequested),
          ],
          if (_prodKpis.outOfStock > 0 || _prodKpis.lowStock > 0) ...[
            const SizedBox(height: 12),
            _stockAlertCard(_prodKpis.outOfStock, _prodKpis.lowStock),
          ],
          const SizedBox(height: 16),
          _addBatchBanner(),
          _sectionTitle("Shortcuts"),
          _shortcuts(),
          if (_actionOrders.isNotEmpty) ...[
            _sectionTitle("Recent Cold-Chain Orders",
                action: "See all",
                onAction: () =>
                    _tabOrPush(2, const AsliOrdersScreen())),
            ..._actionOrders.take(2).map(_orderCard),
          ],
          if (_recentBatches.isNotEmpty) ...[
            _sectionTitle("Recent Products",
                action: "See all",
                onAction: () =>
                    _tabOrPush(1, const AsliProductsScreen())),
            ..._recentBatches.take(3).map(_batchCard),
          ],
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _figure(String? value, TextStyle style) {
    final loaded = value != null && value.isNotEmpty;
    final color = style.color ?? MyTheme.navy;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        loaded ? value : "–",
        maxLines: 1,
        style: style.copyWith(
          color: loaded ? color : color.withValues(alpha: 0.35),
        ),
      ),
    );
  }

  Widget _hero() {
    final name = _profile?.name.isNotEmpty == true
        ? _profile!.name
        : (_profile?.farmerName ?? "");

    Widget stat(String label, String? value, VoidCallback? onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            splashColor: Colors.white24,
            borderRadius: BorderRadius.circular(MyTheme.radius_control),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _figure(value, AppTheme.figure(30, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 13.5,
                      weight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return Container(
      color: MyTheme.navy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => _tabOrPush(2, const AsliOrdersScreen()),
            splashColor: Colors.white24,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (name.isNotEmpty) ...[
                          Text(
                            "Hello, $name",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          "Escrow earned",
                          style: AppTheme.body(
                            size: 16,
                            weight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        _figure(
                          _loading
                              ? null
                              : _orderKpis.earnedOmr.toStringAsFixed(3),
                          AppTheme.figure(62, color: Colors.white),
                        ),
                        Text(
                          "OMR",
                          style: AppTheme.body(
                            size: 13,
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12, left: 12),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: MyTheme.amber,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: MyTheme.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stat(
                  "Live",
                  _loading ? null : _prodKpis.live.toString(),
                  () => _tabOrPush(1, const AsliProductsScreen(initialTab: 1)),
                ),
                stat(
                  "Hidden",
                  _loading ? null : _prodKpis.hidden.toString(),
                  () => _go(const AsliProductsScreen(initialTab: 2)),
                ),
                stat(
                  "Out / Low",
                  _loading
                      ? null
                      : (_prodKpis.outOfStock + _prodKpis.lowStock).toString(),
                  () => _go(const AsliProductsScreen(initialTab: 3)),
                ),
                stat(
                  "Pending",
                  _loading ? null : _prodKpis.pending.toString(),
                  () => _go(const AsliProductsScreen(initialTab: 5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text, {String? action, VoidCallback? onAction}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: AppTheme.body(
                  size: 18,
                  weight: FontWeight.w600,
                  color: MyTheme.navy,
                ),
              ),
            ),
            if (action != null && onAction != null)
              TextButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      );

  EdgeInsets get _gutter => const EdgeInsets.symmetric(horizontal: 16);

  Widget _errorCard() => Container(
        margin: _gutter,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: MyTheme.white,
          borderRadius: BorderRadius.circular(MyTheme.radius_card),
          border: Border.all(color: MyTheme.hairline),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                asliErrorText(_error!),
                style: AppTheme.body(size: 14, color: MyTheme.font_grey),
              ),
            ),
            TextButton(onPressed: _load, child: const Text("Try again")),
          ],
        ),
      );

  Widget _actionRequiredCard(int count) => Padding(
        padding: _gutter,
        child: AsliCard(
          onTap: () => _go(const AsliOrdersScreen(initialTab: 1)),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: MyTheme.amber_soft,
                  borderRadius: BorderRadius.circular(MyTheme.radius_control),
                ),
                child: const Icon(Icons.ac_unit_rounded,
                    color: MyTheme.amber_ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "$count Cold-Chain Order${count > 1 ? 's' : ''} Need Action",
                      style: AppTheme.body(
                        size: 15,
                        weight: FontWeight.w700,
                        color: MyTheme.ink,
                      ),
                    ),
                    Text(
                      "Seal, authenticate or hand over to Oman Post",
                      style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
                    ),
                  ],
                ),
              ),
              const AsliPill(
                "Act",
                bg: MyTheme.amber_soft,
                fg: MyTheme.amber_ink,
              ),
            ],
          ),
        ),
      );

  Widget _changesRequestedCard(int count) => Padding(
        padding: _gutter,
        child: AsliCard(
          onTap: () => _go(const AsliProductsScreen(initialTab: 6)),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFBE7E4),
                  borderRadius: BorderRadius.circular(MyTheme.radius_control),
                ),
                child: const Icon(Icons.video_call_outlined, color: MyTheme.red),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "$count Product${count > 1 ? 's' : ''} Need Video/Info Update",
                      style: AppTheme.body(
                        size: 15,
                        weight: FontWeight.w700,
                        color: MyTheme.ink,
                      ),
                    ),
                    Text(
                      "Review admin notes & re-upload proof steps",
                      style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
                    ),
                  ],
                ),
              ),
              const AsliPill(
                "Fix",
                bg: Color(0xFFFBE7E4),
                fg: MyTheme.red,
              ),
            ],
          ),
        ),
      );

  Widget _addBatchBanner() => Padding(
        padding: _gutter,
        child: AsliCard(
          onTap: () => _go(const AsliProductForm()),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F3EC),
                  borderRadius: BorderRadius.circular(MyTheme.radius_control),
                ),
                child: const Icon(Icons.verified_outlined, color: MyTheme.green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Submit New Product",
                      style: AppTheme.body(
                        size: 15.5,
                        weight: FontWeight.w700,
                        color: MyTheme.ink,
                      ),
                    ),
                    Text(
                      "Add harvest & upload process video proof",
                      style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.add_circle_rounded,
                  color: MyTheme.navy, size: 28),
            ],
          ),
        ),
      );

  Widget _shortcuts() {
    Widget tile(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(MyTheme.radius_control),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: MyTheme.blue_tint,
                      borderRadius:
                          BorderRadius.circular(MyTheme.radius_control),
                    ),
                    child: Icon(icon, color: MyTheme.navy),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 13,
                      weight: FontWeight.w500,
                      color: MyTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    final row1 = [
      (
        Icons.add_box_outlined,
        "New Product",
        () => _go(const AsliProductForm()),
      ),
      (
        Icons.eco_outlined,
        "Products",
        () => _tabOrPush(1, const AsliProductsScreen()),
      ),
      (
        Icons.receipt_long_outlined,
        "Orders",
        () => _tabOrPush(2, const AsliOrdersScreen()),
      ),
      (
        Icons.storefront_outlined,
        "Farm Profile",
        () => _tabOrPush(3, const AsliProfileScreen()),
      ),
    ];

    return Container(
      margin: _gutter,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(MyTheme.radius_card),
        border: Border.all(color: MyTheme.hairline),
      ),
      child: Row(
        children: [for (final it in row1) tile(it.$1, it.$2, it.$3)],
      ),
    );
  }

  Widget _orderCard(AsliOrder o) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: AsliCard(
          onTap: () => _go(AsliOrderDetail(orderId: o.orderId, initial: o)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    o.orderCode,
                    style: AppTheme.body(
                      size: 14.5,
                      weight: FontWeight.w700,
                      color: MyTheme.ink,
                    ),
                  ),
                  const Spacer(),
                  AsliPill.status(o.status, o.statusLabel),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                "${o.productTitle} · Qty ${o.quantity % 1 == 0 ? o.quantity.toInt() : o.quantity} ${o.unit}",
                style: AppTheme.body(size: 13.5, color: MyTheme.font_grey),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    asliMoney(o.totalEscrowOmr),
                    style: AppTheme.body(
                      size: 14,
                      weight: FontWeight.w700,
                      color: MyTheme.navy,
                    ),
                  ),
                  if (o.nextAction != null) ...[
                    const Spacer(),
                    Text(
                      "${o.nextAction!.label} →",
                      style: AppTheme.body(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: MyTheme.royal,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );

  Widget _stockAlertCard(int outCount, int lowCount) => Padding(
        padding: _gutter,
        child: AsliCard(
          onTap: () => _go(AsliProductsScreen(initialTab: outCount > 0 ? 3 : 4)),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: MyTheme.amber.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child:
                    const Icon(Icons.inventory_2_outlined, color: MyTheme.amber),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      outCount > 0
                          ? "$outCount Out of Stock · $lowCount Low Stock"
                          : "$lowCount Low Stock Product${lowCount > 1 ? 's' : ''}",
                      style: AppTheme.body(
                          size: 14.5,
                          weight: FontWeight.w700,
                          color: MyTheme.ink),
                    ),
                    Text(
                      "Tap to restock quantities cleanly",
                      style: AppTheme.body(size: 12.5, color: MyTheme.dark_grey),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: MyTheme.amber),
            ],
          ),
        ),
      );

  Widget _batchCard(AsliProduct p) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: AsliCard(
          padding: const EdgeInsets.all(12),
          onTap: () => _go(AsliProductForm(productId: p.id, initial: p)),
          child: Row(
            children: [
              AsliNetImage(url: p.imageUrl, size: 54),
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
                        size: 15,
                        weight: FontWeight.w600,
                        color: MyTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        "${p.price} ${p.unit}",
                        p.isOutOfStock ? "Out of Stock" : "Stock: ${p.formattedStock}",
                        if (p.isHiddenBySeller) "Hidden",
                      ].join(" · "),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 12.5,
                        color: p.isOutOfStock ? MyTheme.red : MyTheme.medium_grey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AsliPill.status(p.approvalState, p.status),
              IconButton(
                tooltip: "Preview QR",
                icon: const Icon(Icons.qr_code_2_rounded, color: MyTheme.navy),
                onPressed: () => AsliQrPreviewSheet.show(context, p),
              ),
            ],
          ),
        ),
      );
}

