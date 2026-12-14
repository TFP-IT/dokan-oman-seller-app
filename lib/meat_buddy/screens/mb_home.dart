import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/custom/customDateTimes.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_group_chat.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_groups.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_offer_form.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_orders.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_session.dart';
import 'package:flutter/material.dart';

class _MbHomeData {
  final MbDashboard dashboard;
  final List<MbGroup> talkingGroups;

  const _MbHomeData({required this.dashboard, required this.talkingGroups});
}

/// Meat Buddy Home screen styled after Hal Al Mushkila (`HmHome`),
/// showing "Groups talking to you" above "Orders to handle".
class MbHomeScreen extends StatelessWidget {
  final ValueChanged<int> onSwitchTab;

  const MbHomeScreen({super.key, required this.onSwitchTab});

  static Future<_MbHomeData> _loadHome() async {
    final dashFuture = MbRepository.dashboard();
    final liveFuture = MbRepository.groups("live", 1)
        .then((p) => p.items)
        .catchError((_) => <MbGroup>[]);

    final dash = await dashFuture;
    final live = await liveFuture;
    final talking = live.where((g) => g.isBargaining).toList()
      ..sort((a, b) => (b.mustAnswer ? 1 : 0).compareTo(a.mustAnswer ? 1 : 0));

    return _MbHomeData(dashboard: dash, talkingGroups: talking);
  }

  EdgeInsets get _gutter => const EdgeInsets.symmetric(horizontal: 16);

  BoxDecoration get _surface => BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(MyTheme.radius_card),
        border: Border.all(color: MyTheme.hairline),
      );

  @override
  Widget build(BuildContext context) {
    final dateStyle =
        AppTheme.body(size: 11, color: Colors.white.withValues(alpha: 0.72));

    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: MyTheme.navy,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: AppTheme.darkStatusBar,
        titleSpacing: 4,
        leading: IconButton(
          tooltip: "Switch dashboard",
          onPressed: () => ServiceChooser.open(context),
          icon: const Icon(Icons.apps_rounded, color: Colors.white),
        ),
        title: Text(
          MbApi.demo ? "Meat Buddy (demo)" : "Meat Buddy",
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(
            size: 18,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            tooltip: "Add an animal",
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const MbOfferForm())),
            icon: const Icon(Icons.add_circle_outline_rounded,
                color: Colors.white, size: 22),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: TextButton.icon(
                onPressed: () => MbSession.signOut(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: const Size(0, 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded,
                    size: 15, color: Colors.white),
                label: const Text(
                  "Logout",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: MbLoader<_MbHomeData>(
        load: _loadHome,
        builder: (context, data) {
          final d = data.dashboard;
          final talking = data.talkingGroups;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
              _hero(d),
              const SizedBox(height: 16),
              _statusCard(context, d),
              _sectionTitle("Shortcuts"),
              _shortcuts(context),
              if (talking.isNotEmpty) ...[
                _sectionTitle("Groups talking to you"),
                Padding(
                  padding: _gutter,
                  child: Column(
                    children: [
                      for (final g in talking) ...[
                        _TalkingGroupCard(g),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ],
              if (d.actionOrders.isNotEmpty) ...[
                _sectionTitle("Orders to handle"),
                Padding(
                  padding: _gutter,
                  child: Column(
                    children: [
                      for (final o in d.actionOrders) ...[
                        MbOrderCard(o),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ],
              if (d.recentResults.isNotEmpty) ...[
                _sectionTitle("Latest group results"),
                Padding(
                  padding: _gutter,
                  child: Column(
                    children: [
                      for (final g in d.recentResults) ...[
                        MbGroupCard(g),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _figure(String value, TextStyle style) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(value, maxLines: 1, style: style),
      );

  Widget _hero(MbDashboard d) {
    Widget stat(String label, String value, int tab) => Expanded(
          child: InkWell(
            onTap: () => onSwitchTab(tab),
            splashColor: Colors.white24,
            borderRadius: BorderRadius.circular(MyTheme.radius_control),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _figure(value, AppTheme.figure(30, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 13.5,
                      weight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return Container(
      color: MyTheme.navy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => onSwitchTab(4),
            splashColor: Colors.white24,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (d.vendor.name.isNotEmpty) ...[
                          Text(
                            d.vendor.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          "Total earnings",
                          style: AppTheme.body(
                            size: 16,
                            weight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                        _figure(
                          d.releasedTotal.toStringAsFixed(3),
                          AppTheme.figure(58, color: Colors.white),
                        ),
                        Row(
                          children: [
                            Text(
                              "OMR",
                              style: AppTheme.body(
                                size: 13,
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                            ),
                            if (d.pendingPayout > 0) ...[
                              Text(
                                "  ·  Pending: ${mbMoney(d.pendingPayout)}",
                                style: AppTheme.body(
                                  size: 12.5,
                                  color: MyTheme.amber,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12, left: 12),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: MyTheme.amber,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: MyTheme.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stat("Orders", "${d.ordersToHandle}", 3),
                stat("Live groups", "${d.liveGroups}", 2),
                stat("Being paid", "${d.wonAwaitingPayment}", 2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusCard(BuildContext context, MbDashboard d) {
    final empty = d.activeOffers == 0;
    return Container(
      margin: _gutter,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
      decoration: empty
          ? BoxDecoration(
              color: MyTheme.amber_soft,
              borderRadius: BorderRadius.circular(MyTheme.radius_card),
              border: Border.all(
                  color: MyTheme.amber.withValues(alpha: 0.45)),
            )
          : _surface,
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: empty ? MyTheme.amber_ink : MyTheme.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  empty
                      ? "No animals for sale"
                      : "${mbCount(d.activeOffers, "animal")} for sale",
                  style: AppTheme.body(
                    size: 16,
                    weight: FontWeight.w600,
                    color: MyTheme.ink,
                  ),
                ),
                Text(
                  empty
                      ? "Add an animal so customer groups can vote for you."
                      : "Groups vote on your listed price, then bargain in chat.",
                  style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const MbOfferForm())),
            child: Text(
              "Add",
              style: AppTheme.body(
                size: 13.5,
                weight: FontWeight.w700,
                color: MyTheme.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
        child: Text(
          text,
          style: AppTheme.body(
            size: 18,
            weight: FontWeight.w600,
            color: MyTheme.navy,
          ),
        ),
      );

  Widget _shortcuts(BuildContext context) {
    Widget tile(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(MyTheme.radius_control),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: MyTheme.blue_tint,
                      borderRadius:
                          BorderRadius.circular(MyTheme.radius_control),
                    ),
                    child: Icon(icon, color: MyTheme.navy),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 13,
                      weight: FontWeight.w500,
                      color: MyTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    final row1 = [
      (Icons.pets_outlined, "Animals", () => onSwitchTab(1)),
      (Icons.groups_outlined, "Groups", () => onSwitchTab(2)),
      (Icons.receipt_long_outlined, "Orders", () => onSwitchTab(3)),
      (Icons.storefront_outlined, "Farm", () => onSwitchTab(4)),
    ];

    final row2 = [
      (
        Icons.add_circle_outline_rounded,
        "Add animal",
        () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const MbOfferForm())),
      ),
      (
        Icons.apps_rounded,
        "Services",
        () => ServiceChooser.open(context),
      ),
    ];

    return Container(
      margin: _gutter,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: _surface,
      child: Column(
        children: [
          Row(children: [
            for (final it in row1) tile(it.$1, it.$2, it.$3),
          ]),
          Row(children: [
            for (final it in row2) tile(it.$1, it.$2, it.$3),
            const Expanded(child: SizedBox.shrink()),
            const Expanded(child: SizedBox.shrink()),
          ]),
        ],
      ),
    );
  }
}

class _TalkingGroupCard extends StatelessWidget {
  final MbGroup g;

  const _TalkingGroupCard(this.g);

  @override
  Widget build(BuildContext context) {
    final (label, tone) = mbGroupState(g);
    final left = mbTimeLeft(g.deadline);
    return MbCard(
      color: g.mustAnswer ? MyTheme.amber_soft : MyTheme.white,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MbGroupChatScreen(groupId: g.id)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MbPhoto(g.offer.photoUrl, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.title, style: mbTitle),
                    Text(
                      "${g.offer.title} · ${mbMoney(g.finalPrice ?? g.myPrice)}",
                      style: mbMuted,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chat_bubble_outline_rounded,
                  color: MyTheme.navy, size: 20),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              MbPill(label, tone),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  g.mustAnswer && g.finalOffer != null
                      ? "Final offer ${mbMoney(g.finalOffer)}${left.isNotEmpty ? ' · $left' : ''}"
                      : left,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mbText(12.5,
                      weight: g.mustAnswer ? FontWeight.w700 : FontWeight.w400,
                      color: g.mustAnswer ? MyTheme.ink : MbColors.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
