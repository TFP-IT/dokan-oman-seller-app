import 'dart:io';

import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Add or edit an animal with its photos and three prices.
class MbOfferForm extends StatefulWidget {
  final MbOffer? existing;

  const MbOfferForm({super.key, this.existing});

  @override
  State<MbOfferForm> createState() => _MbOfferFormState();
}

class _MbOfferFormState extends State<MbOfferForm> {
  static const int _maxPhotos = 5;
  static const int _maxPhotoMb = 5;

  final _formKey = GlobalKey<FormState>();
  final _idempotency = MbIdempotency();

  late final MbOffer? _old = widget.existing;
  late final List<String> _photos = [...?_old?.photos];
  final List<String> _newPhotos = [];

  late final _title = TextEditingController(text: _old?.title);
  late final _live = _number(_old?.liveWeightKg);
  late final _meat = _number(_old?.meatKg);
  late final _location = TextEditingController(text: _old?.location);
  late final _description = TextEditingController(text: _old?.description);
  late final _price = _number(_old?.price);
  late final _deal = _number(_old?.dealPrice);
  late final _floor = _number(_old?.floorPrice);
  late final _quantity =
      TextEditingController(text: "${_old?.quantity ?? 1}");

  bool _saving = false;

  /// Errors the server sent for a field; cleared on the next save.
  Map<String, String> _serverErrors = const {};

  static TextEditingController _number(double? v) =>
      TextEditingController(text: v == null ? "" : mbPlain(v));

  @override
  void dispose() {
    for (final c in [
      _title, _live, _meat, _location, _description, //
      _price, _deal, _floor, _quantity,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _value(TextEditingController c) => double.tryParse(c.text.trim());

  Future<void> _addPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: MbColors.card,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text("Take photo"),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text("Choose from gallery"),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (source == null) return;
    try {
      final photo = await ImagePicker()
          .pickImage(source: source, imageQuality: 82, maxWidth: 1600);
      if (photo == null) return;
      if (await photo.length() > _maxPhotoMb * 1024 * 1024) {
        mbToast("The photo must be $_maxPhotoMb MB or smaller.");
        return;
      }
      if (mounted) setState(() => _newPhotos.add(photo.path));
    } on PlatformException {
      mbToast("Could not open the camera or gallery. Check the permission.");
    }
  }

  Future<void> _save() async {
    setState(() => _serverErrors = const {});
    final valid = _formKey.currentState!.validate();
    if (_photos.isEmpty && _newPhotos.isEmpty) {
      mbToast("Add at least one photo of the animal.");
      return;
    }
    if (!valid) {
      mbToast("Please check the fields marked in red.");
      return;
    }
    final fields = {
      "animal_title": _title.text.trim(),
      "live_weight_kg": _live.text.trim(),
      "meat_kg": _meat.text.trim(),
      "location": _location.text.trim(),
      "description": _description.text.trim(),
      "price_omr": _price.text.trim(),
      "deal_price": _deal.text.trim(),
      "floor_price": _floor.text.trim(),
      "quantity": _quantity.text.trim(),
    };
    final removed = [...?_old?.photos.where((p) => !_photos.contains(p))];

    setState(() => _saving = true);
    try {
      await _idempotency.run(
          "$fields $_newPhotos $removed",
          (key) => MbRepository.saveOffer(
              id: _old?.id,
              fields: fields,
              newPhotos: _newPhotos,
              removedPhotos: removed,
              key: key));
      mbRefreshTick.value++;
      mbToast(_old == null ? "Your animal is for sale." : "Saved.");
      if (mounted) Navigator.pop(context);
    } catch (e) {
      mbToast(mbErrorText(e));
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (e is MbApiException) _serverErrors = e.errors;
      });
      _formKey.currentState!.validate();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_saving,
        child: Scaffold(
          backgroundColor: MbColors.surface,
          appBar: mbAppBar(_old == null ? "Add animal" : "Edit animal"),
          body: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Photos", style: mbTitle),
                  Text("Up to $_maxPhotos. Customers see the first one in lists.",
                      style: mbMuted),
                  const SizedBox(height: 10),
                  _photoRow(),
                  const SizedBox(height: 20),
                  _field("animal_title", _title, "Name, like Dhofari Cow",
                      max: 60),
                  _pair(
                    _numberField("live_weight_kg", _live, "Live weight (kg)"),
                    _numberField("meat_kg", _meat, "Meat (kg)", check: (v) {
                      final live = _value(_live);
                      return live != null && v >= live
                          ? "Less than live weight"
                          : null;
                    }),
                  ),
                  _pair(
                    _field("location", _location, "Location"),
                    _numberField("quantity", _quantity, "How many",
                        whole: true, check: (v) {
                      final reserved = _old?.reserved ?? 0;
                      return v < reserved ? "$reserved are reserved" : null;
                    }),
                  ),
                  _field("description", _description, "Description (optional)",
                      max: 500, lines: 3, required: false),
                  const SizedBox(height: 12),
                  Text("Prices for the whole animal", style: mbTitle),
                  const SizedBox(height: 4),
                  Text(
                      "Groups send you price offers and Dokan answers for you, day and night, using these prices. Customers see only the asking price.",
                      style: mbText(13, color: MbColors.muted, height: 1.4)),
                  const SizedBox(height: 12),
                  _numberField("price_omr", _price, "Asking price (OMR)"),
                  _numberField("deal_price", _deal, "Deal price (OMR)",
                      help: "Any offer at or above this is accepted at once.",
                      check: (v) => v > (_value(_price) ?? v)
                          ? "Not more than the asking price"
                          : null),
                  _numberField("floor_price", _floor, "Floor price (OMR)",
                      help: "You never sell below this.",
                      check: (v) => v > (_value(_deal) ?? v)
                          ? "Not more than the deal price"
                          : null),
                  ListenableBuilder(
                    listenable: Listenable.merge([_price, _deal, _floor]),
                    builder: (_, __) => _preview(),
                  ),
                  if (_old != null && _old.liveGroups > 0) ...[
                    const SizedBox(height: 10),
                    Text(
                        "This animal is in ${mbCount(_old.liveGroups, "live group")}. New prices count from the next offer; a price already given to a group never goes up.",
                        style: mbText(13, color: MbColors.muted, height: 1.4)),
                  ],
                  const SizedBox(height: 24),
                  MbButton(
                      label: _old == null ? "Put on sale" : "Save",
                      busy: _saving,
                      onPressed: _save),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _photoRow() {
    Widget tile(Widget image, VoidCallback remove) => Stack(children: [
          image,
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              tooltip: "Remove photo",
              onPressed: () => setState(remove),
              style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                  minimumSize: const Size(28, 28),
                  padding: EdgeInsets.zero),
              icon: const Icon(Icons.close_rounded,
                  size: 16, color: Colors.white),
            ),
          ),
        ]);

    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final url in _photos)
        tile(MbPhoto(url, size: 92), () => _photos.remove(url)),
      for (final path in _newPhotos)
        tile(
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(File(path),
                  width: 92, height: 92, fit: BoxFit.cover, cacheWidth: 300),
            ),
            () => _newPhotos.remove(path)),
      if (_photos.length + _newPhotos.length < _maxPhotos)
        SizedBox(
          width: 92,
          height: 92,
          child: OutlinedButton(
            onPressed: _addPhoto,
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: MbColors.card,
              foregroundColor: MbColors.primary,
              side: const BorderSide(color: MbColors.border),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [Icon(Icons.add_a_photo_outlined), Text("Add")],
            ),
          ),
        ),
    ]);
  }

  /// What the server would answer to a first offer, from the typed prices.
  Widget _preview() {
    final price = _value(_price), deal = _value(_deal), floor = _value(_floor);
    if (price == null ||
        deal == null ||
        floor == null ||
        floor <= 0 ||
        floor > deal ||
        deal > price) {
      return const SizedBox.shrink();
    }
    final offers = {
      for (final cut in [0.04, 0.08, 0.15]) (price * (1 - cut)).roundToDouble()
    }.where((o) => o > 0 && o < price);
    return MbCard(
      color: MbColors.emeraldTint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("If a group's first offer is",
              style: mbText(14, weight: FontWeight.w700)),
          for (final offer in offers)
            Builder(builder: (_) {
              final a = mbAnswerOffer(
                  offer: offer, current: price, deal: deal, floor: floor);
              return MbRow(
                  mbMoney(offer),
                  switch (a.reply) {
                    "accepted" => "You accept",
                    "counter" => "You answer ${mbMoney(a.price)}",
                    _ => "Too low, you answer ${mbMoney(a.price)}",
                  });
            }),
        ],
      ),
    );
  }

  Widget _pair(Widget a, Widget b) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ],
      );

  Widget _numberField(String name, TextEditingController c, String label,
          {bool whole = false,
          String? help,
          String? Function(double v)? check}) =>
      _field(name, c, label,
          help: help,
          keyboard: TextInputType.numberWithOptions(decimal: !whole),
          format: FilteringTextInputFormatter.allow(
              RegExp(whole ? r'^\d{0,4}' : r'^\d{0,6}(\.\d{0,3})?')),
          check: (text) {
            final v = double.tryParse(text);
            if (v == null || v <= 0) return "Enter a number above 0";
            return check?.call(v);
          });

  Widget _field(String name, TextEditingController c, String label,
          {int? max,
          int lines = 1,
          bool required = true,
          String? help,
          TextInputType? keyboard,
          TextInputFormatter? format,
          String? Function(String text)? check}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          maxLines: lines,
          maxLength: max,
          keyboardType: keyboard,
          inputFormatters: [if (format != null) format],
          style: mbText(16),
          decoration: _decoration(label, help),
          validator: (v) {
            final text = (v ?? "").trim();
            if (text.isEmpty) return required ? "Required" : null;
            return check?.call(text) ?? _serverErrors[name];
          },
        ),
      );

  InputDecoration _decoration(String label, [String? help]) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c));
    return InputDecoration(
      labelText: label,
      helperText: help,
      helperMaxLines: 2,
      errorMaxLines: 2,
      counterText: "",
      filled: true,
      fillColor: MbColors.card,
      border: border(MbColors.border),
      enabledBorder: border(MbColors.border),
      focusedBorder: border(MbColors.primary),
      errorBorder: border(MbColors.error),
    );
  }
}
