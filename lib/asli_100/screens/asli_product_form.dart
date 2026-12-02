import 'dart:io';

import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_api.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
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
  }) : title = TextEditingController(text: titleText),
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

/// Single-screen compact Batch & Process Video editor matching `HmProfileScreen` tile-grid + sheet pattern.
class AsliProductForm extends StatefulWidget {
  final int? productId;
  final AsliProduct? initial;

  const AsliProductForm({super.key, this.productId, this.initial});

  @override
  State<AsliProductForm> createState() => _AsliProductFormState();
}

class _AsliProductFormState extends State<AsliProductForm> {
  final _repo = AsliRepository();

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
  final _stockQty = TextEditingController(text: "10");
  final _minOrderQty = TextEditingController(text: "0.5");
  final _qtyStep = TextEditingController(text: "0.5");
  final _maxOrderQty = TextEditingController();
  final _lowStockThreshold = TextEditingController(text: "1");
  final _temperature = TextEditingController(text: "0°C - 4°C Chilled");
  final _purityNotes = TextEditingController();

  bool _complianceConfirmed = true;
  bool _isPublished = true;
  bool _togglingVisibility = false;
  bool _updatingStock = false;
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

  bool get _isEdit => widget.productId != null;
  bool get _isLocked =>
      _loadedProduct?.isLocked ?? widget.initial?.isLocked ?? false;

  static const _units = [
    "/kg",
    "/500g",
    "/jar",
    "/box",
    "/liter",
    "/pack",
    "/piece",
  ];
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
    _stockQty.dispose();
    _minOrderQty.dispose();
    _qtyStep.dispose();
    _maxOrderQty.dispose();
    _lowStockThreshold.dispose();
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
      final profileFuture = _repo
          .profile()
          .then<AsliProfile?>((p) => p)
          .catchError((_) => null);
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
        _categoryId =
            prod.asliCategoryId ??
            (cfg.categories.isNotEmpty ? cfg.categories.first.id : null);
        _name.text = prod.name;
        _nameAr.text = prod.nameAr;
        _batchId.text = prod.batchId;
        _weight.text = prod.weight;
        _location.text = prod.location;
        _harvestDate.text = prod.harvestDate;
        _packedDate.text = prod.packedDate;
        _expiryDate.text = prod.expiryDate;
        _price.text = prod.price;
        _unit.text = prod.unit.isNotEmpty ? prod.unit : "/kg";
        _stockQty.text = asliFmtQty(prod.stockQty);
        _minOrderQty.text = asliFmtQty(prod.minOrderQty);
        _qtyStep.text = asliFmtQty(prod.qtyStep);
        _maxOrderQty.text =
            prod.maxOrderQty != null ? asliFmtQty(prod.maxOrderQty!) : "";
        _lowStockThreshold.text = asliFmtQty(prod.lowStockThreshold);
        _isPublished = !prod.isHiddenBySeller;
        _temperature.text =
            prod.temperature.isNotEmpty
                ? prod.temperature
                : "0°C - 4°C Chilled";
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
        _expiryDate.text = DateFormat(
          "dd MMM yyyy",
        ).format(now.add(const Duration(days: 5)));
        _batchId.text =
            "B-${now.year}-${(now.millisecondsSinceEpoch % 900 + 100)}";
        _weight.text = "1 kg";
        _location.text = farmLoc.isNotEmpty ? farmLoc : _originPresets.first;
        if (cfg.categories.isNotEmpty) {
          _categoryId = cfg.categories.first.id;
        }
      }
    } catch (e) {
      if (mounted) _error = e;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _defaultStage() =>
      _config?.processStages.isNotEmpty == true
          ? _config!.processStages.first.key
          : "FARM_HARVEST";

  String _categoryLabel() {
    final cats = _config?.categories ?? const <AsliCategoryOption>[];
    return cats
            .where((c) => c.id == _categoryId)
            .map((c) => c.name)
            .firstOrNull ??
        "Category";
  }

  void _selectCategory(
    AsliCategoryOption cat, {
    bool forceApplyTemplates = false,
  }) {
    setState(() {
      _categoryId = cat.id;
    });
  }

  Future<void> _addAndOpenStep() async {
    final st = _StepDraft(
      stage: _defaultStage(),
      titleText: "Step ${_steps.length + 1}",
      occurredAtText: DateFormat("dd MMM yyyy, hh:mm a").format(DateTime.now()),
      actorText: _profile?.farmerName ?? "",
      locationText: _location.text.trim(),
    );
    setState(() => _steps.add(st));
    await _openStepVideoSheet(_steps.length - 1, st);
  }

  Future<void> _pickAndUploadCover() async {
    if (_coverUploading) return;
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
    StateSetter? modalSetState,
  }) async {
    if (step.uploading) return;
    final limits = _config?.uploadLimits ?? const AsliUploadLimits();
    final path =
        isVideo
            ? await asliPickVideo(context, maxMb: limits.videoMaxMb)
            : await asliPickImage(context, maxMb: limits.imageMaxMb);
    if (path == null) return;

    void refreshBoth(VoidCallback fn) {
      if (mounted) setState(fn);
      modalSetState?.call(() {});
    }

    refreshBoth(() {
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
          refreshBoth(() {
            step.uploadedChunks = done;
            step.totalChunks = total;
            step.uploadProgress = p;
          });
        },
      );
      if (!mounted) return;
      refreshBoth(() {
        step.existingUploadId = res.uploadId;
        step.mediaType = res.mediaType;
        step.mediaUrl = res.url;
        step.uploading = false;
      });
      asliToast(
        "${isVideo ? 'Process video' : 'Photo evidence'} uploaded cleanly.",
      );
    } catch (e) {
      refreshBoth(() => step.uploading = false);
      asliToastError(e);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_coverUploading || _steps.any((s) => s.uploading)) {
      asliToast("Please wait until all uploads finish.");
      return;
    }
    if (_categoryId == null) {
      asliToast("Please select Category in Identity & Category.");
      return;
    }
    if (_coverUploadId == null && (_coverUrl == null || _coverUrl!.isEmpty)) {
      asliToast("Please upload a cover harvest photo.");
      return;
    }
    if (_name.text.trim().isEmpty) {
      asliToast("Please set Product Title in Identity & Category.");
      return;
    }
    if (_price.text.trim().isEmpty) {
      asliToast("Please set Unit Price in Price & Weight.");
      return;
    }
    if (_location.text.trim().isEmpty) {
      asliToast("Please set Farm Origin.");
      return;
    }
    if (!_complianceConfirmed) {
      asliToast("Please confirm Asli 100% & Halal Compliance.");
      return;
    }
    if (_steps.isEmpty || _steps.any((s) => s.title.text.trim().isEmpty)) {
      asliToast("Every process step needs a title.");
      return;
    }
    if (!_steps.any((s) => s.hasUploaded)) {
      asliToast("Please record at least one process video.");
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
        "stock_qty": double.tryParse(_stockQty.text.trim()) ?? 0,
        "min_order_qty": double.tryParse(_minOrderQty.text.trim()) ?? 0.5,
        "qty_step": double.tryParse(_qtyStep.text.trim()) ?? 0.5,
        if (_maxOrderQty.text.trim().isNotEmpty &&
            double.tryParse(_maxOrderQty.text.trim()) != null)
          "max_order_qty": double.parse(_maxOrderQty.text.trim()),
        "low_stock_threshold":
            double.tryParse(_lowStockThreshold.text.trim()) ?? 1,
        "is_published": _isPublished,
        "temperature": _temperature.text.trim(),
        "purity_notes": _purityNotes.text.trim(),
        if (_coverUploadId != null && _coverUploadId!.isNotEmpty)
          "existing_image_upload_id": _coverUploadId,
        "steps": _steps.map((s) => s.toJson()).toList(),
      };

      final res =
          _isEdit
              ? await _repo.updateProduct(widget.productId!, body)
              : await _repo.createProduct(body);

      if (!mounted) return;
      asliToast(res.message);
      Navigator.pop(context, true);
    } on AsliApiException catch (e) {
      asliToast(e.message);
    } catch (e) {
      asliToastError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickDate(
    TextEditingController ctrl, {
    StateSetter? modalSetState,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      setState(() => ctrl.text = DateFormat("dd MMM yyyy").format(picked));
      modalSetState?.call(() {});
    }
  }

  Future<void> _openEditorSheet({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget Function(StateSetter setModalState) content,
    String confirmLabel = "Done",
    IconData? confirmIcon = Icons.check_circle_outline_rounded,
    String? Function()? validate,
  }) async {
    String? sheetError;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: AsliStitch.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setModalState) => SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(ctx).viewInsets.bottom,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(ctx).size.height * 0.88,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          asliModalHeader(
                            ctx,
                            icon: icon,
                            title: title,
                            subtitle: subtitle,
                          ),
                          Flexible(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                16,
                                20,
                                16,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  content(setModalState),
                                  if (sheetError != null) ...[
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEF2F2),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AsliStitch.error.withValues(
                                            alpha: 0.25,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.error_outline_rounded,
                                            size: 18,
                                            color: AsliStitch.error,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              sheetError!,
                                              style: AsliTextStyles.badge(
                                                color: AsliStitch.error,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                            decoration: const BoxDecoration(
                              color: AsliStitch.surface,
                              border: Border(
                                top: BorderSide(color: AsliStitch.borderSubtle),
                              ),
                            ),
                            child: AsliButton(
                              label: confirmLabel,
                              icon: confirmIcon,
                              onPressed: () {
                                final err = validate?.call();
                                if (err != null) {
                                  setModalState(() => sheetError = err);
                                  return;
                                }
                                Navigator.pop(ctx);
                                if (mounted) setState(() {});
                              },
                            ),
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
    final readySteps = _steps.where((s) => s.hasUploaded).length;
    final allStepsReady = _steps.isNotEmpty && readySteps == _steps.length;
    return Scaffold(
      backgroundColor: AsliStitch.surfaceContainer,
      appBar: asliAppBar(
        context,
        _isEdit ? "Product Details" : "New Product",
        subtitle:
            _isEdit
                ? (_batchId.text.trim().isNotEmpty
                    ? "SKU · ${_batchId.text.trim()}"
                    : "Verified Product")
                : "Draft · ${_batchId.text.trim()}",
        actions: [
          if (_loadedProduct != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Material(
                color: AsliStitch.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap:
                      () => AsliQrPreviewSheet.show(context, _loadedProduct!),
                  borderRadius: BorderRadius.circular(12),
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.qr_code_2_rounded,
                      color: AsliStitch.primary,
                      size: 22,
                    ),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AsliStitch.accent.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    "Asli 100%",
                    style: AppTheme.body(
                      size: 11,
                      weight: FontWeight.w800,
                      color: AsliStitch.primary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body:
          _loading
              ? const Center(
                child: CircularProgressIndicator(color: AsliStitch.primary),
              )
              : _error != null
              ? AsliErrorView(
                message: asliErrorText(_error!),
                onRetry: _initLoad,
              )
              : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  if (_isLocked) _lockedBanner(),
                  if (_loadedProduct != null) _quickManageBar(),
                  if (_loadedProduct?.adminNotes != null &&
                      _loadedProduct!.adminNotes!.isNotEmpty)
                    _adminFeedbackBanner(_loadedProduct!.adminNotes!),

                  // Cover Photo + SKU Summary Card
                  _compactCoverCard(),
                  const SizedBox(height: 16),

                  // Stitch 2-Column Product Attributes Grid
                  Row(
                    children: [
                      Expanded(
                        child: _configTile(
                          icon: Icons.eco_outlined,
                          title: "Identity",
                          subtitle:
                              _name.text.trim().isNotEmpty
                                  ? "${_categoryLabel()} · ${_name.text.trim()}"
                                  : "${_categoryLabel()} · Set title",
                          onTap: _openIdentitySheet,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _configTile(
                          icon: Icons.payments_outlined,
                          title: "Price & Stock",
                          subtitle:
                              "${_price.text.trim().isEmpty ? '0.000' : _price.text.trim()} OMR ${_unit.text.trim()}",
                          onTap: _openPricingSheet,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _configTile(
                          icon: Icons.location_on_outlined,
                          title: "Farm Origin",
                          subtitle:
                              _location.text.trim().isEmpty
                                  ? "Set Wilayat"
                                  : _location.text.trim(),
                          onTap: _openOriginSheet,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _configTile(
                          icon: Icons.thermostat_outlined,
                          title: "Storage & Temp",
                          subtitle:
                              _temperature.text.trim().isEmpty
                                  ? "Set temperature"
                                  : _temperature.text.trim(),
                          onTap: _openStorageSheet,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _fullConfigTile(
                    icon: Icons.calendar_month_outlined,
                    title: "Dates & Expiry",
                    subtitle:
                        "Harvest: ${_harvestDate.text.trim()} → Best Before: ${_expiryDate.text.trim()}",
                    onTap: _openDatesSheet,
                  ),
                  const SizedBox(height: 20),

                  // Process Video Proof Section
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Process Video Proof",
                          style: AsliTextStyles.sectionTitle(),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color:
                              allStepsReady
                                  ? AsliStitch.success.withValues(alpha: 0.15)
                                  : AsliStitch.surface,
                          borderRadius: BorderRadius.circular(999),
                          border:
                              allStepsReady
                                  ? null
                                  : Border.all(color: AsliStitch.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isLocked) ...[
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 14,
                                color: AsliStitch.primary,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              "$readySteps/${_steps.length} Ready",
                              style: AsliTextStyles.badge(
                                color:
                                    allStepsReady
                                        ? AsliStitch.primary
                                        : AsliStitch.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(
                    _steps.length,
                    (i) => _compactStepTile(i, _steps[i]),
                  ),
                  Material(
                    color: AsliStitch.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: _addAndOpenStep,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 18,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AsliStitch.primary.withValues(alpha: 0.25),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: AsliStitch.surfaceContainer,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                size: 28,
                                color: AsliStitch.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "Add Process Video Step",
                              style: AsliTextStyles.subtitle(
                                weight: AsliFontWeight.bold,
                                color: AsliStitch.primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Live camera capture only · max 60s per step",
                              style: AsliTextStyles.micro(
                                weight: AsliFontWeight.medium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Stitch Compliance Confirmation Card
                  AsliCard(
                    borderColor: AsliStitch.border,
                    padding: const EdgeInsets.all(16),
                    onTap:
                        () => setState(
                          () => _complianceConfirmed = !_complianceConfirmed,
                        ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Asli 100% & Halal Compliance",
                                style: AsliTextStyles.cardTitleCompact(),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _isLocked
                                    ? "Confirmed under Oman Food Safety Code & Asli 100% quality standards."
                                    : "I confirm under Oman Food Safety Code & Asli 100% quality standards.",
                                style: AsliTextStyles.subtitle(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Container(
                          width: 24,
                          height: 24,
                          margin: const EdgeInsets.only(top: 2),
                          decoration: BoxDecoration(
                            color:
                                _complianceConfirmed
                                    ? AsliStitch.primary
                                    : AsliStitch.surfaceDim,
                            borderRadius: BorderRadius.circular(6),
                            border:
                                _complianceConfirmed
                                    ? null
                                    : Border.all(color: AsliStitch.border),
                          ),
                          child:
                              _complianceConfirmed
                                  ? const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                  : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  AsliCard(
                    borderColor: AsliStitch.border,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: SwitchListTile.adaptive(
                      value: _isPublished,
                      activeTrackColor: AsliStitch.primary,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        "Visible to Customers (Publish)",
                        style: AsliTextStyles.cardTitleCompact(),
                      ),
                      subtitle: Text(
                        _isPublished
                            ? "Shown in customer app once approved"
                            : "Hidden from customer app",
                        style: AsliTextStyles.subtitle(),
                      ),
                      onChanged: (v) => setState(() => _isPublished = v),
                    ),
                  ),
                ],
              ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_loading && _error == null)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: AsliStitch.surface,
                border: Border(top: BorderSide(color: AsliStitch.borderSubtle)),
              ),
              child: AsliButton(
                label:
                    _isLocked
                        ? "Save Changes"
                        : (_isEdit
                            ? "Update & Resubmit Product"
                            : "Submit Product for Verification"),
                icon: _isLocked ? Icons.save_outlined : Icons.verified_outlined,
                busy: _saving,
                onPressed: _save,
              ),
            ),
          const AsliBottomNav(currentIndex: 1),
        ],
      ),
    );
  }

  Widget _lockedBanner() => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AsliStitch.success.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AsliStitch.success.withValues(alpha: 0.30)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          margin: const EdgeInsets.only(top: 1),
          decoration: const BoxDecoration(
            color: AsliStitch.success,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.verified_rounded,
            color: Colors.white,
            size: 18,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Approved on Dokan",
                style: AsliTextStyles.cardTitleCompact(),
              ),
              const SizedBox(height: 2),
              Text(
                "All product details, stock & storefront visibility can be edited below.",
                style: AsliTextStyles.subtitle(),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _quickManageBar() {
    final p = _loadedProduct!;
    final visible = !p.isHiddenBySeller;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AsliStitch.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AsliStitch.border),
        boxShadow: [
          BoxShadow(
            color: AsliStitch.textPrimary.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "Storefront",
                          style: AsliTextStyles.sectionTitle(),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color:
                                visible
                                    ? AsliStitch.success.withValues(alpha: 0.14)
                                    : AsliStitch.surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            visible ? "Visible" : "Hidden",
                            style: AsliTextStyles.badge(
                              color:
                                  visible
                                      ? AsliStitch.success
                                      : AsliStitch.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      p.isOutOfStock
                          ? "Out of Stock · Min order ${asliFmtQty(p.minOrderQty)} ${p.unitLabel}"
                          : "Stock: ${p.formattedStock} · Min order ${asliFmtQty(p.minOrderQty)} ${p.unitLabel}",
                      style: AsliTextStyles.subtitle(
                        weight: AsliFontWeight.semiBold,
                        color:
                            p.isOutOfStock
                                ? AsliStitch.error
                                : AsliStitch.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: visible,
                activeTrackColor: AsliStitch.primary,
                onChanged:
                    _togglingVisibility ? null : _toggleProductVisibility,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AsliStitch.borderSubtle)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    "Need to update available quantity?",
                    style: AsliTextStyles.subtitle(),
                  ),
                ),
                InkWell(
                  onTap: _updatingStock ? null : _openQuickStockSheet,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AsliStitch.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 17,
                          color: AsliStitch.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _updatingStock ? "..." : "Restock",
                          style: AsliTextStyles.subtitle(
                            weight: AsliFontWeight.bold,
                            color: AsliStitch.primary,
                          ),
                        ),
                      ],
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

  Future<void> _toggleProductVisibility(bool nextVisible) async {
    final p = _loadedProduct;
    if (p == null || _togglingVisibility) return;
    setState(() => _togglingVisibility = true);
    try {
      final res = await _repo.updateProductVisibility(
        p.id,
        isPublished: nextVisible,
      );
      if (!mounted) return;
      setState(() {
        _loadedProduct = res.product;
        _isPublished = !res.product.isHiddenBySeller;
      });
      asliToast(res.message);
    } catch (e) {
      asliToastError(e);
    } finally {
      if (mounted) setState(() => _togglingVisibility = false);
    }
  }

  Future<void> _openQuickStockSheet() async {
    final p = _loadedProduct;
    if (p == null) return;
    final stockCtrl = TextEditingController(text: _stockQty.text);
    final minCtrl = TextEditingController(text: _minOrderQty.text);
    final stepCtrl = TextEditingController(text: _qtyStep.text);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: AsliStitch.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (ctx) => SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  asliModalHeader(
                    ctx,
                    icon: Icons.inventory_2_outlined,
                    title: "Update Stock (${p.unitLabel})",
                    subtitle: "Update available inventory and order rules",
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: stockCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: asliInput(
                            "Available Stock (${p.unitLabel}) *",
                            hint: "10",
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: minCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: asliInput(
                                  "Min Order Qty",
                                  hint: "0.5",
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: stepCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: asliInput("Qty Step", hint: "0.5"),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        AsliButton(
                          label: "Save Stock",
                          icon: Icons.check_circle_outline_rounded,
                          onPressed: () {
                            final s = double.tryParse(stockCtrl.text.trim());
                            final m = double.tryParse(minCtrl.text.trim());
                            final st = double.tryParse(stepCtrl.text.trim());
                            if (s == null || s < 0) {
                              asliToast("Enter a valid stock quantity.");
                              return;
                            }
                            if (m == null || m <= 0 || st == null || st <= 0) {
                              asliToast(
                                "Min order qty and step must be greater than 0.",
                              );
                              return;
                            }
                            Navigator.pop(ctx, true);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
    if (saved == true) {
      setState(() => _updatingStock = true);
      try {
        final s = double.parse(stockCtrl.text.trim());
        final m = double.parse(minCtrl.text.trim());
        final st = double.parse(stepCtrl.text.trim());
        final res = await _repo.updateProductStock(
          p.id,
          stockQty: s,
          minOrderQty: m,
          qtyStep: st,
        );
        if (!mounted) return;
        setState(() {
          _loadedProduct = res.product;
          _stockQty.text = asliFmtQty(res.product.stockQty);
          _minOrderQty.text = asliFmtQty(res.product.minOrderQty);
          _qtyStep.text = asliFmtQty(res.product.qtyStep);
        });
        asliToast(res.message);
      } catch (e) {
        asliToastError(e);
      } finally {
        if (mounted) setState(() => _updatingStock = false);
      }
    }
    stockCtrl.dispose();
    minCtrl.dispose();
    stepCtrl.dispose();
  }

  Widget _adminFeedbackBanner(String note) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFEF2F2),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AsliStitch.error.withValues(alpha: 0.25)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          color: AsliStitch.error,
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            "Admin Feedback: $note",
            style: AppTheme.body(
              size: 13,
              weight: FontWeight.w600,
              color: AsliStitch.error,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _compactCoverCard() {
    final hasCover =
        _coverLocalPath != null || (_coverUrl != null && _coverUrl!.isNotEmpty);
    return AsliCard(
      onTap: _pickAndUploadCover,
      borderColor: AsliStitch.border,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AsliStitch.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AsliStitch.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child:
                _coverLocalPath != null
                    ? Image.file(File(_coverLocalPath!), fit: BoxFit.cover)
                    : (_coverUrl != null && _coverUrl!.isNotEmpty)
                    ? Image.network(_coverUrl!, fit: BoxFit.cover)
                    : const Icon(
                      Icons.add_a_photo_outlined,
                      color: AsliStitch.primary,
                      size: 24,
                    ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        hasCover
                            ? "Harvest Cover Photo"
                            : "Add Harvest Photo *",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AsliTextStyles.cardTitleCompact(),
                      ),
                    ),
                    if (_batchId.text.trim().isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AsliStitch.accent.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _batchId.text.trim(),
                          style: AsliTextStyles.micro(
                            color: AsliStitch.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                if (_coverUploading)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Uploading ${(_coverProgress * 100).round()}%...",
                        style: AsliTextStyles.badge(),
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _coverProgress,
                          minHeight: 4,
                          backgroundColor: AsliStitch.surfaceContainer,
                          color: AsliStitch.primary,
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      if (hasCover) ...[
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AsliStitch.success,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Expanded(
                        child: Text(
                          hasCover
                              ? "Ready · Tap to change photo"
                              : "Tap to capture or pick product photo",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AsliTextStyles.subtitle(),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AsliStitch.textMuted,
          ),
        ],
      ),
    );
  }

  Widget _fullConfigTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => AsliCard(
    onTap: onTap,
    borderColor: AsliStitch.border,
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AsliStitch.accent.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: AsliStitch.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AsliTextStyles.cardTitleCompact(),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AsliTextStyles.subtitle(),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        const Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: AsliStitch.textMuted,
        ),
      ],
    ),
  );

  Widget _configTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => AsliCard(
    onTap: onTap,
    borderColor: AsliStitch.border,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AsliStitch.accent.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: AsliStitch.primary),
            ),
            const Spacer(),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AsliStitch.textMuted,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AsliTextStyles.cardTitleCompact(),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AsliTextStyles.subtitle(),
        ),
      ],
    ),
  );

  Widget _compactStepTile(int idx, _StepDraft st) {
    final ready = st.hasUploaded;
    final rawTitle = st.title.text.trim();
    final stepTitle =
        rawTitle.isEmpty
            ? "Step ${idx + 1} · Process Step"
            : (rawTitle.toLowerCase().startsWith("step ")
                ? rawTitle
                : "Step ${idx + 1} · $rawTitle");
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AsliCard(
        onTap: () => _openStepVideoSheet(idx, st),
        padding: const EdgeInsets.all(14),
        borderColor:
            ready
                ? AsliStitch.success.withValues(alpha: 0.40)
                : AsliStitch.border,
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:
                        ready
                            ? AsliStitch.success.withValues(alpha: 0.15)
                            : AsliStitch.accent.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child:
                      ready
                          ? const Icon(
                            Icons.check_circle_rounded,
                            size: 20,
                            color: AsliStitch.success,
                          )
                          : Text(
                            "${idx + 1}",
                            style: AsliTextStyles.body(
                              size: AsliFontSize.bodyStrong,
                              weight: AsliFontWeight.extraBold,
                              color: AsliStitch.primary,
                            ),
                          ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stepTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AsliTextStyles.cardTitleCompact(),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        st.uploading
                            ? "Uploading chunk ${st.uploadedChunks}/${st.totalChunks} (${(st.uploadProgress * 100).round()}%)"
                            : ready
                            ? "${(st.mediaType ?? 'VIDEO').toUpperCase()} Ready · Tap to review/edit"
                            : "Tap camera to record live video",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AsliTextStyles.subtitle(),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: ready ? "Watch Video" : "Record Live Video",
                  icon: Icon(
                    ready
                        ? Icons.play_circle_outline_rounded
                        : Icons.videocam_outlined,
                    color: ready ? AsliStitch.success : AsliStitch.primary,
                    size: 22,
                  ),
                  onPressed: () {
                    if (ready &&
                        st.mediaUrl != null &&
                        st.mediaUrl!.isNotEmpty) {
                      _openMediaPreview(st.mediaUrl!);
                    } else {
                      _pickAndUploadStepMedia(st, isVideo: true);
                    }
                  },
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AsliStitch.textMuted,
                ),
              ],
            ),
            if (st.uploading) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: st.uploadProgress,
                  minHeight: 4,
                  backgroundColor: AsliStitch.surfaceContainer,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AsliStitch.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _categoryIcon(AsliCategoryOption cat) {
    final key = cat.name.toLowerCase();
    if (key.contains("meat") ||
        key.contains("lamb") ||
        key.contains("goat") ||
        key.contains("beef") ||
        key.contains("camel")) {
      return Icons.set_meal_outlined;
    }
    if (key.contains("honey")) return Icons.hive_outlined;
    if (key.contains("date")) return Icons.park_outlined;
    if (key.contains("dairy") ||
        key.contains("milk") ||
        key.contains("ghee") ||
        key.contains("cheese")) {
      return Icons.water_drop_outlined;
    }
    if (key.contains("fish") || key.contains("sea")) {
      return Icons.phishing_outlined;
    }
    if (key.contains("egg") || key.contains("poultry")) {
      return Icons.egg_outlined;
    }
    if (key.contains("fruit") || key.contains("veg") || key.contains("grain")) {
      return Icons.eco_outlined;
    }
    return Icons.category_outlined;
  }

  Future<void> _openIdentitySheet() {
    final cats = _config?.categories ?? const <AsliCategoryOption>[];
    return _openEditorSheet(
      icon: Icons.category_outlined,
      title: "Identity & Category",
      subtitle: "Choose category and bilingual name",
      confirmLabel: "Save Identity",
      validate: () {
        if (_categoryId == null) return "Select a category.";
        if (_name.text.trim().isEmpty) return "Product title is required.";
        return null;
      },
      content:
          (setM) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cats.isNotEmpty) ...[
                Row(
                  children: [
                    Text(
                      "Select Category *",
                      style: AppTheme.body(
                        size: 13,
                        weight: FontWeight.w700,
                        color: AsliStitch.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AsliStitch.accent.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        "${cats.length} available",
                        style: AppTheme.body(
                          size: 10.5,
                          weight: FontWeight.w700,
                          color: AsliStitch.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.88,
                  ),
                  itemCount: cats.length,
                  itemBuilder: (_, i) {
                    final c = cats[i];
                    final sel = _categoryId == c.id;
                    return InkWell(
                      onTap: () {
                        _selectCategory(c, forceApplyTemplates: !_isEdit);
                        setM(() {});
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color:
                              sel ? AsliStitch.primary : AsliStitch.surfaceDim,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: sel ? AsliStitch.primary : AsliStitch.border,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _categoryIcon(c),
                              size: 20,
                              color: sel ? Colors.white : AsliStitch.primary,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              c.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                size: 10.5,
                                weight: FontWeight.w700,
                                color:
                                    sel ? Colors.white : AsliStitch.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
              ],
              TextField(
                controller: _name,
                decoration: asliInput(
                  "Product Title (English) *",
                  hint: "e.g. Sidr Honey",
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameAr,
                textAlign: TextAlign.right,
                decoration: asliInput(
                  "اسم المنتج (بالعربية)",
                  hint: "عسل سدر عماني أصلي",
                ),
              ),
            ],
          ),
    );
  }

  void _applyUnitPreset(String unit) {
    final presets = _config?.unitStepPresets ?? const <AsliUnitStepPreset>[];
    for (final pr in presets) {
      if (pr.unit == unit) {
        _minOrderQty.text = asliFmtQty(pr.minOrderQty);
        _qtyStep.text = asliFmtQty(pr.qtyStep);
        return;
      }
    }
    if (unit == "/kg" || unit == "/liter") {
      _minOrderQty.text = "0.5";
      _qtyStep.text = "0.5";
    } else {
      _minOrderQty.text = "1";
      _qtyStep.text = "1";
    }
  }

  Future<void> _openPricingSheet() => _openEditorSheet(
    icon: Icons.payments_outlined,
    title: "Price, Stock & Order Steps",
    subtitle: "Set pricing, inventory & order rules",
    confirmLabel: "Save Pricing & Stock",
    validate: () {
      if (_price.text.trim().isEmpty) return "Price (OMR) is required.";
      if (_batchId.text.trim().isEmpty) return "Product SKU is required.";
      if (_weight.text.trim().isEmpty) return "Weight is required.";
      final stock = double.tryParse(_stockQty.text.trim());
      if (stock == null || stock < 0) {
        return "Valid stock quantity is required.";
      }
      final minQ = double.tryParse(_minOrderQty.text.trim());
      final stepQ = double.tryParse(_qtyStep.text.trim());
      if (minQ == null || minQ <= 0 || stepQ == null || stepQ <= 0) {
        return "Min order qty and step must be greater than 0.";
      }
      return null;
    },
    content: (setM) {
      final availableUnits =
          {..._units, ...?_config?.unitStepPresets.map((e) => e.unit)}.toList();
      final currentUnit =
          availableUnits.contains(_unit.text.trim())
              ? _unit.text.trim()
              : (availableUnits.isNotEmpty ? availableUnits.first : "/kg");
      final quickUnits = [
        if (availableUnits.contains("/kg")) "/kg",
        if (availableUnits.contains("/pack")) "/pack",
        if (availableUnits.contains("/liter")) "/liter",
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Group 1: Unit Price + Unit Segmented Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AsliStitch.surfaceDim,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AsliStitch.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "UNIT PRICE & UNIT *",
                  style: AppTheme.body(
                    size: 11,
                    weight: FontWeight.w800,
                    color: AsliStitch.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: TextField(
                        controller: _price,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: asliInput(
                          "Price (OMR) *",
                          hint: "8.500",
                          prefixIcon: Padding(
                            padding: const EdgeInsets.only(
                              left: 12,
                              right: 6,
                              top: 14,
                              bottom: 14,
                            ),
                            child: Text(
                              "OMR",
                              style: AppTheme.body(
                                size: 12,
                                weight: FontWeight.w800,
                                color: AsliStitch.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 5,
                      child: DropdownButtonFormField<String>(
                        initialValue: currentUnit,
                        decoration: asliInput("Unit"),
                        items:
                            availableUnits
                                .map(
                                  (u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(u),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setM(() {
                              _unit.text = v;
                              _applyUnitPreset(v);
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (quickUnits.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children:
                        quickUnits.map((u) {
                          final sel = currentUnit == u;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: u == quickUnits.last ? 0 : 6,
                              ),
                              child: InkWell(
                                onTap:
                                    () => setM(() {
                                      _unit.text = u;
                                      _applyUnitPreset(u);
                                    }),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color:
                                        sel
                                            ? AsliStitch.primary
                                            : AsliStitch.surface,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color:
                                          sel
                                              ? AsliStitch.primary
                                              : AsliStitch.border,
                                    ),
                                  ),
                                  child: Text(
                                    u,
                                    style: AppTheme.body(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color:
                                          sel
                                              ? Colors.white
                                              : AsliStitch.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            "INVENTORY",
            style: AppTheme.body(
              size: 11,
              weight: FontWeight.w800,
              color: AsliStitch.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _stockQty,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: asliInput("Available Stock *", hint: "10"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _lowStockThreshold,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: asliInput("Low Stock Alert", hint: "1"),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text("ORDER RULES & PACK", style: AsliTextStyles.micro()),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minOrderQty,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: asliInput("Min Order Qty *", hint: "0.5"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _qtyStep,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: asliInput("Order Step *", hint: "0.5"),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _batchId,
                  decoration: asliInput("Product SKU *", hint: "P-2026-105"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _weight,
                  decoration: asliInput("Weight / Pack *", hint: "1 kg jar"),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _maxOrderQty,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: asliInput("Max Order Qty (optional)", hint: "No limit"),
          ),
        ],
      );
    },
  );

  Future<void> _openOriginSheet() => _openEditorSheet(
    icon: Icons.location_on_outlined,
    title: "Farm Origin",
    subtitle: "Set harvest region & exact wilayat",
    confirmLabel: "Save Farm Origin",
    validate:
        () =>
            _location.text.trim().isEmpty ? "Farm location is required." : null,
    content:
        (setM) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "POPULAR HARVEST REGIONS",
              style: AppTheme.body(
                size: 11,
                weight: FontWeight.w800,
                color: AsliStitch.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  _originPresets.map((loc) {
                    final sel = _location.text.trim() == loc;
                    return InkWell(
                      onTap: () => setM(() => _location.text = loc),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color:
                              sel ? AsliStitch.primary : AsliStitch.surfaceDim,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: sel ? AsliStitch.primary : AsliStitch.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (sel) ...[
                              const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                            ],
                            Text(
                              loc,
                              style: AppTheme.body(
                                size: 12.5,
                                weight: FontWeight.w700,
                                color:
                                    sel ? Colors.white : AsliStitch.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _location,
              decoration: asliInput(
                "Exact Farm Origin / Wilayat *",
                hint: "Nizwa, Al Dakhiliyah",
                prefixIcon: const Icon(
                  Icons.my_location_outlined,
                  size: 19,
                  color: AsliStitch.primary,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Displayed on the buyer's product traceability badge.",
              style: AppTheme.body(size: 11.5, color: AsliStitch.textMuted),
            ),
          ],
        ),
  );

  void _appendPurityTag(String tag, StateSetter setM) {
    final cur = _purityNotes.text.trim();
    if (cur.toLowerCase().contains(tag.toLowerCase())) return;
    setM(() {
      _purityNotes.text = cur.isEmpty ? tag : "$cur · $tag";
    });
  }

  Future<void> _openStorageSheet() => _openEditorSheet(
    icon: Icons.thermostat_outlined,
    title: "Storage & Purity Notes",
    subtitle: "Cold-chain mode & quality notes",
    confirmLabel: "Save Storage & Notes",
    content:
        (setM) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "STORAGE MODE",
              style: AppTheme.body(
                size: 11,
                weight: FontWeight.w800,
                color: AsliStitch.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children:
                  _tempOptions.map((opt) {
                    final sel = _temperature.text.trim() == opt.key;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: InkWell(
                          onTap: () => setM(() => _temperature.text = opt.key),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 6,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  sel
                                      ? AsliStitch.primary
                                      : AsliStitch.surfaceDim,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color:
                                    sel ? AsliStitch.accent : AsliStitch.border,
                                width: sel ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  opt.icon,
                                  size: 22,
                                  color:
                                      sel ? Colors.white : AsliStitch.primary,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  opt.title,
                                  style: AppTheme.body(
                                    size: 12,
                                    weight: FontWeight.w800,
                                    color:
                                        sel
                                            ? Colors.white
                                            : AsliStitch.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  opt.sub,
                                  textAlign: TextAlign.center,
                                  style: AppTheme.body(
                                    size: 10,
                                    color:
                                        sel
                                            ? Colors.white.withValues(
                                              alpha: 0.78,
                                            )
                                            : AsliStitch.textMuted,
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
            const SizedBox(height: 14),
            TextField(
              controller: _temperature,
              decoration: asliInput("Temperature Label"),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _purityNotes,
              maxLines: 3,
              decoration: asliInput(
                "Purity & Handling Notes",
                hint: "100% raw harvest, vet & municipality certified.",
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  ["Raw & Unfiltered", "Lab Tested", "No Preservatives"].map((
                    tag,
                  ) {
                    return InkWell(
                      onTap: () => _appendPurityTag(tag, setM),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AsliStitch.surfaceDim,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AsliStitch.border),
                        ),
                        child: Text(
                          "+ $tag",
                          style: AsliTextStyles.micro(
                            color: AsliStitch.primary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ],
        ),
  );

  Widget _datePickerCard({
    required IconData icon,
    required String label,
    required TextEditingController ctrl,
    required VoidCallback onTap,
    Widget? badge,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AsliStitch.surfaceDim,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AsliStitch.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AsliStitch.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AsliStitch.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTheme.body(
                    size: 11,
                    weight: FontWeight.w700,
                    color: AsliStitch.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  ctrl.text.trim().isEmpty
                      ? "Tap to choose date"
                      : ctrl.text.trim(),
                  style: AppTheme.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AsliStitch.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (badge != null) ...[badge, const SizedBox(width: 8)],
          const Icon(
            Icons.calendar_today_outlined,
            size: 17,
            color: AsliStitch.primary,
          ),
        ],
      ),
    ),
  );

  Future<void> _openDatesSheet() => _openEditorSheet(
    icon: Icons.calendar_month_outlined,
    title: "Harvest, Packed & Expiry",
    subtitle: "Freshness timeline & shelf-life window",
    confirmLabel: "Save Dates",
    content: (setM) {
      final packedDt =
          DateFormat("dd MMM yyyy").tryParse(_packedDate.text.trim()) ??
          DateTime.now();
      final expiryDt = DateFormat(
        "dd MMM yyyy",
      ).tryParse(_expiryDate.text.trim());
      final diffDays = expiryDt?.difference(packedDt).inDays;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _datePickerCard(
            icon: Icons.agriculture_outlined,
            label: "HARVEST DATE",
            ctrl: _harvestDate,
            onTap: () => _pickDate(_harvestDate, modalSetState: setM),
          ),
          const SizedBox(height: 10),
          _datePickerCard(
            icon: Icons.inventory_2_outlined,
            label: "PACKED DATE",
            ctrl: _packedDate,
            onTap: () => _pickDate(_packedDate, modalSetState: setM),
          ),
          const SizedBox(height: 10),
          _datePickerCard(
            icon: Icons.event_available_outlined,
            label: "BEST BEFORE / EXPIRY",
            ctrl: _expiryDate,
            onTap: () => _pickDate(_expiryDate, modalSetState: setM),
            badge:
                diffDays != null && diffDays >= 0
                    ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AsliStitch.accent.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        "+${diffDays}d",
                        style: AppTheme.body(
                          size: 10.5,
                          weight: FontWeight.w800,
                          color: AsliStitch.primary,
                        ),
                      ),
                    )
                    : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text("Quick shelf life:", style: AsliTextStyles.micro()),
              const SizedBox(width: 8),
              ...[3, 5, 7, 30].map(
                (days) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap:
                        () => setM(() {
                          _expiryDate.text = DateFormat(
                            "dd MMM yyyy",
                          ).format(packedDt.add(Duration(days: days)));
                        }),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color:
                            diffDays == days
                                ? AsliStitch.primary
                                : AsliStitch.surfaceDim,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color:
                              diffDays == days
                                  ? AsliStitch.primary
                                  : AsliStitch.border,
                        ),
                      ),
                      child: Text(
                        "+${days}d",
                        style: AsliTextStyles.micro(
                          color:
                              diffDays == days
                                  ? Colors.white
                                  : AsliStitch.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );

  Future<void> _openStepVideoSheet(int idx, _StepDraft st) {
    final stages = _config?.processStages ?? const <AsliProcessStage>[];
    return _openEditorSheet(
      icon: Icons.videocam_outlined,
      title: "Step ${idx + 1} · Video & Specs",
      subtitle: "Live video proof & cold-chain stage details",
      confirmLabel: "Save Step ${idx + 1}",
      validate:
          () => st.title.text.trim().isEmpty ? "Step title is required." : null,
      content: (setM) {
        final ready = st.hasUploaded;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ready ? const Color(0xFFECFDF5) : AsliStitch.surfaceDim,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color:
                      ready
                          ? AsliStitch.success.withValues(alpha: 0.35)
                          : AsliStitch.border,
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
                          color:
                              ready
                                  ? AsliStitch.success.withValues(alpha: 0.14)
                                  : AsliStitch.surfaceContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          ready
                              ? Icons.check_circle_rounded
                              : Icons.videocam_rounded,
                          size: 20,
                          color:
                              ready ? AsliStitch.success : AsliStitch.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              st.uploading
                                  ? "Uploading chunk ${st.uploadedChunks}/${st.totalChunks} (${(st.uploadProgress * 100).round()}%)"
                                  : ready
                                  ? "Uploaded ${(st.mediaType ?? 'VIDEO').toUpperCase()}"
                                  : "Live Process Video",
                              style: AppTheme.body(
                                size: 13.5,
                                weight: FontWeight.w800,
                                color:
                                    ready
                                        ? AsliStitch.success
                                        : AsliStitch.textPrimary,
                              ),
                            ),
                            Text(
                              ready
                                  ? "ID: ${st.existingUploadId ?? 'saved'}"
                                  : "Camera recording only · max 60s",
                              style: AppTheme.body(
                                size: 11.5,
                                color: AsliStitch.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AsliStitch.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AsliStitch.border),
                        ),
                        child: Text(
                          ready ? "Ready" : "0 / 60s",
                          style: AppTheme.body(
                            size: 10.5,
                            weight: FontWeight.w800,
                            color:
                                ready ? AsliStitch.success : AsliStitch.primary,
                          ),
                        ),
                      ),
                      if (st.mediaUrl != null && st.mediaUrl!.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        TextButton(
                          onPressed: () => _openMediaPreview(st.mediaUrl!),
                          child: Text(
                            "Watch",
                            style: AppTheme.body(
                              size: 12.5,
                              weight: FontWeight.w800,
                              color: AsliStitch.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (st.uploading) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: st.uploadProgress,
                        minHeight: 5,
                        backgroundColor: AsliStitch.surfaceContainer,
                        color: AsliStitch.primary,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AsliStitch.primary,
                          backgroundColor: AsliStitch.surface,
                          side: const BorderSide(color: AsliStitch.border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed:
                            () => _pickAndUploadStepMedia(
                              st,
                              isVideo: true,
                              modalSetState: setM,
                            ),
                        icon: const Icon(Icons.videocam_outlined, size: 19),
                        label: Text(
                          ready ? "Re-record Live Video" : "Record Live Video",
                          style: AsliTextStyles.subtitle(
                            weight: AsliFontWeight.bold,
                            color: AsliStitch.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (stages.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue:
                    stages.any((s) => s.key == st.stage)
                        ? st.stage
                        : stages.first.key,
                decoration: asliInput("Process Stage"),
                items:
                    stages
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.key,
                            child: Text(
                              s.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                onChanged: (v) {
                  if (v != null) setM(() => st.stage = v);
                },
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: st.title,
              decoration: asliInput("Step Title *"),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: st.actor,
                    decoration: asliInput("Performed By"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: st.location,
                    decoration: asliInput("Step Location"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: st.stepTemp,
                    decoration: asliInput(
                      "Step Temp",
                      hint: "6°C Water",
                      prefixIcon: const Icon(
                        Icons.thermostat_outlined,
                        size: 18,
                        color: AsliStitch.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: st.washCycles,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: asliInput(
                      "Wash Cycles",
                      hint: "3",
                      prefixIcon: const Icon(
                        Icons.water_drop_outlined,
                        size: 18,
                        color: AsliStitch.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: st.description,
              maxLines: 2,
              decoration: asliInput("Notes / Description"),
            ),
            const SizedBox(height: 14),
            AsliButton(
              label: "Remove This Step",
              icon: Icons.delete_outline_rounded,
              color: AsliStitch.primary,
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  final r = _steps.removeAt(idx);
                  r.dispose();
                });
              },
            ),
          ],
        );
      },
    );
  }

  void _openMediaPreview(String url) {
    final controller =
        WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..loadRequest(Uri.parse(url));
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => Scaffold(
              backgroundColor: AsliStitch.surfaceContainer,
              appBar: asliAppBar(
                context,
                "Process Video Evidence",
                subtitle: "Verified step recording",
              ),
              body: WebViewWidget(controller: controller),
              bottomNavigationBar: const AsliBottomNav(currentIndex: 1),
            ),
      ),
    );
  }
}
