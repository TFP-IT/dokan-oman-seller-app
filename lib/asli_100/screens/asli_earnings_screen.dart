import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_order_detail.dart';
import 'package:active_ecommerce_seller_app/screens/master_wallet_screen.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Wallet-style Asli 100% earnings screen matching `HmEarningsScreen` + Stitch design & bottom nav.
class AsliEarningsScreen extends StatefulWidget {
  const AsliEarningsScreen({super.key});

  @override
  State<AsliEarningsScreen> createState() => _AsliEarningsScreenState();
}

class _AsliEarningsScreenState extends State<AsliEarningsScreen> {
  final _repo = AsliRepository();
  bool _loading = true;
  Object? _error;
  AsliOrderKpis _kpis = const AsliOrderKpis();
  List<AsliOrder> _orders = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _repo.orders(status: "all", perPage: 100);
      if (!mounted) return;
      setState(() {
        _kpis = res.kpis;
        _orders = res.page.items;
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

  bool _isReleased(AsliOrder o) =>
      o.escrowStatus.toLowerCase() == "released" ||
      o.status == "escrow_released";

  bool _isHeld(AsliOrder o) =>
      o.escrowStatus.toLowerCase() == "held" &&
      o.status != "escrow_released" &&
      o.status != "refunded" &&
      o.status != "cancelled";

  String _money(double amount) => "OMR ${amount.toStringAsFixed(3)}";

  String _fmtDate(DateTime? dt) =>
      dt == null ? "" : DateFormat("dd MMM, h:mm a").format(dt.toLocal());

  @override
  Widget build(BuildContext context) {
    final released = _orders.where(_isReleased).toList();
    final pending = _orders.where(_isHeld).toList();

    final releasedSum = released.isNotEmpty
        ? released.fold<double>(0, (s, o) => s + o.itemTotalOmr)
        : _kpis.earnedOmr;
    final pendingSum =
        pending.fold<double>(0, (s, o) => s + o.totalEscrowOmr);
    final pendingItemsSum =
        pending.fold<double>(0, (s, o) => s + o.itemTotalOmr);
    final balanceDue = _kpis.earnedOmr > 0 ? _kpis.earnedOmr : releasedSum;

    return Scaffold(
      backgroundColor: AsliStitch.surfaceContainer,
      appBar: asliAppBar(context, "Earnings"),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? AsliErrorView(message: asliErrorText(_error!), onRetry: _load)
              : RefreshIndicator(
                  color: AsliStitch.primary,
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AsliStitch.primary,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Balance due to you",
                                  style: AsliTextStyles.body(
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const MasterWalletScreen(
                                        moduleId: 'asli_100',
                                        moduleTitle: 'Asli 100% Wallet',
                                        returnToChooser: false,
                                      ),
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    backgroundColor:
                                        Colors.white.withValues(alpha: 0.14),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    minimumSize: const Size(0, 30),
                                  ),
                                  icon: const Icon(
                                      Icons.account_balance_wallet_outlined,
                                      size: 15,
                                      color: Colors.white),
                                  label: const Text("Wallet",
                                      style: TextStyle(
                                          color: Colors.white, fontSize: 12)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _money(balanceDue),
                              style: AsliTextStyles.heroFigure(),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "Held in Dokan Escrow: ${_money(pendingItemsSum)}",
                              style: AsliTextStyles.body(
                                weight: AsliFontWeight.semiBold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Payouts are made by the admin office after buyer receipt confirmation.",
                              style: AsliTextStyles.badge(
                                weight: AsliFontWeight.medium,
                                color: AsliStitch.accent.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _box(
                              "Pending",
                              "${pending.length} order${pending.length == 1 ? '' : 's'}",
                              "Customers paid ${_money(pendingSum)}. Released after customer sign-off.",
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _box(
                              "Released",
                              _money(releasedSum),
                              "${released.length} order${released.length == 1 ? '' : 's'} · Escrow released",
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _title("Recent releases"),
                      if (released.isEmpty)
                        _none("No releases yet.")
                      else
                        ...released.map(
                          (o) => _row(
                            "${o.orderCode} · ${o.productTitle}",
                            _fmtDate(o.createdAt),
                            "+${_money(o.itemTotalOmr)}",
                            "delivery ${_money(o.deliveryFeeOmr)}",
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AsliOrderDetail(
                                  orderId: o.orderId,
                                  initial: o,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),
                      _title("Held in escrow"),
                      if (pending.isEmpty)
                        _none("No pending escrow orders.")
                      else
                        ...pending.map(
                          (o) => _row(
                            "${o.orderCode} · ${o.productTitle}",
                            "${o.statusLabel} · ${_fmtDate(o.createdAt)}",
                            _money(o.itemTotalOmr),
                            "escrow held",
                            isPositive: false,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AsliOrderDetail(
                                  orderId: o.orderId,
                                  initial: o,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
      bottomNavigationBar: const AsliBottomNav(currentIndex: 0),
    );
  }

  Widget _box(String label, String value, String sub) => AsliCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: AsliTextStyles.badge(
                    weight: AsliFontWeight.semiBold,
                    color: AsliStitch.textSecondary)),
            const SizedBox(height: 6),
            FittedBox(
              child: Text(
                value,
                style: AsliTextStyles.cardTitle(size: AsliFontSize.modalTitle),
              ),
            ),
            const SizedBox(height: 4),
            Text(sub, style: AsliTextStyles.micro(weight: AsliFontWeight.medium)),
          ],
        ),
      );

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t, style: AsliTextStyles.sectionTitle()),
      );

  Widget _none(String t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(t, style: AsliTextStyles.subtitle()),
      );

  Widget _row(
    String title,
    String sub,
    String amount,
    String? amountSub, {
    bool isPositive = true,
    VoidCallback? onTap,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AsliCard(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AsliTextStyles.cardTitleCompact(),
                    ),
                    if (sub.isNotEmpty)
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AsliTextStyles.badge(
                            weight: AsliFontWeight.medium,
                            color: AsliStitch.textSecondary),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    amount,
                    style: AsliTextStyles.cardTitleCompact(
                      color: isPositive
                          ? AsliStitch.success
                          : AsliStitch.primary,
                    ),
                  ),
                  if (amountSub != null)
                    Text(
                      amountSub,
                      style: AsliTextStyles.micro(
                        weight: AsliFontWeight.medium,
                        color: AsliStitch.textSecondary,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
}
