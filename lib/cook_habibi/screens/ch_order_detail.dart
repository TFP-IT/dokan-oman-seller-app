import 'dart:async';

import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/ch_api.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/ch_models.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/ch_repository.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/ch_ui.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/screens/ch_order_chat.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/screens/ch_orders.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Order detail with buttons from `next_actions` only (guide §6.1, §6.2).
class ChOrderDetail extends StatefulWidget {
  final int orderId;

  const ChOrderDetail({super.key, required this.orderId});

  @override
  State<ChOrderDetail> createState() => _ChOrderDetailState();
}

class _ChOrderDetailState extends State<ChOrderDetail> {
  final _repo = ChRepository();
  final _picker = ImagePicker();
  ChOrder? _order;
  Object? _error;
  String? _busyAction;
  bool _uploadingVideo = false;
  double _uploadProgress = 0;
  Timer? _ticker;

  /// One key per pending user action, kept for retries after a network error
  /// (guide §11).
  final Map<String, String> _keys = {};

  static const _labels = {
    "accept": "Accept order",
    "preparing": "Start preparing",
    "ready": "Mark ready",
    "out-for-delivery": "Out for delivery",
    "handover": "Confirm handover",
    "reject": "Reject",
  };

  @override
  void initState() {
    super.initState();
    _load();
    chOrdersRefreshTick.addListener(_load);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _order?.status == "placed") setState(() {});
    });
  }

  @override
  void dispose() {
    chOrdersRefreshTick.removeListener(_load);
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final o = await _repo.order(widget.orderId);
      if (mounted) setState(() {
        _order = o;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// Runs one step. Returns the error for the handover sheet to show.
  Future<ChApiException?> _run(String action,
      {Map<String, dynamic>? body}) async {
    if (_busyAction != null) return null;
    setState(() => _busyAction = action);
    final key = _keys.putIfAbsent(action, ChApi.newIdempotencyKey);
    try {
      final r = await _repo.orderAction(widget.orderId, action, key,
          body: body);
      _keys.remove(action);
      chToast(r.message);
      if (r.order != null && mounted) setState(() => _order = r.order);
      await _load();
      return null;
    } on ChApiException catch (e) {
      // server answered: the request is not remembered, start fresh next time
      if (e.status != 0) _keys.remove(action);
      chToast(e.message);
      if (e.status == 422 || e.status == 404) _load();
      return e;
    } catch (e) {
      chToastError(e);
      return null;
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _onAction(String action) async {
    switch (action) {
      case "handover":
        await _handover();
        break;
      case "reject":
        await _reject();
        break;
      default:
        await _run(action);
    }
  }

  Future<void> _reject() async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Reject this order?"),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text("The customer will get a full refund."),
          const SizedBox(height: 12),
          TextField(
              controller: reason,
              maxLength: 200,
              decoration: chInput("Reason (optional)",
                  hint: "e.g. Kitchen is full")),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel")),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: MyTheme.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("Reject")),
        ],
      ),
    );
    if (ok == true) {
      final text = reason.text.trim();
      await _run("reject", body: text.isEmpty ? {} : {"reason": text});
    }
  }

  Future<void> _handover() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm handover?"),
        content: const Text(
          "Confirm that the customer has collected this order.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MyTheme.navy),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _run("handover", body: {});
    }
  }

  Future<void> _pickAndUploadPrepVideo() async {
    if (_uploadingVideo || _busyAction != null) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.videocam_outlined),
              title: const Text("Record preparation video"),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.video_library_outlined),
              title: const Text("Choose from gallery"),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    final picked = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 2),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _uploadingVideo = true;
      _uploadProgress = 0;
    });
    try {
      final res = await _repo.uploadPrepVideo(
        widget.orderId,
        picked.path,
        onProgress: (p) {
          if (mounted) setState(() => _uploadProgress = p);
        },
      );
      chToast(res.message);
      if (res.order != null && mounted) {
        setState(() => _order = res.order);
      }
      await _load();
    } on ChApiException catch (e) {
      chToast(e.message);
    } catch (e) {
      chToastError(e);
    } finally {
      if (mounted) {
        setState(() {
          _uploadingVideo = false;
          _uploadProgress = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: chAppBar(context, o?.code ?? "Order", actions: [
        if (o != null)
          IconButton(
            tooltip: "Chat with customer",
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            onPressed: () => _openChat(o),
          ),
      ]),
      body: o == null
          ? (_error != null
              ? ChErrorView(message: chErrorText(_error!), onRetry: _load)
              : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                ChCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          ChPill.status(o.status, o.statusTitle),
                          const SizedBox(width: 8),
                          ChPill(o.isPickup ? "Pickup" : "Delivery"),
                          const Spacer(),
                          if (o.status == "placed" && o.acceptDeadline != null)
                            ChAcceptCountdown(deadline: o.acceptDeadline!),
                        ]),
                        const SizedBox(height: 14),
                        Text("${o.dishEmoji} ${o.dishName}",
                            style: AppTheme.display(size: 18)),
                        const SizedBox(height: 4),
                        Text("Quantity: ${o.qty}",
                            style: AppTheme.body(size: 14)),
                        if (o.slot != null && o.slot!.isNotEmpty)
                          Text("Time: ${o.slot}",
                              style: AppTheme.body(size: 14)),
                        if (o.note != null && o.note!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: MyTheme.amber_soft,
                                borderRadius: BorderRadius.circular(10)),
                            child: Text("Note: ${o.note}",
                                style: AppTheme.body(
                                    size: 13, color: MyTheme.amber_ink)),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text("Placed ${chDateTime(o.createdAt)}",
                            style: AppTheme.body(
                                size: 12, color: MyTheme.medium_grey)),
                      ]),
                ),
                if (o.customerName != null ||
                    o.customerPhone != null ||
                    o.customerAddress != null) ...[
                  const SizedBox(height: 12),
                  ChCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _heading("Customer"),
                          if (o.customerName != null) _line(Icons.person_outline, o.customerName!),
                          if (o.customerPhone != null)
                            _line(Icons.phone_outlined, o.customerPhone!,
                                copy: true),
                          if (!o.isPickup && o.customerAddress != null)
                            _line(Icons.place_outlined, o.customerAddress!),
                        ]),
                  ),
                ],
                const SizedBox(height: 12),
                ChCard(
                  child: Column(children: [
                    _amount("Food", o.amounts.food, o.currency),
                    _amount("Delivery fee", o.amounts.deliveryFee, o.currency),
                    const Divider(),
                    _amount("Customer paid", o.amounts.customerPaid, o.currency,
                        bold: true),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Text("Your earning", style: AppTheme.body(size: 14)),
                        const Spacer(),
                        Text(
                            o.amounts.yourEarning == null
                                ? "After release"
                                : chMoney(o.amounts.yourEarning, o.currency),
                            style: AppTheme.body(
                                size: 14,
                                weight: FontWeight.w600,
                                color: o.amounts.yourEarning == null
                                    ? MyTheme.medium_grey
                                    : MyTheme.green)),
                      ]),
                    ),
                    if (o.amounts.escrowStatus != null)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text("Payment: ${o.amounts.escrowStatus}",
                            style: AppTheme.body(
                                size: 12, color: MyTheme.medium_grey)),
                      ),
                  ]),
                ),
                if (o.cancelReason != null && o.cancelReason!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ChCard(
                      child: Text("Cancel reason: ${o.cancelReason}",
                          style: AppTheme.body(size: 14, color: MyTheme.red))),
                ],
                if (o.status == "out_for_delivery") ...[
                  const SizedBox(height: 12),
                  Text(
                      "The rider will confirm delivery upon handover. You don't need to do anything.",
                      style: AppTheme.body(size: 13, color: MyTheme.medium_grey)),
                ],
                if (o.canUploadPrepVideo || o.hasPrepVideo) ...[
                  const SizedBox(height: 12),
                  _prepVideoCard(o),
                ],
                const SizedBox(height: 12),
                ChButton(
                  label: "Chat with customer",
                  outlined: true,
                  onPressed: () => _openChat(o),
                ),
                const SizedBox(height: 20),
                ..._actionButtons(o),
              ]),
            ),
    );
  }

  void _openChat(ChOrder o) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ChOrderChat(orderId: o.id, title: "Chat ${o.code}")));
  }

  List<Widget> _actionButtons(ChOrder o) {
    final out = <Widget>[];
    final main = o.nextActions.where((a) => a != "reject").toList();
    for (final a in main) {
      out.add(ChButton(
        label: _labels[a] ?? a,
        busy: _busyAction == a,
        onPressed: _busyAction == null ? () => _onAction(a) : null,
      ));
      out.add(const SizedBox(height: 10));
    }
    if (o.nextActions.contains("reject")) {
      out.add(ChButton(
        label: _labels["reject"]!,
        outlined: true,
        color: MyTheme.red,
        busy: _busyAction == "reject",
        onPressed: _busyAction == null ? () => _onAction("reject") : null,
      ));
    }
    return out;
  }

  Widget _heading(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(t,
          style: AppTheme.body(
              size: 13, weight: FontWeight.w600, color: MyTheme.medium_grey)));

  Widget _prepVideoCard(ChOrder o) {
    final pct = (_uploadProgress * 100).round().clamp(0, 100);
    return ChCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.videocam_outlined, size: 18, color: MyTheme.navy),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Preparation Video",
                  style: AppTheme.body(
                      size: 14, weight: FontWeight.w700, color: MyTheme.ink),
                ),
              ),
              if (o.hasPrepVideo)
                ChPill("Uploaded",
                    bg: MyTheme.green.withValues(alpha: 0.12),
                    fg: MyTheme.green)
              else
                const ChPill("Not uploaded"),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            o.hasPrepVideo
                ? "Your preparation video is attached to this order."
                : o.isPickup
                    ? "Upload a short clip of food preparation while accepted or preparing."
                    : "Upload a short clip of food preparation (allowed while accepted, preparing, or ready for pickup).",
            style: AppTheme.body(size: 13, color: MyTheme.medium_grey),
          ),
          if (_uploadingVideo) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _uploadProgress > 0 ? _uploadProgress : null,
              color: MyTheme.navy,
              backgroundColor: MyTheme.paper,
            ),
            const SizedBox(height: 6),
            Text(
              "Uploading video... $pct%",
              style: AppTheme.body(size: 12, color: MyTheme.medium_grey),
            ),
          ] else if (o.canUploadPrepVideo) ...[
            const SizedBox(height: 12),
            ChButton(
              label: o.hasPrepVideo
                  ? "Replace preparation video"
                  : "Upload preparation video",
              outlined: o.hasPrepVideo,
              onPressed: _busyAction == null ? _pickAndUploadPrepVideo : null,
            ),
          ],
        ],
      ),
    );
  }

  Widget _line(IconData icon, String text, {bool copy = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Icon(icon, size: 18, color: MyTheme.navy),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppTheme.body(size: 14))),
          if (copy)
            IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.copy_rounded, size: 18),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: text));
                  chToast("Copied");
                }),
        ]),
      );

  Widget _amount(String label, double v, String cur, {bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Text(label, style: AppTheme.body(size: 14)),
          const Spacer(),
          Text(chMoney(v, cur),
              style: AppTheme.body(
                  size: 14,
                  weight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: MyTheme.ink)),
        ]),
      );
}
