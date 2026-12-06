import 'package:active_ecommerce_seller_app/meat_buddy/mb_mock_store.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_theme.dart';
import 'package:flutter/material.dart';

class MbAnimalFormScreen extends StatefulWidget {
  final MbAnimalListing? existing;

  const MbAnimalFormScreen({super.key, this.existing});

  @override
  State<MbAnimalFormScreen> createState() => _MbAnimalFormScreenState();
}

class _MbAnimalFormScreenState extends State<MbAnimalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _tagCtrl;
  late final TextEditingController _originCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _yieldCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _slotsCtrl;
  late final TextEditingController _slaughterCtrl;
  late final TextEditingController _descCtrl;

  String _category = 'goat';
  bool _isColdChain = true;
  bool _isOpen = true;

  static const _categories = <String, String>{
    'goat': 'Mountain Goat',
    'lamb': 'Omani Lamb',
    'cow': 'Local Cow',
    'camel': 'Omani Camel',
  };

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _category = e?.category ?? 'goat';
    _isColdChain = e?.isColdChain ?? true;
    _isOpen = e?.isOpen ?? true;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _tagCtrl = TextEditingController(
      text: e?.animalTag ??
          'MB-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
    );
    _originCtrl = TextEditingController(
      text: e?.origin ?? 'Ibri Livestock Farm · Ad Dhahirah',
    );
    _weightCtrl = TextEditingController(
      text: e != null ? e.weightKg.toStringAsFixed(0) : '40',
    );
    _yieldCtrl = TextEditingController(
      text: e != null ? e.yieldKg.toStringAsFixed(0) : '21',
    );
    _priceCtrl = TextEditingController(
      text: e != null ? e.priceOmr.toStringAsFixed(3) : '110.000',
    );
    _slotsCtrl = TextEditingController(
      text: e != null ? '${e.slots}' : '2',
    );
    _slaughterCtrl = TextEditingController(
      text: e?.slaughterDate ?? '10 Dec 2026, 05:30 AM',
    );
    _descCtrl = TextEditingController(
      text: e?.description ??
          '100% grass-fed Omani livestock with municipal vet clearance and Halal Zabihah.',
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _tagCtrl.dispose();
    _originCtrl.dispose();
    _weightCtrl.dispose();
    _yieldCtrl.dispose();
    _priceCtrl.dispose();
    _slotsCtrl.dispose();
    _slaughterCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 100.0;
    final weight = double.tryParse(_weightCtrl.text.trim()) ?? 40.0;
    final yieldKg = double.tryParse(_yieldCtrl.text.trim()) ?? 20.0;
    final slots = (int.tryParse(_slotsCtrl.text.trim()) ?? 2).clamp(1, 14);
    final e = widget.existing;
    final tag = _tagCtrl.text.trim();

    final sharePrice = price / slots;
    final shareKg = yieldKg / slots;
    final listing = MbAnimalListing(
      id: e?.id ?? 'mb-${DateTime.now().millisecondsSinceEpoch}',
      category: _category,
      categoryName: _categories[_category] ?? 'Livestock',
      title: _titleCtrl.text.trim(),
      animalTag: tag,
      origin: _originCtrl.text.trim(),
      weightKg: weight,
      yieldKg: yieldKg,
      priceOmr: price,
      slaughterDate: _slaughterCtrl.text.trim(),
      imageUrl: e?.imageUrl ??
          'https://images.unsplash.com/photo-1524024973431-2ad916746881?w=600&q=80',
      description: _descCtrl.text.trim(),
      status: e?.status ?? 'open',
      isOpen: _isOpen,
      slots: slots,
      joinedCount: e?.joinedCount ?? 0,
      passportTag: e?.passportTag ?? 'PP-$tag',
      isColdChain: _isColdChain,
      shares: [
        MbShareTier(
          label: slots == 1 ? 'Full Animal' : '1/$slots Share',
          fraction: 1.0 / slots,
          priceOmr: sharePrice,
          kg: shareKg,
        ),
        MbShareTier(
          label: 'Full Animal',
          fraction: 1.0,
          priceOmr: price,
          kg: yieldKg,
        ),
      ],
    );

    MbMockStore.instance.saveListing(listing);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MbColors.surface,
      appBar: AppBar(
        backgroundColor: MbColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.existing == null ? 'New Animal Share' : 'Edit Animal Share',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            DropdownButtonFormField<String>(
              value: _category,
              decoration: _inputDeco('Animal Category'),
              items: _categories.entries
                  .map(
                    (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _category = v ?? 'goat'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleCtrl,
              decoration: _inputDeco('Listing Title (e.g. Omani Mountain Goat)'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _tagCtrl,
                    decoration: _inputDeco('Animal Tag'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _slotsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDeco('Share Slots (e.g. 7)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _weightCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDeco('Live Weight (kg)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _yieldCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDeco('Meat Yield (kg)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: _inputDeco('Full Animal Price (OMR)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _slaughterCtrl,
              decoration: _inputDeco('Scheduled Slaughter Date & Time'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _originCtrl,
              decoration: _inputDeco('Farm & Origin'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: _inputDeco('Description & Halal Notes'),
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Cold-Chain Chilled (2°C)'),
              activeColor: MbColors.emerald,
              value: _isColdChain,
              onChanged: (v) => setState(() => _isColdChain = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Open for Share Locking'),
              activeColor: MbColors.emerald,
              value: _isOpen,
              onChanged: (v) => setState(() => _isOpen = v),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: MbColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Save Animal Listing',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: MbColors.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: MbColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: MbColors.border),
      ),
    );
  }
}

