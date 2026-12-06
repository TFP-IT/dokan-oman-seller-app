import 'package:active_ecommerce_seller_app/meat_buddy/mb_mock_store.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_theme.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_order_detail.dart';
import 'package:flutter/material.dart';

class MbOrdersScreen extends StatefulWidget {
  const MbOrdersScreen({super.key});

  @override
  State<MbOrdersScreen> createState() => _MbOrdersScreenState();
}

class _MbOrdersScreenState extends State<MbOrdersScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: MbMockStore.instance,
      builder: (context, _) {
        final store = MbMockStore.instance;
        final filtered = store.orders.where((o) {
          switch (_filter) {
            case 'action':
              return o.status == MbOrderStatus.escrowHeld ||
                  o.status == MbOrderStatus.slaughterScheduled;
            case 'transit':
              return o.status == MbOrderStatus.halalProcessed ||
                  o.status == MbOrderStatus.coldChainDispatch;
            case 'delivered':
              return o.status == MbOrderStatus.delivered;
            default:
              return true;
          }
        }).toList();

        return Scaffold(
          backgroundColor: MbColors.surface,
          appBar: AppBar(
            backgroundColor: MbColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            automaticallyImplyLeading: false,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Share Bookings & Orders',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${store.orders.length} orders · Halal Cold-Chain',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              SizedBox(
                height: 50,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  children: [
                    _chip('all', 'All (${store.orders.length})'),
                    _chip('action', 'Action Needed'),
                    _chip('transit', 'Cold-Chain'),
                    _chip('delivered', 'Delivered'),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _orderCard(context, filtered[i], store),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _chip(String id, String label) {
    final active = _filter == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: active,
        selectedColor: MbColors.primary,
        backgroundColor: MbColors.card,
        side: BorderSide(color: active ? MbColors.primary : MbColors.border),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: active ? Colors.white : MbColors.ink,
        ),
        onSelected: (_) => setState(() => _filter = id),
      ),
    );
  }

  Widget _orderCard(
    BuildContext context,
    MbBookingOrder o,
    MbMockStore store,
  ) {
    final released = o.isEscrowReleased;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MbOrderDetailScreen(orderId: o.id)),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: MbColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MbColors.border),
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
                    fontSize: 13,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    color: MbColors.ink,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: released
                        ? MbColors.successTint
                        : MbColors.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    o.statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: released ? MbColors.success : MbColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${o.animalTitle} · ${o.shareLabel}',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: MbColors.ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Customer: ${o.customerName} · ${o.deliveryAddress}',
              style: const TextStyle(fontSize: 12.5, color: MbColors.muted),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: MbColors.surfaceLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.qr_code_2_rounded,
                    size: 14,
                    color: MbColors.primary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Passport: ${o.passportTag} · ${o.coldChainTemp}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontFamily: 'monospace',
                      color: MbColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: MbColors.border),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${o.amountOmr.toStringAsFixed(3)} OMR (${released ? 'released' : 'held'})',
                  style: const TextStyle(
                    fontSize: 14,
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
                        vertical: 8,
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
                  )
                else
                  Text(
                    o.createdAt,
                    style: const TextStyle(fontSize: 12, color: MbColors.muted),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

