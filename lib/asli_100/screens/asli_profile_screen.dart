import 'dart:io';

import 'package:active_ecommerce_seller_app/asli_100/asli_api.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_session.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Verified Organic Producer Farm Profile (`HmProfileScreen` & `ChKitchenProfile` pattern).
class AsliProfileScreen extends StatefulWidget {
  final bool showBack;
  final bool showBottomNav;

  const AsliProfileScreen({
    super.key,
    this.showBack = true,
    this.showBottomNav = true,
  });

  @override
  State<AsliProfileScreen> createState() => _AsliProfileScreenState();
}

class _AsliProfileScreenState extends State<AsliProfileScreen> {
  final _repo = AsliRepository();
  final _form = GlobalKey<FormState>();
  final _farmName = TextEditingController();
  final _farmerName = TextEditingController();
  final _governorate = TextEditingController();
  final _wilayat = TextEditingController();
  final _phone = TextEditingController();
  final _tags = TextEditingController();
  final _since = TextEditingController();

  AsliProfile? _profile;
  String? _avatarPath;
  bool _loading = true;
  bool _saving = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _farmName.dispose();
    _farmerName.dispose();
    _governorate.dispose();
    _wilayat.dispose();
    _phone.dispose();
    _tags.dispose();
    _since.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await _repo.profile();
      if (!mounted) return;
      _profile = p;
      _farmName.text = p.name;
      _farmerName.text = p.farmerName;
      _governorate.text = p.governorate;
      _wilayat.text = p.wilayat;
      _phone.text = p.phone;
      _tags.text = p.tags.join(", ");
      _since.text = p.since;
    } catch (e) {
      if (mounted) _error = e;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickAvatar() async {
    final path = await asliPickImage(context);
    if (path != null && mounted) {
      setState(() => _avatarPath = path);
    }
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final res = await _repo.updateProfile(
        name: _farmName.text.trim(),
        farmerName: _farmerName.text.trim(),
        governorate: _governorate.text.trim(),
        wilayat: _wilayat.text.trim(),
        phone: _phone.text.trim(),
        tags: asliTags(_tags.text),
        since: _since.text.trim(),
        avatarFilePath: _avatarPath,
      );
      if (!mounted) return;
      asliToast(res.message);
      setState(() {
        _profile = res.profile;
        _avatarPath = null;
      });
    } on AsliApiException catch (e) {
      asliToast(e.message);
    } catch (e) {
      asliToastError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    return Scaffold(
      backgroundColor: AsliStitch.surfaceContainer,
      appBar: asliAppBar(
        context,
        "Farm Profile",
        showBack: widget.showBack,
        actions: [
          IconButton(
            tooltip: "Switch dashboard",
            icon: const Icon(Icons.apps_rounded, color: AsliStitch.primary),
            onPressed: () => ServiceChooser.open(context),
          ),
        ],
      ),
      bottomNavigationBar:
          widget.showBottomNav ? const AsliBottomNav(currentIndex: 3) : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && p == null
              ? AsliErrorView(message: asliErrorText(_error!), onRetry: _load)
              : Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      AsliCard(
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: _pickAvatar,
                              child: Stack(
                                children: [
                                  Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: AsliStitch.accent,
                                      shape: BoxShape.circle,
                                      border:
                                          Border.all(color: AsliStitch.border),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: _avatarPath != null
                                        ? Image.file(File(_avatarPath!),
                                            fit: BoxFit.cover)
                                        : (p?.avatarUrl != null &&
                                                p!.avatarUrl!.isNotEmpty)
                                            ? Image.network(p.avatarUrl!,
                                                fit: BoxFit.cover)
                                            : const Icon(
                                                Icons.storefront_rounded,
                                                color: AsliStitch.primary,
                                                size: 30,
                                              ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: AsliStitch.primary,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt_outlined,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p?.name.isNotEmpty == true
                                        ? p!.name
                                        : "Asli 100% Farm",
                                    style: AsliTextStyles.modalTitle(),
                                  ),
                                  const SizedBox(height: 4),
                                  const AsliPill(
                                    "Verified Producer",
                                    bg: Color(0xFFE2F3EC),
                                    fg: AsliStitch.success,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      AsliCard(
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _farmName,
                              decoration: asliInput("Farm / Shop Name"),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? "Farm name is required"
                                      : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _farmerName,
                              decoration: asliInput("Producer / Farmer Name"),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? "Farmer name is required"
                                      : null,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _governorate,
                                    decoration: asliInput("Governorate"),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    controller: _wilayat,
                                    decoration: asliInput("Wilayat"),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _phone,
                              keyboardType: TextInputType.phone,
                              decoration: asliInput("Phone"),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _tags,
                              decoration: asliInput(
                                "Produce Tags (comma separated)",
                                hint: "Fresh Beef, Sidr Honey, Goat Milk",
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _since,
                              keyboardType: TextInputType.number,
                              decoration: asliInput("Farming Since (Year)"),
                            ),
                            const SizedBox(height: 16),
                            AsliButton(
                              label: "Save Farm Profile",
                              busy: _saving,
                              onPressed: _save,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AsliCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.apps_rounded,
                                  color: AsliStitch.primary),
                              title: Text(
                                "Switch Service Dashboard",
                                style: AsliTextStyles.body(
                                  size: AsliFontSize.bodyStrong,
                                  weight: AsliFontWeight.bold,
                                  color: AsliStitch.primary,
                                ),
                              ),
                              trailing:
                                  const Icon(Icons.chevron_right_rounded),
                              onTap: () => ServiceChooser.open(context),
                            ),
                            const Divider(
                                height: 1, color: AsliStitch.borderSubtle),
                            ListTile(
                              leading: const Icon(Icons.logout_rounded,
                                  color: AsliStitch.error),
                              title: Text(
                                "Sign out",
                                style: AsliTextStyles.body(
                                  size: AsliFontSize.bodyStrong,
                                  weight: AsliFontWeight.bold,
                                  color: AsliStitch.error,
                                ),
                              ),
                              onTap: () => AsliSession.signOut(context),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

