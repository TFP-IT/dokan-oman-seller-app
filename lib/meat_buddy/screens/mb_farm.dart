import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_session.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_order_detail.dart';
import 'package:active_ecommerce_seller_app/screens/master_wallet_screen.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Earnings and account. Also opened on its own from a payout push.
class MbFarmScreen extends StatelessWidget {
  const MbFarmScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: MbColors.surface,
        appBar: mbAppBar("Farm and earnings"),
        body: MbLoader<(MbVendor, MbEarnings)>(
          load: () async {
            final d = await MbRepository.dashboard();
            return (d.vendor, await MbRepository.earnings());
          },
          builder: _body,
        ),
      );

  Widget _body(BuildContext context, (MbVendor, MbEarnings) data) {
    final (v, e) = data;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        MbCard(
          child: Row(children: [
            MbPhoto(v.photoUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.name, style: mbText(18, weight: FontWeight.w700)),
                  if (v.location.isNotEmpty) Text(v.location, style: mbMuted),
                  if (v.rating > 0)
                    Text("${v.rating.toStringAsFixed(1)} rating",
                        style: mbMuted),
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        MbCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Paid out to you", style: mbMuted),
              Text(mbMoney(e.released),
                  style: mbText(28, weight: FontWeight.w700)),
              const SizedBox(height: 6),
              MbRow("Waiting for delivery", mbMoney(e.pending)),
              if (e.commissionTotal > 0)
                MbRow("Dokan commission so far", mbMoney(e.commissionTotal)),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MasterWalletScreen(
                        moduleId: 'meat_buddy',
                        moduleTitle: 'Meat Buddy Wallet',
                        returnToChooser: false,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.account_balance_wallet_outlined,
                      size: 18),
                  label: const Text("Meat Buddy Wallet"),
                ),
              ),
            ],
          ),
        ),
        if (e.recent.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text("Payouts", style: mbTitle),
          for (final r in e.recent) ...[
            const SizedBox(height: 10),
            MbCard(
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => MbOrderDetailScreen(orderId: r.orderId))),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.orderRef,
                          style: mbText(15, weight: FontWeight.w600)),
                      Text(mbTime(r.at), style: mbMuted),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(mbMoney(r.net),
                        style: mbText(15, weight: FontWeight.w700)),
                    switch (r.status) {
                      "released" => const MbPill("Paid out", MbTone.good),
                      "refunded" => const MbPill("Refunded", MbTone.bad),
                      _ => const MbPill("After delivery", MbTone.wait),
                    },
                  ],
                ),
              ]),
            ),
          ],
        ],
        const SizedBox(height: 16),
        TextButton(
            onPressed: () => ServiceChooser.open(context),
            child: const Text("Switch dashboard")),
        TextButton(
            onPressed: () => MbSession.signOut(context),
            child: const Text("Sign out")),
      ],
    );
  }
}
