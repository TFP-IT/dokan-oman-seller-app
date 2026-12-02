import 'dart:io';

import 'package:active_ecommerce_seller_app/asli_100/asli_api.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';

/// Every Asli 100% Seller endpoint from `asli-100-api.md` §4.
class AsliRepository {
  Map<String, dynamic> _data(dynamic res) {
    final m = asliMap(res);
    return m["data"] is Map ? asliMap(m["data"]) : m;
  }

  String _message(dynamic res, String fallback) =>
      asliStr(asliMap(res)["message"]) ?? fallback;

  // ---- 4.1 Producer Application ---------------------------------------------

  Future<AsliApplication> application({bool signOutOnAuthError = true}) async {
    final res = await AsliApi.get(
      AsliApi.seller("application"),
      signOutOnAuthError: signOutOnAuthError,
    );
    return AsliApplication.fromJson(_data(res));
  }

  Future<({AsliApplication? application, String message})> submitApplication({
    required String farmerName,
    required String farmName,
    required String phone,
    required String email,
    required String governorate,
    required String wilayat,
    required List<int> categoryIds,
    required String productTags,
    required String licenseNumber,
    String? licenseDocumentPath,
    String? farmPhotoPath,
    String since = "",
    String notes = "",
  }) async {
    final fields = <String, String>{
      "farmer_name": farmerName,
      "farm_name": farmName,
      "phone": phone,
      "email": email,
      "governorate": governorate,
      "wilayat": wilayat,
      "product_tags": productTags,
      "license_number": licenseNumber,
      if (since.isNotEmpty) "since": since,
      if (notes.isNotEmpty) "notes": notes,
    };
    final arrayFields = categoryIds
        .map((id) => (field: "category_ids[]", value: id.toString()))
        .toList();
    final files = <String, String>{
      if (licenseDocumentPath != null && licenseDocumentPath.isNotEmpty)
        "license_document": licenseDocumentPath,
      if (farmPhotoPath != null && farmPhotoPath.isNotEmpty)
        "farm_photo": farmPhotoPath,
    };

    final res = await AsliApi.multipart(
      AsliApi.seller("application"),
      fields: fields,
      arrayFields: arrayFields,
      files: files,
    );
    final d = _data(res);
    return (
      application: d.isEmpty ? null : AsliApplication.fromJson(d),
      message: _message(res, "Application submitted for review."),
    );
  }

  // ---- 4.2 Farm Profile -----------------------------------------------------

  Future<AsliProfile> profile({bool signOutOnAuthError = true}) async {
    final res = await AsliApi.get(
      AsliApi.seller("profile"),
      signOutOnAuthError: signOutOnAuthError,
    );
    return AsliProfile.fromJson(_data(res));
  }

  Future<({AsliProfile profile, String message})> updateProfile({
    required String name,
    required String farmerName,
    required String governorate,
    required String wilayat,
    required String phone,
    required List<String> tags,
    required String since,
    String? avatarFilePath,
  }) async {
    dynamic res;
    if (avatarFilePath != null && avatarFilePath.isNotEmpty) {
      res = await AsliApi.multipart(
        AsliApi.seller("profile"),
        fields: {
          "name": name,
          "farmer_name": farmerName,
          "governorate": governorate,
          "wilayat": wilayat,
          "phone": phone,
          "tags": tags.join(", "),
          "since": since,
        },
        files: {"avatar_file": avatarFilePath},
      );
    } else {
      res = await AsliApi.put(
        AsliApi.seller("profile"),
        body: {
          "name": name,
          "farmer_name": farmerName,
          "governorate": governorate,
          "wilayat": wilayat,
          "phone": phone,
          "tags": tags,
          "since": since,
        },
      );
    }
    return (
      profile: AsliProfile.fromJson(_data(res)),
      message: _message(res, "Farm profile updated."),
    );
  }

  // ---- 4.3 Form Blueprints --------------------------------------------------

  Future<AsliFormConfig> formConfig() async {
    final res = await AsliApi.get(AsliApi.seller("form-config"));
    return AsliFormConfig.fromJson(_data(res));
  }

  // ---- 4.4 Chunked Video & Image Upload (768 KB) ----------------------------

  Future<AsliUploadResult> uploadInChunks(
    File file, {
    required String mediaKind, // "video" or "image"
    int chunkBytes = 786432,
    void Function(int chunkIndex, int totalChunks, double progress)? onProgress,
  }) async {
    final bytes = await file.readAsBytes();
    final safeChunkSize = chunkBytes < 65536 ? 786432 : chunkBytes;
    final totalChunks =
        (bytes.length / safeChunkSize).ceil().clamp(1, 5000);
    final fileId = "mob_${DateTime.now().millisecondsSinceEpoch}";
    final cleanName = file.path.split("/").last.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

    for (var i = 0; i < totalChunks; i++) {
      final start = i * safeChunkSize;
      final end = (start + safeChunkSize > bytes.length)
          ? bytes.length
          : start + safeChunkSize;
      final slice = bytes.sublist(start, end);

      final res = await AsliApi.uploadChunk(
        fullUrl: AsliApi.seller("uploads/chunk"),
        fields: {
          "file_id": fileId,
          "chunk_index": i.toString(),
          "total_chunks": totalChunks.toString(),
          "original_name": cleanName,
          "media_kind": mediaKind,
        },
        bytes: slice,
        filename: cleanName,
      );

      onProgress?.call(i + 1, totalChunks, (i + 1) / totalChunks);

      final root = asliMap(res);
      final nested = asliMap(root["data"]);
      final complete =
          asliBool(root["complete"]) || asliBool(nested["complete"]);
      if (complete) {
        final uploadId =
            asliStr(root["upload_id"] ?? nested["upload_id"] ?? nested["id"]);
        if (uploadId == null) {
          throw AsliApiException(0, "Upload completed without an upload ID.");
        }
        return AsliUploadResult(
          uploadId: uploadId,
          mediaType:
              asliStr(root["media_type"] ?? nested["media_type"]) ?? mediaKind,
          url: asliStr(root["url"] ?? nested["url"]) ?? "",
        );
      }
    }
    throw AsliApiException(0, "Chunk upload did not complete.");
  }

  // ---- 4.5 - 4.7 Product Batches & QR --------------------------------------

  Future<({AsliProductKpis kpis, AsliPage<AsliProduct> page})> products({
    String status = "all",
    int page = 1,
    int perPage = 20,
    bool signOutOnAuthError = true,
  }) async {
    final res = await AsliApi.get(
      AsliApi.seller("products?status=$status&page=$page&per_page=$perPage"),
      signOutOnAuthError: signOutOnAuthError,
    );
    final root = asliMap(res);
    final d = root["data"] is Map ? asliMap(root["data"]) : root;

    final kpis = AsliProductKpis.fromJson(
      asliMap(d["kpis"] ?? root["kpis"]),
    );
    final rawList = d["products"] is List
        ? d["products"] as List
        : (root["products"] is List
            ? root["products"] as List
            : (root["data"] is List ? root["data"] as List : const []));
    final pg = asliMap(d["pagination"] ?? root["pagination"] ?? d["meta"] ?? root["meta"]);
    final cur = asliInt(pg["current_page"]) ?? page;
    final last = asliInt(pg["last_page"]) ?? cur;
    final total = asliInt(pg["total"]) ?? rawList.length;

    return (
      kpis: kpis,
      page: AsliPage(
        rawList.map((e) => AsliProduct.fromJson(asliMap(e))).toList(),
        cur,
        last,
        total,
      ),
    );
  }

  Future<AsliProduct> product(int id) async {
    final res = await AsliApi.get(AsliApi.seller("products/$id"));
    final d = _data(res);
    return AsliProduct.fromJson(d["product"] is Map ? asliMap(d["product"]) : d);
  }

  Future<({AsliProduct product, String message})> createProduct(
    Map<String, dynamic> body,
  ) async {
    final res = await AsliApi.post(AsliApi.seller("products"), body: body);
    final d = _data(res);
    return (
      product: AsliProduct.fromJson(
        d["product"] is Map ? asliMap(d["product"]) : d,
      ),
      message: _message(res, "Batch submitted for verification."),
    );
  }

  Future<({AsliProduct product, String message})> updateProduct(
    int id,
    Map<String, dynamic> body,
  ) async {
    final res = await AsliApi.put(AsliApi.seller("products/$id"), body: body);
    final d = _data(res);
    return (
      product: AsliProduct.fromJson(
        d["product"] is Map ? asliMap(d["product"]) : d,
      ),
      message: _message(res, "Product updated and sent for verification."),
    );
  }

  Future<({AsliProduct product, String message})> updateProductVisibility(
    int id, {
    required bool isPublished,
  }) async {
    final res = await AsliApi.patch(
      AsliApi.seller("products/$id/visibility"),
      body: {"is_published": isPublished},
    );
    final d = _data(res);
    return (
      product: AsliProduct.fromJson(
        d["product"] is Map ? asliMap(d["product"]) : d,
      ),
      message: _message(
        res,
        isPublished
            ? "Product is now live on the storefront."
            : "Product hidden from storefront.",
      ),
    );
  }

  Future<({AsliProduct product, String message})> updateProductStock(
    int id, {
    required double stockQty,
    double? minOrderQty,
    double? qtyStep,
    double? maxOrderQty,
    double? lowStockThreshold,
  }) async {
    final res = await AsliApi.patch(
      AsliApi.seller("products/$id/stock"),
      body: {
        "stock_qty": stockQty,
        if (minOrderQty != null) "min_order_qty": minOrderQty,
        if (qtyStep != null) "qty_step": qtyStep,
        if (maxOrderQty != null) "max_order_qty": maxOrderQty,
        if (lowStockThreshold != null) "low_stock_threshold": lowStockThreshold,
      },
    );
    final d = _data(res);
    return (
      product: AsliProduct.fromJson(
        d["product"] is Map ? asliMap(d["product"]) : d,
      ),
      message: _message(res, "Stock & order step updated."),
    );
  }

  Future<({AsliQrMeta qr, String approvalState, bool isPublished, String? adminNotes})>
      productQr(int id) async {
    final res = await AsliApi.get(AsliApi.seller("products/$id/qr"));
    final d = _data(res);
    final qrMap = d["qr"] is Map ? asliMap(d["qr"]) : d;
    return (
      qr: AsliQrMeta.fromJson(qrMap),
      approvalState: asliStr(d["approval_state"]) ?? "pending",
      isPublished: asliBool(d["is_published"]),
      adminNotes: asliStr(d["admin_notes"]),
    );
  }

  String productQrPngUrl(int id, {int size = 512}) =>
      AsliApi.seller("products/$id/qr.png?size=$size");

  // ---- 4.8 Seller Orders & Cold-Chain Fulfillment ---------------------------

  Future<({AsliOrderKpis kpis, AsliPage<AsliOrder> page})> orders({
    String status = "all",
    int page = 1,
    int perPage = 20,
    bool signOutOnAuthError = true,
  }) async {
    final res = await AsliApi.get(
      AsliApi.seller("orders?status=$status&page=$page&per_page=$perPage"),
      signOutOnAuthError: signOutOnAuthError,
    );
    final root = asliMap(res);
    final d = root["data"] is Map ? asliMap(root["data"]) : root;

    final kpis = AsliOrderKpis.fromJson(
      asliMap(d["kpis"] ?? root["kpis"]),
    );
    final rawList = d["orders"] is List
        ? d["orders"] as List
        : (root["orders"] is List
            ? root["orders"] as List
            : (root["data"] is List ? root["data"] as List : const []));
    final pg = asliMap(d["pagination"] ?? root["pagination"] ?? d["meta"] ?? root["meta"]);
    final cur = asliInt(pg["current_page"]) ?? page;
    final last = asliInt(pg["last_page"]) ?? cur;
    final total = asliInt(pg["total"]) ?? rawList.length;

    return (
      kpis: kpis,
      page: AsliPage(
        rawList.map((e) => AsliOrder.fromJson(asliMap(e))).toList(),
        cur,
        last,
        total,
      ),
    );
  }

  Future<AsliOrder> order(int orderId) async {
    final res = await AsliApi.get(AsliApi.seller("orders/$orderId"));
    final d = _data(res);
    return AsliOrder.fromJson(d["order"] is Map ? asliMap(d["order"]) : d);
  }

  Future<({AsliOrder order, String message})> advanceOrder(
    int orderId, {
    required String action,
    String? trackingId,
    String? note,
  }) async {
    final res = await AsliApi.post(
      AsliApi.seller("orders/$orderId/advance"),
      body: {
        "action": action,
        if (trackingId != null && trackingId.trim().isNotEmpty)
          "tracking_id": trackingId.trim(),
        if (note != null && note.trim().isNotEmpty) "note": note.trim(),
      },
    );
    final d = _data(res);
    return (
      order: AsliOrder.fromJson(d["order"] is Map ? asliMap(d["order"]) : d),
      message: _message(res, "Order stage updated."),
    );
  }

  Future<({AsliOrder? order, String message})> cancelOrder(
    int orderId, {
    required String reason,
  }) async {
    final res = await AsliApi.post(
      AsliApi.seller("orders/$orderId/cancel"),
      body: {"reason": reason.trim()},
    );
    final d = _data(res);
    return (
      order: d.isEmpty
          ? null
          : AsliOrder.fromJson(d["order"] is Map ? asliMap(d["order"]) : d),
      message: _message(res, "Order cancelled & refunded to buyer wallet."),
    );
  }
}

