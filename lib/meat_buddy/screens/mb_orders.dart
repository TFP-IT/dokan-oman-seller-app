import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_order_detail.dart';
import 'package:flutter/material.dart';

class MbOrdersScreen extends StatelessWidget {
  const MbOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget list(String tab, String empty) => MbPagedList<MbOrder>(
          load: (page) => MbRepository.orders(tab, page),
          itemBuilder: MbOrderCard.new,
          empty: empty,
        );

    return MbTabsScaffold(title: "Orders", tabs: {
      "To handle": list("active",
          "No orders to handle. An order comes in when a group you won has paid."),
      "Delivered": list("delivered", "No delivered orders yet."),
      "Cancelled": list("cancelled", "No cancelled orders."),
    });
  }
}

MbPill mbOrderPill(String status) => MbPill(
    mbOrderLabels[status] ?? status,
    switch (status) {
      "placed" => MbTone.wait,
      "delivered" => MbTone.good,
      "cancelled" => MbTone.bad,
      _ => MbTone.info,
    });

class MbOrderCard extends StatelessWidget {
  final MbOrder o;

  const MbOrderCard(this.o, {super.key});

  @override
  Widget build(BuildContext context) => MbCard(
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => MbOrderDetailScreen(orderId: o.id))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MbPhoto(o.offer.photoUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.offer.title, style: mbTitle),
                  Text("${o.ref}, ${mbTime(o.createdAt)}", style: mbMuted),
                  Text(
                      "${mbCount(o.members.length, "delivery", "deliveries")}, ${mbKg(o.offer.meatKg)}"
                      "${o.slaughterDate == null ? "" : ", slaughter ${mbDay(o.slaughterDate)}"}",
                      style: mbMuted),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                        child: Text(mbMoney(o.finalPrice),
                            style: mbText(17, weight: FontWeight.w700))),
                    mbOrderPill(o.status),
                  ]),
                ],
              ),
            ),
          ],
        ),
      );
}
