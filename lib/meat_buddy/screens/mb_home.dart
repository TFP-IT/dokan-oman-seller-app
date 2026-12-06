import 'package:active_ecommerce_seller_app/meat_buddy/mb_mock_store.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_theme.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_animal_form.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_order_detail.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

class MbHomeScreen extends StatelessWidget {
  final ValueChanged<int> onSwitchTab;

  const MbHomeScreen({super.key, required this.onSwitchTab});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: MbMockStore.instance,
      builder: (context, _) {
        final store = MbMockStore.instance;
        final profile = store.profile;
        final pendingOrders = store.orders
            .where((o) => o.status != MbOrderStatus.delivered)
            .take(2)
            .toList();
        final activeAnimals =
            store.listings.where((l) => l.isOpen).take(2).toList();

        return Scaffold(
          backgroundColor: MbColors.surface,
          body: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context, profile)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildEscrowHeroCard(store),
                    const SizedBox(height: 16),
                    _buildQuickActions(context),
                    const SizedBox(height: 22),
                    _sectionHeader(
                      title: 'Pending Bookings (${store.actionNeededCount})',
                      actionLabel: 'All Orders',
                      onTap: () => onSwitchTab(2),
                    ),
                    const SizedBox(height: 10),
                    if (pendingOrders.isEmpty)
                      _emptyCard('All share bookings are delivered.')
                    else
                      ...pendingOrders.map(
                        (o) => _orderPreviewCard(context, o, store),
                      ),
                    const SizedBox(height: 18),
                    _sectionHeader(
                      title: 'Active Share-Lock Animals',
                      actionLabel: 'Manage All',
                      onTap: () => onSwitchTab(1),
                    ),
                    const SizedBox(height: 10),
                    ...activeAnimals.map(
                      (a) => _animalPreviewCard(context, a),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, MbSellerProfile profile) {
    return Container(
      color: MbColors.primary,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: MbColors.emerald,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.set_meal_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MeatBuddy Seller',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      profile.farmName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => ServiceChooser.open(context),
                icon: const Icon(
                  Icons.swap_horiz_rounded,
                  size: 16,
                  color: Colors.white,
                ),
                label: const Text(
                  'Switch',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEscrowHeroCard(MbMockStore store) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [MbColors.primary, Color(0xFF134E4A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Escrow & Share Revenue',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: MbColors.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Mock Live',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B1B2B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${store.escrowHeldOmr.toStringAsFixed(3)} OMR',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          Text(
            'Locked in Escrow · ${store.releasedEarningsOmr.toStringAsFixed(3)} OMR Released',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _kpiPill('${store.activeListingsCount}', 'Active Animals'),
              const SizedBox(width: 10),
              _kpiPill('${store.totalShareholdersCount}', 'Shareholders'),
              const SizedBox(width: 10),
              _kpiPill('${store.actionNeededCount}', 'Need Action'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kpiPill(String val, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              val,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: Colors.white.withValues(alpha: 0.82),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _quickBtn(
            icon: Icons.add_circle_outline_rounded,
            label: 'Add Animal',
            color: MbColors.emerald,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MbAnimalFormScreen()),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickBtn(
            icon: Icons.fact_check_outlined,
            label: 'Bookings',
            color: MbColors.primary,
            onTap: () => onSwitchTab(2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickBtn(
            icon: Icons.verified_user_outlined,
            label: 'Permits',
            color: MbColors.accent,
            onTap: () => onSwitchTab(3),
          ),
        ),
      ],
    );
  }

  Widget _quickBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: MbColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: MbColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: MbColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: MbColors.ink,
          ),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            actionLabel,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: MbColors.emerald,
            ),
          ),
        ),
      ],
    );
  }

  Widget _orderPreviewCard(
    BuildContext context,
    MbBookingOrder o,
    MbMockStore store,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MbColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MbColors.border),
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MbOrderDetailScreen(orderId: o.id)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '#${o.orderCode}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    color: MbColors.muted,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: MbColors.accentTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    o.statusLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              o.animalTitle,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: MbColors.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${o.customerName} · ${o.shareLabel} (${o.kg.toStringAsFixed(1)} kg)',
              style: const TextStyle(fontSize: 12.5, color: MbColors.muted),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${o.amountOmr.toStringAsFixed(3)} OMR',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: MbColors.primary,
                  ),
                ),
                if (o.nextActionLabel != null)
                  ElevatedButton(
                    onPressed: () => store.advanceOrderStatus(o.id),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MbColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      o.nextActionLabel!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _animalPreviewCard(BuildContext context, MbAnimalListing a) {
    final pct = a.fundedPercent / 100.0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MbColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MbColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  a.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: MbColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${a.joinedCount}/${a.slots} slots',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: MbColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${a.animalTag} · Slaughter: ${a.slaughterDate}',
            style: const TextStyle(fontSize: 12, color: MbColors.muted),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 7,
              backgroundColor: MbColors.primaryContainer,
              color: MbColors.emerald,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MbColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MbColors.border),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: MbColors.muted),
      ),
    );
  }
}

