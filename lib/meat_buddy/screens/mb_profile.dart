import 'package:active_ecommerce_seller_app/meat_buddy/mb_mock_store.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_theme.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

class MbProfileScreen extends StatelessWidget {
  const MbProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: MbMockStore.instance,
      builder: (context, _) {
        final store = MbMockStore.instance;
        final p = store.profile;

        return Scaffold(
          backgroundColor: MbColors.surface,
          appBar: AppBar(
            backgroundColor: MbColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            automaticallyImplyLeading: false,
            title: const Text(
              'Farm & Abattoir Profile',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: MbColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: MbColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: MbColors.emeraldTint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        size: 28,
                        color: MbColors.emerald,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.farmName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: MbColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${p.ownerName} · ${p.region}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: MbColors.muted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 15,
                                color: MbColors.accent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${p.rating.toStringAsFixed(1)} · Verified Halal Abattoir',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: MbColors.success,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _card(
                title: 'Compliance & Permits',
                rows: [
                  ('Municipality Permit', p.municipalityPermit),
                  ('MOH Vet License', p.vetLicense),
                  ('Cold-Chain Fleet', '2°C Chilled Certified'),
                  ('Contact Phone', p.phone),
                ],
              ),
              const SizedBox(height: 14),
              _card(
                title: 'Earnings Summary (Mock)',
                rows: [
                  (
                    'Escrow Held',
                    '${store.escrowHeldOmr.toStringAsFixed(3)} OMR',
                  ),
                  (
                    'Released Earnings',
                    '${store.releasedEarningsOmr.toStringAsFixed(3)} OMR',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => ServiceChooser.open(context),
                icon: const Icon(Icons.swap_horiz_rounded),
                label: const Text('Switch Seller Service'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: MbColors.primary,
                  side: const BorderSide(color: MbColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card({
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
              fontSize: 15,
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
                  Text(
                    r.$2,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: MbColors.ink,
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

