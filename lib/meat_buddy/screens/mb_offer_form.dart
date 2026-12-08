import 'dart:io';

import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Add or edit an animal with its photos, optional details, video, and price.
class MbOfferForm extends StatefulWidget {
  final MbOffer? existing;

  const MbOfferForm({super.key, this.existing});

  @override
  State<MbOfferForm> createState() => _MbOfferFormState();
}

class _MbOfferFormState extends State<MbOfferForm> {
  static const int _maxPhotos = 5;
  static const int _maxPhotoMb = 5;
  static const int _maxVideoMb = 50;

  final _formKey = GlobalKey<FormState>();
  final _idempotency = MbIdempotency();

  late final MbOffer? _old = widget.existing;
  late final List<String> _photos = [...?_old?.photos];
  final List<String> _newPhotos = [];

  late String _existingVideoUrl = _old?.videoUrl ?? "";
  String? _newVideoPath;
  bool _removeVideo = false;

  late final _title = TextEditingController(text: _old?.title);
  late final _live = _number(_old?.liveWeightKg);
  late final _meat = _number(_old?.meatKg);
  late final _location = TextEditingController(text: _old?.location);
  late final _description = TextEditingController(text: _old?.description);
  late final _price = _number(_old?.price);
  late final _quantity =
      TextEditingController(text: "${_old?.quantity ?? 1}");

  // Optional animal details (Task 8)
  late final _breed = TextEditingController(text: _old?.breed);
  late final _ageMonths =
      TextEditingController(text: _old?.ageMonths?.toString() ?? "");
  late String _gender =
      (_old?.gender == "male" || _old?.gender == "female") ? _old!.gender : "";
  late final _feedingType = TextEditingController(text: _old?.feedingType);
  late final _healthStatus = TextEditingController(text: _old?.healthStatus);

  bool _saving = false;

  /// Errors the server sent for a field; cleared on the next save.
  Map<String, String> _serverErrors = const {};

  static TextEditingController _number(double? v) =>
      TextEditingController(text: v == null ? "" : mbPlain(v));

  @override
  void dispose() {
    for (final c in [
      _title, _live, _meat, _location, _description, //
      _price, _quantity, _breed, _ageMonths, _feedingType, _healthStatus,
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

  Future<void> _pickVideo() async {
    try {
      final video = await ImagePicker().pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 1),
      );
      if (video == null) return;
      final size = await video.length();
      if (size > _maxVideoMb * 1024 * 1024) {
        mbToast("The video must be $_maxVideoMb MB or smaller.");
        return;
      }
      if (!mounted) return;
      setState(() {
        _newVideoPath = video.path;
        _removeVideo = false;
      });
    } on PlatformException {
      mbToast("Could not open the gallery. Check the permission.");
    }
  }

  void _clearVideo() {
    setState(() {
      if (_newVideoPath != null) {
        _newVideoPath = null;
      } else if (_existingVideoUrl.isNotEmpty) {
        _existingVideoUrl = "";
        _removeVideo = true;
      }
    });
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
    final price = _price.text.trim();
    final fields = {
      "animal_title": _title.text.trim(),
      "live_weight_kg": _live.text.trim(),
      "meat_kg": _meat.text.trim(),
      "location": _location.text.trim(),
      "description": _description.text.trim(),
      "price_omr": price,
      "deal_price": price,
      "floor_price": price,
      "quantity": _quantity.text.trim(),
      "breed": _breed.text.trim(),
      "age_months": _ageMonths.text.trim(),
      "gender": _gender,
      "feeding_type": _feedingType.text.trim(),
      "health_status": _healthStatus.text.trim(),
    };
    final removed = [...?_old?.photos.where((p) => !_photos.contains(p))];
    final shouldRemoveVideo = _removeVideo && _newVideoPath == null;

    setState(() => _saving = true);
    try {
      await _idempotency.run(
          "$fields $_newPhotos $removed $_newVideoPath $shouldRemoveVideo",
          (key) => MbRepository.saveOffer(
              id: _old?.id,
              fields: fields,
              newPhotos: _newPhotos,
              removedPhotos: removed,
              newVideo: _newVideoPath,
              removeVideo: shouldRemoveVideo,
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
                  Text("Price for the whole animal", style: mbTitle),
                  const SizedBox(height: 4),
                  Text(
                      "Groups vote on this price. If a group chooses you, its leader may bargain with you in the chat. You decide the final price.",
                      style: mbText(13, color: MbColors.muted, height: 1.4)),
                  const SizedBox(height: 12),
                  _numberField("price_omr", _price, "Asking price (OMR)"),
                  if (_old != null && _old.liveGroups > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                        "A new price counts only for groups that fill up from now on.",
                        style: mbText(13, color: MbColors.muted, height: 1.4)),
                  ],
                  const SizedBox(height: 20),
                  Text("Animal details (optional)", style: mbTitle),
                  const SizedBox(height: 4),
                  Text(
                      "Customers see these details on the animal page before voting.",
                      style: mbText(13, color: MbColors.muted, height: 1.4)),
                  const SizedBox(height: 12),
                  _field("breed", _breed, "Breed, e.g. Dhofari",
                      max: 100, required: false),
                  _pair(
                    _field(
                      "age_months",
                      _ageMonths,
                      "Age (months)",
                      required: false,
                      keyboard: TextInputType.number,
                      format: FilteringTextInputFormatter.allow(
                          RegExp(r'^\d{0,3}')),
                      check: (text) {
                        final v = int.tryParse(text);
                        if (v == null || v < 1 || v > 600) {
                          return "1 to 600";
                        }
                        return null;
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownButtonFormField<String>(
                        initialValue: _gender,
                        decoration: _decoration("Gender"),
                        style: mbText(16),
                        items: const [
                          DropdownMenuItem(value: "", child: Text("Not set")),
                          DropdownMenuItem(value: "male", child: Text("Male")),
                          DropdownMenuItem(
                              value: "female", child: Text("Female")),
                        ],
                        onChanged: (v) => setState(() => _gender = v ?? ""),
                        validator: (_) => _serverErrors["gender"],
                      ),
                    ),
                  ),
                  _field(
                      "feeding_type", _feedingType, "Feed, e.g. Grass-fed",
                      max: 100, required: false),
                  _field("health_status", _healthStatus,
                      "Health, e.g. Vet checked, vaccinated",
                      max: 255, required: false),
                  const SizedBox(height: 6),
                  _videoSection(),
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

  Widget _videoSection() {
    final hasNew = _newVideoPath != null;
    final hasSaved = !hasNew && _existingVideoUrl.isNotEmpty;
    final hasAny = hasNew || hasSaved;
    final fileName = hasNew
        ? _newVideoPath!.split(Platform.pathSeparator).last
        : "Saved video attached";

    return MbCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: MbColors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              hasAny ? Icons.videocam_rounded : Icons.video_call_outlined,
              color: MbColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Video (optional)", style: mbText(14.5, weight: FontWeight.w700)),
                Text(
                  hasAny
                      ? fileName
                      : "MP4, MOV, WebM or 3GP, up to $_maxVideoMb MB",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mbMuted,
                ),
                if (_serverErrors["video"] != null)
                  Text(_serverErrors["video"]!,
                      style: mbText(12, color: MbColors.error)),
              ],
            ),
          ),
          if (hasAny)
            IconButton(
              tooltip: "Remove video",
              onPressed: _saving ? null : _clearVideo,
              icon: const Icon(Icons.delete_outline_rounded,
                  color: MbColors.error),
            ),
          TextButton(
            onPressed: _saving ? null : _pickVideo,
            child: Text(hasAny ? "Replace" : "Add"),
          ),
        ],
      ),
    );
  }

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
