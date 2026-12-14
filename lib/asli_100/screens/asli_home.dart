import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_earnings_screen.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_order_detail.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_orders.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_product_form.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_products.dart';
import 'package:active_ecommerce_seller_app/custom/customDateTimes.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_session.dart';
import 'package:flutter/material.dart';

/// Asli 100% Producer Dashboard matching Stitch `producer_home_dashboard_modern`.
class AsliHome extends StatefulWidget {
  final ValueChanged<int>? onSwitchTab;

  const AsliHome({super.key, this.onSwitchTab});

  @override
  State<AsliHome> createState() => _AsliHomeState();
}

class _AsliHomeState extends State<AsliHome> {
  final _repo = AsliRepository();

  bool _loading = true;
  Object? _error;
  AsliProfile? _profile;
  AsliProductKpis _prodKpis = const AsliProductKpis();
  AsliOrderKpis _orderKpis = const AsliOrderKpis();
  List<AsliOrder> _actionOrders = [];
  List<AsliProduct> _recentProducts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await Future.wait([
        _repo.profile().then<AsliProfile?>((v) => v).catchError((_) => null),
        _repo.products(perPage: 5),
        _repo.orders(perPage: 5),
      ]);
      if (!mounted) return;
      final prof = res[0] as AsliProfile?;
      final prodRes = res[1] as ({AsliProductKpis kpis, dynamic page});
      final ordRes = res[2] as ({AsliOrderKpis kpis, dynamic page});

      setState(() {
        _profile = prof;
        _prodKpis = prodRes.kpis;
        _recentProducts = List<AsliProduct>.from(prodRes.page.items);
        _orderKpis = ordRes.kpis;
        _actionOrders = List<AsliOrder>.from(ordRes.page.items);
        _loading = false;
        _error = null;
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

  void _tabOrPush(int tabIndex, Widget screen) {
    if (widget.onSwitchTab != null) {
      widget.onSwitchTab!(tabIndex);
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    }
  }

  Future<void> _go(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AsliStitch.surfaceContainer,
      body: RefreshIndicator(
        color: AsliStitch.primary,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            _heroHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    _errorCard(),
                    const SizedBox(height: 12),
                  ],
                  if (_orderKpis.actionRequired > 0) ...[
                    _actionRequiredCard(_orderKpis.actionRequired),
                    const SizedBox(height: 12),
                  ],
                  if (_prodKpis.changesRequested > 0) ...[
                    _changesRequestedCard(_prodKpis.changesRequested),
                    const SizedBox(height: 12),
                  ],
                  if (_prodKpis.outOfStock > 0 || _prodKpis.lowStock > 0) ...[
                    _stockAlertCard(_prodKpis.outOfStock, _prodKpis.lowStock),
                    const SizedBox(height: 12),
                  ],
                  _submitProductBanner(),
                  const SizedBox(height: 20),
                  _sectionTitle("Shortcuts"),
                  const SizedBox(height: 8),
                  _shortcutsCard(),
                  if (_actionOrders.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _sectionTitle(
                      "Recent Cold-Chain Orders",
                      action: "See all",
                      onAction: () => _tabOrPush(2, const AsliOrdersScreen()),
                    ),
                    const SizedBox(height: 8),
                    ..._actionOrders.take(2).map(_orderCard),
                  ],
                  if (_recentProducts.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _sectionTitle(
                      "Recent Products",
                      action: "See all",
                      onAction: () => _tabOrPush(1, const AsliProductsScreen()),
                    ),
                    const SizedBox(height: 8),
                    ..._recentProducts.take(3).map(_productCard),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroHeader() {
    final name =
        _profile?.name.isNotEmpty == true
            ? _profile!.name
            : (_profile?.farmerName ?? "");

    Widget stat(String label, String? value, VoidCallback onTap) => Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value ?? "–",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AsliTextStyles.cardTitle(
                  size: AsliFontSize.statValue,
                  color: value == null
                      ? AsliStitch.accent.withValues(alpha: 0.45)
                      : AsliStitch.onPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AsliTextStyles.subtitle(
                  weight: AsliFontWeight.semiBold,
                  color: AsliStitch.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: AsliStitch.primary,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AsliStitch.primary.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 12,
        16,
        20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand & Date Row
          Container(
            padding: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
              ),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: () => ServiceChooser.open(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.grid_view_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Asli 100%",
                        style: AsliTextStyles.appBarTitle(
                          compact: false,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => AsliSession.signOut(context),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded,
                      size: 15, color: Colors.white),
                  label: const Text(
                    "Logout",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Greeting & Escrow Balance
          InkWell(
            onTap: () => _go(const AsliEarningsScreen()),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (name.isNotEmpty)
                          Text(
                            "Hello, $name",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AsliTextStyles.body(
                              size: AsliFontSize.bodyStrong,
                              color: AsliStitch.accent,
                            ),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          "ESCROW EARNED",
                          style: AsliTextStyles.micro(
                            color: AsliStitch.accent.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              _loading
                                  ? "–"
                                  : _orderKpis.earnedOmr.toStringAsFixed(3),
                              style: AsliTextStyles.heroFigure(),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "OMR",
                              style: AsliTextStyles.cardTitleCompact(
                                color: AsliStitch.accent,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AsliStitch.secondary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 22,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4-Column Stat Strip
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
              ),
            ),
            child: Row(
              children: [
                stat(
                  "Live",
                  _loading ? null : _prodKpis.live.toString(),
                  () => _go(const AsliProductsScreen(initialTab: 1)),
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

  Widget _submitProductBanner() => AsliCard(
    onTap: () => _go(const AsliProductForm()),
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AsliStitch.success.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.verified_rounded,
            color: AsliStitch.success,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Submit New Product",
                style: AsliTextStyles.sectionTitle(),
              ),
              Text(
                "Add harvest & upload video proof",
                style: AsliTextStyles.subtitle(),
              ),
            ],
          ),
        ),
        Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            color: AsliStitch.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
        ),
      ],
    ),
  );

  Widget _shortcutsCard() {
    Widget item(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AsliStitch.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: AsliStitch.primary),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AsliTextStyles.subtitle(
                  weight: AsliFontWeight.bold,
                  color: AsliStitch.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return AsliCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          item(
            Icons.add_box_outlined,
            "New",
            () => _go(const AsliProductForm()),
          ),
          item(
            Icons.eco_outlined,
            "Products",
            () => _tabOrPush(1, const AsliProductsScreen()),
          ),
          item(
            Icons.receipt_long_outlined,
            "Orders",
            () => _tabOrPush(2, const AsliOrdersScreen()),
          ),
          item(
            Icons.account_balance_wallet_outlined,
            "Earnings",
            () => _go(const AsliEarningsScreen()),
          ),
        ],
      ),
    );
  }

  Widget _orderCard(AsliOrder o) {
    final isReleased = o.status == "escrow_released";
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AsliCard(
        onTap: () => _go(AsliOrderDetail(orderId: o.orderId, initial: o)),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    o.orderCode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AsliTextStyles.cardTitle(),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isReleased
                            ? AsliStitch.success.withValues(alpha: 0.15)
                            : AsliStitch.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    o.statusLabel,
                    style: AsliTextStyles.badge(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              "${o.productTitle} · Qty ${asliFmtQty(o.quantity)} ${o.unit}",
              style: AsliTextStyles.body(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    "${o.totalEscrowOmr.toStringAsFixed(3)} OMR",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AsliTextStyles.price(),
                  ),
                ),
                if (o.nextAction != null) ...[
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 165),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            o.nextAction!.label.trim() ==
                                    "Mark Delivered to Customer"
                                ? "Mark Delivered"
                                : o.nextAction!.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AsliTextStyles.subtitle(
                              weight: AsliFontWeight.bold,
                              color: AsliStitch.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: AsliStitch.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _productCard(AsliProduct p) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: AsliCard(
      padding: const EdgeInsets.all(12),
      onTap: () => _go(AsliProductForm(productId: p.id, initial: p)),
      child: Row(
        children: [
          AsliNetImage(url: p.imageUrl, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AsliTextStyles.cardTitle(),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    "${p.price} ${p.unit}",
                    p.isOutOfStock ? "Out of Stock" : p.formattedStock,
                    if (p.isHiddenBySeller) "Hidden",
                  ].join(" · "),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AsliTextStyles.subtitle(
                    color:
                        p.isOutOfStock
                            ? AsliStitch.error
                            : AsliStitch.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AsliStitch.success.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              p.status,
              style: AsliTextStyles.badge(),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: () => AsliQrPreviewSheet.show(context, p),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AsliStitch.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.qr_code_2_rounded,
                size: 18,
                color: AsliStitch.primary,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _sectionTitle(String text, {String? action, VoidCallback? onAction}) =>
      Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: AsliTextStyles.sectionTitle(),
            ),
          ),
          if (action != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 28),
              ),
              child: Text(
                action,
                style: AsliTextStyles.subtitle(
                  weight: AsliFontWeight.bold,
                  color: AsliStitch.primary,
                ),
              ),
            ),
        ],
      );

  Widget _errorCard() => AsliCard(
    child: Row(
      children: [
        const Icon(Icons.cloud_off_rounded, color: AsliStitch.error),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            asliErrorText(_error!),
            style: AsliTextStyles.subtitle(),
          ),
        ),
        TextButton(onPressed: _load, child: const Text("Retry")),
      ],
    ),
  );

  Widget _actionRequiredCard(int count) => AsliCard(
    onTap: () => _go(const AsliOrdersScreen(initialTab: 1)),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AsliStitch.secondary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.ac_unit_rounded, color: AsliStitch.secondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "$count Order${count > 1 ? 's' : ''} Need Cold-Chain Action",
                style: AsliTextStyles.cardTitle(),
              ),
              Text(
                "Seal product & hand over to Oman Post courier",
                style: AsliTextStyles.subtitle(),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: AsliStitch.secondary),
      ],
    ),
  );

  Widget _changesRequestedCard(int count) => AsliCard(
    onTap: () => _go(const AsliProductsScreen(initialTab: 6)),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AsliStitch.error.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.video_call_outlined, color: AsliStitch.error),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "$count Product${count > 1 ? 's' : ''} Need Video/Info Update",
                style: AsliTextStyles.cardTitle(),
              ),
              Text(
                "Review admin notes & re-upload proof steps",
                style: AsliTextStyles.subtitle(),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: AsliStitch.error),
      ],
    ),
  );

  Widget _stockAlertCard(int outCount, int lowCount) => AsliCard(
    onTap: () => _go(AsliProductsScreen(initialTab: outCount > 0 ? 3 : 4)),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AsliStitch.secondary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.inventory_2_outlined,
            color: AsliStitch.secondary,
          ),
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
                style: AsliTextStyles.cardTitle(),
              ),
              Text(
                "Tap to restock quantities cleanly",
                style: AsliTextStyles.subtitle(),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: AsliStitch.secondary),
      ],
    ),
  );
}
