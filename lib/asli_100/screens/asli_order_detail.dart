import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_api.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_orders.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Order detail with 6-stage cold-chain timeline & 1-tap `next_action` (`HmBookingDetail` pattern).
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
              style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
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
            style: FilledButton.styleFrom(backgroundColor: MyTheme.red),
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
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: asliAppBar(
        context,
        o?.orderCode.isNotEmpty == true ? o!.orderCode : "Order Detail",
      ),
      body: o == null
          ? (_error != null
              ? AsliErrorView(message: asliErrorText(_error!), onRetry: _load)
              : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              color: MyTheme.navy,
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
                    const SizedBox(height: 16),
                    _timelineCard(o),
                  ],
                ],
              ),
            ),
      bottomNavigationBar: o == null ||
              (o.nextAction == null && !o.canSellerCancel)
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: MyTheme.hairline)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (o.nextAction != null)
                      AsliButton(
                        label: o.nextAction!.label,
                        busy: _busy,
                        onPressed: () => _onNextAction(o.nextAction!),
                      ),
                    if (o.canSellerCancel) ...[
                      if (o.nextAction != null) const SizedBox(height: 8),
                      AsliButton(
                        label: "Cancel Pre-Dispatch & Refund Buyer",
                        outlined: true,
                        color: MyTheme.red,
                        busy: _busy,
                        onPressed: _onCancelOrder,
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _summaryCard(AsliOrder o) => AsliCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    o.productTitle,
                    style: AppTheme.body(
                      size: 17,
                      weight: FontWeight.w700,
                      color: MyTheme.ink,
                    ),
                  ),
                ),
                AsliPill.status(o.status, o.statusLabel),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              "Qty: ${o.quantity % 1 == 0 ? o.quantity.toInt() : o.quantity} ${o.unit} · Escrow: ${o.escrowStatus.toUpperCase()}",
              style: AppTheme.body(size: 13.5, color: MyTheme.dark_grey),
            ),
            if (o.passportTag.isNotEmpty) ...[
              const SizedBox(height: 6),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: o.passportTag));
                  asliToast("Passport ID copied.");
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.qr_code_2_rounded,
                        size: 16, color: MyTheme.royal),
                    const SizedBox(width: 6),
                    Text(
                      "Passport: ${o.passportTag}",
                      style: AppTheme.body(
                        size: 13,
                        weight: FontWeight.w600,
                        color: MyTheme.royal,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.copy_rounded,
                        size: 13, color: MyTheme.royal),
                  ],
                ),
              ),
            ],
            const Divider(height: 22),
            _kv("Items Subtotal", asliMoney(o.itemTotalOmr)),
            const SizedBox(height: 4),
            _kv("Oman Post Cold-Chain Fee", asliMoney(o.deliveryFeeOmr)),
            const SizedBox(height: 6),
            _kv("Total Escrow", asliMoney(o.totalEscrowOmr), bold: true),
          ],
        ),
      );

  Widget _recipientCard(AsliOrder o) => AsliCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Cold-Chain Delivery & Recipient",
              style: AppTheme.body(
                size: 15,
                weight: FontWeight.w700,
                color: MyTheme.navy,
              ),
            ),
            const SizedBox(height: 10),
            if (o.recipientName.isNotEmpty)
              _infoRow(Icons.person_outline, o.recipientName),
            if (o.recipientPhone.isNotEmpty)
              _infoRow(Icons.phone_outlined, o.recipientPhone),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: MyTheme.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Escrow Dispute Open (${d.reason.replaceAll('_', ' ')})",
                    style: AppTheme.body(
                      size: 14.5,
                      weight: FontWeight.w700,
                      color: MyTheme.red,
                    ),
                  ),
                ),
              ],
            ),
            if (d.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(d.description, style: AppTheme.body(size: 13.5)),
            ],
          ],
        ),
      );

  Widget _timelineCard(AsliOrder o) => AsliCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "6-Stage Cold-Chain Timeline",
                    style: AppTheme.body(
                      size: 15,
                      weight: FontWeight.w700,
                      color: MyTheme.navy,
                    ),
                  ),
                ),
                AsliPill("${o.progressPercent}%"),
              ],
            ),
            const SizedBox(height: 12),
            ...o.timeline.map((step) {
              final done = step.isCompleted;
              final curr = step.isCurrent;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done
                            ? MyTheme.green
                            : (curr ? MyTheme.navy : MyTheme.paper),
                        border: Border.all(
                          color: done
                              ? MyTheme.green
                              : (curr ? MyTheme.navy : MyTheme.hairline),
                        ),
                      ),
                      child: done
                          ? const Icon(Icons.check,
                              size: 14, color: Colors.white)
                          : Text(
                              "${step.step}",
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: curr ? Colors.white : MyTheme.medium_grey,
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
                            style: AppTheme.body(
                              size: 13.5,
                              weight: (done || curr)
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: (done || curr)
                                  ? MyTheme.ink
                                  : MyTheme.medium_grey,
                            ),
                          ),
                          if (step.completedAt != null &&
                              step.completedAt!.isNotEmpty)
                            Text(
                              step.completedAt!,
                              style: AppTheme.body(
                                  size: 11.5, color: MyTheme.medium_grey),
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
        children: [
          Expanded(
            child: Text(
              k,
              style: AppTheme.body(
                size: bold ? 14.5 : 13.5,
                weight: bold ? FontWeight.w700 : FontWeight.w400,
                color: bold ? MyTheme.ink : MyTheme.dark_grey,
              ),
            ),
          ),
          Text(
            v,
            style: AppTheme.body(
              size: bold ? 15.5 : 13.5,
              weight: bold ? FontWeight.w700 : FontWeight.w600,
              color: bold ? MyTheme.navy : MyTheme.ink,
            ),
          ),
        ],
      );

  Widget _infoRow(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 17, color: MyTheme.navy),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text, style: AppTheme.body(size: 13.5)),
            ),
          ],
        ),
      );
}

