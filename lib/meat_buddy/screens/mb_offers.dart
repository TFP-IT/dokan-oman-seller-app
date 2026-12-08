import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_offer_form.dart';
import 'package:flutter/material.dart';

/// The vendor's animals: for sale, hidden, sold out.
class MbOffersScreen extends StatelessWidget {
  const MbOffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget list(String status, String empty) => MbPagedList<MbOffer>(
          load: (page) => MbRepository.offers(status, page),
          itemBuilder: (o) => _OfferCard(o, key: ValueKey(o.id)),
          empty: empty,
        );

    return MbTabsScaffold(
      title: "Animals",
      tabs: {
        "For sale":
            list("active", "No animals for sale. Add one so groups can buy it."),
        "Hidden": list("hidden", "No hidden animals."),
        "Sold out": list("sold_out", "Nothing is sold out."),
      },
      action: FloatingActionButton.extended(
        backgroundColor: MbColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const MbOfferForm())),
        icon: const Icon(Icons.add_rounded),
        label: Text("Add animal",
            style: mbText(15, weight: FontWeight.w700, color: Colors.white)),
      ),
    );
  }
}

class _OfferCard extends StatefulWidget {
  final MbOffer offer;

  const _OfferCard(this.offer, {super.key});

  @override
  State<_OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends State<_OfferCard> {
  final _idempotency = MbIdempotency();
  bool _busy = false;

  MbOffer get o => widget.offer;

  Future<void> _run(
      String name, Future<void> Function(String key) send, String done) async {
    setState(() => _busy = true);
    try {
      await _idempotency.run(name, send);
      mbToast(done);
    } catch (e) {
      mbToast(mbErrorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
      mbRefreshTick.value++;
    }
  }

  Future<void> _toggle() async {
    if (!o.isHidden && o.liveGroups > 0) {
      final ok = await mbConfirm(context,
          title: "Hide ${o.title}?",
          text:
              "It leaves ${mbCount(o.liveGroups, "live group")} right away. Groups you already won keep it.",
          action: "Hide");
      if (!ok || !mounted) return;
    }
    await _run(
        "visibility ${o.isHidden}",
        (key) => MbRepository.setOfferActive(o.id, o.isHidden, key),
        o.isHidden ? "For sale again." : "Hidden from customers.");
  }

  Future<void> _delete() async {
    final ok = await mbConfirm(context,
        title: "Delete ${o.title}?",
        text: "This cannot be undone.",
        action: "Delete",
        danger: true);
    if (!ok || !mounted) return;
    await _run(
        "delete", (key) => MbRepository.deleteOffer(o.id, key), "Deleted.");
  }

  void _edit() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => MbOfferForm(existing: o)));

  @override
  Widget build(BuildContext context) => MbCard(
        onTap: _busy ? null : _edit,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MbPhoto(o.photoUrl, size: 76),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.title, style: mbTitle),
                  Text("${mbKg(o.meatKg)} meat, ${mbKg(o.liveWeightKg)} live",
                      style: mbMuted),
                  const SizedBox(height: 4),
                  Text(mbMoney(o.price),
                      style: mbText(17, weight: FontWeight.w700)),
                  if (o.breed.isNotEmpty || o.feedingType.isNotEmpty)
                    Text(
                      [
                        if (o.breed.isNotEmpty) o.breed,
                        if (o.feedingType.isNotEmpty) o.feedingType,
                      ].join(" · "),
                      style: mbText(12, color: MbColors.muted),
                    ),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    MbPill("${o.available} of ${o.quantity} left",
                        o.available > 0 ? MbTone.good : MbTone.quiet),
                    if (o.liveGroups > 0)
                      MbPill("In ${mbCount(o.liveGroups, "live group")}",
                          MbTone.info),
                    if (o.videoUrl.isNotEmpty)
                      const MbPill("Video", MbTone.info),
                  ]),
                ],
              ),
            ),
            PopupMenuButton<VoidCallback>(
              enabled: !_busy,
              tooltip: "More",
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(value: _edit, child: const Text("Edit")),
                PopupMenuItem(
                    value: _toggle,
                    child: Text(o.isHidden ? "Put on sale" : "Hide")),
                PopupMenuItem(value: _delete, child: const Text("Delete")),
              ],
            ),
          ],
        ),
      );
}
