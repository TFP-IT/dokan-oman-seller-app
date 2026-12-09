import 'dart:io';

import 'package:active_ecommerce_seller_app/al_murshid/am_api.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_models.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_ui.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Driver onboarding / re-apply form (`POST /photo` + `POST /apply`).
class AmJoinFormScreen extends StatefulWidget {
  final AmStatusResponse status;

  const AmJoinFormScreen({super.key, required this.status});

  @override
  State<AmJoinFormScreen> createState() => _AmJoinFormScreenState();
}

class _AmJoinFormScreenState extends State<AmJoinFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final AmDriver? _old = widget.status.driver;
  late final _name = TextEditingController(text: _old?.name ?? "");
  late final _phone = TextEditingController(text: _old?.phone ?? "");
  late final _area = TextEditingController(text: _old?.area ?? "");
  late final _years =
      TextEditingController(text: _old != null ? "${_old.years}" : "");
  late final _licence = TextEditingController(text: _old?.licenceNumber ?? "");
  late final _expiry = TextEditingController(text: _old?.licenceExpiry ?? "");
  late final _bio = TextEditingController(text: _old?.bio ?? "");

  late final Set<String> _languages = {...?_old?.languages};
  late bool _manual = _old?.manual ?? false;

  late final Map<String, TextEditingController> _rateCtrls = {
    for (final s in widget.status.services)
      s.key: TextEditingController(
        text: _old?.rates[s.key] != null
            ? _old!.rates[s.key]!.toStringAsFixed(3)
            : "",
      ),
  };

  int? _photoId;
  String _photoUrl = "";
  String? _localPhoto;
  bool _uploadingPhoto = false;
  bool _saving = false;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _photoId = _old?.photoId;
    _photoUrl = _old?.photo ?? "";
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _area, _years, _licence, _expiry, _bio]) {
      c.dispose();
    }
    for (final c in _rateCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1400,
    );
    if (picked == null) return;
    if (await picked.length() > 4 * 1024 * 1024) {
      amToast("Photo must be 4 MB or smaller.");
      return;
    }
    setState(() {
      _localPhoto = picked.path;
      _uploadingPhoto = true;
    });
    try {
      final up = await AmRepository.uploadPhoto(picked.path);
      if (!mounted) return;
      setState(() {
        _photoId = up.id;
        _photoUrl = up.url;
        _uploadingPhoto = false;
      });
      amToast("Photo uploaded.");
    } catch (e) {
      if (mounted) {
        setState(() => _uploadingPhoto = false);
        amToast(amErrorText(e));
      }
    }
  }

  Future<void> _pickExpiry() async {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final initial = DateTime.tryParse(_expiry.text.trim()) ??
        DateTime.now().add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(tomorrow) ? initial : tomorrow,
      firstDate: tomorrow,
      lastDate: DateTime.now().add(const Duration(days: 365 * 15)),
    );
    if (picked != null) {
      _expiry.text = picked.toIso8601String().substring(0, 10);
      setState(() {});
    }
  }

  Future<void> _submit() async {
    setState(() => _errors = {});
    if (!_formKey.currentState!.validate()) return;
    if (_photoId == null) {
      amToast("Please upload a clear face photo.");
      return;
    }
    if (_languages.isEmpty) {
      amToast("Select at least one language.");
      return;
    }
    final rates = <String, double>{};
    for (final s in widget.status.services) {
      final raw = _rateCtrls[s.key]?.text.trim() ?? "";
      if (raw.isEmpty) continue;
      final val = double.tryParse(raw);
      if (val == null || val < s.minRate || val > s.maxRate) {
        amToast(
            "${s.title} rate must be between ${s.minRate} and ${s.maxRate} OMR.");
        return;
      }
      rates[s.key] = val;
    }
    if (rates.isEmpty) {
      amToast("Enter a rate for at least one service.");
      return;
    }

    setState(() => _saving = true);
    try {
      await AmRepository.apply({
        "name": _name.text.trim(),
        "phone": _phone.text.trim(),
        "area": _area.text.trim(),
        "years": int.tryParse(_years.text.trim()) ?? 0,
        "languages": _languages.toList(),
        "manual": _manual,
        "licence_number": _licence.text.trim(),
        "licence_expiry": _expiry.text.trim(),
        "photo": _photoId,
        if (_bio.text.trim().isNotEmpty) "bio": _bio.text.trim(),
        "rates": rates,
      });
      if (!mounted) return;
      amToast("Application submitted!");
      Navigator.pop(context, true);
    } on AmApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errors = e.errors;
      });
      amToast(e.message);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        amToast(amErrorText(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: amAppBar(
        widget.status.isRejected ? "Re-apply as Driver" : "Apply as Driver",
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          children: [
            AmCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: MyTheme.blue_tint,
                    backgroundImage: _localPhoto != null
                        ? FileImage(File(_localPhoto!))
                        : (_photoUrl.isNotEmpty
                            ? NetworkImage(_photoUrl) as ImageProvider
                            : null),
                    child: (_localPhoto == null && _photoUrl.isEmpty)
                        ? const Icon(Icons.person_rounded,
                            size: 32, color: MyTheme.navy)
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Driver Face Photo",
                          style: AppTheme.body(
                            size: 15,
                            weight: FontWeight.w700,
                            color: MyTheme.ink,
                          ),
                        ),
                        Text(
                          _photoId != null
                              ? "Uploaded and ready"
                              : "Required · JPG, PNG or WebP (max 4 MB)",
                          style: AppTheme.body(
                            size: 12.5,
                            color: MyTheme.dark_grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _uploadingPhoto ? null : _pickPhoto,
                    child: _uploadingPhoto
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_photoId != null ? "Change" : "Upload"),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _name,
              decoration: amInput("Full Name", error: _errors["name"]),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? "Required" : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: amInput("Phone Number",
                  hint: "+968 9123 4567", error: _errors["phone"]),
              validator: (v) =>
                  (v == null || v.trim().length < 8) ? "Valid phone required" : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _area,
                    decoration: amInput("Area / City",
                        hint: "Muscat", error: _errors["area"]),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? "Required" : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _years,
                    keyboardType: TextInputType.number,
                    decoration: amInput("Years Exp.", error: _errors["years"]),
                    validator: (v) {
                      final n = int.tryParse((v ?? "").trim());
                      return (n == null || n < 0 || n > 50) ? "0–50" : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _licence,
                    decoration: amInput("Licence Number",
                        error: _errors["licence_number"]),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? "Required" : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _expiry,
                    readOnly: true,
                    onTap: _pickExpiry,
                    decoration: amInput("Licence Expiry",
                        hint: "YYYY-MM-DD", error: _errors["licence_expiry"]),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? "Required" : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AmCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  "Can drive manual gearbox",
                  style: AppTheme.body(
                      size: 14.5, weight: FontWeight.w600, color: MyTheme.ink),
                ),
                value: _manual,
                onChanged: (v) => setState(() => _manual = v),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              "Languages",
              style: AppTheme.body(
                  size: 15, weight: FontWeight.w700, color: MyTheme.navy),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final lang in widget.status.languages)
                  FilterChip(
                    label: Text(lang),
                    selected: _languages.contains(lang),
                    selectedColor: MyTheme.blue_tint,
                    checkmarkColor: MyTheme.navy,
                    onSelected: (sel) => setState(() {
                      sel ? _languages.add(lang) : _languages.remove(lang);
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              "Service Rates (OMR)",
              style: AppTheme.body(
                  size: 15, weight: FontWeight.w700, color: MyTheme.navy),
            ),
            Text(
              "Leave blank for services you do not offer.",
              style: AppTheme.body(size: 12.5, color: MyTheme.dark_grey),
            ),
            const SizedBox(height: 10),
            for (final s in widget.status.services) ...[
              TextFormField(
                controller: _rateCtrls[s.key],
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: amInput(
                  "${s.title} (${s.minRate}–${s.maxRate} OMR/${s.unit})",
                  error: _errors["rates.${s.key}"],
                ),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 4),
            TextFormField(
              controller: _bio,
              maxLines: 3,
              maxLength: 600,
              decoration: amInput("Short Bio (optional)", error: _errors["bio"]),
            ),
            const SizedBox(height: 20),
            AmButton(
              label: "Submit Application",
              busy: _saving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

