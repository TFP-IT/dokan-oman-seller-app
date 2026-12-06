import 'package:active_ecommerce_seller_app/meat_buddy/mb_mock_store.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_theme.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_animal_form.dart';
import 'package:flutter/material.dart';

class MbAnimalsScreen extends StatefulWidget {
  const MbAnimalsScreen({super.key});

  @override
  State<MbAnimalsScreen> createState() => _MbAnimalsScreenState();
}

class _MbAnimalsScreenState extends State<MbAnimalsScreen> {
  String _filter = 'all'; // all | open | funded | completed
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: MbMockStore.instance,
      builder: (context, _) {
        final store = MbMockStore.instance;
        final q = _searchCtrl.text.trim().toLowerCase();
        final filtered = store.listings.where((a) {
          if (_filter == 'open' && !a.isOpen) return false;
          if (_filter == 'funded' && a.joinedCount < a.slots) return false;
          if (_filter == 'completed' && a.status != 'completed') return false;
          if (q.isNotEmpty) {
            return a.title.toLowerCase().contains(q) ||
                a.animalTag.toLowerCase().contains(q) ||
                a.categoryName.toLowerCase().contains(q);
          }
          return true;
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
                  'Animal Share Listings',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${store.listings.length} livestock lots · Share-Locking',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: MbColors.primary,
            foregroundColor: Colors.white,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MbAnimalFormScreen()),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'New Animal',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search animal, tag or category...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    filled: true,
                    fillColor: MbColors.card,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(color: MbColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(color: MbColors.border),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _chip('all', 'All (${store.listings.length})'),
                    _chip('open', 'Open'),
                    _chip('funded', 'Fully Funded'),
                    _chip('completed', 'Completed'),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No matching animal listings',
                          style: TextStyle(color: MbColors.muted),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) =>
                            _listingCard(context, filtered[i], store),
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

  Widget _listingCard(
    BuildContext context,
    MbAnimalListing a,
    MbMockStore store,
  ) {
    return Container(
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
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  a.imageUrl,
                  width: 68,
                  height: 68,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 68,
                    height: 68,
                    color: MbColors.surfaceLow,
                    child: const Icon(Icons.pets_rounded, color: MbColors.muted),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: MbColors.primaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            a.animalTag,
                            style: const TextStyle(
                              fontSize: 11,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                              color: MbColors.primary,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: a.isOpen
                                ? MbColors.successTint
                                : MbColors.surfaceLow,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            a.isOpen ? 'Open' : 'Closed',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color:
                                  a.isOpen ? MbColors.success : MbColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      a.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: MbColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${a.categoryName} · Live ${a.weightKg.toStringAsFixed(0)} kg · Yield ${a.yieldKg.toStringAsFixed(0)} kg',
                      style: const TextStyle(
                        fontSize: 12,
                        color: MbColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Share Slots: ${a.joinedCount}/${a.slots} (${a.fundedPercent}%)',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: MbColors.emerald,
                ),
              ),
              Text(
                '${a.priceOmr.toStringAsFixed(3)} OMR',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MbColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: a.fundedPercent / 100.0,
              minHeight: 6,
              backgroundColor: MbColors.primaryContainer,
              color: MbColors.emerald,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => store.toggleListingOpen(a.id),
                  icon: Icon(
                    a.isOpen
                        ? Icons.pause_circle_outline_rounded
                        : Icons.play_circle_outline_rounded,
                    size: 16,
                  ),
                  label: Text(a.isOpen ? 'Pause' : 'Reopen'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MbColors.ink,
                    side: const BorderSide(color: MbColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MbAnimalFormScreen(existing: a),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MbColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

