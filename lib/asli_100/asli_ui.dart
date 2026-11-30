import 'dart:io';

import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_api.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/custom/toast_component.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:toast/toast.dart';

/// `OMR 25.000` — three decimals (mirrors `hmMoney` & `chMoney`).
String asliMoney(num? v, [String currency = "OMR"]) =>
    "$currency ${(v ?? 0).toStringAsFixed(3)}";

String asliDateTime(DateTime? d) =>
    d == null ? "" : DateFormat("d MMM, h:mm a").format(d);

void asliToast(String msg) =>
    ToastComponent.showDialog(msg, gravity: Toast.center, duration: 3);

void asliToastError(Object e) => asliToast(asliErrorText(e));

String asliErrorText(Object e) => e is AsliApiException
    ? e.message
    : "Something went wrong. Please try again.";

/// Picks an image from Camera or Gallery and enforces [maxMb] (default 5 MB).
Future<String?> asliPickImage(BuildContext context, {int maxMb = 5}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text("Take photo"),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text("Choose from gallery"),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  final x = await ImagePicker()
      .pickImage(source: source, imageQuality: 82, maxWidth: 1600);
  if (x == null) return null;
  if (await File(x.path).length() > maxMb * 1024 * 1024) {
    asliToast("Image must be $maxMb MB or smaller.");
    return null;
  }
  return x.path;
}

/// Records or picks a process verification video and enforces [maxMb] (default 50 MB).
Future<String?> asliPickVideo(BuildContext context, {int maxMb = 50}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.videocam_outlined, color: MyTheme.navy),
            title: const Text("Record live process video"),
            subtitle: const Text("Shows authentic step-by-step preparation"),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.video_library_outlined),
            title: const Text("Choose video from gallery"),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  final x = await ImagePicker().pickVideo(
    source: source,
    maxDuration: const Duration(minutes: 3),
  );
  if (x == null) return null;
  final len = await File(x.path).length();
  if (len > maxMb * 1024 * 1024) {
    asliToast("Video must be $maxMb MB or smaller.");
    return null;
  }
  return x.path;
}

/// Picks a PDF/image document (for Municipality License) <= 5 MB.
Future<String?> asliPickDocument(BuildContext context, {int maxMb = 5}) async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ["pdf", "jpg", "jpeg", "png", "webp"],
  );
  final path = result?.files.single.path;
  if (path == null) return null;
  if (await File(path).length() > maxMb * 1024 * 1024) {
    asliToast("File must be $maxMb MB or smaller.");
    return null;
  }
  return path;
}

class AsliCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const AsliCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MyTheme.radius_card),
        side: const BorderSide(color: MyTheme.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class AsliErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const AsliErrorView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 40, color: MyTheme.grey_153),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 14, color: MyTheme.font_grey),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text("Try again")),
          ],
        ),
      ),
    );
  }
}

class AsliEmptyView extends StatelessWidget {
  final String text;
  final IconData icon;

  const AsliEmptyView({
    super.key,
    required this.text,
    this.icon = Icons.eco_outlined,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Icon(icon, size: 40, color: MyTheme.grey_153),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppTheme.body(size: 14, color: MyTheme.medium_grey),
          ),
        ),
      ],
    );
  }
}

class AsliPill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const AsliPill(
    this.text, {
    super.key,
    this.bg = MyTheme.blue_tint,
    this.fg = MyTheme.navy,
  });

  factory AsliPill.status(String status, [String? title]) {
    final label = title ?? status;
    switch (status.toLowerCase()) {
      case "pending":
      case "pending verification":
      case "pending_verification":
      case "escrow_held":
      case "held":
        return AsliPill(label, bg: MyTheme.amber_soft, fg: MyTheme.amber_ink);
      case "approved":
      case "active":
      case "published":
      case "live":
      case "delivered":
      case "escrow_released":
      case "released":
      case "completed":
        return AsliPill(label, bg: const Color(0xFFE2F3EC), fg: MyTheme.green);
      case "rejected":
      case "changes_requested":
      case "disputed":
      case "dispute_opened":
      case "cancelled":
      case "refunded":
        return AsliPill(label, bg: const Color(0xFFFBE7E4), fg: MyTheme.red);
      default:
        return AsliPill(label);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: AppTheme.body(size: 12, weight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class AsliButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final Color color;
  final bool outlined;

  const AsliButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.color = MyTheme.navy,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: outlined ? color : Colors.white,
            ),
          )
        : Text(
            label,
            style: AppTheme.body(
              size: 15,
              weight: FontWeight.w600,
              color: outlined ? color : Colors.white,
            ),
          );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MyTheme.radius_control),
    );
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: outlined
          ? OutlinedButton(
              onPressed: busy ? null : onPressed,
              style: OutlinedButton.styleFrom(
                shape: shape,
                side: BorderSide(color: color),
              ),
              child: child,
            )
          : FilledButton(
              onPressed: busy ? null : onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: color,
                disabledBackgroundColor: color.withValues(alpha: 0.6),
                shape: shape,
              ),
              child: child,
            ),
    );
  }
}

AppBar asliAppBar(
  BuildContext context,
  String title, {
  List<Widget>? actions,
  bool showBack = true,
  PreferredSizeWidget? bottom,
}) {
  return AppBar(
    automaticallyImplyLeading: showBack,
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    systemOverlayStyle: AppTheme.lightStatusBar,
    shape: bottom == null
        ? const Border(bottom: BorderSide(color: MyTheme.hairline))
        : null,
    iconTheme: const IconThemeData(color: MyTheme.ink),
    title: Text(
      title,
      style: AppTheme.body(size: 18, weight: FontWeight.w600, color: MyTheme.ink),
    ),
    actions: actions,
    bottom: bottom,
  );
}

InputDecoration asliInput(String label, {String? hint, String? error}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: error,
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(MyTheme.radius_control),
        borderSide: const BorderSide(color: MyTheme.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(MyTheme.radius_control),
        borderSide: const BorderSide(color: MyTheme.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(MyTheme.radius_control),
        borderSide: const BorderSide(color: MyTheme.royal, width: 1.5),
      ),
    );

class AsliNetImage extends StatelessWidget {
  final String? url;
  final double size;
  final IconData fallbackIcon;

  const AsliNetImage({
    super.key,
    required this.url,
    this.size = 56,
    this.fallbackIcon = Icons.eco_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final u = (url ?? "").trim();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: MyTheme.blue_tint,
        borderRadius: BorderRadius.circular(MyTheme.radius_control),
        border: Border.all(color: MyTheme.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: u.isEmpty
          ? Icon(fallbackIcon, color: MyTheme.navy, size: size * 0.45)
          : Image.network(
              u,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Icon(fallbackIcon, color: MyTheme.navy, size: size * 0.45),
            ),
    );
  }
}

/// Modal bottom sheet showing the authenticated seller QR PNG + approval gate status.
class AsliQrPreviewSheet extends StatefulWidget {
  final AsliProduct product;

  const AsliQrPreviewSheet({super.key, required this.product});

  static Future<void> show(BuildContext context, AsliProduct product) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(MyTheme.radius_sheet),
          ),
        ),
        builder: (_) => AsliQrPreviewSheet(product: product),
      );

  @override
  State<AsliQrPreviewSheet> createState() => _AsliQrPreviewSheetState();
}

class _AsliQrPreviewSheetState extends State<AsliQrPreviewSheet> {
  final _repo = AsliRepository();
  AsliQrMeta? _qr;
  String _approvalState = "pending";
  bool _isPublished = false;
  String? _adminNotes;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _qr = widget.product.qr;
    _approvalState = widget.product.approvalState;
    _isPublished = widget.product.isPublished;
    _adminNotes = widget.product.adminNotes;
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await _repo.productQr(widget.product.id);
      if (!mounted) return;
      setState(() {
        _qr = res.qr;
        _approvalState = res.approvalState;
        _isPublished = res.isPublished;
        _adminNotes = res.adminNotes;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final pngUrl = (_qr?.pngUrl.isNotEmpty ?? false)
        ? _qr!.pngUrl
        : _repo.productQrPngUrl(p.id);
    final passportId = (_qr?.passportId.isNotEmpty ?? false)
        ? _qr!.passportId
        : p.passportTag;
    final verificationUrl = _qr?.verificationUrl ?? "";

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: MyTheme.hairline,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            p.name,
            textAlign: TextAlign.center,
            style: AppTheme.body(size: 18, weight: FontWeight.w700, color: MyTheme.ink),
          ),
          if (passportId.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              passportId,
              style: AppTheme.body(size: 13, weight: FontWeight.w600, color: MyTheme.royal),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _isPublished ? const Color(0xFFE2F3EC) : MyTheme.amber_soft,
              borderRadius: BorderRadius.circular(MyTheme.radius_control),
            ),
            child: Row(
              children: [
                Icon(
                  _isPublished
                      ? Icons.verified_rounded
                      : Icons.hourglass_top_rounded,
                  size: 18,
                  color: _isPublished ? MyTheme.green : MyTheme.amber_ink,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isPublished
                        ? "Verified & Live — Customers can scan & order."
                        : _approvalState == "rejected" ||
                                _approvalState == "changes_requested"
                            ? "Changes Requested${_adminNotes != null ? ': $_adminNotes' : ''}"
                            : "Waiting for Super Admin Approval (Preview only).",
                    style: AppTheme.body(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: _isPublished ? MyTheme.green : MyTheme.amber_ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: 220,
            height: 220,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(MyTheme.radius_card),
              border: Border.all(color: MyTheme.hairline),
            ),
            child: _loading && pngUrl.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : Image.network(
                    pngUrl,
                    width: 196,
                    height: 196,
                    headers: AsliApi.imageHeaders(),
                    loadingBuilder: (_, child, prog) => prog == null
                        ? child
                        : const Center(child: CircularProgressIndicator()),
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(Icons.qr_code_2_rounded,
                          size: 96, color: MyTheme.navy),
                    ),
                  ),
          ),
          if (verificationUrl.isNotEmpty) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: verificationUrl));
                asliToast("Verification URL copied.");
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text("Copy Verification Link"),
            ),
          ],
        ],
      ),
    );
  }
}

