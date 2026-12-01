import 'dart:io';

import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_api.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:webview_flutter/webview_flutter.dart';

class _StepDraft {
  String stage;
  final TextEditingController title;
  final TextEditingController occurredAt;
  final TextEditingController actor;
  final TextEditingController location;
  final TextEditingController stepTemp;
  final TextEditingController duration;
  final TextEditingController washCycles;
  final TextEditingController description;
  String? existingUploadId;
  String? localPath;
  String? mediaUrl;
  String? mediaType;
  bool uploading = false;
  int uploadedChunks = 0;
  int totalChunks = 0;
  double uploadProgress = 0;
  bool expandedDetails = false;

  _StepDraft({
    required this.stage,
    String titleText = "",
    String occurredAtText = "",
    String actorText = "",
    String locationText = "",
    String stepTempText = "",
    String durationText = "",
    int? washCyclesVal,
    String descriptionText = "",
    this.existingUploadId,
    this.mediaUrl,
    this.mediaType,
  })  : title = TextEditingController(text: titleText),
        occurredAt = TextEditingController(text: occurredAtText),
        actor = TextEditingController(text: actorText),
        location = TextEditingController(text: locationText),
        stepTemp = TextEditingController(text: stepTempText),
        duration = TextEditingController(text: durationText),
        washCycles = TextEditingController(
          text: washCyclesVal == null ? "" : washCyclesVal.toString(),
        ),
        description = TextEditingController(text: descriptionText);

  bool get hasUploaded =>
      (existingUploadId != null && existingUploadId!.isNotEmpty) ||
      (mediaUrl != null && mediaUrl!.isNotEmpty);

  void dispose() {
    title.dispose();
    occurredAt.dispose();
    actor.dispose();
    location.dispose();
    stepTemp.dispose();
    duration.dispose();
    washCycles.dispose();
    description.dispose();
  }

  Map<String, dynamic> toJson() => {
        "stage": stage,
        "title": title.text.trim(),
        if (occurredAt.text.trim().isNotEmpty)
          "occurred_at": occurredAt.text.trim(),
        if (actor.text.trim().isNotEmpty) "actor": actor.text.trim(),
        if (location.text.trim().isNotEmpty) "location": location.text.trim(),
        if (stepTemp.text.trim().isNotEmpty) "step_temp": stepTemp.text.trim(),
        if (duration.text.trim().isNotEmpty) "duration": duration.text.trim(),
        if (washCycles.text.trim().isNotEmpty)
          "wash_cycles": int.tryParse(washCycles.text.trim()),
        if (description.text.trim().isNotEmpty)
          "description": description.text.trim(),
        if (existingUploadId != null && existingUploadId!.isNotEmpty)
          "existing_upload_id": existingUploadId,
      };
}

/// 3-Step Organic Batch Wizard (`stitch_asli_100_seller_app` UX with Dokan Seller Navy theme):
/// Step 1: Details & Category · Step 2: Compliance & Origin · Step 3: Process Video Proof & Submit.
class AsliProductForm extends StatefulWidget {
  final int? productId;
  final AsliProduct? initial;

  const AsliProductForm({super.key, this.productId, this.initial});

  @override
  State<AsliProductForm> createState() => _AsliProductFormState();
}

class _AsliProductFormState extends State<AsliProductForm> {
  final _repo = AsliRepository();
  final _scrollCtrl = ScrollController();

  final _name = TextEditingController();
  final _nameAr = TextEditingController();
  final _batchId = TextEditingController();
  final _weight = TextEditingController();
  final _location = TextEditingController();
  final _harvestDate = TextEditingController();
  final _packedDate = TextEditingController();
  final _expiryDate = TextEditingController();
  final _price = TextEditingController();
  final _unit = TextEditingController(text: "/kg");
  final _temperature = TextEditingController(text: "0°C - 4°C Chilled");
  final _purityNotes = TextEditingController();

  int _stepIndex = 0; // 0 = Details, 1 = Compliance & Origin, 2 = Video Proof
  bool _complianceConfirmed = true;
  String? _farmOriginPreset;
  List<String> _originPresets = const [
    "Nizwa, Al Dakhiliyah",
    "Jabal Akhdar",
    "Sohar Pastures",
    "Salalah Grazing",
  ];

  AsliFormConfig? _config;
  AsliProfile? _profile;
  int? _categoryId;
  AsliProduct? _loadedProduct;

  String? _coverLocalPath;
  String? _coverUrl;
  String? _coverUploadId;
  bool _coverUploading = false;
  double _coverProgress = 0;

  final List<_StepDraft> _steps = [];
  bool _loading = true;
  bool _saving = false;
  Object? _error;
  Map<String, List<String>> _errors = {};

  bool get _isEdit => widget.productId != null;
  bool get _isLocked =>
      _loadedProduct?.isLocked ?? widget.initial?.isLocked ?? false;

  static const _units = ["/kg", "/jar", "/liter", "/pack", "/box", "/piece"];
  static const _tempOptions = [
    (
      key: "0°C - 4°C Chilled",
      title: "Chilled",
      sub: "0°C to 4°C",
      icon: Icons.ac_unit_rounded,
    ),
    (
      key: "-18°C Frozen",
      title: "Frozen",
      sub: "-18°C",
      icon: Icons.severe_cold_rounded,
    ),
    (
      key: "Ambient Dry Storage",
      title: "Ambient",
      sub: "Dry Goods",
      icon: Icons.wb_sunny_outlined,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _initLoad();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _name.dispose();
    _nameAr.dispose();
    _batchId.dispose();
    _weight.dispose();
    _location.dispose();
    _harvestDate.dispose();
    _packedDate.dispose();
    _expiryDate.dispose();
    _price.dispose();
    _unit.dispose();
    _temperature.dispose();
    _purityNotes.dispose();
    for (final s in _steps) {
      s.dispose();
    }
    super.dispose();
  }

  Future<void> _initLoad() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cfgFuture = _repo.formConfig();
      final profileFuture =
          _repo.profile().then<AsliProfile?>((p) => p).catchError((_) => null);
      final prodFuture =
          _isEdit ? _repo.product(widget.productId!) : Future.value(null);

      final cfg = await cfgFuture;
      final prof = await profileFuture;
      final prod = await prodFuture;
      if (!mounted) return;

      _config = cfg;
      _profile = prof;
      _loadedProduct = prod;

      final farmLoc = [
        if (prof?.wilayat.isNotEmpty == true) prof!.wilayat,
        if (prof?.governorate.isNotEmpty == true) prof!.governorate,
      ].join(", ");
      if (farmLoc.isNotEmpty) {
        _originPresets = [
          farmLoc,
          ..._originPresets.where((o) => o != farmLoc),
        ];
      }

      if (prod != null) {
        _categoryId = prod.asliCategoryId ??
            (cfg.categories.isNotEmpty ? cfg.categories.first.id : null);
        _name.text = prod.name;
        _nameAr.text = prod.nameAr;
        _batchId.text = prod.batchId;
        _weight.text = prod.weight;
        _location.text = prod.location;
        _farmOriginPreset = prod.location.isNotEmpty ? prod.location : null;
        _harvestDate.text = prod.harvestDate;
        _packedDate.text = prod.packedDate;
        _expiryDate.text = prod.expiryDate;
        _price.text = prod.price;
        _unit.text = prod.unit.isNotEmpty ? prod.unit : "/kg";
        _temperature.text =
            prod.temperature.isNotEmpty ? prod.temperature : "0°C - 4°C Chilled";
        _purityNotes.text = prod.purityNotes;
        _coverUrl = prod.imageUrl;
        _coverUploadId = prod.existingImageUploadId;
        for (final st in prod.steps) {
          _steps.add(
            _StepDraft(
              stage: st.stage.isNotEmpty ? st.stage : _defaultStage(),
              titleText: st.title,
              occurredAtText: st.occurredAt,
              actorText: st.actor,
              locationText: st.location,
              stepTempText: st.stepTemp,
              durationText: st.duration,
              washCyclesVal: st.washCycles,
              descriptionText: st.description,
              existingUploadId: st.existingUploadId,
              mediaUrl: st.mediaUrl,
              mediaType: st.mediaType,
            ),
          );
        }
      } else {
        final now = DateTime.now();
        _harvestDate.text = DateFormat("dd MMM yyyy").format(now);
        _packedDate.text = DateFormat("dd MMM yyyy").format(now);
        _expiryDate.text =
            DateFormat("dd MMM yyyy").format(now.add(const Duration(days: 5)));
        _batchId.text =
            "B-${now.year}-${(now.millisecondsSinceEpoch % 900 + 100)}";
        if (farmLoc.isNotEmpty) {
          _location.text = farmLoc;
          _farmOriginPreset = farmLoc;
        } else {
          _location.text = _originPresets.first;
          _farmOriginPreset = _originPresets.first;
        }
        if (cfg.categories.isNotEmpty) {
          _selectCategory(cfg.categories.first, forceApplyTemplates: true);
        } else {
          _steps.add(_StepDraft(
            stage: _defaultStage(),
            titleText: "Farm Harvest & Purity Check",
            occurredAtText: DateFormat("dd MMM yyyy, hh:mm a").format(now),
          ));
        }
      }
    } catch (e) {
      if (mounted) _error = e;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _defaultStage() => _config?.processStages.isNotEmpty == true
      ? _config!.processStages.first.key
      : "FARM_HARVEST";

  IconData _categoryIcon(AsliCategoryOption c) {
    final s = "${c.slug} ${c.name}".toLowerCase();
    if (s.contains("meat") || s.contains("beef") || s.contains("lamb")) {
      return Icons.set_meal_rounded;
    }
    if (s.contains("honey")) return Icons.hive_rounded;
    if (s.contains("dairy") || s.contains("milk")) {
      return Icons.water_drop_rounded;
    }
    if (s.contains("date")) return Icons.eco_rounded;
    if (s.contains("ghee")) return Icons.local_dining_rounded;
    if (s.contains("egg")) return Icons.egg_outlined;
    if (s.contains("olive") || s.contains("oil")) return Icons.spa_rounded;
    if (s.contains("fish") || s.contains("sea")) return Icons.sailing_rounded;
    return Icons.eco_rounded;
  }

  void _selectCategory(
    AsliCategoryOption cat, {
    bool forceApplyTemplates = false,
  }) {
    setState(() {
      _categoryId = cat.id;
      if (forceApplyTemplates ||
          (_steps.isEmpty && cat.templateSteps.isNotEmpty)) {
        for (final s in _steps) {
          s.dispose();
        }
        _steps.clear();
        final nowStr = DateFormat("dd MMM yyyy, hh:mm a").format(DateTime.now());
        for (final t in cat.templateSteps) {
          _steps.add(
            _StepDraft(
              stage: t.stage.isNotEmpty ? t.stage : _defaultStage(),
              titleText: t.title,
              occurredAtText: nowStr,
              actorText: _profile?.farmerName ?? "",
              locationText: _location.text.trim(),
              stepTempText: t.stepTemp,
              washCyclesVal: t.washCycles,
              descriptionText: t.description,
            ),
          );
        }
      }
    });
  }

  void _goToStep(int target) {
    if (target > _stepIndex) {
      if (!_validateCurrentStep()) return;
    }
    setState(() => _stepIndex = target.clamp(0, 2));
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    }
  }

  bool _validateCurrentStep() {
    if (_isLocked) return true;
    if (_stepIndex == 0) {
      if (_coverUploading) {
        asliToast("Please wait for the harvest photo upload to finish.");
        return false;
      }
      if (_coverUploadId == null && (_coverUrl == null || _coverUrl!.isEmpty)) {
        asliToast("Please upload a harvest/product photo.");
        return false;
      }
      if (_categoryId == null) {
        asliToast("Please select a product category.");
        return false;
      }
      if (_name.text.trim().isEmpty) {
        asliToast("Please enter Product Title (English).");
        return false;
      }
      if (_price.text.trim().isEmpty) {
        asliToast("Please enter Unit Price (OMR).");
        return false;
      }
      if (_batchId.text.trim().isEmpty) {
        asliToast("Please enter Batch SKU / ID.");
        return false;
      }
      if (_weight.text.trim().isEmpty) {
        asliToast("Please enter Package Weight.");
        return false;
      }
    } else if (_stepIndex == 1) {
      if (_location.text.trim().isEmpty) {
        asliToast("Please enter Farm Origin / Wilayat.");
        return false;
      }
      if (!_complianceConfirmed) {
        asliToast("Please confirm organic & food safety compliance.");
        return false;
      }
    }
    return true;
  }

  Future<void> _pickAndUploadCover() async {
    if (_isLocked || _coverUploading) return;
    final limits = _config?.uploadLimits ?? const AsliUploadLimits();
    final path = await asliPickImage(context, maxMb: limits.imageMaxMb);
    if (path == null) return;
    setState(() {
      _coverLocalPath = path;
      _coverUploading = true;
      _coverProgress = 0;
    });
    try {
      final res = await _repo.uploadInChunks(
        File(path),
        mediaKind: "image",
        chunkBytes: limits.chunkBytes,
        onProgress: (_, __, p) {
          if (mounted) setState(() => _coverProgress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _coverUploadId = res.uploadId;
        if (res.url.isNotEmpty) _coverUrl = res.url;
        _coverUploading = false;
      });
      asliToast("Harvest photo uploaded.");
    } catch (e) {
      if (mounted) {
        setState(() => _coverUploading = false);
        asliToastError(e);
      }
    }
  }

  Future<void> _pickAndUploadStepMedia(
    _StepDraft step, {
    required bool isVideo,
  }) async {
    if (_isLocked || step.uploading) return;
    final limits = _config?.uploadLimits ?? const AsliUploadLimits();
    final path = isVideo
        ? await asliPickVideo(context, maxMb: limits.videoMaxMb)
        : await asliPickImage(context, maxMb: limits.imageMaxMb);
    if (path == null) return;
    setState(() {
      step.localPath = path;
      step.uploading = true;
      step.uploadedChunks = 0;
      step.totalChunks = 0;
      step.uploadProgress = 0;
    });
    try {
      final res = await _repo.uploadInChunks(
        File(path),
        mediaKind: isVideo ? "video" : "image",
        chunkBytes: limits.chunkBytes,
        onProgress: (done, total, p) {
          if (mounted) {
            setState(() {
              step.uploadedChunks = done;
              step.totalChunks = total;
              step.uploadProgress = p;
            });
          }
        },
      );
      if (!mounted) return;
      setState(() {
        step.existingUploadId = res.uploadId;
        step.mediaType = res.mediaType;
        step.mediaUrl = res.url;
        step.uploading = false;
      });
      asliToast(
          "${isVideo ? 'Process video' : 'Photo evidence'} uploaded cleanly.");
    } catch (e) {
      if (mounted) {
        setState(() => step.uploading = false);
        asliToastError(e);
      }
    }
  }

  Future<void> _save() async {
    if (_isLocked || _saving) return;
    setState(() => _errors = {});
    if (!_validateCurrentStep()) return;

    if (_coverUploading || _steps.any((s) => s.uploading)) {
      asliToast("Please wait until all video/photo uploads finish.");
      return;
    }
    if (_steps.isEmpty) {
      asliToast("Add at least one process step with video proof.");
      return;
    }
    if (_steps.any((s) => s.title.text.trim().isEmpty)) {
      asliToast("Every process step needs a title.");
      return;
    }
    if (!_steps.any((s) => s.hasUploaded)) {
      asliToast("Please record or upload at least one process video/photo.");
      return;
    }

    setState(() => _saving = true);
    try {
      final body = <String, dynamic>{
        "asli_category_id": _categoryId,
        "name": _name.text.trim(),
        if (_nameAr.text.trim().isNotEmpty) "name_ar": _nameAr.text.trim(),
        "batch_id": _batchId.text.trim(),
        "weight": _weight.text.trim(),
        "location": _location.text.trim(),
        "harvest_date": _harvestDate.text.trim(),
        "packed_date": _packedDate.text.trim(),
        "expiry_date": _expiryDate.text.trim(),
        "price": _price.text.trim(),
        "unit": _unit.text.trim().isEmpty ? "/kg" : _unit.text.trim(),
        "temperature": _temperature.text.trim(),
        "purity_notes": _purityNotes.text.trim(),
        if (_coverUploadId != null && _coverUploadId!.isNotEmpty)
          "existing_image_upload_id": _coverUploadId,
        "steps": _steps.map((s) => s.toJson()).toList(),
      };

      final res = _isEdit
          ? await _repo.updateProduct(widget.productId!, body)
          : await _repo.createProduct(body);

      if (!mounted) return;
      asliToast(res.message);
      Navigator.pop(context, true);
    } on AsliApiException catch (e) {
      if (mounted) setState(() => _errors = e.errors);
      asliToast(e.message);
    } catch (e) {
      asliToastError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickDate(TextEditingController ctrl) async {
    if (_isLocked) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      setState(() => ctrl.text = DateFormat("dd MMM yyyy").format(picked));
    }
  }

  String get _appBarTitle {
    if (_isEdit && _isLocked) return "Verified Batch Details";
    switch (_stepIndex) {
      case 1:
        return "Organic Certification & Quality";
      case 2:
        return "Process Video & Submit";
      default:
        return _isEdit ? "Edit Organic Batch" : "Batch Origin Details";
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _stepIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _stepIndex > 0) {
          _goToStep(_stepIndex - 1);
        }
      },
      child: Scaffold(
        backgroundColor: MyTheme.paper,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: AppTheme.lightStatusBar,
          shape: const Border(bottom: BorderSide(color: MyTheme.hairline)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: MyTheme.ink),
            onPressed: () {
              if (_stepIndex > 0) {
                _goToStep(_stepIndex - 1);
              } else {
                Navigator.pop(context);
              }
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _appBarTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  size: 17,
                  weight: FontWeight.w700,
                  color: MyTheme.ink,
                ),
              ),
              Text(
                "ASLI 100% · CERTIFIED DOKAN BATCH",
                style: AppTheme.body(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: MyTheme.royal,
                ),
              ),
            ],
          ),
          actions: [
            if (_loadedProduct != null)
              IconButton(
                tooltip: "Preview QR",
                icon: const Icon(Icons.qr_code_2_rounded, color: MyTheme.navy),
                onPressed: () =>
                    AsliQrPreviewSheet.show(context, _loadedProduct!),
              ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? AsliErrorView(
                    message: asliErrorText(_error!), onRetry: _initLoad)
                : ListView(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      if (_isLocked) _lockedBanner(),
                      if (_loadedProduct?.adminNotes != null &&
                          _loadedProduct!.adminNotes!.isNotEmpty)
                        _adminFeedbackBanner(_loadedProduct!.adminNotes!),
                      _wizardStepperCard(),
                      const SizedBox(height: 14),
                      if (_stepIndex == 0) _buildStep1Details(),
                      if (_stepIndex == 1) _buildStep2Compliance(),
                      if (_stepIndex == 2) _buildStep3VideoSubmit(),
                    ],
                  ),
        bottomNavigationBar: (_loading || _error != null)
            ? null
            : _buildBottomActionBar(),
      ),
    );
  }

  Widget _lockedBanner() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFE2F3EC),
          borderRadius: BorderRadius.circular(MyTheme.radius_control),
        ),
        child: Row(
          children: [
            const Icon(Icons.verified_rounded, color: MyTheme.green),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "Approved & Live on Dokan. Provenance records are locked.",
                style: AppTheme.body(
                  size: 13,
                  weight: FontWeight.w600,
                  color: MyTheme.green,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _adminFeedbackBanner(String note) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFBE7E4),
          borderRadius: BorderRadius.circular(MyTheme.radius_control),
        ),
        child: Text(
          "Admin Feedback: $note",
          style: AppTheme.body(
            size: 13,
            weight: FontWeight.w600,
            color: MyTheme.red,
          ),
        ),
      );

  // ---- Stitch-inspired 3-Step Stepper Card (Navy Dokan Theme) ----------------

  Widget _wizardStepperCard() {
    const labels = ["1. Details", "2. Compliance", "3. Video Proof"];
    final pct = (_stepIndex + 1) / 3;

    return AsliCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: MyTheme.navy,
                child: Text(
                  "${_stepIndex + 1}",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _stepIndex == 0
                      ? "Step 1 of 3: Harvest Batch"
                      : _stepIndex == 1
                          ? "Step 2 of 3: Origin & Storage"
                          : "Step 3 of 3: Video & Submit",
                  style: AppTheme.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: MyTheme.ink,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: MyTheme.blue_tint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _batchId.text.trim().isNotEmpty
                      ? _batchId.text.trim()
                      : "New Batch",
                  style: AppTheme.body(
                    size: 11.5,
                    weight: FontWeight.w700,
                    color: MyTheme.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 5,
              backgroundColor: MyTheme.paper,
              valueColor: const AlwaysStoppedAnimation<Color>(MyTheme.navy),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(labels.length, (i) {
              final active = i == _stepIndex;
              final done = i < _stepIndex;
              return InkWell(
                onTap: () => _goToStep(i),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (done) ...[
                        const Icon(Icons.check_circle_rounded,
                            size: 13, color: MyTheme.green),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        labels[i],
                        style: AppTheme.body(
                          size: 12,
                          weight: active || done
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: done
                              ? MyTheme.green
                              : (active ? MyTheme.navy : MyTheme.medium_grey),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ---- STEP 1: Harvest Photo, 3-Column Category Grid, Product Details --------

  Widget _buildStep1Details() {
    final cats = _config?.categories ?? const <AsliCategoryOption>[];
    final hasCover =
        _coverLocalPath != null || (_coverUrl != null && _coverUrl!.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Harvest Photo Card
        AsliCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.photo_camera_outlined,
                      size: 18, color: MyTheme.navy),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "Harvest Photo",
                      style: AppTheme.body(
                        size: 15,
                        weight: FontWeight.w700,
                        color: MyTheme.ink,
                      ),
                    ),
                  ),
                  AsliPill(
                    _coverUploadId != null || hasCover
                        ? "Photo Ready"
                        : "Required",
                    bg: _coverUploadId != null || hasCover
                        ? const Color(0xFFE2F3EC)
                        : MyTheme.blue_tint,
                    fg: _coverUploadId != null || hasCover
                        ? MyTheme.green
                        : MyTheme.navy,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _isLocked ? null : _pickAndUploadCover,
                child: Container(
                  height: 165,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: MyTheme.paper,
                    borderRadius: BorderRadius.circular(MyTheme.radius_control),
                    border: Border.all(
                      color: hasCover ? MyTheme.navy : MyTheme.hairline,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_coverLocalPath != null)
                        Image.file(File(_coverLocalPath!), fit: BoxFit.cover)
                      else if (_coverUrl != null && _coverUrl!.isNotEmpty)
                        Image.network(_coverUrl!, fit: BoxFit.cover)
                      else
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: MyTheme.blue_tint,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.add_a_photo_outlined,
                                color: MyTheme.navy,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "Tap to capture harvest / product photo",
                              style: AppTheme.body(
                                size: 13,
                                weight: FontWeight.w600,
                                color: MyTheme.navy,
                              ),
                            ),
                          ],
                        ),
                      if (hasCover)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(12, 24, 12, 10),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  MyTheme.navy.withValues(alpha: 0.85),
                                ],
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _name.text.trim().isNotEmpty
                                            ? _name.text.trim()
                                            : "Organic Batch Cover",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.body(
                                          size: 13.5,
                                          weight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Text(
                                        "Tap to change photo",
                                        style: AppTheme.body(
                                          size: 11.5,
                                          color: Colors.white
                                              .withValues(alpha: 0.8),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!_isLocked)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.photo_camera_outlined,
                                            size: 14, color: MyTheme.navy),
                                        const SizedBox(width: 4),
                                        Text(
                                          "Retake",
                                          style: AppTheme.body(
                                            size: 12,
                                            weight: FontWeight.w700,
                                            color: MyTheme.navy,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      if (_coverUploading)
                        Container(
                          color: MyTheme.navy.withValues(alpha: 0.65),
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Uploading ${(_coverProgress * 100).round()}%...",
                                style: AppTheme.body(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 10),
                              LinearProgressIndicator(
                                value: _coverProgress,
                                color: MyTheme.amber,
                                backgroundColor: Colors.white24,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Product Category 3-Column Grid Card
        if (cats.isNotEmpty) ...[
          AsliCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Product Category",
                  style: AppTheme.body(
                    size: 15,
                    weight: FontWeight.w700,
                    color: MyTheme.ink,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cats.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.15,
                  ),
                  itemBuilder: (_, i) {
                    final c = cats[i];
                    final sel = _categoryId == c.id;
                    return InkWell(
                      onTap: _isLocked
                          ? null
                          : () => _selectCategory(
                                c,
                                forceApplyTemplates: !_isEdit,
                              ),
                      borderRadius:
                          BorderRadius.circular(MyTheme.radius_control),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 8),
                        decoration: BoxDecoration(
                          color: sel ? MyTheme.navy : MyTheme.paper,
                          borderRadius:
                              BorderRadius.circular(MyTheme.radius_control),
                          border: Border.all(
                            color: sel ? MyTheme.navy : MyTheme.hairline,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _categoryIcon(c),
                              size: 24,
                              color: sel ? Colors.white : MyTheme.navy,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              c.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                size: 12.5,
                                weight: FontWeight.w700,
                                color: sel ? Colors.white : MyTheme.ink,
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
          ),
          const SizedBox(height: 14),
        ],

        // 3. Product Details Card
        AsliCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Product Details",
                style: AppTheme.body(
                  size: 15,
                  weight: FontWeight.w700,
                  color: MyTheme.ink,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                enabled: !_isLocked,
                onChanged: (_) => setState(() {}),
                decoration: asliInput(
                  "Product Title (English)",
                  hint: "e.g. Grass-Fed Deshi Prime Beef Cuts",
                  error: _errors["name"]?.firstOrNull,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameAr,
                enabled: !_isLocked,
                textAlign: TextAlign.right,
                decoration: asliInput(
                  "اسم المنتج (بالعربية)",
                  hint: "عسل سدر عماني عضوي",
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      enabled: !_isLocked,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: AppTheme.body(
                        size: 18,
                        weight: FontWeight.w800,
                        color: MyTheme.navy,
                      ),
                      decoration: asliInput(
                        "Unit Price (OMR)",
                        hint: "8.500",
                        error: _errors["price"]?.firstOrNull,
                      ).copyWith(suffixText: "OMR"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _units.contains(_unit.text.trim())
                          ? _unit.text.trim()
                          : "/kg",
                      decoration: asliInput("Unit Type"),
                      items: _units
                          .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                          .toList(),
                      onChanged: _isLocked
                          ? null
                          : (v) {
                              if (v != null) setState(() => _unit.text = v);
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
                      controller: _batchId,
                      enabled: !_isLocked,
                      onChanged: (_) => setState(() {}),
                      decoration: asliInput("Batch SKU", hint: "B-2026-105"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _weight,
                      enabled: !_isLocked,
                      decoration: asliInput(
                        "Package Weight",
                        hint: "1.0 kg pack",
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _harvestDate,
                      readOnly: true,
                      onTap: () => _pickDate(_harvestDate),
                      decoration: asliInput("Harvest Date").copyWith(
                        prefixIcon: const Icon(Icons.circle,
                            size: 10, color: MyTheme.green),
                        suffixIcon: const Icon(Icons.calendar_today_outlined,
                            size: 17),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _expiryDate,
                      readOnly: true,
                      onTap: () => _pickDate(_expiryDate),
                      decoration: asliInput("Best Before").copyWith(
                        prefixIcon: const Icon(Icons.circle,
                            size: 10, color: MyTheme.red),
                        suffixIcon: const Icon(Icons.event_busy_outlined,
                            size: 17),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---- STEP 2: Lot Navy Banner, Farm Location, Storage Temp & Compliance ----

  Widget _buildStep2Compliance() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Navy Lot Summary Banner (from Step 2 design, in Dokan Navy)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: MyTheme.navy,
            borderRadius: BorderRadius.circular(MyTheme.radius_card),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(MyTheme.radius_control),
                ),
                child: const Icon(Icons.inventory_2_outlined,
                    color: MyTheme.amber, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${_name.text.trim().isNotEmpty ? _name.text.trim() : 'Organic Batch'} (${_weight.text.trim()})",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 14.5,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Lot #${_batchId.text.trim()} · ${_location.text.trim()}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 12,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              const AsliPill(
                "Fresh",
                bg: Color(0xFFE2F3EC),
                fg: MyTheme.green,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Farm Location Card
        AsliCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 18, color: MyTheme.navy),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "Farm Location",
                      style: AppTheme.body(
                        size: 15,
                        weight: FontWeight.w700,
                        color: MyTheme.ink,
                      ),
                    ),
                  ),
                  const AsliPill(
                    "Oman Origin",
                    bg: Color(0xFFE2F3EC),
                    fg: MyTheme.green,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                "Select registered farm origin in Sultanate of Oman or customize:",
                style: AppTheme.body(size: 12.5, color: MyTheme.dark_grey),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _originPresets.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.9,
                ),
                itemBuilder: (_, i) {
                  final loc = _originPresets[i];
                  final selected = _farmOriginPreset == loc ||
                      _location.text.trim() == loc;
                  return InkWell(
                    onTap: _isLocked
                        ? null
                        : () {
                            setState(() {
                              _farmOriginPreset = loc;
                              _location.text = loc;
                            });
                          },
                    borderRadius: BorderRadius.circular(MyTheme.radius_control),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: selected ? MyTheme.blue_tint : MyTheme.paper,
                        borderRadius:
                            BorderRadius.circular(MyTheme.radius_control),
                        border: Border.all(
                          color: selected ? MyTheme.navy : MyTheme.hairline,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 16,
                            color: selected ? MyTheme.navy : MyTheme.grey_153,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              loc,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                size: 12,
                                weight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected ? MyTheme.navy : MyTheme.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _location,
                enabled: !_isLocked,
                onChanged: (v) => setState(() => _farmOriginPreset = v.trim()),
                decoration: asliInput(
                  "Exact Farm Origin / Wilayat",
                  hint: "Nizwa, Al Dakhiliyah",
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Storage & Temperature 3-Tile Selector Card
        AsliCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.thermostat_rounded,
                      size: 18, color: MyTheme.navy),
                  const SizedBox(width: 6),
                  Text(
                    "Storage & Temperature",
                    style: AppTheme.body(
                      size: 15,
                      weight: FontWeight.w700,
                      color: MyTheme.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                "Select cold-chain dispatch temperature:",
                style: AppTheme.body(size: 12.5, color: MyTheme.dark_grey),
              ),
              const SizedBox(height: 12),
              Row(
                children: _tempOptions.map((opt) {
                  final sel = _temperature.text.trim() == opt.key;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        onTap: _isLocked
                            ? null
                            : () => setState(() => _temperature.text = opt.key),
                        borderRadius:
                            BorderRadius.circular(MyTheme.radius_control),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 6),
                          decoration: BoxDecoration(
                            color: sel ? MyTheme.navy : MyTheme.paper,
                            borderRadius:
                                BorderRadius.circular(MyTheme.radius_control),
                            border: Border.all(
                              color: sel ? MyTheme.navy : MyTheme.hairline,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                opt.icon,
                                size: 22,
                                color: sel ? Colors.white : MyTheme.navy,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                opt.title,
                                style: AppTheme.body(
                                  size: 12.5,
                                  weight: FontWeight.w700,
                                  color: sel ? Colors.white : MyTheme.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                opt.sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  size: 10.5,
                                  color: sel
                                      ? Colors.white.withValues(alpha: 0.8)
                                      : MyTheme.dark_grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _packedDate,
                      readOnly: true,
                      onTap: () => _pickDate(_packedDate),
                      decoration: asliInput("Packed Date"),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _temperature,
                      enabled: !_isLocked,
                      decoration: asliInput("Custom Temp Label"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _purityNotes,
                enabled: !_isLocked,
                maxLines: 3,
                decoration: asliInput(
                  "Organic Purity & Handling Notes",
                  hint:
                      "Grass-fed organic harvest, lab & municipality vet certified.",
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Compliance Confirmation Checkbox Card
        AsliCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          onTap: _isLocked
              ? null
              : () =>
                  setState(() => _complianceConfirmed = !_complianceConfirmed),
          child: Row(
            children: [
              Checkbox(
                value: _complianceConfirmed,
                activeColor: MyTheme.navy,
                onChanged: _isLocked
                    ? null
                    : (v) =>
                        setState(() => _complianceConfirmed = v ?? false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "I confirm organic & halal compliance",
                      style: AppTheme.body(
                        size: 14,
                        weight: FontWeight.w700,
                        color: MyTheme.ink,
                      ),
                    ),
                    Text(
                      "Under Oman Food Safety Code & Asli 100% quality standards.",
                      style: AppTheme.body(size: 12, color: MyTheme.dark_grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---- STEP 3: Video Proof Cards, Batch Preview & Guarantee ------------------

  Widget _buildStep3VideoSubmit() {
    final stages = _config?.processStages ?? const <AsliProcessStage>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Quick Inspection Proof Callout
        AsliCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: MyTheme.blue_tint,
                  borderRadius: BorderRadius.circular(MyTheme.radius_control),
                ),
                child: const Icon(Icons.videocam_rounded, color: MyTheme.navy),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Process Video Proof",
                      style: AppTheme.body(
                        size: 14.5,
                        weight: FontWeight.w700,
                        color: MyTheme.ink,
                      ),
                    ),
                    Text(
                      "Record 15–30s clips of each preparation stage so buyers can verify authenticity.",
                      style: AppTheme.body(size: 12, color: MyTheme.dark_grey),
                    ),
                  ],
                ),
              ),
              if (!_isLocked)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _steps.add(
                        _StepDraft(
                          stage: _defaultStage(),
                          occurredAtText: DateFormat("dd MMM yyyy, hh:mm a")
                              .format(DateTime.now()),
                          actorText: _profile?.farmerName ?? "",
                          locationText: _location.text.trim(),
                        ),
                      );
                    });
                  },
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text("Step"),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        ...List.generate(
          _steps.length,
          (i) => _buildStepVideoCard(i, _steps[i], stages),
        ),

        // Official Navy Passport Batch Summary Card (from Step 3 design, Dokan Navy)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: MyTheme.navy,
            borderRadius: BorderRadius.circular(MyTheme.radius_card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "● OFFICIAL ASLI 100% BATCH",
                          style: AppTheme.body(
                            size: 11,
                            weight: FontWeight.w700,
                            color: const Color(0xFF4ADE80),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _name.text.trim().isNotEmpty
                              ? _name.text.trim()
                              : "Organic Produce Batch",
                          style: AppTheme.body(
                            size: 17.5,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          "Batch #${_batchId.text.trim()} · ${_steps.where((s) => s.hasUploaded).length}/${_steps.length} video steps ready",
                          style: AppTheme.body(
                            size: 12.5,
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.qr_code_2_rounded,
                            size: 38, color: MyTheme.navy),
                        Text(
                          "Buyer QR",
                          style: AppTheme.body(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: MyTheme.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: MyTheme.navy_deep,
                  borderRadius: BorderRadius.circular(MyTheme.radius_control),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline_rounded,
                        size: 18, color: MyTheme.amber),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "ESCROW PROTECTED LISTING",
                            style: AppTheme.body(
                              size: 10,
                              weight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                          Text(
                            "${_price.text.trim().isNotEmpty ? _price.text.trim() : '0.000'} OMR ${_unit.text.trim()}",
                            style: AppTheme.body(
                              size: 17,
                              weight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const AsliPill(
                      "On Delivery",
                      bg: Color(0xFFE2F3EC),
                      fg: MyTheme.green,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Guarantee Note
        AsliCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: MyTheme.blue_tint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.verified_user_outlined,
                    size: 18, color: MyTheme.navy),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Admin team verifies your process videos before issuing the signed buyer QR passport.",
                  style: AppTheme.body(size: 12.5, color: MyTheme.dark_grey),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepVideoCard(
    int idx,
    _StepDraft st,
    List<AsliProcessStage> stages,
  ) {
    final ready = st.hasUploaded;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AsliCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.circle,
                    size: 9, color: ready ? MyTheme.green : MyTheme.navy),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "STEP ${idx + 1} · ${st.title.text.trim().isNotEmpty ? st.title.text.trim().toUpperCase() : 'PROCESS VIDEO'}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 12,
                      weight: FontWeight.w700,
                      color: MyTheme.ink,
                    ),
                  ),
                ),
                AsliPill(
                  st.uploading
                      ? "Uploading"
                      : (ready ? "✓ Ready" : "Needs Video"),
                  bg: ready
                      ? const Color(0xFFE2F3EC)
                      : (st.uploading ? MyTheme.blue_tint : MyTheme.paper),
                  fg: ready ? MyTheme.green : MyTheme.navy,
                ),
                if (!_isLocked && _steps.length > 1)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline,
                        size: 19, color: MyTheme.red),
                    onPressed: () {
                      setState(() {
                        final r = _steps.removeAt(idx);
                        r.dispose();
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // Visual Video Recorder / Preview Panel (matching Step 3 Stitch layout)
            Container(
              height: 156,
              width: double.infinity,
              decoration: BoxDecoration(
                color: MyTheme.navy_deep,
                borderRadius: BorderRadius.circular(MyTheme.radius_control),
                border: Border.all(
                  color: ready ? MyTheme.green : MyTheme.hairline,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Background subtle icon or cover
                  Center(
                    child: Icon(
                      ready
                          ? Icons.play_circle_filled_rounded
                          : Icons.videocam_outlined,
                      size: 46,
                      color: Colors.white.withValues(alpha: ready ? 0.85 : 0.35),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            ready
                                ? Icons.check_circle_rounded
                                : Icons.fiber_manual_record,
                            size: 11,
                            color: ready ? MyTheme.green : MyTheme.red,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            ready
                                ? "${(st.mediaType ?? 'Video').toUpperCase()} Attached"
                                : "Record 15–30s Clip",
                            style: AppTheme.body(
                              size: 11,
                              weight: FontWeight.w700,
                              color: MyTheme.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        "768 KB Chunked",
                        style: AppTheme.body(
                          size: 10.5,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Row(
                      children: [
                        if (st.mediaUrl != null && st.mediaUrl!.isNotEmpty)
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: MyTheme.navy,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _openMediaPreview(st.mediaUrl!),
                              icon: const Icon(Icons.play_arrow_rounded,
                                  size: 18),
                              label: const Text("Review Clip"),
                            ),
                          )
                        else if (!_isLocked)
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: MyTheme.navy,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _pickAndUploadStepMedia(
                                st,
                                isVideo: true,
                              ),
                              icon: const Icon(Icons.videocam_outlined,
                                  size: 17),
                              label: const Text("Record / Pick Video"),
                            ),
                          ),
                        if (!_isLocked) ...[
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ready
                                  ? Colors.white
                                  : MyTheme.blue_tint,
                              foregroundColor: MyTheme.navy,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () => _pickAndUploadStepMedia(
                              st,
                              isVideo: st.mediaUrl == null ||
                                  st.mediaUrl!.isEmpty ? false : true,
                            ),
                            icon: Icon(
                              ready
                                  ? Icons.videocam_outlined
                                  : Icons.photo_camera_outlined,
                              size: 16,
                            ),
                            label: Text(ready ? "Retake" : "Photo"),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (st.uploading) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Uploading chunk ${st.uploadedChunks}/${st.totalChunks}...",
                      style: AppTheme.body(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: MyTheme.navy,
                      ),
                    ),
                  ),
                  Text(
                    "${(st.uploadProgress * 100).round()}%",
                    style: AppTheme.body(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: MyTheme.navy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: st.uploadProgress,
                  minHeight: 6,
                  backgroundColor: MyTheme.paper,
                  valueColor: const AlwaysStoppedAnimation<Color>(MyTheme.navy),
                ),
              ),
            ] else if (ready) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.cloud_done_outlined,
                      size: 16, color: MyTheme.green),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "Uploaded Successfully (ID: ${st.existingUploadId ?? 'saved'})",
                      style: AppTheme.body(
                        size: 12.5,
                        weight: FontWeight.w700,
                        color: MyTheme.green,
                      ),
                    ),
                  ),
                  Text(
                    "100%",
                    style: AppTheme.body(
                      size: 12,
                      weight: FontWeight.w700,
                      color: MyTheme.green,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 10),
            TextFormField(
              controller: st.title,
              enabled: !_isLocked,
              onChanged: (_) => setState(() {}),
              decoration: asliInput("Step Title"),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () =>
                  setState(() => st.expandedDetails = !st.expandedDetails),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      st.expandedDetails
                          ? "Hide step specs (Stage, Actor, Temp, Cycles)"
                          : "Edit step specs (Stage, Actor, Temp, Cycles)",
                      style: AppTheme.body(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: MyTheme.royal,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      st.expandedDetails
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: MyTheme.royal,
                    ),
                  ],
                ),
              ),
            ),
            if (st.expandedDetails) ...[
              const SizedBox(height: 8),
              if (stages.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: stages.any((s) => s.key == st.stage)
                      ? st.stage
                      : stages.first.key,
                  decoration: asliInput("Process Stage"),
                  items: stages
                      .map((s) => DropdownMenuItem(
                            value: s.key,
                            child: Text(s.label, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: _isLocked
                      ? null
                      : (v) {
                          if (v != null) setState(() => st.stage = v);
                        },
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: st.actor,
                      enabled: !_isLocked,
                      decoration: asliInput("Performed By"),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: st.location,
                      enabled: !_isLocked,
                      decoration: asliInput("Step Location"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: st.stepTemp,
                      enabled: !_isLocked,
                      decoration: asliInput("Step Temp", hint: "6°C Water"),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: st.washCycles,
                      enabled: !_isLocked,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: asliInput("Wash Cycles", hint: "3"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: st.description,
                enabled: !_isLocked,
                maxLines: 2,
                decoration: asliInput("Step Notes / Description"),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActionBar() {
    if (_isLocked && _stepIndex == 2) return const SizedBox.shrink();

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: MyTheme.hairline)),
        ),
        child: Row(
          children: [
            if (_stepIndex > 0) ...[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(86, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(MyTheme.radius_control),
                  ),
                  side: const BorderSide(color: MyTheme.hairline),
                ),
                onPressed: () => _goToStep(_stepIndex - 1),
                icon: const Icon(Icons.arrow_back_rounded,
                    size: 18, color: MyTheme.ink),
                label: Text(
                  "Back",
                  style: AppTheme.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: MyTheme.ink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: _stepIndex < 2
                  ? AsliButton(
                      label: _stepIndex == 0
                          ? "Continue to Step 2 (Compliance)"
                          : "Continue to Step 3 (Video Proof)",
                      onPressed: () => _goToStep(_stepIndex + 1),
                    )
                  : AsliButton(
                      label: _isEdit
                          ? "Update & Resubmit Batch"
                          : "Submit Batch for Verification",
                      busy: _saving,
                      onPressed: _save,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openMediaPreview(String url) {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(url));
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: asliAppBar(context, "Process Video Evidence"),
          body: WebViewWidget(controller: controller),
        ),
      ),
    );
  }
}
