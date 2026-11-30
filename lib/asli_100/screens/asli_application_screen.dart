import 'dart:io';

import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_api.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_session.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_main.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Producer onboarding & approval gate (`not_applied`, `pending`, `rejected` -> `AsliMain`).
class AsliApplicationScreen extends StatefulWidget {
  final AsliApplication? initial;

  const AsliApplicationScreen({super.key, this.initial});

  @override
  State<AsliApplicationScreen> createState() => _AsliApplicationScreenState();
}

class _AsliApplicationScreenState extends State<AsliApplicationScreen> {
  final _repo = AsliRepository();
  final _form = GlobalKey<FormState>();

  final _farmerName = TextEditingController();
  final _farmName = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _wilayat = TextEditingController();
  final _productTags = TextEditingController();
  final _licenseNumber = TextEditingController();
  final _since = TextEditingController();
  final _notes = TextEditingController();

  AsliApplication? _app;
  String? _governorate;
  final Set<int> _selectedCatIds = {};
  String? _licenseDocPath;
  String? _farmPhotoPath;
  bool _showForm = false;

  Object? _error;
  bool _loading = true;
  bool _busy = false;
  Map<String, List<String>> _errors = {};

  @override
  void initState() {
    super.initState();
    _app = widget.initial;
    if (_app != null) _populate(_app!);
    _load();
  }

  @override
  void dispose() {
    _farmerName.dispose();
    _farmName.dispose();
    _phone.dispose();
    _email.dispose();
    _wilayat.dispose();
    _productTags.dispose();
    _licenseNumber.dispose();
    _since.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _populate(AsliApplication a) {
    if (_farmerName.text.isEmpty) _farmerName.text = a.farmerName;
    if (_farmName.text.isEmpty) _farmName.text = a.farmName;
    if (_phone.text.isEmpty) _phone.text = a.phone;
    if (_email.text.isEmpty) _email.text = a.email;
    if (_wilayat.text.isEmpty) _wilayat.text = a.wilayat;
    if (_productTags.text.isEmpty) _productTags.text = a.productTags;
    if (_licenseNumber.text.isEmpty) _licenseNumber.text = a.licenseNumber;
    if (_since.text.isEmpty) _since.text = a.since;
    if (_notes.text.isEmpty) _notes.text = a.notes;
    _governorate ??= a.governorate.isNotEmpty
        ? a.governorate
        : (a.governorates.isNotEmpty ? a.governorates.first : null);
    if (_selectedCatIds.isEmpty) _selectedCatIds.addAll(a.categoryIds);
    if (a.isNotApplied && a.canApply) _showForm = true;
  }

  Future<void> _load() async {
    try {
      final a = await _repo.application();
      if (!mounted) return;
      if (a.isApproved) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const AsliMain()),
          (r) => false,
        );
        return;
      }
      _populate(a);
      setState(() {
        _app = a;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_governorate == null || _governorate!.isEmpty) {
      asliToast("Please select a governorate.");
      return;
    }
    if (_selectedCatIds.isEmpty) {
      asliToast("Please choose at least one organic product category.");
      return;
    }
    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      final res = await _repo.submitApplication(
        farmerName: _farmerName.text.trim(),
        farmName: _farmName.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        governorate: _governorate!,
        wilayat: _wilayat.text.trim(),
        categoryIds: _selectedCatIds.toList(),
        productTags: _productTags.text.trim(),
        licenseNumber: _licenseNumber.text.trim(),
        licenseDocumentPath: _licenseDocPath,
        farmPhotoPath: _farmPhotoPath,
        since: _since.text.trim(),
        notes: _notes.text.trim(),
      );
      if (!mounted) return;
      asliToast(res.message);
      setState(() => _showForm = false);
      await _load();
    } on AsliApiException catch (e) {
      if (mounted) setState(() => _errors = e.errors);
      asliToast(e.message);
    } catch (e) {
      asliToastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _req(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? "$label is required" : null;

  @override
  Widget build(BuildContext context) {
    final a = _app;
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: "Switch dashboard",
          icon: const Icon(Icons.apps_rounded, color: MyTheme.ink),
          onPressed: () => ServiceChooser.open(context),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          "Asli 100% Producer",
          style: AppTheme.body(size: 18, weight: FontWeight.w600, color: MyTheme.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => AsliSession.signOut(context),
            child: const Text("Sign out"),
          ),
        ],
      ),
      body: _loading && a == null
          ? const Center(child: CircularProgressIndicator())
          : (a == null && _error != null)
              ? AsliErrorView(message: asliErrorText(_error!), onRetry: _load)
              : RefreshIndicator(
                  color: MyTheme.navy,
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (a != null && !a.isNotApplied) _statusHeader(a),
                      if (_showForm && a != null) ...[
                        if (!a.isNotApplied) const SizedBox(height: 14),
                        _applicationForm(a),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _statusHeader(AsliApplication a) => Column(
        children: [
          AsliCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.farmName.isNotEmpty ? a.farmName : "Your Producer Application",
                  style: AppTheme.display(size: 20),
                ),
                const SizedBox(height: 8),
                a.isRejected
                    ? const AsliPill(
                        "Not approved · Changes needed",
                        bg: Color(0xFFFBE7E4),
                        fg: MyTheme.red,
                      )
                    : const AsliPill(
                        "Under review",
                        bg: MyTheme.amber_soft,
                        fg: MyTheme.amber_ink,
                      ),
                if (a.appliedAt != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    "Applied ${asliDateTime(a.appliedAt)}",
                    style: AppTheme.body(size: 12, color: MyTheme.medium_grey),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (a.isPending)
            AsliCard(
              child: Text(
                "Our team is reviewing your organic farm documents & municipality license. You can pull down to refresh status anytime.",
                style: AppTheme.body(size: 14),
              ),
            ),
          if (a.isRejected) ...[
            AsliCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Admin Feedback",
                    style: AppTheme.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: MyTheme.medium_grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    a.adminNotes ?? "Please update your documents and re-apply.",
                    style: AppTheme.body(size: 14, color: MyTheme.red),
                  ),
                ],
              ),
            ),
            if (!_showForm) ...[
              const SizedBox(height: 14),
              AsliButton(
                label: "Update Details & Re-apply",
                onPressed: () => setState(() => _showForm = true),
              ),
            ],
          ],
        ],
      );

  Widget _applicationForm(AsliApplication a) => Form(
        key: _form,
        child: AsliCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Apply as Verified Organic Producer",
                style: AppTheme.body(
                  size: 17,
                  weight: FontWeight.w700,
                  color: MyTheme.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Add organic farm details so you can publish products with process video proof.",
                style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _farmerName,
                decoration: asliInput(
                  "Farmer / Owner Name *",
                  error: _errors["farmer_name"]?.firstOrNull,
                ),
                validator: (v) => _req(v, "Farmer name"),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _farmName,
                decoration: asliInput(
                  "Farm / Brand Name *",
                  error: _errors["farm_name"]?.firstOrNull,
                ),
                validator: (v) => _req(v, "Farm name"),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: asliInput("Phone *"),
                validator: (v) => _req(v, "Phone"),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: asliInput("Email *"),
                validator: (v) => _req(v, "Email"),
              ),
              const SizedBox(height: 12),
              if (a.governorates.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: a.governorates.contains(_governorate)
                      ? _governorate
                      : a.governorates.first,
                  decoration: asliInput("Governorate *"),
                  items: a.governorates
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) => setState(() => _governorate = v),
                )
              else
                TextFormField(
                  initialValue: _governorate,
                  decoration: asliInput("Governorate *"),
                  onChanged: (v) => _governorate = v,
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _wilayat,
                decoration: asliInput("Wilayat *"),
                validator: (v) => _req(v, "Wilayat"),
              ),
              const SizedBox(height: 12),
              Text(
                "Organic Product Categories *",
                style: AppTheme.body(
                  size: 13,
                  weight: FontWeight.w600,
                  color: MyTheme.ink,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: a.categories.map((c) {
                  final sel = _selectedCatIds.contains(c.id);
                  return FilterChip(
                    label: Text(c.name),
                    selected: sel,
                    selectedColor: MyTheme.navy,
                    labelStyle: TextStyle(
                      color: sel ? Colors.white : MyTheme.ink,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _selectedCatIds.add(c.id);
                        } else {
                          _selectedCatIds.remove(c.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _productTags,
                decoration: asliInput(
                  "Organic Produce Tags",
                  hint: "Sidr Honey, Organic Dates, Pasture Beef",
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _licenseNumber,
                      decoration: asliInput("License Number *"),
                      validator: (v) => _req(v, "License number"),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _since,
                      keyboardType: TextInputType.number,
                      decoration: asliInput("Since", hint: "2018"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final p = await asliPickDocument(context);
                  if (p != null && mounted) setState(() => _licenseDocPath = p);
                },
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(
                  _licenseDocPath != null
                      ? "License selected: ${_licenseDocPath!.split('/').last}"
                      : "Upload License Document (PDF/IMG <= 5 MB)",
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final p = await asliPickImage(context);
                  if (p != null && mounted) setState(() => _farmPhotoPath = p);
                },
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(
                  _farmPhotoPath != null
                      ? "Farm Photo selected"
                      : "Upload Farm Photo (<= 5 MB)",
                ),
              ),
              if (_farmPhotoPath != null) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(MyTheme.radius_control),
                  child: Image.file(
                    File(_farmPhotoPath!),
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _notes,
                maxLines: 2,
                decoration: asliInput("Notes for Review Team (optional)"),
              ),
              const SizedBox(height: 16),
              AsliButton(
                label: "Submit Producer Application",
                busy: _busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      );
}
