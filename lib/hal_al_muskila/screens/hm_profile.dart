import 'dart:io';

import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/hm_api.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/hm_models.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/hm_repository.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/hm_ui.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Partial-diff Specialist Profile Editor + Bargain Floor (`ChKitchenProfile` pattern).
class HmProfileScreen extends StatefulWidget {
  final bool showBack;

  const HmProfileScreen({super.key, this.showBack = true});

  @override
  State<HmProfileScreen> createState() => _HmProfileScreenState();
}

class _HmProfileScreenState extends State<HmProfileScreen> {
  final _repo = HmRepository();
  HmProfile? _profile;
  HmMeta? _meta;
  Object? _error;
  bool _saving = false;
  Map<String, List<String>> _errors = {};

  final _name = TextEditingController();
  final _title = TextEditingController();
  final _visit = TextEditingController();
  final _hourly = TextEditingController();
  final _exp = TextEditingController();
  final _bio = TextEditingController();
  final _skills = TextEditingController();
  final _minBargain = TextEditingController();
  final _bargainP1 = TextEditingController();
  final _bargainP2 = TextEditingController();
  final _bargainP3 = TextEditingController();
  final _bargainQ1 = TextEditingController();
  final _bargainQ2 = TextEditingController();
  final _bargainQ3 = TextEditingController();

  String _categoryId = "";
  Set<String> _selectedCategoryIds = {};
  Set<String> _selectedSubCategoryIds = {};
  bool _allowCustomBargain = true;
  String? _avatarPath;
  String _initialSkillsText = "";

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await Future.wait([
        _repo.profile(),
        _repo.meta().then<HmMeta?>((m) => m).catchError((_) => null),
      ]);
      final p = res[0] as HmProfile;
      final m = res[1] as HmMeta?;
      _syncControllersFromProfile(p);
      if (mounted) {
        setState(() {
          _profile = p;
          _meta = m;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _syncControllersFromProfile(HmProfile p) {
    _name.text = p.name;
    _title.text = p.professionTitle;
    _visit.text = p.visitPrice.toStringAsFixed(3);
    _hourly.text = p.hourlyRate.toStringAsFixed(3);
    _exp.text = p.experienceYears.toString();
    _bio.text = p.bio;
    _skills.text = p.skills.join(", ");
    _initialSkillsText = _skills.text;
    _minBargain.text = p.minCustomPrice.toStringAsFixed(3);
    _bargainP1.text =
        p.bargainPrices.isNotEmpty
            ? p.bargainPrices[0].toStringAsFixed(3)
            : "";
    _bargainP2.text =
        p.bargainPrices.length > 1
            ? p.bargainPrices[1].toStringAsFixed(3)
            : "";
    _bargainP3.text =
        p.bargainPrices.length > 2
            ? p.bargainPrices[2].toStringAsFixed(3)
            : "";
    _bargainQ1.text =
        p.bargainQuotas.isNotEmpty ? p.bargainQuotas[0].toString() : "";
    _bargainQ2.text =
        p.bargainQuotas.length > 1 ? p.bargainQuotas[1].toString() : "";
    _bargainQ3.text =
        p.bargainQuotas.length > 2 ? p.bargainQuotas[2].toString() : "";
    _categoryId = p.categoryId;
    _selectedCategoryIds = {
      ...p.categoryIds,
      if (p.categoryId.isNotEmpty) p.categoryId,
    };
    _selectedSubCategoryIds = {...p.subCategoryIds};
    _allowCustomBargain = p.allowCustomBargain;
  }

  Future<void> _save() async {
    final p = _profile;
    if (p == null) return;
    setState(() {
      _saving = true;
      _errors = {};
    });
    try {
      final changes = <String, dynamic>{};
      String? uploadedPhotoUrl;
      if (_avatarPath != null) {
        final up = await _repo.upload(_avatarPath!, type: "avatar");
        changes["avatar_upload_id"] = up.uploadId;
        if (up.url.isNotEmpty) {
          changes["photo"] = up.url;
          uploadedPhotoUrl = up.url;
        }
      }
      if (_name.text.trim() != p.name) changes["name"] = _name.text.trim();
      if (_title.text.trim() != p.professionTitle) {
        changes["profession_title"] = _title.text.trim();
      }
      final catList = _selectedCategoryIds.toList();
      final subCatList = _selectedSubCategoryIds.toList();
      final primaryCat =
          catList.isNotEmpty ? catList.first : _categoryId;
      if (primaryCat != p.categoryId) changes["category_id"] = primaryCat;
      if ((catList..sort()).join(",") !=
          ([...p.categoryIds]..sort()).join(",")) {
        changes["category_ids"] = _selectedCategoryIds.toList();
      }
      if ((subCatList..sort()).join(",") !=
          ([...p.subCategoryIds]..sort()).join(",")) {
        changes["sub_category_ids"] = _selectedSubCategoryIds.toList();
      }
      final v = double.tryParse(_visit.text.trim());
      if (v != null && v != p.visitPrice) changes["visit_price"] = v;
      final h = double.tryParse(_hourly.text.trim());
      if (h != null && h != p.hourlyRate) changes["hourly_rate"] = h;
      final exp = int.tryParse(_exp.text.trim());
      if (exp != null && exp != p.experienceYears) {
        changes["experience_years"] = exp;
      }
      if (_bio.text.trim() != p.bio) changes["bio"] = _bio.text.trim();
      if (_skills.text.trim() != _initialSkillsText.trim()) {
        final sk =
            _skills.text
                .split(",")
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
        changes["skills"] = sk.length > 20 ? sk.take(20).toList() : sk;
      }
      if (_allowCustomBargain != p.allowCustomBargain) {
        changes["allow_custom_bargain"] = _allowCustomBargain;
      }
      final mb = double.tryParse(_minBargain.text.trim());
      if (mb != null && mb != p.minCustomPrice) {
        changes["min_custom_price"] = mb;
      }
      final bp =
          [
            double.tryParse(_bargainP1.text.trim()),
            double.tryParse(_bargainP2.text.trim()),
            double.tryParse(_bargainP3.text.trim()),
          ].whereType<double>().where((v) => v > 0).toList();
      final bq = [
        int.tryParse(_bargainQ1.text.trim()) ?? 0,
        int.tryParse(_bargainQ2.text.trim()) ?? 0,
        int.tryParse(_bargainQ3.text.trim()) ?? 0,
      ];
      if (bp.join(",") != p.bargainPrices.join(",") ||
          bq.join(",") != p.bargainQuotas.join(",")) {
        changes["bargain_prices"] = bp;
        changes["bargain_quotas"] = bq;
        if (bp.length == 3) {
          changes["bargain_tiers"] = [
            {
              "key": "highest",
              "label": "Highest",
              "price": bp[0],
              "quota": bq[0],
            },
            {"key": "mid", "label": "Mid", "price": bp[1], "quota": bq[1]},
            {
              "key": "lowest",
              "label": "Lowest",
              "price": bp[2],
              "quota": bq[2],
            },
          ];
          changes["min_custom_price"] = bp[2];
        }
      }

      if (changes.isEmpty) {
        hmToast("Nothing changed.");
        setState(() => _saving = false);
        return;
      }

      final updated = await _repo.updateProfile(changes);
      if (!mounted) return;
      final refreshed =
          (uploadedPhotoUrl != null && (updated.photo?.isEmpty ?? true))
              ? await _repo.profile().catchError((_) => updated)
              : updated;
      if (!mounted) return;
      _syncControllersFromProfile(refreshed);
      setState(() {
        _profile = refreshed;
        _avatarPath = null;
        _saving = false;
      });
      hmToast("Profile updated.");
    } on HmApiException catch (e) {
      if (mounted) {
        _syncControllersFromProfile(p);
        setState(() {
          _errors = e.errors;
          _saving = false;
        });
      }
      hmToast(e.message);
    } catch (e) {
      if (mounted) {
        _syncControllersFromProfile(p);
        setState(() => _saving = false);
      }
      hmToastError(e);
    }
  }

  Future<void> _pickAvatar() async {
    final img = await hmPickImage(context);
    if (img != null && mounted) {
      setState(() => _avatarPath = img);
    }
  }

  String _tradeSummaryLabel(List<HmMetaCategory> cats) {
    final catCount = _selectedCategoryIds.length;
    final subCount = _selectedSubCategoryIds.length;
    if (catCount == 0 && subCount == 0) {
      for (final c in cats) {
        if (c.id == _categoryId) return c.name;
      }
      return "Select categories";
    }
    if (catCount == 1) {
      final id = _selectedCategoryIds.first;
      final name = cats
          .where((c) => c.id == id)
          .map((c) => c.name)
          .firstOrNull;
      if (name != null) {
        return subCount > 0 ? "$name ($subCount)" : name;
      }
    }
    return subCount > 0
        ? "$catCount cats · $subCount sub"
        : "$catCount categories";
  }

  Widget _buildMultiCategorySelector(
    List<HmMetaCategory> cats,
    StateSetter setM,
  ) {
    void toggleCategory(HmMetaCategory cat) {
      setM(() {
        final hasCat = _selectedCategoryIds.contains(cat.id);
        final subIds = cat.subCategories.map((s) => s.id).toSet();
        if (hasCat) {
          _selectedCategoryIds.remove(cat.id);
          _selectedSubCategoryIds.removeAll(subIds);
        } else {
          _selectedCategoryIds.add(cat.id);
          if (subIds.isNotEmpty) {
            _selectedSubCategoryIds.addAll(subIds);
          }
        }
        _categoryId =
            _selectedCategoryIds.isNotEmpty ? _selectedCategoryIds.first : "";
      });
    }

    void toggleSubCategory(HmMetaCategory cat, HmMetaSubCategory sub) {
      setM(() {
        if (_selectedSubCategoryIds.contains(sub.id)) {
          _selectedSubCategoryIds.remove(sub.id);
          final anyLeft = cat.subCategories.any(
            (s) => _selectedSubCategoryIds.contains(s.id),
          );
          if (!anyLeft) {
            _selectedCategoryIds.remove(cat.id);
          }
        } else {
          _selectedSubCategoryIds.add(sub.id);
          _selectedCategoryIds.add(cat.id);
        }
        _categoryId =
            _selectedCategoryIds.isNotEmpty ? _selectedCategoryIds.first : "";
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                "Categories & Sub-categories",
                style: AppTheme.body(
                  size: 13.5,
                  weight: FontWeight.w700,
                  color: MyTheme.ink,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: MyTheme.blue_tint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                "${_selectedCategoryIds.length} cat · ${_selectedSubCategoryIds.length} sub",
                style: AppTheme.body(
                  size: 11.5,
                  weight: FontWeight.w700,
                  color: MyTheme.navy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          "Select multiple sub-categories across any categories you work in.",
          style: AppTheme.body(size: 12, color: MyTheme.medium_grey),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 300),
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final cat in cats) ...[
                  Builder(
                    builder: (_) {
                      final catSelected = _selectedCategoryIds.contains(cat.id);
                      final selectedSubsCount = cat.subCategories
                          .where((s) => _selectedSubCategoryIds.contains(s.id))
                          .length;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: catSelected
                              ? MyTheme.blue_tint.withValues(alpha: 0.35)
                              : MyTheme.paper,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: catSelected
                                ? MyTheme.navy.withValues(alpha: 0.45)
                                : MyTheme.hairline,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              onTap: () => toggleCategory(cat),
                              borderRadius: BorderRadius.circular(8),
                              child: Row(
                                children: [
                                  Icon(
                                    catSelected
                                        ? Icons.check_box_rounded
                                        : Icons.check_box_outline_blank_rounded,
                                    size: 20,
                                    color: catSelected
                                        ? MyTheme.navy
                                        : MyTheme.medium_grey,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      cat.name,
                                      style: AppTheme.body(
                                        size: 13.5,
                                        weight: FontWeight.w700,
                                        color: MyTheme.ink,
                                      ),
                                    ),
                                  ),
                                  if (cat.subCategories.isNotEmpty)
                                    Text(
                                      "$selectedSubsCount/${cat.subCategories.length}",
                                      style: AppTheme.body(
                                        size: 11.5,
                                        weight: FontWeight.w600,
                                        color: catSelected
                                            ? MyTheme.navy
                                            : MyTheme.medium_grey,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (cat.subCategories.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final sub in cat.subCategories)
                                    Builder(
                                      builder: (_) {
                                        final isSubSelected =
                                            _selectedSubCategoryIds
                                                .contains(sub.id);
                                        return InkWell(
                                          onTap: () =>
                                              toggleSubCategory(cat, sub),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isSubSelected
                                                  ? MyTheme.navy
                                                  : Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              border: Border.all(
                                                color: isSubSelected
                                                    ? MyTheme.navy
                                                    : MyTheme.hairline,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (isSubSelected) ...[
                                                  const Icon(
                                                    Icons.check_rounded,
                                                    size: 13,
                                                    color: Colors.white,
                                                  ),
                                                  const SizedBox(width: 4),
                                                ],
                                                Flexible(
                                                  child: Text(
                                                    sub.name,
                                                    style: AppTheme.body(
                                                      size: 11.5,
                                                      weight: isSubSelected
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                      color: isSubSelected
                                                          ? Colors.white
                                                          : MyTheme.ink,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  String? _validateBargainPrices() {
    if (!_allowCustomBargain) return null;
    final visit = double.tryParse(_visit.text.trim());
    if (visit == null || visit < 0) {
      return "Enter a valid Visit Fee.";
    }
    final t1 = _bargainP1.text.trim();
    final t2 = _bargainP2.text.trim();
    final t3 = _bargainP3.text.trim();
    if (t1.isEmpty && t2.isEmpty && t3.isEmpty) return null;
    final top = double.tryParse(t1);
    final mid = double.tryParse(t2);
    final min = double.tryParse(t3);
    if (top == null ||
        mid == null ||
        min == null ||
        top <= 0 ||
        mid <= 0 ||
        min <= 0) {
      return "Please enter valid Top, Mid, and Min prices.";
    }
    if (top >= visit) {
      return "Top price must be less than Visit Fee (${visit.toStringAsFixed(3)}).";
    }
    if (top <= mid) {
      return "Top price must be greater than Mid price.";
    }
    if (mid <= min) {
      return "Mid price must be greater than Min price.";
    }
    final q1 = int.tryParse(_bargainQ1.text.trim());
    final q2 = int.tryParse(_bargainQ2.text.trim());
    final q3 = int.tryParse(_bargainQ3.text.trim());
    if (q1 == null || q2 == null || q3 == null || q1 < 0 || q2 < 0 || q3 < 0) {
      return "Enter valid non-negative quota numbers for Top, Mid, and Min.";
    }
    if (q1 + q2 + q3 <= 0) {
      return "At least one tier must have a quota greater than 0.";
    }
    return null;
  }

  Future<void> _openEditorSheet({
    required String title,
    required Widget Function(StateSetter setModalState) content,
    String? Function()? validate,
  }) async {
    String? sheetError;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MyTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MyTheme.radius_sheet),
        ),
      ),
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setModalState) => SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      4,
                      20,
                      16 + MediaQuery.of(ctx).viewInsets.bottom,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: AppTheme.display(
                                    size: 18,
                                    color: MyTheme.ink,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: MyTheme.medium_grey,
                                ),
                                onPressed: () => Navigator.pop(ctx),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          content(setModalState),
                          if (sheetError != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFBE7E4),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                sheetError!,
                                style: AppTheme.body(
                                  size: 12.5,
                                  weight: FontWeight.w600,
                                  color: MyTheme.red,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          HmButton(
                            label: "Save Changes",
                            busy: _saving,
                            onPressed:
                                _saving
                                    ? null
                                    : () async {
                                      final err = validate?.call();
                                      if (err != null) {
                                        setModalState(() => sheetError = err);
                                        hmToast(err);
                                        return;
                                      }
                                      Navigator.pop(ctx);
                                      await _save();
                                    },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    final cats = _meta?.categories ?? const [];
    final skillTags =
        _skills.text
            .split(",")
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: hmAppBar(
        context,
        "Specialist Profile",
        showBack: widget.showBack,
        actions: [
          if (p != null)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton(
                tooltip: "Working hours schedule",
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFF2F4F7),
                ),
                icon: Icon(Icons.schedule_outlined, color: MyTheme.ink),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HmScheduleScreen(profile: p),
                    ),
                  );
                  _load();
                },
              ),
            ),
        ],
      ),
      bottomNavigationBar:
          p == null || _avatarPath == null
              ? null
              : SafeArea(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: BoxDecoration(
                    color: MyTheme.white,
                    border: const Border(
                      top: BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                  ),
                  child: HmButton(
                    label: "Save Photo",
                    busy: _saving,
                    onPressed: p.isSuspended ? null : _save,
                  ),
                ),
              ),
      body:
          p == null
              ? (_error != null
                  ? HmErrorView(message: hmErrorText(_error!), onRetry: _load)
                  : const Center(child: CircularProgressIndicator()))
              : AbsorbPointer(
                absorbing: p.isSuspended,
                child: RefreshIndicator(
                  color: MyTheme.navy,
                  backgroundColor: Colors.white,
                  onRefresh: _load,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (p.isSuspended)
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFDAD6),
                              borderRadius: BorderRadius.circular(
                                MyTheme.radius_control,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.block_outlined,
                                  color: MyTheme.red,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "Account suspended. Profile editing is disabled.",
                                    style: AppTheme.body(
                                      size: 13,
                                      color: MyTheme.red,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // ---- Hero Profile Card (Stitch Design) -----------------
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F264E),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF0F264E,
                                ).withValues(alpha: 0.16),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: _pickAvatar,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Container(
                                          width: 78,
                                          height: 78,
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color:
                                                  _avatarPath != null
                                                      ? MyTheme.amber
                                                      : Colors.white.withValues(
                                                        alpha: 0.35,
                                                      ),
                                              width: 2,
                                            ),
                                          ),
                                          child: ClipOval(
                                            child:
                                                _avatarPath != null
                                                    ? Image.file(
                                                      File(_avatarPath!),
                                                      fit: BoxFit.cover,
                                                    )
                                                    : HmNetImage(
                                                      url: p.photo,
                                                      size: 74,
                                                    ),
                                          ),
                                        ),
                                        Positioned(
                                          right: -2,
                                          bottom: -2,
                                          child: Container(
                                            width: 30,
                                            height: 30,
                                            decoration: BoxDecoration(
                                              color:
                                                  _avatarPath != null
                                                      ? MyTheme.amber
                                                      : MyTheme.white,
                                              shape: BoxShape.circle,
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.2),
                                                  blurRadius: 4,
                                                ),
                                              ],
                                            ),
                                            child: Icon(
                                              Icons.photo_camera_outlined,
                                              size: 16,
                                              color:
                                                  _avatarPath != null
                                                      ? MyTheme.white
                                                      : const Color(0xFF0F264E),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.name.isEmpty
                                              ? "Specialist"
                                              : p.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTheme.display(
                                            size: 20,
                                            color: MyTheme.white,
                                          ),
                                        ),
                                        if (p.professionTitle.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            p.professionTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTheme.body(
                                              size: 13,
                                              color: const Color(0xFFD8E2FF),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 9,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color:
                                                    p.isVerified
                                                        ? const Color(
                                                          0xFFDCFCE7,
                                                        )
                                                        : const Color(
                                                          0xFF1A2F58,
                                                        ),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    p.isVerified
                                                        ? Icons.verified
                                                        : Icons.hourglass_top,
                                                    size: 13,
                                                    color:
                                                        p.isVerified
                                                            ? const Color(
                                                              0xFF14532D,
                                                            )
                                                            : const Color(
                                                              0xFFD8E2FF,
                                                            ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    p.isVerified
                                                        ? "Verified Pro"
                                                        : "Pending KYC",
                                                    style: AppTheme.body(
                                                      size: 11.5,
                                                      weight: FontWeight.w700,
                                                      color:
                                                          p.isVerified
                                                              ? const Color(
                                                                0xFF14532D,
                                                              )
                                                              : const Color(
                                                                0xFFD8E2FF,
                                                              ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 9,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF1A2F58),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    width: 7,
                                                    height: 7,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color:
                                                          p.isOnline
                                                              ? const Color(
                                                                0xFF4ADE80,
                                                              )
                                                              : const Color(
                                                                0xFFD8E2FF,
                                                              ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    p.isOnline
                                                        ? "Online"
                                                        : "Offline",
                                                    style: AppTheme.body(
                                                      size: 11.5,
                                                      weight: FontWeight.w600,
                                                      color: MyTheme.white,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (_avatarPath != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: MyTheme.amber.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.info_outline,
                                        size: 15,
                                        color: Color(0xFFFFD89A),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          "New photo selected. Tap Save Photo below.",
                                          style: AppTheme.body(
                                            size: 12,
                                            color: const Color(0xFFFFE7C2),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF1A2F58,
                                  ).withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.1),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    _heroStat(
                                      "Rating (${p.reviewsCount})",
                                      p.rating.toStringAsFixed(1),
                                      showStar: true,
                                    ),
                                    _heroDivider(),
                                    _heroStat(
                                      "Completed",
                                      "${p.jobsCompleted}",
                                    ),
                                    _heroDivider(),
                                    _heroStat(
                                      "On-Time",
                                      "${p.onTimePercentage}%",
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ---- Quick Actions Grid (3 Cards) ----------------------
                        Row(
                          children: [
                            Expanded(
                              child: _quickLink(
                                icon: Icons.calendar_month_outlined,
                                label: "Schedule",
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (_) => HmScheduleScreen(profile: p),
                                    ),
                                  );
                                  _load();
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _quickLink(
                                icon: Icons.location_on_outlined,
                                label: "Area & GPS",
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (_) => HmLocationScreen(profile: p),
                                    ),
                                  );
                                  _load();
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _quickLink(
                                icon: Icons.verified_user_outlined,
                                label: "KYC Docs",
                                onTap:
                                    () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => HmKycScreen(profile: p),
                                      ),
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // ---- Profile & Business Tiles ----------------------------
                        Row(
                          children: [
                            Expanded(
                              child: _configTile(
                                icon: Icons.badge_outlined,
                                title: "Identity",
                                subtitle:
                                    _title.text.trim().isEmpty
                                        ? "Name & title"
                                        : _title.text.trim(),
                                onTap:
                                    () => _openEditorSheet(
                                      title: "Identity",
                                      content:
                                          (_) => Column(
                                            children: [
                                              TextField(
                                                controller: _name,
                                                decoration: hmInput(
                                                  "Display Name",
                                                  error:
                                                      _errors["name"]
                                                          ?.firstOrNull,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              TextField(
                                                controller: _title,
                                                decoration: hmInput(
                                                  "Profession Title",
                                                  hint:
                                                      "e.g. Senior HVAC Technician",
                                                  error:
                                                      _errors["profession_title"]
                                                          ?.firstOrNull,
                                                ),
                                              ),
                                            ],
                                          ),
                                    ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _configTile(
                                icon: Icons.engineering_outlined,
                                title: "Trade",
                                subtitle:
                                    "${_tradeSummaryLabel(cats)} · ${_exp.text.isEmpty ? "0" : _exp.text} yrs",
                                onTap:
                                    () => _openEditorSheet(
                                      title: "Trade & Experience",
                                      content:
                                          (setM) => Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              if (cats.isNotEmpty) ...[
                                                _buildMultiCategorySelector(
                                                  cats,
                                                  setM,
                                                ),
                                                const SizedBox(height: 14),
                                              ],
                                              TextField(
                                                controller: _exp,
                                                keyboardType:
                                                    TextInputType.number,
                                                decoration: hmInput(
                                                  "Experience (Years)",
                                                ),
                                              ),
                                            ],
                                          ),
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _configTile(
                                icon: Icons.payments_outlined,
                                title: "Rates & Pricing",
                                subtitle: "${_visit.text.trim()} OMR visit",
                                onTap:
                                    () => _openEditorSheet(
                                      title: "Rates & Pricing",
                                      content:
                                          (_) => TextField(
                                            controller: _visit,
                                            keyboardType:
                                                const TextInputType.numberWithOptions(
                                                  decimal: true,
                                                ),
                                            decoration: hmInput(
                                              "Visit Fee (OMR)",
                                              error:
                                                  _errors["visit_price"]
                                                      ?.firstOrNull,
                                            ),
                                          ),
                                    ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _configTile(
                                icon: Icons.build_outlined,
                                title: "Skills & Bio",
                                subtitle: "${skillTags.length} active skills",
                                onTap:
                                    () => _openEditorSheet(
                                      title: "Skills & Bio",
                                      content: (setM) {
                                        final tags =
                                            _skills.text
                                                .split(",")
                                                .map((e) => e.trim())
                                                .where((e) => e.isNotEmpty)
                                                .toList();
                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            TextField(
                                              controller: _skills,
                                              onChanged: (_) => setM(() {}),
                                              decoration: hmInput(
                                                "Skills (comma separated)",
                                                hint:
                                                    "Split AC, Gas Refill, Compressor",
                                              ),
                                            ),
                                            if (tags.isNotEmpty) ...[
                                              const SizedBox(height: 10),
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                children:
                                                    tags
                                                        .map(
                                                          (s) => HmPill(
                                                            s,
                                                            bg: const Color(
                                                              0xFFE1E2EC,
                                                            ),
                                                            fg: const Color(
                                                              0xFF0F264E,
                                                            ),
                                                          ),
                                                        )
                                                        .toList(),
                                              ),
                                            ],
                                            const SizedBox(height: 10),
                                            TextField(
                                              controller: _bio,
                                              maxLines: 3,
                                              decoration: hmInput(
                                                "Bio / About You",
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Full-width Bargaining Rules Tile
                        _fullConfigTile(
                          icon: Icons.handshake_outlined,
                          title: "Bargaining Rules",
                          subtitle:
                              _allowCustomBargain
                                  ? "Custom offers enabled · Min ${_minBargain.text.trim()} OMR"
                                  : "Fixed pricing only",
                          onTap:
                              () => _openEditorSheet(
                                title: "Bargaining Rules",
                                validate: _validateBargainPrices,
                                content:
                                    (setM) => Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SwitchListTile(
                                          contentPadding: EdgeInsets.zero,
                                          activeThumbColor: MyTheme.navy,
                                          title: Text(
                                            "Allow Customer Bargaining",
                                            style: AppTheme.body(
                                              size: 14.5,
                                              weight: FontWeight.w600,
                                            ),
                                          ),
                                          subtitle: Text(
                                            "Let customers propose custom prices in chat",
                                            style: AppTheme.body(
                                              size: 12,
                                              color: MyTheme.medium_grey,
                                            ),
                                          ),
                                          value: _allowCustomBargain,
                                          onChanged:
                                              (v) => setM(
                                                () => _allowCustomBargain = v,
                                              ),
                                        ),
                                        if (_allowCustomBargain) ...[
                                          const SizedBox(height: 8),
                                          TextField(
                                            controller: _visit,
                                            keyboardType:
                                                const TextInputType.numberWithOptions(
                                                  decimal: true,
                                                ),
                                            decoration: hmInput(
                                              "Visit Fee (OMR)",
                                              error:
                                                  _errors["visit_price"]
                                                      ?.firstOrNull,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            "Bargain Offer Prices & Quotas",
                                            style: AppTheme.body(
                                              size: 13,
                                              weight: FontWeight.w600,
                                              color: MyTheme.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(
                                                flex: 2,
                                                child: TextField(
                                                  controller: _bargainP1,
                                                  keyboardType:
                                                      const TextInputType.numberWithOptions(
                                                        decimal: true,
                                                      ),
                                                  decoration: hmInput(
                                                    "Top / Highest (OMR)",
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: TextField(
                                                  controller: _bargainQ1,
                                                  keyboardType:
                                                      TextInputType.number,
                                                  decoration: hmInput("Quota"),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(
                                                flex: 2,
                                                child: TextField(
                                                  controller: _bargainP2,
                                                  keyboardType:
                                                      const TextInputType.numberWithOptions(
                                                        decimal: true,
                                                      ),
                                                  decoration: hmInput(
                                                    "Mid (OMR)",
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: TextField(
                                                  controller: _bargainQ2,
                                                  keyboardType:
                                                      TextInputType.number,
                                                  decoration: hmInput("Quota"),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(
                                                flex: 2,
                                                child: TextField(
                                                  controller: _bargainP3,
                                                  keyboardType:
                                                      const TextInputType.numberWithOptions(
                                                        decimal: true,
                                                      ),
                                                  decoration: hmInput(
                                                    "Min / Lowest (OMR)",
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: TextField(
                                                  controller: _bargainQ3,
                                                  keyboardType:
                                                      TextInputType.number,
                                                  decoration: hmInput("Quota"),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
    );
  }

  Widget _heroStat(String label, String value, {bool showStar = false}) =>
      Expanded(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.figure(15, color: MyTheme.white),
                ),
                if (showStar) ...[
                  const SizedBox(width: 3),
                  const Icon(
                    Icons.star_rounded,
                    size: 16,
                    color: Color(0xFFFE932C),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(size: 11, color: const Color(0xFFD8E2FF)),
            ),
          ],
        ),
      );

  Widget _heroDivider() => Container(
    width: 1,
    height: 28,
    color: Colors.white.withValues(alpha: 0.16),
  );

  Widget _quickLink({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) => Material(
    color: MyTheme.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFC5C6D0).withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: const Color(0xFF0F264E)),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                size: 12.5,
                weight: FontWeight.w600,
                color: MyTheme.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _configTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => Material(
    color: MyTheme.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFC5C6D0).withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE1E2EC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 19, color: const Color(0xFF0F264E)),
                ),
                const Spacer(),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: Color(0xFF75777F),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                size: 14,
                weight: FontWeight.w700,
                color: MyTheme.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(size: 12, color: const Color(0xFF44474E)),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _fullConfigTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => Material(
    color: MyTheme.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFC5C6D0).withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFE1E2EC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: const Color(0xFF0F264E)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.body(
                      size: 14,
                      weight: FontWeight.w700,
                      color: MyTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 12,
                      color: const Color(0xFF44474E),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Color(0xFF75777F),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Day-wise Schedule & Slots Manager (`PUT /seller/muskila/schedule`).
class HmScheduleScreen extends StatefulWidget {
  final HmProfile? profile;

  const HmScheduleScreen({super.key, this.profile});

  @override
  State<HmScheduleScreen> createState() => _HmScheduleScreenState();
}

class _HmScheduleScreenState extends State<HmScheduleScreen> {
  final _repo = HmRepository();
  static const _days = [
    ("sat", "Saturday"),
    ("sun", "Sunday"),
    ("mon", "Monday"),
    ("tue", "Tuesday"),
    ("wed", "Wednesday"),
    ("thu", "Thursday"),
    ("fri", "Friday"),
  ];

  final Map<String, bool> _open = {};
  final Map<String, Set<String>> _slots = {};
  List<HmScheduleSlot> _metaSlots = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ws = widget.profile?.workingSchedule ?? {};
    for (final d in _days) {
      final row = hmMap(ws[d.$1]);
      _open[d.$1] = row.isEmpty ? d.$1 != "fri" : hmBool(row["open"], true);
      _slots[d.$1] = hmStrList(row["slots"]).toSet();
    }
    _loadMeta();
  }

  Future<void> _loadMeta() async {
    try {
      final m = await _repo.meta();
      if (mounted) setState(() => _metaSlots = m.slots);
    } catch (_) {}
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{};
      for (final d in _days) {
        payload[d.$1] = {
          "open": _open[d.$1] ?? false,
          "slots": (_slots[d.$1] ?? {}).toList(),
        };
      }
      hmToast(await _repo.updateSchedule(payload));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      hmToastError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: hmAppBar(context, "Working Hours & Slots"),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final d in _days) ...[
            HmCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      d.$2,
                      style: AppTheme.body(size: 15, weight: FontWeight.w600),
                    ),
                    value: _open[d.$1] ?? false,
                    onChanged: (v) => setState(() => _open[d.$1] = v),
                  ),
                  if ((_open[d.$1] ?? false) && _metaSlots.isNotEmpty)
                    Column(
                      children: [
                        for (int i = 0; i < _metaSlots.length; i += 2) ...[
                          if (i > 0) const SizedBox(height: 8),
                          Row(
                            children: [
                              for (int j = 0; j < 2; j++) ...[
                                if (j > 0) const SizedBox(width: 8),
                                if (i + j < _metaSlots.length)
                                  Expanded(
                                    child: _slotChip(
                                      label: _metaSlots[i + j].label,
                                      selected: _slots[d.$1]!.contains(
                                        _metaSlots[i + j].id,
                                      ),
                                      onTap: () {
                                        final id = _metaSlots[i + j].id;
                                        setState(() {
                                          _slots[d.$1]!.contains(id)
                                              ? _slots[d.$1]!.remove(id)
                                              : _slots[d.$1]!.add(id);
                                        });
                                      },
                                    ),
                                  )
                                else
                                  const Expanded(child: SizedBox.shrink()),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          HmButton(label: "Save schedule", busy: _saving, onPressed: _save),
        ],
      ),
    );
  }

  Widget _slotChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) => Material(
    color: selected ? MyTheme.navy : MyTheme.paper,
    borderRadius: BorderRadius.circular(MyTheme.radius_control),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(MyTheme.radius_control),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MyTheme.radius_control),
          border: Border.all(
            color: selected ? MyTheme.navy : const Color(0xFFD1D5DB),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(
            size: 12.5,
            weight: FontWeight.w600,
            color: selected ? MyTheme.white : MyTheme.ink,
          ),
        ),
      ),
    ),
  );
}

/// Service Area, Map Pin & Coverage Radius (`PUT /seller/muskila/location`).
class HmLocationScreen extends StatefulWidget {
  final HmProfile? profile;

  const HmLocationScreen({super.key, this.profile});

  @override
  State<HmLocationScreen> createState() => _HmLocationScreenState();
}

class _HmLocationScreenState extends State<HmLocationScreen> {
  final _repo = HmRepository();
  final _label = TextEditingController();
  late LatLng _pin;
  double _radius = 15;
  List<String> _allAreas = [];
  final Set<String> _selectedAreas = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _pin = LatLng(p?.lat ?? 23.5932, p?.lng ?? 58.4137);
    _radius = (p?.radiusKm ?? 15).toDouble().clamp(1, 50);
    _label.text = p?.locationLabel ?? "";
    _selectedAreas.addAll(p?.serviceAreas ?? []);
    _loadMeta();
  }

  Future<void> _loadMeta() async {
    try {
      final m = await _repo.meta();
      if (mounted) setState(() => _allAreas = m.serviceAreas);
    } catch (_) {}
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      hmToast(
        await _repo.updateLocation({
          "lat": _pin.latitude,
          "lng": _pin.longitude,
          "location_label": _label.text.trim(),
          "service_areas": _selectedAreas.toList(),
          "radius_km": _radius.round(),
        }),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      hmToastError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: hmAppBar(context, "Service Area & GPS"),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HmCard(
            padding: EdgeInsets.zero,
            child: SizedBox(
              height: 220,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: _pin,
                  initialZoom: 13,
                  onTap: (_, pt) => setState(() => _pin = pt),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                    userAgentPackageName: "com.dokan.seller",
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _pin,
                        width: 38,
                        height: 38,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_pin,
                          color: MyTheme.red,
                          size: 38,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          HmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _label,
                  decoration: hmInput("Location label"),
                ),
                const SizedBox(height: 12),
                Text(
                  "Coverage Radius: ${_radius.round()} km",
                  style: AppTheme.body(size: 14, weight: FontWeight.w600),
                ),
                Slider(
                  value: _radius,
                  min: 1,
                  max: 50,
                  divisions: 49,
                  onChanged: (v) => setState(() => _radius = v),
                ),
                if (_allAreas.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    "Service Areas",
                    style: AppTheme.body(size: 14, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children:
                        _allAreas.map((a) {
                          final selected = _selectedAreas.contains(a);
                          return FilterChip(
                            label: Text(
                              a,
                              style: AppTheme.body(
                                size: 12.5,
                                weight: FontWeight.w500,
                                color: selected ? MyTheme.white : MyTheme.ink,
                              ),
                            ),
                            selected: selected,
                            selectedColor: MyTheme.navy,
                            checkmarkColor: MyTheme.white,
                            backgroundColor: MyTheme.paper,
                            side: BorderSide(
                              color:
                                  selected
                                      ? MyTheme.navy
                                      : const Color(0xFFD1D5DB),
                            ),
                            onSelected:
                                (on) => setState(
                                  () =>
                                      on
                                          ? _selectedAreas.add(a)
                                          : _selectedAreas.remove(a),
                                ),
                          );
                        }).toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          HmButton(label: "Save location", busy: _saving, onPressed: _save),
        ],
      ),
    );
  }
}

/// 8-Point KYC Verification Status & Document Uploader.
class HmKycScreen extends StatelessWidget {
  final HmProfile? profile;

  const HmKycScreen({super.key, this.profile});

  static const _defaultKeys = [
    ("national_id", "National ID"),
    ("selfie", "Selfie check"),
    ("phone", "Phone"),
    ("address", "Address"),
    ("work_permit", "Work permit"),
    ("trade_licence", "Trade licence"),
    ("police_clearance", "Police clearance"),
    ("skill_test", "Skill test"),
  ];

  @override
  Widget build(BuildContext context) {
    final checks = profile?.verifications ?? const [];
    final map = {for (final c in checks) c.key: c};
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: hmAppBar(context, "KYC Verification"),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _defaultKeys.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final k = _defaultKeys[i];
          final v = map[k.$1]?.verified ?? false;
          return HmCard(
            child: Row(
              children: [
                Icon(
                  v ? Icons.verified_rounded : Icons.pending_outlined,
                  color: v ? MyTheme.green : MyTheme.amber_ink,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    map[k.$1]?.label ?? k.$2,
                    style: AppTheme.body(size: 15, weight: FontWeight.w600),
                  ),
                ),
                HmPill.status(
                  v ? "approved" : "pending",
                  v ? "Verified" : "Pending",
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
