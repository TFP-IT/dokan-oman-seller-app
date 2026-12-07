import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_orders.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// One order: who gets how much meat and where, and the next step.
class MbOrderDetailScreen extends StatefulWidget {
  final int orderId;

  const MbOrderDetailScreen({super.key, required this.orderId});

  @override
  State<MbOrderDetailScreen> createState() => _MbOrderDetailScreenState();
}

class _MbOrderDetailScreenState extends State<MbOrderDetailScreen> {
  final _idempotency = MbIdempotency();
  bool _busy = false;

  Future<void> _run(
      String request, Future<void> Function(String key) send) async {
    setState(() => _busy = true);
    try {
      await _idempotency.run(request, send);
    } catch (e) {
      mbToast(mbErrorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
      // Also after a failure: the order may have moved on.
      mbRefreshTick.value++;
    }
  }

  Future<void> _advance(MbOrder o, String status) async {
    String? date;
    if (status == "confirmed" || status == "slaughtered") {
      // Confirming plans a date; marking slaughtered records the real one.
      final plan = status == "confirmed";
      final today = DateUtils.dateOnly(DateTime.now());
      final ordered = DateUtils.dateOnly(o.createdAt ?? today);
      final picked = await showDatePicker(
        context: context,
        helpText: plan ? "When will you slaughter?" : "When was it slaughtered?",
        initialDate: today,
        firstDate: plan || ordered.isAfter(today) ? today : ordered,
        lastDate: plan ? today.add(const Duration(days: 60)) : today,
      );
      if (picked == null) return;
      date = picked.toIso8601String().substring(0, 10);
    } else if (status == "delivered") {
      final ok = await mbConfirm(context,
          title: "Everything delivered?",
          text:
              "Only confirm when all ${mbCount(o.members.length, "customer")} have their meat. Your payout is released after this.",
          action: "Yes, delivered");
      if (!ok) return;
    }
    if (!mounted) return;
    await _run(
        "$status $date",
        (key) => MbRepository.setOrderStatus(o.id, status, key,
            slaughterDate: date));
  }

  Future<void> _cancel(MbOrder o) async {
    final reason = await showDialog<String>(
        context: context, builder: (_) => const _CancelDialog());
    if (reason == null || !mounted) return;
    await _run("cancel $reason",
        (key) => MbRepository.cancelOrder(o.id, reason, key));
  }

  /// Opens the phone or maps app; copies the text if there is none.
  Future<void> _launch(Uri uri, String text) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened) {
      await Clipboard.setData(ClipboardData(text: text));
      mbToast("Copied: $text");
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: MbColors.surface,
        appBar: mbAppBar("Order"),
        body: MbLoader<MbOrder>(
            load: () => MbRepository.order(widget.orderId), builder: _body),
      );

  Widget _body(BuildContext context, MbOrder o) {
    final next = o.nextStatus;
    return Column(children: [
      Expanded(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            MbCard(
              child: Column(children: [
                Row(children: [
                  MbPhoto(o.offer.photoUrl),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(o.offer.title,
                            style: mbText(18, weight: FontWeight.w700)),
                        Text(o.groupTitle, style: mbMuted),
                        const SizedBox(height: 6),
                        mbOrderPill(o.status),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                MbRow("Order", o.ref),
                MbRow("Meat", mbKg(o.offer.meatKg)),
                if (o.slaughterDate != null)
                  MbRow("Slaughter date", mbDay(o.slaughterDate)),
              ]),
            ),
            const SizedBox(height: 20),
            Text("Deliver to ${mbCount(o.members.length, "customer")}",
                style: mbTitle),
            for (final m in o.members) ...[
              const SizedBox(height: 10),
              _member(m),
            ],
            const SizedBox(height: 20),
            MbCard(
              child: Column(children: [
                MbRow("Paid by the group", mbMoney(o.payout.gross)),
                if (o.payout.commission > 0)
                  MbRow("Dokan commission", "- ${mbMoney(o.payout.commission)}"),
                MbRow(
                    switch (o.payout.status) {
                      "released" => "Paid out to you",
                      "refunded" => "Refunded to customers",
                      _ => "You get after delivery",
                    },
                    mbMoney(o.payout.status == "refunded"
                        ? o.payout.gross
                        : o.payout.net),
                    strong: true),
              ]),
            ),
            const SizedBox(height: 12),
            MbCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("History", style: mbTitle),
                  for (final e in o.timeline) ...[
                    MbRow(mbOrderLabels[e.status] ?? e.status, mbTime(e.at)),
                    if (e.note.isNotEmpty) Text(e.note, style: mbMuted),
                  ],
                ],
              ),
            ),
            if (o.canCancel)
              TextButton(
                onPressed: _busy ? null : () => _cancel(o),
                style: TextButton.styleFrom(foregroundColor: MbColors.error),
                child: const Text("Cancel order"),
              ),
          ],
        ),
      ),
      if (next != null)
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: MbButton(
                label: mbNextLabels[next]!,
                busy: _busy,
                onPressed: () => _advance(o, next)),
          ),
        ),
    ]);
  }

  Widget _member(MbOrderMember m) => MbCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(m.name, style: mbTitle)),
              Text(mbKg(m.meatKg), style: mbText(17, weight: FontWeight.w700)),
            ]),
            Text("${mbCount(m.shares, "share")}, paid ${mbMoney(m.amountPaid)}",
                style: mbMuted),
            const SizedBox(height: 4),
            Text(
                m.address.isEmpty
                    ? "No address given. Call the customer."
                    : m.address,
                style: mbText(15,
                    color: m.address.isEmpty ? MbColors.error : MbColors.ink)),
            Row(children: [
              if (m.phone.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _launch(
                      Uri(
                          scheme: "tel",
                          path: m.phone.replaceAll(RegExp(r'[^0-9+]'), '')),
                      m.phone),
                  icon: const Icon(Icons.call_outlined, size: 18),
                  label: const Text("Call"),
                ),
              if (m.address.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _launch(
                      Uri.https("www.google.com", "/maps/search/",
                          {"api": "1", "query": m.address}),
                      m.address),
                  icon: const Icon(Icons.place_outlined, size: 18),
                  label: const Text("Map"),
                ),
            ]),
          ],
        ),
      );
}

class _CancelDialog extends StatefulWidget {
  const _CancelDialog();

  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text("Cancel this order?",
            style: mbText(18, weight: FontWeight.w700)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text("Every customer is refunded and sees your reason.",
              style: mbText(14, color: MbColors.muted)),
          const SizedBox(height: 12),
          TextField(
            controller: _reason,
            maxLength: 200,
            maxLines: 2,
            autofocus: true,
            decoration: const InputDecoration(labelText: "Reason"),
            onChanged: (_) => setState(() {}),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Keep order")),
          TextButton(
            onPressed: _reason.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, _reason.text.trim()),
            style: TextButton.styleFrom(foregroundColor: MbColors.error),
            child: const Text("Cancel order"),
          ),
        ],
      );
}
