import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_groups.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_offer_form.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_orders.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

class MbHomeScreen extends StatelessWidget {
  final ValueChanged<int> onSwitchTab;

  const MbHomeScreen({super.key, required this.onSwitchTab});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: MbColors.surface,
        appBar: mbAppBar(MbApi.demo ? "Meat Buddy (demo data)" : "Meat Buddy",
            actions: [
              IconButton(
                tooltip: "Switch dashboard",
                onPressed: () => ServiceChooser.open(context),
                icon: const Icon(Icons.apps_rounded, color: Colors.white),
              ),
            ]),
        body: MbLoader<MbDashboard>(
          load: MbRepository.dashboard,
          builder: (context, d) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              if (d.vendor.name.isNotEmpty) ...[
                Text(d.vendor.name, style: mbText(22, weight: FontWeight.w700)),
                const SizedBox(height: 12),
              ],
              Row(children: [
                _tile("${d.ordersToHandle}", "Orders to handle", 3),
                const SizedBox(width: 12),
                _tile("${d.liveGroups}", "Live groups", 2),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _tile("${d.wonAwaitingPayment}", "Won, being paid", 2),
                const SizedBox(width: 12),
                _tile(mbMoney(d.pendingPayout), "Paid after delivery", 4),
              ]),
              const SizedBox(height: 12),
              if (d.activeOffers == 0)
                MbCard(
                  color: MbColors.accentTint,
                  child: Text(
                      "You have no animals for sale. Add one so groups can buy from you.",
                      style: mbText(14, height: 1.4)),
                ),
              const SizedBox(height: 12),
              MbButton(
                label: "Add an animal",
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const MbOfferForm())),
              ),
              if (d.actionOrders.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text("Orders to handle", style: mbTitle),
                for (final o in d.actionOrders) ...[
                  const SizedBox(height: 10),
                  MbOrderCard(o),
                ],
              ],
              if (d.recentResults.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text("Latest group results", style: mbTitle),
                for (final g in d.recentResults) ...[
                  const SizedBox(height: 10),
                  MbGroupCard(g),
                ],
              ],
            ],
          ),
        ),
      );

  Widget _tile(String value, String label, int tab) => Expanded(
        child: MbCard(
          onTap: () => onSwitchTab(tab),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: mbText(24, weight: FontWeight.w700)),
              ),
              Text(label, style: mbMuted),
            ],
          ),
        ),
      );
}
