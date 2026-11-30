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

/// Create or edit an Organic Product Batch with Process Video Evidence (768 KB chunk upload).
class AsliProductForm extends StatefulWidget {
  final int? productId;
  final AsliProduct? initial;

  const AsliProductForm({super.key, this.productId, this.initial});

  @override
  State<AsliProductForm> createState() => _AsliProductFormState();
}

class _AsliProductFormState extends State<AsliProductForm> {
  final _repo = AsliRepository();
  final _form = GlobalKey<FormState>();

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

  AsliFormConfig? _config;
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
      final cfg = await _repo.formConfig();
      AsliProduct? prod;
      if (_isEdit) {
        prod = await _repo.product(widget.productId!);
      }
      if (!mounted) return;
      _config = cfg;
      _loadedProduct = prod;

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
        _temperature.text = prod.temperature;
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
        if (cfg.categories.isNotEmpty) {
          _selectCategory(cfg.categories.first, forceApplyTemplates: true);
        } else {
          _steps.add(
            _StepDraft(
              stage: _defaultStage(),
              titleText: "Farm Harvest & Purity Check",
              occurredAtText: DateFormat("dd MMM yyyy, hh:mm a").format(now),
            ),
          );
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
        final nowStr = DateFormat(
          "dd MMM yyyy, hh:mm a",
        ).format(DateTime.now());
        for (final t in cat.templateSteps) {
          _steps.add(
            _StepDraft(
              stage: t.stage.isNotEmpty ? t.stage : _defaultStage(),
              titleText: t.title,
              occurredAtText: nowStr,
              stepTempText: t.stepTemp,
              washCyclesVal: t.washCycles,
              descriptionText: t.description,
            ),
          );
        }
      }
    });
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
      asliToast("Cover photo uploaded.");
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
    final path =
        isVideo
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
        "${isVideo ? 'Process video' : 'Photo evidence'} uploaded cleanly.",
      );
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
    if (!_form.currentState!.validate()) return;
    if (_coverUploading || _steps.any((s) => s.uploading)) {
      asliToast("Please wait until all media uploads finish.");
      return;
    }
    if (_categoryId == null) {
      asliToast("Please select a category.");
      return;
    }
    if (_coverUploadId == null && (_coverUrl == null || _coverUrl!.isEmpty)) {
      asliToast("Please upload a cover photo for this organic batch.");
      return;
    }
    if (_steps.isEmpty) {
      asliToast("Add at least one process step with video/photo proof.");
      return;
    }
    final hasAnyMedia = _steps.any(
      (s) =>
          (s.existingUploadId != null && s.existingUploadId!.isNotEmpty) ||
          (s.mediaUrl != null && s.mediaUrl!.isNotEmpty),
    );
    if (!hasAnyMedia) {
      asliToast(
        "Please record or attach at least one process video/photo proof.",
      );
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

      final res =
          _isEdit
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
    if (picked != null) {
      ctrl.text = DateFormat("dd MMM yyyy").format(picked);
    }
  }

  String? _req(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? "$label is required" : null;

  @override
  Widget build(BuildContext context) {
    final cats = _config?.categories ?? const <AsliCategoryOption>[];
    final stages = _config?.processStages ?? const <AsliProcessStage>[];

    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: asliAppBar(
        context,
        _isEdit ? "Batch Details" : "New Organic Batch",
        actions: [
          if (_loadedProduct != null)
            IconButton(
              tooltip: "Preview QR",
              icon: const Icon(Icons.qr_code_2_rounded, color: MyTheme.navy),
              onPressed:
                  () => AsliQrPreviewSheet.show(context, _loadedProduct!),
            ),
        ],
      ),
      body:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? AsliErrorView(
                message: asliErrorText(_error!),
                onRetry: _initLoad,
              )
              : Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  children: [
                    if (_isLocked)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2F3EC),
                          borderRadius: BorderRadius.circular(
                            MyTheme.radius_control,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              color: MyTheme.green,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "Approved & Live on Dokan. Published batches are locked for provenance integrity.",
                                style: AppTheme.body(
                                  size: 13,
                                  weight: FontWeight.w600,
                                  color: MyTheme.green,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_loadedProduct?.adminNotes != null &&
                        _loadedProduct!.adminNotes!.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBE7E4),
                          borderRadius: BorderRadius.circular(
                            MyTheme.radius_control,
                          ),
                        ),
                        child: Text(
                          "Admin Feedback: ${_loadedProduct!.adminNotes}",
                          style: AppTheme.body(
                            size: 13,
                            weight: FontWeight.w600,
                            color: MyTheme.red,
                          ),
                        ),
                      ),
                    _sectionHeader("1. Organic Category & Cover Photo"),
                    if (cats.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            cats.map((c) {
                              final selected = _categoryId == c.id;
                              return ChoiceChip(
                                label: Text(c.name),
                                selected: selected,
                                selectedColor: MyTheme.navy,
                                labelStyle: TextStyle(
                                  color: selected ? Colors.white : MyTheme.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                                onSelected:
                                    _isLocked
                                        ? null
                                        : (_) => _selectCategory(
                                          c,
                                          forceApplyTemplates: !_isEdit,
                                        ),
                              );
                            }).toList(),
                      ),
                    const SizedBox(height: 12),
                    AsliCard(
                      padding: const EdgeInsets.all(12),
                      onTap: _isLocked ? null : _pickAndUploadCover,
                      child: Row(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: MyTheme.blue_tint,
                              borderRadius: BorderRadius.circular(
                                MyTheme.radius_control,
                              ),
                              border: Border.all(color: MyTheme.hairline),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child:
                                _coverLocalPath != null
                                    ? Image.file(
                                      File(_coverLocalPath!),
                                      fit: BoxFit.cover,
                                    )
                                    : (_coverUrl != null &&
                                        _coverUrl!.isNotEmpty)
                                    ? Image.network(
                                      _coverUrl!,
                                      fit: BoxFit.cover,
                                    )
                                    : const Icon(
                                      Icons.add_a_photo_outlined,
                                      color: MyTheme.navy,
                                      size: 28,
                                    ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _coverUploadId != null
                                      ? "Cover Photo Ready"
                                      : "Upload Organic Product Photo",
                                  style: AppTheme.body(
                                    size: 14.5,
                                    weight: FontWeight.w700,
                                    color: MyTheme.ink,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _coverUploading
                                      ? "Uploading ${(_coverProgress * 100).round()}%..."
                                      : "Tap to capture or choose from gallery",
                                  style: AppTheme.body(
                                    size: 12.5,
                                    color: MyTheme.dark_grey,
                                  ),
                                ),
                                if (_coverUploading) ...[
                                  const SizedBox(height: 6),
                                  LinearProgressIndicator(
                                    value: _coverProgress,
                                    color: MyTheme.navy,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _sectionHeader("2. Organic Batch Details"),
                    AsliCard(
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _name,
                            enabled: !_isLocked,
                            decoration: asliInput(
                              "Product Name (English)",
                              hint: "e.g. Organic Jabal Akhdar Sidr Honey",
                              error: _errors["name"]?.firstOrNull,
                            ),
                            validator: (v) => _req(v, "Product name"),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _nameAr,
                            enabled: !_isLocked,
                            decoration: asliInput(
                              "Product Name (Arabic - optional)",
                              hint: "عسل سدر عماني عضوي",
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _batchId,
                                  enabled: !_isLocked,
                                  decoration: asliInput("Batch ID"),
                                  validator: (v) => _req(v, "Batch ID"),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _weight,
                                  enabled: !_isLocked,
                                  decoration: asliInput(
                                    "Weight / Pack",
                                    hint: "1 kg jar",
                                  ),
                                  validator: (v) => _req(v, "Weight"),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: _price,
                                  enabled: !_isLocked,
                                  decoration: asliInput(
                                    "Price (OMR)",
                                    hint: "8.500",
                                    error: _errors["price"]?.firstOrNull,
                                  ),
                                  validator: (v) => _req(v, "Price"),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _unit,
                                  enabled: !_isLocked,
                                  decoration: asliInput("Unit", hint: "/kg"),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _location,
                            enabled: !_isLocked,
                            decoration: asliInput(
                              "Farm Origin / Wilayat",
                              hint: "Nizwa, Al Dakhiliyah",
                            ),
                            validator: (v) => _req(v, "Location"),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _harvestDate,
                                  readOnly: true,
                                  onTap: () => _pickDate(_harvestDate),
                                  decoration: asliInput("Harvest Date"),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  controller: _packedDate,
                                  readOnly: true,
                                  onTap: () => _pickDate(_packedDate),
                                  decoration: asliInput("Packed Date"),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _expiryDate,
                                  readOnly: true,
                                  onTap: () => _pickDate(_expiryDate),
                                  decoration: asliInput("Expiry Date"),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  controller: _temperature,
                                  enabled: !_isLocked,
                                  decoration: asliInput(
                                    "Storage Temp",
                                    hint: "0°C - 4°C Chilled",
                                  ),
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
                              "Organic Purity & Verification Notes",
                              hint:
                                  "100% raw, pesticide-free harvest, lab & municipality vet checked.",
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _sectionHeader(
                            "3. Process Video Evidence (${_steps.length} Steps)",
                          ),
                        ),
                        if (!_isLocked)
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _steps.add(
                                  _StepDraft(
                                    stage: _defaultStage(),
                                    occurredAtText: DateFormat(
                                      "dd MMM yyyy, hh:mm a",
                                    ).format(DateTime.now()),
                                  ),
                                );
                              });
                            },
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text("Add Step"),
                          ),
                      ],
                    ),
                    ...List.generate(_steps.length, (idx) {
                      final st = _steps[idx];
                      return _buildStepCard(idx, st, stages);
                    }),
                  ],
                ),
              ),
      bottomNavigationBar:
          (_loading || _error != null || _isLocked)
              ? null
              : SafeArea(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: MyTheme.hairline)),
                  ),
                  child: AsliButton(
                    label:
                        _isEdit
                            ? "Update & Resubmit Batch"
                            : "Submit Batch for Verification",
                    busy: _saving,
                    color: MyTheme.navy,
                    onPressed: _save,
                  ),
                ),
              ),
    );
  }

  Widget _sectionHeader(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: AppTheme.body(
        size: 16,
        weight: FontWeight.w700,
        color: MyTheme.navy,
      ),
    ),
  );

  Widget _buildStepCard(int idx, _StepDraft st, List<AsliProcessStage> stages) {
    final hasUploaded =
        (st.existingUploadId != null && st.existingUploadId!.isNotEmpty) ||
        (st.mediaUrl != null && st.mediaUrl!.isNotEmpty);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AsliCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: MyTheme.navy,
                  child: Text(
                    "${idx + 1}",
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
                    "Step ${idx + 1} · Provenance Proof",
                    style: AppTheme.body(
                      size: 14.5,
                      weight: FontWeight.w700,
                      color: MyTheme.ink,
                    ),
                  ),
                ),
                if (!_isLocked && _steps.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: MyTheme.red),
                    onPressed: () {
                      setState(() {
                        final removed = _steps.removeAt(idx);
                        removed.dispose();
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (stages.isNotEmpty)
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
                onChanged:
                    _isLocked
                        ? null
                        : (v) {
                          if (v != null) setState(() => st.stage = v);
                        },
              ),
            const SizedBox(height: 10),
            TextFormField(
              controller: st.title,
              enabled: !_isLocked,
              decoration: asliInput("Step Title"),
              validator: (v) => _req(v, "Step title"),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: st.actor,
                    enabled: !_isLocked,
                    decoration: asliInput(
                      "Performed By",
                      hint: "Farm Master / Vet",
                    ),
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
              decoration: asliInput("What happened in this step?"),
            ),
            const SizedBox(height: 12),
            // Process Video / Media Proof Uploader (768 KB chunked)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: hasUploaded ? const Color(0xFFE2F3EC) : MyTheme.paper,
                borderRadius: BorderRadius.circular(MyTheme.radius_control),
                border: Border.all(
                  color: hasUploaded ? MyTheme.green : MyTheme.hairline,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        hasUploaded
                            ? Icons.check_circle_rounded
                            : Icons.videocam_rounded,
                        size: 20,
                        color: hasUploaded ? MyTheme.green : MyTheme.navy,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          st.uploading
                              ? "Uploading chunk ${st.uploadedChunks}/${st.totalChunks} (${(st.uploadProgress * 100).round()}%)..."
                              : hasUploaded
                              ? "Authentic ${(st.mediaType ?? 'video').toUpperCase()} Uploaded (ID: ${st.existingUploadId ?? 'saved'})"
                              : "Record or attach process video to prove authenticity",
                          style: AppTheme.body(
                            size: 12.5,
                            weight: FontWeight.w600,
                            color: hasUploaded ? MyTheme.green : MyTheme.ink,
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
                      backgroundColor: Colors.white,
                    ),
                  ] else if (!_isLocked) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                () =>
                                    _pickAndUploadStepMedia(st, isVideo: true),
                            icon: const Icon(Icons.videocam_outlined, size: 17),
                            label: Text(
                              hasUploaded
                                  ? "Replace Video"
                                  : "Record / Pick Video",
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed:
                              () => _pickAndUploadStepMedia(st, isVideo: false),
                          icon: const Icon(
                            Icons.photo_camera_outlined,
                            size: 17,
                          ),
                          label: const Text("Photo"),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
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
              appBar: asliAppBar(context, "Process Video Evidence"),
              body: WebViewWidget(controller: controller),
            ),
      ),
    );
  }
}
