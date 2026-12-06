import 'package:active_ecommerce_seller_app/meat_buddy/mb_mock_store.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_theme.dart';
import 'package:flutter/material.dart';

class MbOrderDetailScreen extends StatelessWidget {
  final String orderId;

  const MbOrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: MbMockStore.instance,
      builder: (context, _) {
        final store = MbMockStore.instance;
        final o = store.orders.firstWhere(
          (item) => item.id == orderId,
          orElse: () => store.orders.first,
        );

        final steps = [
          ('Escrow Locked', 'Share payment held in Dokan Escrow',
              MbOrderStatus.escrowHeld),
          ('Slaughter Scheduled', o.slaughterDate,
              MbOrderStatus.slaughterScheduled),
          ('Halal Processed & Sealed', 'Zabihah & vet cleared · ${o.passportTag}',
              MbOrderStatus.halalProcessed),
          ('Cold-Chain Dispatch', 'Chilled fleet at ${o.coldChainTemp}',
              MbOrderStatus.coldChainDispatch),
          ('Delivered & Escrow Released', 'Customer verified at doorstep',
              MbOrderStatus.delivered),
        ];

        return Scaffold(
          backgroundColor: MbColors.surface,
          appBar: AppBar(
            backgroundColor: MbColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            title: Text(
              '#${o.orderCode}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _infoCard(
                title: o.animalTitle,
                rows: [
                  ('Share Tier', '${o.shareLabel} (${o.kg.toStringAsFixed(1)} kg)'),
                  ('Animal Tag', o.animalTag),
                  ('Passport ID', o.passportTag),
                  ('Amount', '${o.amountOmr.toStringAsFixed(3)} OMR'),
                  ('Escrow Status', o.isEscrowReleased ? 'Released' : 'Held in Escrow'),
                ],
              ),
              const SizedBox(height: 14),
              _infoCard(
                title: 'Customer & Cold-Chain Delivery',
                rows: [
                  ('Customer', o.customerName),
                  ('Phone', o.customerPhone),
                  ('Address', o.deliveryAddress),
                  ('Cold-Chain Temp', o.coldChainTemp),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: MbColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: MbColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Slaughter-to-Doorstep Timeline',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: MbColors.ink,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...List.generate(steps.length, (i) {
                      final s = steps[i];
                      final done = o.status.index >= s.$3.index;
                      final isLast = i == steps.length - 1;
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              children: [
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: done
                                        ? MbColors.success
                                        : MbColors.border,
                                  ),
                                  child: Icon(
                                    done ? Icons.check_rounded : Icons.circle,
                                    size: done ? 13 : 8,
                                    color: Colors.white,
                                  ),
                                ),
                                if (!isLast)
                                  Expanded(
                                    child: Container(
                                      width: 2,
                                      color: done
                                          ? MbColors.success
                                          : MbColors.border,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.$1,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: MbColors.ink,
                                      ),
                                    ),
                                    Text(
                                      s.$2,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: MbColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              if (o.nextActionLabel != null) ...[
                const SizedBox(height: 18),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => store.advanceOrderStatus(o.id),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MbColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      o.nextActionLabel!,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _infoCard({
    required String title,
    required List<(String, String)> rows,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MbColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MbColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: MbColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          ...rows.map(
            (r) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    r.$1,
                    style: const TextStyle(fontSize: 12.5, color: MbColors.muted),
                  ),
                  Flexible(
                    child: Text(
                      r.$2,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: MbColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

