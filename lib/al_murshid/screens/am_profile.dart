import 'dart:io';

import 'package:active_ecommerce_seller_app/al_murshid/am_api.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_models.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_session.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_ui.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_rates_reviews_timeoff.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Driver profile, photo upload, full-profile edit, and management links.
class AmProfileScreen extends StatefulWidget {
  final bool showBack;
  final AmStatusResponse? statusOptions;

  const AmProfileScreen({
    super.key,
    this.showBack = true,
    this.statusOptions,
  });

  @override
  State<AmProfileScreen> createState() => _AmProfileScreenState();
}

class _AmProfileScreenState extends State<AmProfileScreen> {
  AmDriver? _driver;
  List<AmServiceOption> _services = [];
  List<String> _languageOptions = [];
  bool _loading = true;
  bool _uploadingPhoto = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _services = widget.statusOptions?.services ?? [];
    _languageOptions = widget.statusOptions?.languages ?? [];
    amRefreshTick.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    amRefreshTick.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _driver == null;
      _error = null;
    });
    try {
      final driver = await AmRepository.profile();
      if (_services.isEmpty || _languageOptions.isEmpty) {
        try {
          final st = await AmRepository.status(signOutOnAuthError: false);
          _services = st.services;
          _languageOptions = st.languages;
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _driver = driver;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = amErrorText(e);
        _loading = false;
      });
    }
  }

  Future<void> _changePhoto() async {
    final driver = _driver;
    if (driver == null || !driver.canWork || _uploadingPhoto) return;

    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked == null || !mounted) return;

    final size = await File(picked.path).length();
    if (size > 4 * 1024 * 1024) {
      amToast("Photo must be 4 MB or smaller.");
      return;
    }

    setState(() => _uploadingPhoto = true);
    try {
      final uploaded = await AmRepository.uploadPhoto(picked.path);
      final updated = await AmRepository.updateProfile(
        _fullProfilePayload(driver, photoId: uploaded.id),
      );
      if (!mounted) return;
      setState(() {
        _driver = updated;
        _uploadingPhoto = false;
      });
      amRefreshTick.value++;
      amToast("Photo updated.");
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingPhoto = false);
      amToast(amErrorText(e));
    }
  }

  Map<String, dynamic> _fullProfilePayload(
    AmDriver d, {
    int? photoId,
  }) =>
      {
        "name": d.name,
        "phone": d.phone,
        "area": d.area,
        "years": d.years,
        "languages": d.languages,
        "manual": d.manual,
        "licence_number": d.licenceNumber,
        "licence_expiry": d.licenceExpiry,
        "bio": d.bio,
        if (photoId != null) "photo": photoId,
      };

  Future<void> _openEditSheet() async {
    final driver = _driver;
    if (driver == null || !driver.canWork) return;

    final updated = await showModalBottomSheet<AmDriver>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _EditProfileSheet(
        driver: driver,
        languageOptions: _languageOptions,
      ),
    );
    if (updated != null && mounted) {
      setState(() => _driver = updated);
      amRefreshTick.value++;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: amAppBar(
        "Driver Profile",
        showBack: widget.showBack,
        actions: [
          if (_driver != null && _driver!.canWork)
            IconButton(
              tooltip: "Edit profile",
              onPressed: _openEditSheet,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: MyTheme.navy,
        onRefresh: _load,
        child: _loading && _driver == null
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _driver == null
                ? AmEmptyView(
                    icon: Icons.person_outline,
                    text: _error!,
                    onRetry: _load,
                  )
                : _buildBody(_driver!),
      ),
    );
  }

  Widget _buildBody(AmDriver d) {
    final undone = d.checklist.where((c) => !c.done).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _headerCard(d),
        if (!d.canWork) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(MyTheme.radius_card),
              border: Border.all(color: MyTheme.red.withOpacity(0.35)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.block, color: MyTheme.red, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    d.adminNote.isNotEmpty
                        ? "Account suspended: ${d.adminNote}"
                        : "Your driver account is suspended. Editing is disabled.",
                    style: AppTheme.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: MyTheme.red,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (undone.isNotEmpty) ...[
          const SizedBox(height: 14),
          _checklistCard(undone),
        ],
        const SizedBox(height: 16),
        Text(
          "Driver Tools",
          style: AppTheme.body(
            size: 14.5,
            weight: FontWeight.w700,
            color: MyTheme.ink,
          ),
        ),
        const SizedBox(height: 10),
        _menuTile(
          icon: Icons.payments_outlined,
          title: "Service Rates",
          subtitle: "${d.rates.length} active service rate(s)",
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AmRatesScreen(
                services: _services,
                canWork: d.canWork,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _menuTile(
          icon: Icons.star_outline_rounded,
          title: "Customer Reviews",
          subtitle:
              "${d.rating.toStringAsFixed(1)} rating · ${d.reviews} review(s)",
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AmReviewsScreen(canWork: d.canWork),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _menuTile(
          icon: Icons.event_busy_outlined,
          title: "Time Off",
          subtitle: "Schedule days away so you don't receive trips",
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AmTimeOffScreen(canWork: d.canWork),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(
              "Details",
              style: AppTheme.body(
                size: 14.5,
                weight: FontWeight.w700,
                color: MyTheme.ink,
              ),
            ),
            const Spacer(),
            if (d.canWork)
              TextButton.icon(
                onPressed: _openEditSheet,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text("Edit"),
              ),
          ],
        ),
        const SizedBox(height: 6),
        AmCard(
          child: Column(
            children: [
              _detailRow("Phone", d.phone, ltr: true),
              _detailRow("Area", d.area),
              _detailRow("Experience", "${d.years} year(s)"),
              _detailRow(
                "Transmission",
                d.manual ? "Manual & Automatic" : "Automatic only",
              ),
              _detailRow(
                "Languages",
                d.languages.isEmpty ? "—" : d.languages.join(", "),
              ),
              _detailRow("Licence No.", d.licenceNumber),
              _detailRow("Licence Expiry", d.licenceExpiry),
              if (d.bio.isNotEmpty) _detailRow("Bio", d.bio, isLast: true),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _menuTile(
          icon: Icons.grid_view_rounded,
          title: "Switch Service",
          subtitle: "Go back to Dokan Seller service chooser",
          onTap: () => ServiceChooser.open(context),
        ),
        const SizedBox(height: 10),
        _menuTile(
          icon: Icons.logout_rounded,
          title: "Sign Out",
          subtitle: "Log out from this seller account",
          danger: true,
          onTap: () async {
            final ok = await amConfirm(
              context,
              title: "Sign out?",
              text: "You will need to sign in again to access Al Murshid.",
              action: "Sign Out",
              danger: true,
            );
            if (ok && mounted) {
              await AmSession.signOut(context);
            }
          },
        ),
      ],
    );
  }

  Widget _headerCard(AmDriver d) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MyTheme.navy,
        borderRadius: BorderRadius.circular(MyTheme.radius_card),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: Colors.white.withOpacity(0.16),
                    backgroundImage:
                        d.photo.isNotEmpty ? NetworkImage(d.photo) : null,
                    child: d.photo.isEmpty
                        ? const Icon(Icons.person,
                            size: 34, color: Colors.white)
                        : null,
                  ),
                  if (d.canWork)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: GestureDetector(
                        onTap: _changePhoto,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: MyTheme.amber,
                            shape: BoxShape.circle,
                            border: Border.all(color: MyTheme.navy, width: 2),
                          ),
                          child: _uploadingPhoto
                              ? const Padding(
                                  padding: EdgeInsets.all(5),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: MyTheme.navy,
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt_outlined,
                                  size: 13,
                                  color: MyTheme.navy,
                                ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.name.isNotEmpty ? d.name : "Driver",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 18,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        AmPill(
                          d.accountStatus.toUpperCase(),
                          fg: d.canWork ? MyTheme.green : MyTheme.red,
                          bg: d.canWork
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFFEE2E2),
                        ),
                        AmPill(
                          d.availability.replaceAll("_", " ").toUpperCase(),
                          fg: Colors.white,
                          bg: Colors.white.withOpacity(0.16),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _statCell(
                    "${d.rating.toStringAsFixed(1)} ★",
                    "Rating (${d.reviews})",
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: Colors.white.withOpacity(0.16),
                ),
                Expanded(child: _statCell("${d.trips}", "Trips")),
                Container(
                  width: 1,
                  height: 24,
                  color: Colors.white.withOpacity(0.16),
                ),
                Expanded(child: _statCell("${d.years}y", "Experience")),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCell(String value, String label) => Column(
        children: [
          Text(
            value,
            style: AppTheme.figure(15, color: Colors.white),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTheme.body(
              size: 11.5,
              color: Colors.white.withOpacity(0.72),
            ),
          ),
        ],
      );

  Widget _checklistCard(List<AmChecklistItem> undone) {
    return AmCard(
      color: MyTheme.amber_soft,
      borderColor: MyTheme.amber.withOpacity(0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.tips_and_updates_outlined,
                  size: 18, color: MyTheme.amber_ink),
              const SizedBox(width: 8),
              Text(
                "Profile Strength Tips",
                style: AppTheme.body(
                  size: 14,
                  weight: FontWeight.w700,
                  color: MyTheme.amber_ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final item in undone)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("• ", style: TextStyle(color: MyTheme.amber_ink)),
                  Expanded(
                    child: Text(
                      item.label,
                      style: AppTheme.body(
                        size: 13,
                        color: MyTheme.amber_ink,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    final fg = danger ? MyTheme.red : MyTheme.navy;
    final bg = danger ? const Color(0xFFFEE2E2) : MyTheme.blue_tint;
    return AmCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.body(
                    size: 14.5,
                    weight: FontWeight.w700,
                    color: danger ? MyTheme.red : MyTheme.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTheme.body(size: 12, color: MyTheme.dark_grey),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: danger ? MyTheme.red : MyTheme.medium_grey,
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value,
      {bool ltr = false, bool isLast = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: MyTheme.hairline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value.isEmpty ? "—" : value,
              textDirection: ltr ? TextDirection.ltr : null,
              textAlign: TextAlign.end,
              style: AppTheme.body(
                size: 13.5,
                weight: FontWeight.w600,
                color: MyTheme.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  final AmDriver driver;
  final List<String> languageOptions;

  const _EditProfileSheet({
    required this.driver,
    required this.languageOptions,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _area;
  late final TextEditingController _years;
  late final TextEditingController _licenceNumber;
  late final TextEditingController _licenceExpiry;
  late final TextEditingController _bio;
  late Set<String> _languages;
  late bool _manual;

  bool _saving = false;
  Map<String, String> _fieldErrors = {};

  @override
  void initState() {
    super.initState();
    final d = widget.driver;
    _name = TextEditingController(text: d.name);
    _phone = TextEditingController(text: d.phone);
    _area = TextEditingController(text: d.area);
    _years = TextEditingController(text: "${d.years}");
    _licenceNumber = TextEditingController(text: d.licenceNumber);
    _licenceExpiry = TextEditingController(text: d.licenceExpiry);
    _bio = TextEditingController(text: d.bio);
    _languages = d.languages.toSet();
    _manual = d.manual;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _area.dispose();
    _years.dispose();
    _licenceNumber.dispose();
    _licenceExpiry.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickLicenceExpiry() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_licenceExpiry.text.trim()) ??
        now.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: DateTime(now.year + 20),
    );
    if (picked == null) return;
    _licenceExpiry.text =
        "${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _fieldErrors = {};
    });

    try {
      final updated = await AmRepository.updateProfile({
        "name": _name.text.trim(),
        "phone": _phone.text.trim(),
        "area": _area.text.trim(),
        "years": int.tryParse(_years.text.trim()) ?? 0,
        "languages": _languages.toList(),
        "manual": _manual,
        "licence_number": _licenceNumber.text.trim(),
        "licence_expiry": _licenceExpiry.text.trim(),
        "bio": _bio.text.trim(),
      });
      if (!mounted) return;
      amToast("Profile saved.");
      Navigator.pop(context, updated);
    } on AmApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _fieldErrors = e.errors;
      });
      amToast(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      amToast(amErrorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final langChoices = <String>{
      ...widget.languageOptions,
      ..._languages,
    }.toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: MyTheme.hairline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  "Edit Driver Profile",
                  style: AppTheme.body(
                    size: 17,
                    weight: FontWeight.w700,
                    color: MyTheme.ink,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _name,
              decoration: amInput("Full name", error: _fieldErrors["name"]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: amInput("Phone", error: _fieldErrors["phone"]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _area,
              decoration: amInput("Area", error: _fieldErrors["area"]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _years,
              keyboardType: TextInputType.number,
              decoration:
                  amInput("Years of experience", error: _fieldErrors["years"]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _licenceNumber,
              decoration: amInput(
                "Licence number",
                error: _fieldErrors["licence_number"],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _licenceExpiry,
              readOnly: true,
              onTap: _pickLicenceExpiry,
              decoration: amInput(
                "Licence expiry (YYYY-MM-DD)",
                error: _fieldErrors["licence_expiry"],
              ).copyWith(
                suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                "Can drive manual transmission",
                style: AppTheme.body(
                  size: 14,
                  weight: FontWeight.w600,
                  color: MyTheme.ink,
                ),
              ),
              value: _manual,
              activeColor: MyTheme.navy,
              onChanged: (v) => setState(() => _manual = v),
            ),
            if (langChoices.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                "Languages",
                style: AppTheme.body(
                  size: 13,
                  weight: FontWeight.w600,
                  color: MyTheme.dark_grey,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final lang in langChoices)
                    FilterChip(
                      label: Text(lang),
                      selected: _languages.contains(lang),
                      selectedColor: MyTheme.blue_tint,
                      checkmarkColor: MyTheme.navy,
                      onSelected: (sel) => setState(() {
                        if (sel) {
                          _languages.add(lang);
                        } else {
                          _languages.remove(lang);
                        }
                      }),
                    ),
                ],
              ),
              if (_fieldErrors["languages"] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _fieldErrors["languages"]!,
                    style: AppTheme.body(size: 12, color: MyTheme.red),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _bio,
              maxLines: 3,
              decoration: amInput("Bio", error: _fieldErrors["bio"]),
            ),
            const SizedBox(height: 16),
            AmButton(
              label: "Save Changes",
              busy: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
