import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_group_chat.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_order_detail.dart';
import 'package:flutter/material.dart';

/// Customer groups the vendor's animals are in. When a group chooses this
/// vendor, bargaining happens live in the group chat.
class MbGroupsScreen extends StatelessWidget {
  const MbGroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget list(String tab, String empty) => MbPagedList<MbGroup>(
          load: (page) => MbRepository.groups(tab, page),
          itemBuilder: MbGroupCard.new,
          empty: empty,
        );

    return MbTabsScaffold(title: "Groups", tabs: {
      "Live": list("live",
          "No live groups. When a group fills up and your animal fits, it shows here."),
      "Won": list("won", "No wins yet."),
      "Lost": list("lost", "No lost groups."),
    });
  }
}

(String, MbTone) mbGroupState(MbGroup g) => switch (g.result) {
      "won" => g.status == "paying"
          ? ("Won, being paid", MbTone.wait)
          : ("Won", MbTone.good),
      "lost" => ("Lost", MbTone.quiet),
      "rejected" => ("Rejected by the group", MbTone.bad),
      "removed" => ("Your animal left", MbTone.quiet),
      "cancelled" => ("Group cancelled", MbTone.quiet),
      _ => g.mustAnswer
          ? ("Answer the final offer", MbTone.bad)
          : g.isBargaining
              ? ("The group chose you", MbTone.good)
              : ("Voting", MbTone.info),
    };

class MbGroupCard extends StatelessWidget {
  final MbGroup g;

  const MbGroupCard(this.g, {super.key});

  @override
  Widget build(BuildContext context) {
    final (label, tone) = mbGroupState(g);
    final left = mbTimeLeft(g.deadline);
    final facts = [
      if (g.isPending && !g.isChosen)
        "Price rank ${g.rank} of ${g.candidatesCount}",
      if (g.isPending && g.status == "voting")
        "${g.myVotes} of ${mbCount(g.votesCast, "vote")} for you",
      if (g.mustAnswer && g.finalOffer != null)
        "Final offer ${mbMoney(g.finalOffer)}",
      if (g.isWon && g.status == "paying")
        "${g.paidCount} of ${g.membersCount} have paid",
      if (g.result == "lost" && g.winnerPrice != null)
        "Sold at ${mbMoney(g.winnerPrice)} by another vendor",
      if (left.isNotEmpty) left,
    ];
    return MbCard(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => MbGroupDetailScreen(groupId: g.id))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MbPhoto(g.offer.photoUrl, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.title, style: mbTitle),
                    Text("${g.offer.title}, ${mbCount(g.totalShares, "share")}",
                        style: mbMuted),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: MbPrice(g)),
            MbPill(label, tone),
          ]),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(facts.join("  ·  "), style: mbMuted),
          ],
        ],
      ),
    );
  }
}

/// The vendor's price in the group, with the asking price struck through
/// once bargaining lowered it.
class MbPrice extends StatelessWidget {
  final MbGroup g;

  const MbPrice(this.g, {super.key});

  @override
  Widget build(BuildContext context) {
    final price = g.finalPrice ?? g.myPrice;
    return Text.rich(TextSpan(children: [
      TextSpan(
          text: mbMoney(price), style: mbText(17, weight: FontWeight.w700)),
      if (price < g.askingPrice) ...[
        const TextSpan(text: "  "),
        TextSpan(
            text: mbPlain(g.askingPrice),
            style: mbMuted.copyWith(decoration: TextDecoration.lineThrough)),
      ],
    ]));
  }
}

class MbGroupDetailScreen extends StatelessWidget {
  final int groupId;

  const MbGroupDetailScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: MbColors.surface,
        appBar: mbAppBar("Group"),
        body: MbLoader<MbGroup>(
            load: () => MbRepository.group(groupId), builder: _body),
      );

  static String _explain(MbGroup g) {
    if (g.mustAnswer) {
      return "The group sent a final offer. Accept or decline it in the chat.";
    }
    if (g.isBargaining) {
      return "The group chose you. Agree on a price in the chat. Reply within 24 hours or you may be removed.";
    }
    return switch (g.result) {
      "won" => g.status == "paying"
          ? "You agreed on a price. The order starts when everyone has paid."
          : "Everyone paid and the order is yours.",
      "lost" => "The group bought from another vendor.",
      "rejected" =>
        "The group chose you but did not agree on a price, so it moved on to another vendor.",
      "removed" =>
        "Your animal was hidden or sold out before the group decided.",
      "cancelled" => "The group was cancelled before an order was placed.",
      _ => "Members are voting on the vendors.",
    };
  }

  Widget _body(BuildContext context, MbGroup g) {
    final (label, tone) = mbGroupState(g);
    final left = mbTimeLeft(g.deadline);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        if (g.canChat) ...[
          MbButton(
            label: "Open chat",
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => MbGroupChatScreen(groupId: g.id)),
            ),
          ),
          const SizedBox(height: 12),
        ],
        MbCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(g.title, style: mbText(20, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(children: [
                MbPill(label, tone),
                const SizedBox(width: 10),
                Text(left, style: mbMuted),
              ]),
              const SizedBox(height: 10),
              Text(_explain(g),
                  style: mbText(14, color: MbColors.muted, height: 1.4)),
              if (g.mustAnswer && g.finalOffer != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: MbColors.accentTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "Final offer: ${mbMoney(g.finalOffer)}",
                    style: mbText(15,
                        weight: FontWeight.w700, color: MbColors.ink),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (g.orderId != null) ...[
          const SizedBox(height: 12),
          MbButton(
            label: "Open order",
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => MbOrderDetailScreen(orderId: g.orderId!))),
          ),
        ],
        const SizedBox(height: 12),
        MbCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                MbPhoto(g.offer.photoUrl, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(g.offer.title, style: mbTitle),
                      MbPrice(g),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              MbRow("Your meat", mbKg(g.offer.meatKg)),
              if (g.targetMeatKg != null)
                MbRow("Group wants", mbKg(g.targetMeatKg!)),
              MbRow("Group",
                  "${mbCount(g.membersCount, "member")}, ${mbCount(g.totalShares, "share")}"),
              if (g.isPending && !g.isChosen) ...[
                MbRow("Your price rank", "${g.rank} of ${g.candidatesCount}"),
                if (g.lowestPrice != null)
                  MbRow("Lowest price now", mbMoney(g.lowestPrice)),
              ],
              if (g.result == "lost" && g.winnerPrice != null)
                MbRow("Winning price", mbMoney(g.winnerPrice)),
              if (g.votesCast > 0)
                MbRow("Votes for you", "${g.myVotes} of ${g.votesCast}"),
              if (g.isWon && g.status == "paying")
                MbRow("Paid", "${g.paidCount} of ${g.membersCount} members"),
            ],
          ),
        ),
      ],
    );
  }
}
