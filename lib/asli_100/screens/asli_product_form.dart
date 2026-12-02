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
        _weight.text = "1 kg";
        _location.text =
            farmLoc.isNotEmpty ? farmLoc : _originPresets.first;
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

  String _defaultStage() => _config?.processStages.isNotEmpty == true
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
    if (_isLocked) return;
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
    StateSetter? modalSetState,
  }) async {
    if (_isLocked || step.uploading) return;
    final limits = _config?.uploadLimits ?? const AsliUploadLimits();
    final path = isVideo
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
          "${isVideo ? 'Process video' : 'Photo evidence'} uploaded cleanly.");
    } catch (e) {
      refreshBoth(() => step.uploading = false);
      asliToastError(e);
    }
  }

  Future<void> _save() async {
    if (_isLocked || _saving) return;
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

      final res = _isEdit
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
    if (_isLocked) return;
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              16 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: MyTheme.hairline,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: AppTheme.display(size: 18, color: MyTheme.ink),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded,
                            color: MyTheme.medium_grey),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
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
                  const SizedBox(height: 16),
                  AsliButton(
                    label: _isLocked ? "Close" : "Done",
                    onPressed: () {
                      if (!_isLocked) {
                        final err = validate?.call();
                        if (err != null) {
                          setModalState(() => sheetError = err);
                          return;
                        }
                      }
                      Navigator.pop(ctx);
                      if (mounted) setState(() {});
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
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: asliAppBar(
        context,
        _isEdit ? "Product Details" : "New Product",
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
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    if (_isLocked) _lockedBanner(),
                    if (_loadedProduct != null) _quickManageBar(),
                    if (_loadedProduct?.adminNotes != null &&
                        _loadedProduct!.adminNotes!.isNotEmpty)
                      _adminFeedbackBanner(_loadedProduct!.adminNotes!),

                    // Compact Cover Photo + Batch Summary Strip
                    _compactCoverCard(),
                    const SizedBox(height: 14),

                    // Compact 2-Column Small Tile Grid (exact HmProfile screenshot style)
                    Row(
                      children: [
                        Expanded(
                          child: _configTile(
                            icon: Icons.eco_outlined,
                            title: "Identity",
                            subtitle: _name.text.trim().isNotEmpty
                                ? "${_categoryLabel()} · ${_name.text.trim()}"
                                : "${_categoryLabel()} · Set title",
                            onTap: _openIdentitySheet,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _configTile(
                            icon: Icons.payments_outlined,
                            title: "Price & Stock",
                            subtitle:
                                "${_price.text.trim().isEmpty ? '0.000' : _price.text.trim()} OMR ${_unit.text.trim()} · Stock: ${_stockQty.text.trim()} (Min ${_minOrderQty.text.trim()})",
                            onTap: _openPricingSheet,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _configTile(
                            icon: Icons.location_on_outlined,
                            title: "Farm Origin",
                            subtitle: _location.text.trim().isEmpty
                                ? "Set Wilayat"
                                : _location.text.trim(),
                            onTap: _openOriginSheet,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _configTile(
                            icon: Icons.thermostat_outlined,
                            title: "Storage & Temp",
                            subtitle: _temperature.text.trim(),
                            onTap: _openStorageSheet,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _fullConfigTile(
                      icon: Icons.calendar_today_outlined,
                      title: "Dates & Expiry",
                      subtitle:
                          "Harvest: ${_harvestDate.text.trim()} → Best Before: ${_expiryDate.text.trim()}",
                      onTap: _openDatesSheet,
                    ),
                    const SizedBox(height: 18),

                    // Compact Process Video Proof Header + Steps + Big '+' Add Card
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _steps.isEmpty
                                ? "Process Video Proof"
                                : "Process Video Proof (${_steps.where((s) => s.hasUploaded).length}/${_steps.length} Ready)",
                            style: AppTheme.body(
                              size: 15,
                              weight: FontWeight.w700,
                              color: MyTheme.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(
                      _steps.length,
                      (i) => _compactStepTile(i, _steps[i]),
                    ),
                    if (!_isLocked)
                      Material(
                        color: MyTheme.white,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: _addAndOpenStep,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                vertical: 18, horizontal: 16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: MyTheme.navy.withValues(alpha: 0.25),
                                width: 1.2,
                              ),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFE1E2EC),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.add_rounded,
                                    size: 30,
                                    color: Color(0xFF0F264E),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "Add Process Video Step",
                                  style: AppTheme.body(
                                    size: 14,
                                    weight: FontWeight.w700,
                                    color: MyTheme.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Material(
                      color: MyTheme.white,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                const Color(0xFFC5C6D0).withValues(alpha: 0.45),
                          ),
                        ),
                        child: CheckboxListTile(
                          value: _complianceConfirmed,
                          activeColor: MyTheme.navy,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            "I confirm Asli 100% & halal compliance",
                            style: AppTheme.body(
                              size: 13.5,
                              weight: FontWeight.w700,
                              color: MyTheme.ink,
                            ),
                          ),
                          subtitle: Text(
                            "Under Oman Food Safety Code & Asli 100% quality standards.",
                            style: AppTheme.body(
                              size: 12,
                              color: const Color(0xFF44474E),
                            ),
                          ),
                          onChanged: _isLocked
                              ? null
                              : (v) => setState(
                                  () => _complianceConfirmed = v ?? false),
                        ),
                      ),
                    ),
                    if (!_isLocked) ...[
                      const SizedBox(height: 10),
                      Material(
                        color: MyTheme.white,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFC5C6D0)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: SwitchListTile.adaptive(
                            value: _isPublished,
                            activeTrackColor: MyTheme.navy,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              "Visible to Customers (Publish)",
                              style: AppTheme.body(
                                size: 13.5,
                                weight: FontWeight.w700,
                                color: MyTheme.ink,
                              ),
                            ),
                            subtitle: Text(
                              _isPublished
                                  ? "Shown in customer app once approved"
                                  : "Hidden from customer app",
                              style: AppTheme.body(
                                size: 12,
                                color: const Color(0xFF44474E),
                              ),
                            ),
                            onChanged: (v) =>
                                setState(() => _isPublished = v),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
      bottomNavigationBar: (_loading || _error != null || _isLocked)
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: MyTheme.hairline)),
                ),
                child: AsliButton(
                  label: _isEdit
                      ? "Update & Resubmit Product"
                      : "Submit Product for Verification",
                  busy: _saving,
                  onPressed: _save,
                ),
              ),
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
                "Approved on Dokan. Video proof is locked, but stock & visibility remain editable.",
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

  Widget _quickManageBar() {
    final p = _loadedProduct!;
    final visible = !p.isHiddenBySeller;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MyTheme.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  visible ? "Storefront: Visible" : "Storefront: Hidden",
                  style: AppTheme.body(
                    size: 13,
                    weight: FontWeight.w700,
                    color: visible ? MyTheme.green : MyTheme.medium_grey,
                  ),
                ),
                Text(
                  p.isOutOfStock
                      ? "Out of Stock"
                      : "Stock: ${p.formattedStock} · Min ${asliFmtQty(p.minOrderQty)}",
                  style: AppTheme.body(
                    size: 12,
                    color: p.isOutOfStock
                        ? MyTheme.red
                        : (p.isLowStock ? MyTheme.amber : MyTheme.dark_grey),
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: _updatingStock ? null : _openQuickStockSheet,
            icon: const Icon(Icons.inventory_2_outlined, size: 16),
            label: Text(_updatingStock ? "..." : "Restock"),
          ),
          const SizedBox(width: 6),
          Switch.adaptive(
            value: visible,
            activeTrackColor: MyTheme.navy,
            onChanged: _togglingVisibility ? null : _toggleProductVisibility,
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
      final res = await _repo.updateProductVisibility(p.id, isPublished: nextVisible);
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
      backgroundColor: MyTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            18, 14, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Update Stock (${p.unitLabel})",
              style: AppTheme.body(size: 16, weight: FontWeight.w700, color: MyTheme.navy),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: stockCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: asliInput("Available Stock (${p.unitLabel}) *", hint: "10"),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: minCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: asliInput("Min Order Qty", hint: "0.5"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: stepCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: asliInput("Qty Step", hint: "0.5"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AsliButton(
              label: "Save Stock",
              onPressed: () {
                final s = double.tryParse(stockCtrl.text.trim());
                final m = double.tryParse(minCtrl.text.trim());
                final st = double.tryParse(stepCtrl.text.trim());
                if (s == null || s < 0) {
                  asliToast("Enter a valid stock quantity.");
                  return;
                }
                if (m == null || m <= 0 || st == null || st <= 0) {
                  asliToast("Min order qty and step must be greater than 0.");
                  return;
                }
                Navigator.pop(ctx, true);
              },
            ),
          ],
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

  Widget _compactCoverCard() {
    final hasCover =
        _coverLocalPath != null || (_coverUrl != null && _coverUrl!.isNotEmpty);
    return Material(
      color: MyTheme.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: _isLocked ? null : _pickAndUploadCover,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFFC5C6D0).withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFFE1E2EC),
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: _coverLocalPath != null
                    ? Image.file(File(_coverLocalPath!), fit: BoxFit.cover)
                    : (_coverUrl != null && _coverUrl!.isNotEmpty)
                        ? Image.network(_coverUrl!, fit: BoxFit.cover)
                        : const Icon(Icons.add_a_photo_outlined,
                            color: Color(0xFF0F264E), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          hasCover ? "Harvest Cover Photo" : "Add Harvest Photo *",
                          style: AppTheme.body(
                            size: 14,
                            weight: FontWeight.w700,
                            color: MyTheme.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (_batchId.text.trim().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: MyTheme.blue_tint,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _batchId.text.trim(),
                              style: AppTheme.body(
                                size: 10.5,
                                weight: FontWeight.w700,
                                color: MyTheme.navy,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    if (_coverUploading)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Uploading ${(_coverProgress * 100).round()}%...",
                            style: AppTheme.body(
                                size: 12, color: MyTheme.royal),
                          ),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: _coverProgress,
                            minHeight: 4,
                            color: MyTheme.navy,
                          ),
                        ],
                      )
                    else
                      Text(
                        hasCover
                            ? "Ready · Tap to change cover photo"
                            : "Tap to capture or pick product photo",
                        style: AppTheme.body(
                          size: 12,
                          color: hasCover
                              ? MyTheme.green
                              : const Color(0xFF44474E),
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 20, color: Color(0xFF75777F)),
            ],
          ),
        ),
      ),
    );
  }

  /// Exact full-width compact tile row matching `HmProfileScreen`.
  Widget _fullConfigTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) =>
      Material(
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
            child: Row(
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
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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

  /// Exact 2-column compact tile design from `HmProfileScreen._configTile`.
  Widget _configTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) =>
      Material(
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
                  style:
                      AppTheme.body(size: 12, color: const Color(0xFF44474E)),
                ),
              ],
            ),
          ),
        ),
      );

  /// Compact collapsed process video tile — tap to open Video/Specs Bottom Sheet, or quick record inline!
  Widget _compactStepTile(int idx, _StepDraft st) {
    final ready = st.hasUploaded;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => _openStepVideoSheet(idx, st),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: ready
                    ? MyTheme.green.withValues(alpha: 0.55)
                    : const Color(0xFFC5C6D0).withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: ready
                            ? const Color(0xFFE2F3EC)
                            : const Color(0xFFE1E2EC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ready
                          ? const Icon(Icons.check_circle_rounded,
                              size: 20, color: MyTheme.green)
                          : Text(
                              "${idx + 1}",
                              style: AppTheme.body(
                                size: 14,
                                weight: FontWeight.w700,
                                color: const Color(0xFF0F264E),
                              ),
                            ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            st.title.text.trim().isNotEmpty
                                ? st.title.text.trim()
                                : "Process Step ${idx + 1}",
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
                            st.uploading
                                ? "Uploading chunk ${st.uploadedChunks}/${st.totalChunks} (${(st.uploadProgress * 100).round()}%)"
                                : ready
                                    ? "${(st.mediaType ?? 'Video').toUpperCase()} Ready · Tap to review/edit"
                                    : "Tap camera to record process video",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              size: 12,
                              color: ready
                                  ? MyTheme.green
                                  : const Color(0xFF44474E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_isLocked)
                      IconButton(
                        tooltip: "Record / Pick Video",
                        icon: Icon(
                          ready
                              ? Icons.play_circle_outline_rounded
                              : Icons.videocam_outlined,
                          color: ready ? MyTheme.green : MyTheme.navy,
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
                      size: 18,
                      color: Color(0xFF75777F),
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
                      backgroundColor: MyTheme.paper,
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(MyTheme.navy),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---- Modal Bottom Sheets for Each Compact Card ----------------------------

  Future<void> _openIdentitySheet() {
    final cats = _config?.categories ?? const <AsliCategoryOption>[];
    return _openEditorSheet(
      title: "Identity & Category",
      validate: () {
        if (_categoryId == null) return "Select a category.";
        if (_name.text.trim().isEmpty) return "Product title is required.";
        return null;
      },
      content: (setM) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cats.isNotEmpty) ...[
            Text(
              "Category",
              style: AppTheme.body(
                  size: 13, weight: FontWeight.w600, color: MyTheme.ink),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cats.map((c) {
                final sel = _categoryId == c.id;
                return ChoiceChip(
                  label: Text(c.name),
                  selected: sel,
                  selectedColor: MyTheme.navy,
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : MyTheme.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: _isLocked
                      ? null
                      : (_) {
                          _selectCategory(c, forceApplyTemplates: !_isEdit);
                          setM(() {});
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
          ],
          TextField(
            controller: _name,
            enabled: !_isLocked,
            decoration: asliInput(
              "Product Title (English) *",
              hint: "e.g. Sidr Honey",
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameAr,
            enabled: !_isLocked,
            textAlign: TextAlign.right,
            decoration: asliInput(
              "اسم المنتج (بالعربية)",
              hint: "عسل سدر عماني عضوي",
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
        title: "Price, Stock & Order Steps",
        validate: () {
          if (_price.text.trim().isEmpty) return "Price (OMR) is required.";
          if (_batchId.text.trim().isEmpty) return "Product SKU is required.";
          if (_weight.text.trim().isEmpty) return "Weight is required.";
          final stock = double.tryParse(_stockQty.text.trim());
          if (stock == null || stock < 0) return "Valid stock quantity is required.";
          final minQ = double.tryParse(_minOrderQty.text.trim());
          final stepQ = double.tryParse(_qtyStep.text.trim());
          if (minQ == null || minQ <= 0 || stepQ == null || stepQ <= 0) {
            return "Min order qty and step must be greater than 0.";
          }
          return null;
        },
        content: (setM) {
          final availableUnits = {
            ..._units,
            ...?_config?.unitStepPresets.map((e) => e.unit),
          }.toList();
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _price,
                      enabled: !_isLocked,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: asliInput("Unit Price (OMR) *", hint: "8.500"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: availableUnits.contains(_unit.text.trim())
                          ? _unit.text.trim()
                          : "/kg",
                      decoration: asliInput("Unit"),
                      items: availableUnits
                          .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                          .toList(),
                      onChanged: _isLocked
                          ? null
                          : (v) {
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
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _stockQty,
                      enabled: !_isLocked,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: asliInput("Available Stock *", hint: "10"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _lowStockThreshold,
                      enabled: !_isLocked,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: asliInput("Low Stock Alert", hint: "1"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _minOrderQty,
                      enabled: !_isLocked,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: asliInput("Min Order Qty *", hint: "0.5"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _qtyStep,
                      enabled: !_isLocked,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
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
                      enabled: !_isLocked,
                      decoration: asliInput("Product SKU *", hint: "P-2026-105"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _weight,
                      enabled: !_isLocked,
                      decoration: asliInput("Weight / Pack *", hint: "1 kg jar"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _maxOrderQty,
                enabled: !_isLocked,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    asliInput("Max Order Qty (optional)", hint: "No limit"),
              ),
            ],
          );
        },
      );

  Future<void> _openOriginSheet() => _openEditorSheet(
        title: "Farm Origin",
        validate: () =>
            _location.text.trim().isEmpty ? "Farm location is required." : null,
        content: (setM) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _originPresets.map((loc) {
                final sel = _location.text.trim() == loc;
                return ChoiceChip(
                  label: Text(loc),
                  selected: sel,
                  selectedColor: MyTheme.navy,
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : MyTheme.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: _isLocked
                      ? null
                      : (_) => setM(() => _location.text = loc),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _location,
              enabled: !_isLocked,
              decoration: asliInput(
                "Exact Farm Origin / Wilayat *",
                hint: "Nizwa, Al Dakhiliyah",
              ),
            ),
          ],
        ),
      );

  Future<void> _openStorageSheet() => _openEditorSheet(
        title: "Storage & Purity Notes",
        content: (setM) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: _tempOptions.map((opt) {
                final sel = _temperature.text.trim() == opt.key;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: InkWell(
                      onTap: _isLocked
                          ? null
                          : () => setM(() => _temperature.text = opt.key),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 4),
                        decoration: BoxDecoration(
                          color: sel ? MyTheme.navy : MyTheme.paper,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: sel ? MyTheme.navy : MyTheme.hairline,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(opt.icon,
                                size: 20,
                                color: sel ? Colors.white : MyTheme.navy),
                            const SizedBox(height: 4),
                            Text(
                              opt.title,
                              style: AppTheme.body(
                                size: 12,
                                weight: FontWeight.w700,
                                color: sel ? Colors.white : MyTheme.ink,
                              ),
                            ),
                            Text(
                              opt.sub,
                              style: AppTheme.body(
                                size: 10,
                                color: sel ? Colors.white70 : MyTheme.dark_grey,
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
            TextField(
              controller: _temperature,
              enabled: !_isLocked,
              decoration: asliInput("Temperature Label"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _purityNotes,
              enabled: !_isLocked,
              maxLines: 3,
              decoration: asliInput(
                "Purity & Handling Notes",
                hint: "100% raw harvest, vet & municipality certified.",
              ),
            ),
          ],
        ),
      );

  Future<void> _openDatesSheet() => _openEditorSheet(
        title: "Harvest, Packed & Expiry",
        content: (setM) => Column(
          children: [
            TextField(
              controller: _harvestDate,
              readOnly: true,
              onTap: () => _pickDate(_harvestDate, modalSetState: setM),
              decoration: asliInput("Harvest Date")
                  .copyWith(suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _packedDate,
              readOnly: true,
              onTap: () => _pickDate(_packedDate, modalSetState: setM),
              decoration: asliInput("Packed Date")
                  .copyWith(suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _expiryDate,
              readOnly: true,
              onTap: () => _pickDate(_expiryDate, modalSetState: setM),
              decoration: asliInput("Best Before / Expiry")
                  .copyWith(suffixIcon: const Icon(Icons.event_busy_outlined, size: 18)),
            ),
          ],
        ),
      );

  Future<void> _openStepVideoSheet(int idx, _StepDraft st) {
    final stages = _config?.processStages ?? const <AsliProcessStage>[];
    return _openEditorSheet(
      title: "Step ${idx + 1} · Video & Specs",
      validate: () =>
          st.title.text.trim().isEmpty ? "Step title is required." : null,
      content: (setM) {
        final ready = st.hasUploaded;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ready ? const Color(0xFFE2F3EC) : MyTheme.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ready ? MyTheme.green : MyTheme.hairline,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        ready
                            ? Icons.check_circle_rounded
                            : Icons.videocam_rounded,
                        color: ready ? MyTheme.green : MyTheme.navy,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          st.uploading
                              ? "Uploading chunk ${st.uploadedChunks}/${st.totalChunks} (${(st.uploadProgress * 100).round()}%)"
                              : ready
                                  ? "Uploaded ${(st.mediaType ?? 'VIDEO').toUpperCase()} (ID: ${st.existingUploadId ?? 'saved'})"
                                  : "Record a live process video (max 60s)",
                          style: AppTheme.body(
                            size: 13,
                            weight: FontWeight.w700,
                            color: ready ? MyTheme.green : MyTheme.ink,
                          ),
                        ),
                      ),
                      if (st.mediaUrl != null && st.mediaUrl!.isNotEmpty)
                        TextButton(
                          onPressed: () => _openMediaPreview(st.mediaUrl!),
                          child: const Text("Watch"),
                        ),
                    ],
                  ),
                  if (st.uploading) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: st.uploadProgress,
                      color: MyTheme.navy,
                    ),
                  ] else if (!_isLocked) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _pickAndUploadStepMedia(
                          st,
                          isVideo: true,
                          modalSetState: setM,
                        ),
                        icon: const Icon(Icons.videocam_outlined, size: 18),
                        label: Text(
                            ready ? "Re-record Video" : "Record Live Video"),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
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
                        if (v != null) setM(() => st.stage = v);
                      },
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: st.title,
              enabled: !_isLocked,
              decoration: asliInput("Step Title *"),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: st.actor,
                    enabled: !_isLocked,
                    decoration: asliInput("Performed By"),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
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
                  child: TextField(
                    controller: st.stepTemp,
                    enabled: !_isLocked,
                    decoration: asliInput("Step Temp", hint: "6°C Water"),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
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
            TextField(
              controller: st.description,
              enabled: !_isLocked,
              maxLines: 2,
              decoration: asliInput("Notes / Description"),
            ),
            if (!_isLocked) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: MyTheme.red),
                onPressed: () {
                  Navigator.pop(context);
                  setState(() {
                    final r = _steps.removeAt(idx);
                    r.dispose();
                  });
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text("Remove This Step"),
              ),
            ],
          ],
        );
      },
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
