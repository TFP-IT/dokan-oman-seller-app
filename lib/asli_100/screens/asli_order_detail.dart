import 'package:active_ecommerce_seller_app/asli_100/asli_api.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_orders.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Order detail redesigned to match Stitch `order_details_modern` + persistent bottom nav.
class AsliOrderDetail extends StatefulWidget {
  final int orderId;
  final AsliOrder? initial;

  const AsliOrderDetail({
    super.key,
    required this.orderId,
    this.initial,
  });

  @override
  State<AsliOrderDetail> createState() => _AsliOrderDetailState();
}

class _AsliOrderDetailState extends State<AsliOrderDetail> {
  final _repo = AsliRepository();
  AsliOrder? _order;
  Object? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _order = widget.initial;
    _load();
  }

  Future<void> _load() async {
    try {
      final o = await _repo.order(widget.orderId);
      if (mounted) {
        setState(() {
          _order = o;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _onNextAction(AsliOrderNextAction act) async {
    String? trackingId;
    String? note;

    if (act.requiresTracking || act.action == "handover") {
      final res = await _promptDispatchDialog(
        title: act.label,
        requireTracking: act.requiresTracking,
      );
      if (res == null) return;
      trackingId = res.trackingId;
      note = res.note;
    }

    setState(() => _busy = true);
    try {
      final r = await _repo.advanceOrder(
        widget.orderId,
        action: act.action,
        trackingId: trackingId,
        note: note,
      );
      if (!mounted) return;
      asliToast(r.message);
      setState(() => _order = r.order);
      asliOrdersRefreshTick.value++;
      await _load();
    } on AsliApiException catch (e) {
      asliToast(e.message);
      if (e.status == 422 || e.status == 404) _load();
    } catch (e) {
      asliToastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onCancelOrder() async {
    final reason = await _promptReasonDialog();
    if (reason == null || reason.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final r = await _repo.cancelOrder(widget.orderId, reason: reason);
      if (!mounted) return;
      asliToast(r.message);
      if (r.order != null) setState(() => _order = r.order);
      asliOrdersRefreshTick.value++;
      await _load();
    } on AsliApiException catch (e) {
      asliToast(e.message);
    } catch (e) {
      asliToastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<({String? trackingId, String? note})?> _promptDispatchDialog({
    required String title,
    required bool requireTracking,
  }) async {
    final trackingCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: trackingCtrl,
              decoration: asliInput(
                requireTracking
                    ? "Oman Post Tracking ID *"
                    : "Oman Post Tracking ID (optional)",
                hint: "e.g. OM-POST-998877",
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: asliInput(
                "Cold-chain Seal Note (optional)",
                hint: "Sealed at 2.1°C, handed to Oman Post",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AsliStitch.primary),
            onPressed: () {
              if (requireTracking && trackingCtrl.text.trim().isEmpty) {
                asliToast("Tracking ID is required.");
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
    final res = ok == true
        ? (
            trackingId: trackingCtrl.text.trim(),
            note: noteCtrl.text.trim(),
          )
        : null;
    Future.delayed(const Duration(milliseconds: 300), () {
      trackingCtrl.dispose();
      noteCtrl.dispose();
    });
    return res;
  }

  Future<String?> _promptReasonDialog() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Cancel & Refund Buyer"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Full escrow amount will be refunded back to the buyer's Dokan Wallet immediately.",
              style: AsliTextStyles.subtitle(weight: AsliFontWeight.medium),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 2,
              autofocus: true,
              decoration: asliInput(
                "Cancellation Reason *",
                hint: "e.g. Cold room maintenance postponed dispatch",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Keep Order"),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AsliStitch.error),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) {
                asliToast("Please provide a reason.");
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: const Text("Cancel & Refund"),
          ),
        ],
      ),
    );
    final reason = ok == true ? ctrl.text.trim() : null;
    Future.delayed(const Duration(milliseconds: 300), ctrl.dispose);
    return reason;
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    final hasCta = o != null && (o.nextAction != null || o.canSellerCancel);
    return Scaffold(
      backgroundColor: AsliStitch.surfaceContainer,
      appBar: asliAppBar(
        context,
        o?.orderCode.isNotEmpty == true ? o!.orderCode : "Order Detail",
        subtitle: "Order & Cold-Chain Tracking",
        actions: [
          if (o != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: o.status == "escrow_released"
                        ? AsliStitch.success.withValues(alpha: 0.15)
                        : AsliStitch.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    o.statusLabel,
                    style: AsliTextStyles.badge(),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: o == null
          ? (_error != null
              ? AsliErrorView(message: asliErrorText(_error!), onRetry: _load)
              : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              color: AsliStitch.primary,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  _summaryCard(o),
                  const SizedBox(height: 12),
                  _recipientCard(o),
                  if (o.latestDispute != null) ...[
                    const SizedBox(height: 12),
                    _disputeCard(o.latestDispute!),
                  ],
                  if (o.timeline.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _timelineCard(o),
                  ],
                ],
              ),
            ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasCta)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: AsliStitch.surface,
                border:
                    Border(top: BorderSide(color: AsliStitch.borderSubtle)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (o.nextAction != null)
                    AsliButton(
                      icon: Icons.local_shipping_outlined,
                      label: o.nextAction!.label,
                      busy: _busy,
                      onPressed: () => _onNextAction(o.nextAction!),
                    ),
                  if (o.canSellerCancel) ...[
                    if (o.nextAction != null) const SizedBox(height: 8),
                    AsliButton(
                      label: "Cancel Pre-Dispatch & Refund Buyer",
                      outlined: true,
                      color: AsliStitch.error,
                      busy: _busy,
                      onPressed: _onCancelOrder,
                    ),
                  ],
                ],
              ),
            ),
          const AsliBottomNav(currentIndex: 2),
        ],
      ),
    );
  }

  Widget _summaryCard(AsliOrder o) => AsliCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    o.productTitle,
                    style: AsliTextStyles.appBarTitle(compact: false),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AsliStitch.surfaceContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    "Escrow: ${o.escrowStatus.toUpperCase()}",
                    style: AsliTextStyles.micro(
                      color: AsliStitch.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              "Qty: ${asliFmtQty(o.quantity)} ${o.unit}",
              style: AsliTextStyles.body(
                size: AsliFontSize.bodyStrong,
                color: AsliStitch.textSecondary,
              ),
            ),
            if (o.passportTag.isNotEmpty) ...[
              const SizedBox(height: 11),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: o.passportTag));
                  asliToast("Passport ID copied.");
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: AsliStitch.surfaceDim,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AsliStitch.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.qr_code_2_rounded,
                          size: 17, color: AsliStitch.primary),
                      const SizedBox(width: 6),
                      Text(
                        "Passport: ${o.passportTag}",
                        style: AsliTextStyles.subtitle(
                          weight: AsliFontWeight.bold,
                          color: AsliStitch.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.content_copy_rounded,
                          size: 15, color: AsliStitch.textSecondary),
                    ],
                  ),
                ),
              ),
            ],
            const Divider(height: 24, color: AsliStitch.borderSubtle),
            _kv("Items Subtotal", "${o.itemTotalOmr.toStringAsFixed(3)} OMR"),
            const SizedBox(height: 7),
            _kv("Oman Post Cold-Chain Fee",
                "${o.deliveryFeeOmr.toStringAsFixed(3)} OMR"),
            const Divider(height: 18, color: AsliStitch.borderSubtle),
            _kv("Total Escrow", "${o.totalEscrowOmr.toStringAsFixed(3)} OMR",
                bold: true),
          ],
        ),
      );

  Widget _recipientCard(AsliOrder o) => AsliCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Cold-Chain Delivery & Recipient",
              style: AsliTextStyles.sectionTitle(),
            ),
            const SizedBox(height: 12),
            if (o.recipientName.isNotEmpty)
              _infoRow(Icons.person_outline, o.recipientName),
            if (o.recipientPhone.isNotEmpty)
              _infoRow(Icons.call_outlined, o.recipientPhone),
            if (o.shippingAddressText.isNotEmpty)
              _infoRow(Icons.location_on_outlined, o.shippingAddressText),
            if (o.omanPostTrackingId != null &&
                o.omanPostTrackingId!.isNotEmpty)
              _infoRow(Icons.local_shipping_outlined,
                  "Oman Post ID: ${o.omanPostTrackingId}"),
            if (o.specialDeliveryNotes.isNotEmpty)
              _infoRow(Icons.ac_unit_rounded, o.specialDeliveryNotes),
          ],
        ),
      );

  Widget _disputeCard(AsliOrderDispute d) => AsliCard(
        padding: const EdgeInsets.all(16),
        borderColor: AsliStitch.error.withValues(alpha: 0.35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: AsliStitch.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Escrow Dispute Open (${d.reason.replaceAll('_', ' ')})",
                    style: AsliTextStyles.cardTitleCompact(
                        color: AsliStitch.error),
                  ),
                ),
              ],
            ),
            if (d.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                d.description,
                style: AsliTextStyles.body(weight: AsliFontWeight.medium),
              ),
            ],
          ],
        ),
      );

  Widget _timelineCard(AsliOrder o) => AsliCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "6-Stage Cold-Chain Timeline",
                    style: AsliTextStyles.sectionTitle(),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                  decoration: BoxDecoration(
                    color: AsliStitch.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    "${o.progressPercent}%",
                    style: AsliTextStyles.badge(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (o.progressPercent.clamp(0, 100)) / 100.0,
                minHeight: 8,
                backgroundColor: AsliStitch.surfaceContainer,
                color: AsliStitch.primary,
              ),
            ),
            const SizedBox(height: 16),
            ...o.timeline.map((step) {
              final done = step.isCompleted;
              final curr = step.isCurrent;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done
                            ? AsliStitch.success
                            : (curr
                                ? AsliStitch.primary
                                : AsliStitch.surfaceContainer),
                        border: Border.all(
                          color: done
                              ? AsliStitch.success
                              : (curr
                                  ? AsliStitch.primary
                                  : AsliStitch.border),
                        ),
                      ),
                      child: done
                          ? const Icon(Icons.check,
                              size: 16, color: Colors.white)
                          : Text(
                              "${step.step}",
                              style: AsliTextStyles.badge(
                                color: curr
                                    ? Colors.white
                                    : AsliStitch.textSecondary,
                              ),
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step.title,
                            style: AsliTextStyles.body(
                              size: AsliFontSize.bodyStrong,
                              weight: (done || curr)
                                  ? AsliFontWeight.bold
                                  : AsliFontWeight.semiBold,
                              color: (done || curr)
                                  ? AsliStitch.primary
                                  : AsliStitch.textSecondary,
                            ),
                          ),
                          if (step.completedAt != null &&
                              step.completedAt!.isNotEmpty)
                            Text(
                              step.completedAt!,
                              style: AsliTextStyles.badge(
                                weight: AsliFontWeight.medium,
                                color: AsliStitch.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      );

  Widget _kv(String k, String v, {bool bold = false}) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            k,
            style: AsliTextStyles.body(
              size: bold ? AsliFontSize.cardTitle : AsliFontSize.body,
              weight: bold ? AsliFontWeight.extraBold : AsliFontWeight.medium,
              color: bold ? AsliStitch.primary : AsliStitch.textSecondary,
            ),
          ),
          Text(
            v,
            style: AsliTextStyles.cardTitle(
              size: bold ? AsliFontSize.sectionTitle : AsliFontSize.bodyStrong,
              weight: bold ? AsliFontWeight.extraBold : AsliFontWeight.bold,
              color: bold ? AsliStitch.primary : AsliStitch.textPrimary,
            ),
          ),
        ],
      );

  Widget _infoRow(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AsliStitch.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 19, color: AsliStitch.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: AsliTextStyles.body(),
              ),
            ),
          ],
        ),
      );
}
