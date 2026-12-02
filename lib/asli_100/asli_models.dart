// Safe JSON helpers & typed models for Asli 100% Seller API (`asli-100-api.md`).

Map<String, dynamic> asliMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

List<dynamic> asliList(dynamic v) => v is List ? v : const [];

String? asliStr(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}

int? asliInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim());
  return null;
}

double? asliDouble(dynamic v) {
  if (v is double) return v;
  if (v is num) return v.toDouble();
  if (v is String) {
    final cleaned = v.replaceAll(RegExp(r'[^0-9.-]'), '');
    return double.tryParse(cleaned);
  }
  return null;
}

bool asliBool(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final l = v.toLowerCase().trim();
    if (l == "true" || l == "1" || l == "yes") return true;
    if (l == "false" || l == "0" || l == "no") return false;
  }
  return fallback;
}

DateTime? asliDate(dynamic v) {
  final s = asliStr(v);
  if (s == null) return null;
  return DateTime.tryParse(s);
}

List<String> asliTags(dynamic v) {
  if (v is List) {
    return v.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
  }
  if (v is String) {
    return v
        .split(",")
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return const [];
}

// ---- Application & Onboarding ------------------------------------------------

class AsliCategoryOption {
  final int id;
  final String name;
  final String slug;
  final List<AsliProcessTemplateStep> templateSteps;

  AsliCategoryOption({
    required this.id,
    required this.name,
    required this.slug,
    this.templateSteps = const [],
  });

  factory AsliCategoryOption.fromJson(Map<String, dynamic> j) =>
      AsliCategoryOption(
        id: asliInt(j["id"]) ?? 0,
        name: asliStr(j["name"] ?? j["title"]) ?? "",
        slug: asliStr(j["slug"]) ?? "",
        templateSteps: asliList(j["template_steps"])
            .map((e) => AsliProcessTemplateStep.fromJson(asliMap(e)))
            .toList(),
      );
}

class AsliApplication {
  final bool hasApplied;
  final bool canApply;
  final String status; // not_applied | pending | approved | rejected
  final String? adminNotes;
  final List<String> governorates;
  final List<AsliCategoryOption> categories;

  // Defaults / submitted application fields
  final String farmerName;
  final String farmName;
  final String phone;
  final String email;
  final String governorate;
  final String wilayat;
  final List<int> categoryIds;
  final String productTags;
  final String licenseNumber;
  final String? licenseDocumentUrl;
  final String? farmPhotoUrl;
  final String since;
  final String notes;
  final DateTime? appliedAt;

  AsliApplication({
    required this.hasApplied,
    required this.canApply,
    required this.status,
    this.adminNotes,
    this.governorates = const [],
    this.categories = const [],
    this.farmerName = "",
    this.farmName = "",
    this.phone = "",
    this.email = "",
    this.governorate = "",
    this.wilayat = "",
    this.categoryIds = const [],
    this.productTags = "",
    this.licenseNumber = "",
    this.licenseDocumentUrl,
    this.farmPhotoUrl,
    this.since = "",
    this.notes = "",
    this.appliedAt,
  });

  bool get isApproved => status == "approved" || status == "active";
  bool get isPending => status == "pending";
  bool get isRejected => status == "rejected";
  bool get isNotApplied => status == "not_applied" || status.isEmpty;

  factory AsliApplication.fromJson(Map<String, dynamic> j) {
    final app = asliMap(j["application"]);
    final defs = asliMap(j["defaults"]);
    String pick(String key) =>
        asliStr(app[key]) ?? asliStr(defs[key]) ?? asliStr(j[key]) ?? "";

    final rawCatIds =
        asliList(app["category_ids"] ?? defs["category_ids"] ?? j["category_ids"]);
    final catIds = rawCatIds.map(asliInt).whereType<int>().toList();

    return AsliApplication(
      hasApplied: asliBool(j["has_applied"]),
      canApply: asliBool(j["can_apply"], true),
      status: (asliStr(j["status"]) ?? "not_applied").toLowerCase(),
      adminNotes: asliStr(app["admin_notes"] ?? j["admin_notes"]),
      governorates: asliList(j["governorates"])
          .map((e) => e is Map ? (asliStr(e["name"] ?? e["label"]) ?? "") : e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
      categories: asliList(j["categories"])
          .map((e) => AsliCategoryOption.fromJson(asliMap(e)))
          .where((c) => c.id > 0)
          .toList(),
      farmerName: pick("farmer_name"),
      farmName: pick("farm_name"),
      phone: pick("phone"),
      email: pick("email"),
      governorate: pick("governorate"),
      wilayat: pick("wilayat"),
      categoryIds: catIds,
      productTags: pick("product_tags"),
      licenseNumber: pick("license_number"),
      licenseDocumentUrl:
          asliStr(app["license_document_url"] ?? app["license_document"]),
      farmPhotoUrl: asliStr(app["farm_photo_url"] ?? app["farm_photo"]),
      since: pick("since"),
      notes: pick("notes"),
      appliedAt: asliDate(app["created_at"] ?? j["applied_at"]),
    );
  }
}

// ---- Farm Profile ------------------------------------------------------------

class AsliProfile {
  final int? id;
  final String name; // farm name
  final String farmerName;
  final String governorate;
  final String wilayat;
  final String phone;
  final List<String> tags;
  final String since;
  final String? avatarUrl;
  final bool isVerified;
  final double? rating;
  final List<String> governorates;

  AsliProfile({
    this.id,
    required this.name,
    required this.farmerName,
    required this.governorate,
    required this.wilayat,
    required this.phone,
    this.tags = const [],
    this.since = "",
    this.avatarUrl,
    this.isVerified = true,
    this.rating,
    this.governorates = const [],
  });

  factory AsliProfile.fromJson(Map<String, dynamic> j) {
    final p = j["profile"] is Map ? asliMap(j["profile"]) : j;
    return AsliProfile(
      id: asliInt(p["id"]),
      name: asliStr(p["name"] ?? p["farm_name"]) ?? "",
      farmerName: asliStr(p["farmer_name"]) ?? "",
      governorate: asliStr(p["governorate"]) ?? "",
      wilayat: asliStr(p["wilayat"]) ?? "",
      phone: asliStr(p["phone"]) ?? "",
      tags: asliTags(p["tags"] ?? p["produce"]),
      since: asliStr(p["since"]) ?? "",
      avatarUrl: asliStr(p["avatar_url"] ?? p["avatar"] ?? p["farm_photo"]),
      isVerified: asliBool(p["is_verified"], true),
      rating: asliDouble(p["rating"]),
      governorates: asliList(j["governorates"])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
    );
  }
}

// ---- Form Blueprints & Chunk Upload ------------------------------------------

class AsliProcessStage {
  final String key;
  final String label;

  AsliProcessStage({required this.key, required this.label});

  factory AsliProcessStage.fromJson(Map<String, dynamic> j) =>
      AsliProcessStage(
        key: asliStr(j["key"] ?? j["stage"]) ?? "",
        label: asliStr(j["label"] ?? j["name"] ?? j["key"]) ?? "",
      );
}

class AsliProcessTemplateStep {
  final String stage;
  final String title;
  final String description;
  final String stepTemp;
  final int? washCycles;

  AsliProcessTemplateStep({
    required this.stage,
    required this.title,
    this.description = "",
    this.stepTemp = "",
    this.washCycles,
  });

  factory AsliProcessTemplateStep.fromJson(Map<String, dynamic> j) =>
      AsliProcessTemplateStep(
        stage: asliStr(j["stage"] ?? j["key"]) ?? "",
        title: asliStr(j["title"] ?? j["label"]) ?? "",
        description: asliStr(j["description"]) ?? "",
        stepTemp: asliStr(j["step_temp"]) ?? "",
        washCycles: asliInt(j["wash_cycles"]),
      );
}

class AsliUploadLimits {
  final int chunkBytes;
  final int videoMaxMb;
  final int imageMaxMb;

  const AsliUploadLimits({
    this.chunkBytes = 786432, // 768 KB
    this.videoMaxMb = 50,
    this.imageMaxMb = 5,
  });

  factory AsliUploadLimits.fromJson(Map<String, dynamic> j) => AsliUploadLimits(
        chunkBytes: asliInt(j["chunk_bytes"]) ?? 786432,
        videoMaxMb: asliInt(j["video_max_mb"]) ?? 50,
        imageMaxMb: asliInt(j["image_max_mb"]) ?? 5,
      );
}

class AsliUnitStepPreset {
  final String unit;
  final double minOrderQty;
  final double qtyStep;
  final String label;

  const AsliUnitStepPreset({
    required this.unit,
    this.minOrderQty = 0.5,
    this.qtyStep = 0.5,
    this.label = "",
  });

  factory AsliUnitStepPreset.fromJson(Map<String, dynamic> j) =>
      AsliUnitStepPreset(
        unit: asliStr(j["unit"]) ?? "/kg",
        minOrderQty: asliDouble(j["min_order_qty"]) ?? 0.5,
        qtyStep: asliDouble(j["qty_step"]) ?? 0.5,
        label: asliStr(j["label"]) ?? "",
      );
}

String asliFmtQty(double q) {
  final fixed = q.toStringAsFixed(3);
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

class AsliFormConfig {
  final List<AsliCategoryOption> categories;
  final List<AsliProcessStage> processStages;
  final AsliUploadLimits uploadLimits;
  final List<AsliUnitStepPreset> unitStepPresets;

  AsliFormConfig({
    this.categories = const [],
    this.processStages = const [],
    this.uploadLimits = const AsliUploadLimits(),
    this.unitStepPresets = const [],
  });

  factory AsliFormConfig.fromJson(Map<String, dynamic> j) => AsliFormConfig(
        categories: asliList(j["categories"])
            .map((e) => AsliCategoryOption.fromJson(asliMap(e)))
            .toList(),
        processStages: asliList(j["process_stages"])
            .map((e) => AsliProcessStage.fromJson(asliMap(e)))
            .toList(),
        uploadLimits: j["upload_limits"] is Map
            ? AsliUploadLimits.fromJson(asliMap(j["upload_limits"]))
            : const AsliUploadLimits(),
        unitStepPresets: asliList(j["unit_step_presets"])
            .map((e) => AsliUnitStepPreset.fromJson(asliMap(e)))
            .toList(),
      );
}

class AsliUploadResult {
  final String uploadId;
  final String mediaType;
  final String url;

  AsliUploadResult({
    required this.uploadId,
    required this.mediaType,
    required this.url,
  });
}

// ---- Batches / Products & QR -------------------------------------------------

class AsliQrMeta {
  final String passportId;
  final String verificationUrl;
  final String pngUrl;
  final String svgUrl;
  final String? svg;

  AsliQrMeta({
    required this.passportId,
    required this.verificationUrl,
    required this.pngUrl,
    required this.svgUrl,
    this.svg,
  });

  factory AsliQrMeta.fromJson(Map<String, dynamic> j) => AsliQrMeta(
        passportId: asliStr(j["passport_id"] ?? j["passport_tag"]) ?? "",
        verificationUrl: asliStr(j["verification_url"]) ?? "",
        pngUrl: asliStr(j["png_url"] ?? j["image_url"]) ?? "",
        svgUrl: asliStr(j["svg_url"]) ?? "",
        svg: asliStr(j["svg"]),
      );
}

class AsliProcessStep {
  final String stage;
  final String? stageLabel;
  final String title;
  final String occurredAt;
  final String actor;
  final String location;
  final String stepTemp;
  final String duration;
  final int? washCycles;
  final String description;
  final String? existingUploadId;
  final String? mediaUrl;
  final String? mediaType;

  AsliProcessStep({
    required this.stage,
    this.stageLabel,
    required this.title,
    this.occurredAt = "",
    this.actor = "",
    this.location = "",
    this.stepTemp = "",
    this.duration = "",
    this.washCycles,
    this.description = "",
    this.existingUploadId,
    this.mediaUrl,
    this.mediaType,
  });

  factory AsliProcessStep.fromJson(Map<String, dynamic> j) {
    final ev = asliMap(j["evidence"]);
    return AsliProcessStep(
      stage: asliStr(j["stage"]) ?? "",
      stageLabel: asliStr(j["stage_label"]),
      title: asliStr(j["title"]) ?? "",
      occurredAt: asliStr(j["occurred_at"] ?? j["timestamp"]) ?? "",
      actor: asliStr(j["actor"]) ?? "",
      location: asliStr(j["location"]) ?? "",
      stepTemp: asliStr(j["step_temp"] ?? ev["temperature"]) ?? "",
      duration: asliStr(j["duration"]) ?? "",
      washCycles: asliInt(j["wash_cycles"] ?? ev["wash_cycles"]),
      description: asliStr(j["description"]) ?? "",
      existingUploadId:
          asliStr(j["existing_upload_id"] ?? j["upload_id"] ?? ev["upload_id"]),
      mediaUrl: asliStr(j["media_url"] ?? ev["media_url"]),
      mediaType: asliStr(j["media_type"] ?? ev["media_type"]),
    );
  }

  Map<String, dynamic> toJson() => {
        "stage": stage,
        "title": title,
        if (occurredAt.isNotEmpty) "occurred_at": occurredAt,
        if (actor.isNotEmpty) "actor": actor,
        if (location.isNotEmpty) "location": location,
        if (stepTemp.isNotEmpty) "step_temp": stepTemp,
        if (duration.isNotEmpty) "duration": duration,
        if (washCycles != null) "wash_cycles": washCycles,
        if (description.isNotEmpty) "description": description,
        if (existingUploadId != null && existingUploadId!.isNotEmpty)
          "existing_upload_id": existingUploadId,
      };
}

class AsliProductKpis {
  final int total;
  final int live;
  final int hidden;
  final int outOfStock;
  final int lowStock;
  final int pending;
  final int changesRequested;

  const AsliProductKpis({
    this.total = 0,
    this.live = 0,
    this.hidden = 0,
    this.outOfStock = 0,
    this.lowStock = 0,
    this.pending = 0,
    this.changesRequested = 0,
  });

  factory AsliProductKpis.fromJson(Map<String, dynamic> j) => AsliProductKpis(
        total: asliInt(j["total"]) ?? 0,
        live: asliInt(j["live"] ?? j["published"]) ?? 0,
        hidden: asliInt(j["hidden"]) ?? 0,
        outOfStock: asliInt(j["out_of_stock"]) ?? 0,
        lowStock: asliInt(j["low_stock"]) ?? 0,
        pending: asliInt(j["pending"]) ?? 0,
        changesRequested:
            asliInt(j["changes_requested"] ?? j["rejected"]) ?? 0,
      );
}

class AsliProduct {
  final int id;
  final int? asliCategoryId;
  final String categoryName;
  final String name;
  final String nameAr;
  final String batchId;
  final String passportTag;
  final String weight;
  final String location;
  final String harvestDate;
  final String packedDate;
  final String expiryDate;
  final String price;
  final String unit;
  final double stockQty;
  final double minOrderQty;
  final double qtyStep;
  final double? maxOrderQty;
  final double lowStockThreshold;
  final String stockStatus; // in_stock | low_stock | out_of_stock
  final bool isOutOfStock;
  final String temperature;
  final String purityNotes;
  final String? imageUrl;
  final String? existingImageUploadId;
  final String status;
  final String approvalState; // approved | pending | rejected | changes_requested
  final bool isPublished;
  final bool isHiddenBySeller;
  final String? hiddenAt;
  final double averageRating;
  final int reviewsCount;
  final String? adminNotes;
  final int stepsCount;
  final AsliQrMeta? qr;
  final List<AsliProcessStep> steps;

  AsliProduct({
    required this.id,
    this.asliCategoryId,
    this.categoryName = "",
    required this.name,
    this.nameAr = "",
    this.batchId = "",
    this.passportTag = "",
    this.weight = "",
    this.location = "",
    this.harvestDate = "",
    this.packedDate = "",
    this.expiryDate = "",
    this.price = "",
    this.unit = "/kg",
    this.stockQty = 0,
    this.minOrderQty = 0.5,
    this.qtyStep = 0.5,
    this.maxOrderQty,
    this.lowStockThreshold = 1,
    this.stockStatus = "in_stock",
    this.isOutOfStock = false,
    this.temperature = "",
    this.purityNotes = "",
    this.imageUrl,
    this.existingImageUploadId,
    this.status = "Pending Verification",
    this.approvalState = "pending",
    this.isPublished = false,
    this.isHiddenBySeller = false,
    this.hiddenAt,
    this.averageRating = 0,
    this.reviewsCount = 0,
    this.adminNotes,
    this.stepsCount = 0,
    this.qr,
    this.steps = const [],
  });

  bool get isLocked => isPublished || approvalState == "approved";
  String get unitLabel => unit.replaceFirst("/", "").trim();
  bool get isLowStock => !isOutOfStock && stockStatus == "low_stock";
  String get formattedStock => "${asliFmtQty(stockQty)} $unitLabel";

  factory AsliProduct.fromJson(Map<String, dynamic> j) {
    final stepsList = asliList(j["steps"])
        .map((e) => AsliProcessStep.fromJson(asliMap(e)))
        .toList();
    final stock = asliDouble(j["stock_qty"]) ?? 0;
    final minQty = asliDouble(j["min_order_qty"]) ?? 0.5;
    final outFlag =
        j.containsKey("is_out_of_stock") ? asliBool(j["is_out_of_stock"]) : (stock <= 0 || stock < minQty);
    final hiddenFlag = j.containsKey("is_hidden_by_seller")
        ? asliBool(j["is_hidden_by_seller"])
        : !asliBool(j["is_published"]);
    return AsliProduct(
      id: asliInt(j["id"]) ?? 0,
      asliCategoryId: asliInt(j["asli_category_id"] ?? j["category_id"]),
      categoryName: asliStr(j["category_name"]) ?? "",
      name: asliStr(j["name"] ?? j["title"]) ?? "",
      nameAr: asliStr(j["name_ar"]) ?? "",
      batchId: asliStr(j["batch_id"]) ?? "",
      passportTag: asliStr(j["passport_tag"] ?? j["passport_id"]) ?? "",
      weight: asliStr(j["weight"]) ?? "",
      location: asliStr(j["location"] ?? j["origin"]) ?? "",
      harvestDate: asliStr(j["harvest_date"]) ?? "",
      packedDate: asliStr(j["packed_date"]) ?? "",
      expiryDate: asliStr(j["expiry_date"]) ?? "",
      price: asliStr(j["price"] ?? j["price_omr"]) ?? "",
      unit: asliStr(j["unit"]) ?? "/kg",
      stockQty: stock,
      minOrderQty: minQty,
      qtyStep: asliDouble(j["qty_step"]) ?? 0.5,
      maxOrderQty: asliDouble(j["max_order_qty"]),
      lowStockThreshold: asliDouble(j["low_stock_threshold"]) ?? 1,
      stockStatus: asliStr(j["stock_status"]) ??
          (outFlag ? "out_of_stock" : "in_stock"),
      isOutOfStock: outFlag,
      temperature: asliStr(j["temperature"]) ?? "",
      purityNotes: asliStr(j["purity_notes"] ?? j["description"]) ?? "",
      imageUrl: asliStr(j["image_url"] ?? j["image"]),
      existingImageUploadId: asliStr(j["existing_image_upload_id"]),
      status: asliStr(j["status"]) ?? "Pending Verification",
      approvalState: (asliStr(j["approval_state"] ?? j["approval_status"]) ??
              (asliBool(j["is_published"]) ? "approved" : "pending"))
          .toLowerCase(),
      isPublished: asliBool(j["is_published"]),
      isHiddenBySeller: hiddenFlag,
      hiddenAt: asliStr(j["hidden_at"]),
      averageRating: asliDouble(j["average_rating"]) ?? 0,
      reviewsCount: asliInt(j["reviews_count"]) ?? 0,
      adminNotes: asliStr(j["admin_notes"]),
      stepsCount: asliInt(j["steps_count"] ?? j["events_count"]) ??
          stepsList.length,
      qr: j["qr"] is Map ? AsliQrMeta.fromJson(asliMap(j["qr"])) : null,
      steps: stepsList,
    );
  }
}

// ---- Seller Orders & Cold-Chain Fulfillment ----------------------------------

class AsliOrderKpis {
  final int total;
  final int actionRequired;
  final int inTransit;
  final int delivered;
  final int completed;
  final int disputed;
  final int refunded;
  final double earnedOmr;

  const AsliOrderKpis({
    this.total = 0,
    this.actionRequired = 0,
    this.inTransit = 0,
    this.delivered = 0,
    this.completed = 0,
    this.disputed = 0,
    this.refunded = 0,
    this.earnedOmr = 0,
  });

  factory AsliOrderKpis.fromJson(Map<String, dynamic> j) => AsliOrderKpis(
        total: asliInt(j["total"]) ?? 0,
        actionRequired: asliInt(j["action_required"]) ?? 0,
        inTransit: asliInt(j["in_transit"]) ?? 0,
        delivered: asliInt(j["delivered"]) ?? 0,
        completed: asliInt(j["completed"]) ?? 0,
        disputed: asliInt(j["disputed"]) ?? 0,
        refunded: asliInt(j["refunded"]) ?? 0,
        earnedOmr: asliDouble(j["earned_omr"]) ?? 0,
      );
}

class AsliOrderNextAction {
  final String action; // authenticate | handover | in_transit | deliver
  final String label;
  final String nextStatus;
  final bool requiresTracking;

  AsliOrderNextAction({
    required this.action,
    required this.label,
    required this.nextStatus,
    this.requiresTracking = false,
  });

  factory AsliOrderNextAction.fromJson(Map<String, dynamic> j) =>
      AsliOrderNextAction(
        action: asliStr(j["action"]) ?? "",
        label: asliStr(j["label"]) ?? "",
        nextStatus: asliStr(j["next_status"]) ?? "",
        requiresTracking: asliBool(j["requires_tracking"]),
      );
}

class AsliOrderTimelineStep {
  final int step;
  final String status;
  final String title;
  final bool isCompleted;
  final bool isCurrent;
  final String? completedAt;

  AsliOrderTimelineStep({
    required this.step,
    required this.status,
    required this.title,
    required this.isCompleted,
    required this.isCurrent,
    this.completedAt,
  });

  factory AsliOrderTimelineStep.fromJson(Map<String, dynamic> j) =>
      AsliOrderTimelineStep(
        step: asliInt(j["step"]) ?? 0,
        status: asliStr(j["status"]) ?? "",
        title: asliStr(j["title"]) ?? "",
        isCompleted: asliBool(j["is_completed"]),
        isCurrent: asliBool(j["is_current"]),
        completedAt: asliStr(j["completed_at"] ?? j["timestamp"]),
      );
}

class AsliOrderDispute {
  final String reason;
  final String description;
  final String status;
  final List<String> photos;

  AsliOrderDispute({
    required this.reason,
    required this.description,
    this.status = "open",
    this.photos = const [],
  });

  factory AsliOrderDispute.fromJson(Map<String, dynamic> j) =>
      AsliOrderDispute(
        reason: asliStr(j["reason"]) ?? "",
        description: asliStr(j["description"]) ?? "",
        status: asliStr(j["status"]) ?? "open",
        photos: asliList(j["photos"]).map((e) => e.toString()).toList(),
      );
}

class AsliOrder {
  final int orderId;
  final String orderCode;
  final String passportTag;
  final String productTitle;
  final double quantity;
  final String unit;
  final double itemTotalOmr;
  final double deliveryFeeOmr;
  final double totalEscrowOmr;
  final String? omanPostTrackingId;
  final String status;
  final String statusLabel;
  final String escrowStatus;
  final int progressPercent;
  final bool canSellerCancel;
  final String recipientName;
  final String recipientPhone;
  final String shippingAddressText;
  final String specialDeliveryNotes;
  final AsliOrderNextAction? nextAction;
  final List<AsliOrderTimelineStep> timeline;
  final AsliOrderDispute? latestDispute;
  final DateTime? createdAt;

  AsliOrder({
    required this.orderId,
    required this.orderCode,
    required this.passportTag,
    required this.productTitle,
    required this.quantity,
    required this.unit,
    required this.itemTotalOmr,
    required this.deliveryFeeOmr,
    required this.totalEscrowOmr,
    this.omanPostTrackingId,
    required this.status,
    required this.statusLabel,
    required this.escrowStatus,
    required this.progressPercent,
    this.canSellerCancel = false,
    this.recipientName = "",
    this.recipientPhone = "",
    this.shippingAddressText = "",
    this.specialDeliveryNotes = "",
    this.nextAction,
    this.timeline = const [],
    this.latestDispute,
    this.createdAt,
  });

  factory AsliOrder.fromJson(Map<String, dynamic> j) {
    final rec = asliMap(j["recipient"]);
    return AsliOrder(
      orderId: asliInt(j["order_id"] ?? j["id"]) ?? 0,
      orderCode: asliStr(j["order_code"] ?? j["code"]) ?? "",
      passportTag: asliStr(j["passport_tag"] ?? j["passport_id"]) ?? "",
      productTitle: asliStr(j["product_title"] ?? j["product_name"]) ?? "",
      quantity: asliDouble(j["quantity"]) ?? 1,
      unit: asliStr(j["unit"]) ?? "/kg",
      itemTotalOmr: asliDouble(j["item_total_omr"]) ?? 0,
      deliveryFeeOmr: asliDouble(j["delivery_fee_omr"]) ?? 0,
      totalEscrowOmr: asliDouble(j["total_escrow_omr"]) ?? 0,
      omanPostTrackingId: asliStr(j["oman_post_tracking_id"]),
      status: (asliStr(j["status"]) ?? "escrow_held").toLowerCase(),
      statusLabel: asliStr(j["status_label"] ?? j["status"]) ?? "Escrow Held",
      escrowStatus: asliStr(j["escrow_status"]) ?? "held",
      progressPercent: asliInt(j["progress_percent"]) ?? 0,
      canSellerCancel: asliBool(j["can_seller_cancel"]),
      recipientName: asliStr(j["recipient_name"] ?? rec["name"]) ?? "",
      recipientPhone: asliStr(j["recipient_phone"] ?? rec["phone"]) ?? "",
      shippingAddressText: asliStr(
            j["delivery_address"] ??
                j["shipping_address_text"] ??
                rec["address"],
          ) ??
          "",
      specialDeliveryNotes:
          asliStr(j["special_delivery_notes"] ?? rec["notes"]) ?? "",
      nextAction: j["next_action"] is Map
          ? AsliOrderNextAction.fromJson(asliMap(j["next_action"]))
          : null,
      timeline: asliList(j["timeline"])
          .map((e) => AsliOrderTimelineStep.fromJson(asliMap(e)))
          .toList(),
      latestDispute: j["latest_dispute"] is Map
          ? AsliOrderDispute.fromJson(asliMap(j["latest_dispute"]))
          : null,
      createdAt: asliDate(j["order_date"] ?? j["created_at"]),
    );
  }
}

