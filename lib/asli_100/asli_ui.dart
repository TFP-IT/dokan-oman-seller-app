import 'dart:io';

import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_api.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_main.dart';
import 'package:active_ecommerce_seller_app/custom/toast_component.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:toast/toast.dart';

export 'package:active_ecommerce_seller_app/asli_100/asli_theme.dart';

/// `OMR 25.000` — three decimals (mirrors `hmMoney` & `chMoney`).
String asliMoney(num? v, [String currency = "OMR"]) =>
    "$currency ${(v ?? 0).toStringAsFixed(3)}";

String asliDateTime(DateTime? d) =>
    d == null ? "" : DateFormat("d MMM, h:mm a").format(d);

void asliToast(String msg) =>
    ToastComponent.showDialog(msg, gravity: Toast.center, duration: 3);

void asliToastError(Object e) => asliToast(asliErrorText(e));

String asliErrorText(Object e) =>
    e is AsliApiException
        ? e.message
        : "Something went wrong. Please try again.";

/// Picks an image from Camera or Gallery and enforces [maxMb] (default 5 MB).
Future<String?> asliPickImage(BuildContext context, {int maxMb = 5}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: false,
    backgroundColor: AsliStitch.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder:
        (ctx) => SafeArea(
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
  final x = await ImagePicker().pickImage(
    source: source,
    imageQuality: 82,
    maxWidth: 1600,
  );
  if (x == null) return null;
  if (await File(x.path).length() > maxMb * 1024 * 1024) {
    asliToast("Image must be $maxMb MB or smaller.");
    return null;
  }
  return x.path;
}

/// Records a live process verification video (max 60s) and enforces [maxMb] (default 50 MB).
Future<String?> asliPickVideo(BuildContext context, {int maxMb = 50}) async {
  final x = await ImagePicker().pickVideo(
    source: ImageSource.camera,
    maxDuration: const Duration(seconds: 60),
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
  final Color color;
  final Color borderColor;
  final double radius;

  const AsliCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = AsliStitch.surface,
    this.borderColor = AsliStitch.borderSubtle,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: AsliStitch.textPrimary.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Persistent Stitch 4-tab Bottom Navigation Bar rendered across all Asli Seller screens.
class AsliBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onSelectTab;

  const AsliBottomNav({super.key, this.currentIndex = 0, this.onSelectTab});

  static const _items = [
    (Icons.grid_view_outlined, Icons.grid_view_rounded, "Home"),
    (Icons.eco_outlined, Icons.eco_rounded, "Products"),
    (Icons.receipt_long_outlined, Icons.receipt_long_rounded, "Orders"),
    (Icons.storefront_outlined, Icons.storefront_rounded, "Farm"),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AsliStitch.surface,
        border: Border(top: BorderSide(color: AsliStitch.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: List.generate(_items.length, (i) {
              final it = _items[i];
              final selected = i == currentIndex;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    if (onSelectTab != null) {
                      onSelectTab!(i);
                    } else {
                      AsliMain.switchToTab(context, i);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding:
                              selected
                                  ? const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 3,
                                  )
                                  : const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                          decoration: BoxDecoration(
                            color:
                                selected
                                    ? AsliStitch.accent
                                    : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Icon(
                            selected ? it.$2 : it.$1,
                            size: 22,
                            color:
                                selected
                                    ? AsliStitch.primary
                                    : AsliStitch.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          it.$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AsliTextStyles.badge(
                            weight:
                                selected
                                    ? AsliFontWeight.bold
                                    : AsliFontWeight.semiBold,
                            color:
                                selected
                                    ? AsliStitch.primary
                                    : AsliStitch.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Stitch Modal Sheet Header (single drag handle + 40x40 accent icon box + title/sub + circular close button).
Widget asliModalHeader(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String subtitle,
}) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(height: 10),
      Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AsliStitch.border,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AsliStitch.borderSubtle)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AsliStitch.accent.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 21, color: AsliStitch.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AsliTextStyles.modalTitle(),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AsliTextStyles.subtitle(),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(99),
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AsliStitch.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  size: 20,
                  color: AsliStitch.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class AsliErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const AsliErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 40,
              color: MyTheme.grey_153,
            ),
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
  final IconData? icon;

  const AsliButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.color = AsliStitch.primary,
    this.outlined = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? color : Colors.white;
    final child =
        busy
            ? SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: fg),
            )
            : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 19, color: fg),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AsliTextStyles.button(color: fg),
                  ),
                ),
              ],
            );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return SizedBox(
      width: double.infinity,
      height: 48,
      child:
          outlined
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
  String? subtitle,
  List<Widget>? actions,
  bool showBack = true,
  PreferredSizeWidget? bottom,
}) {
  return AppBar(
    automaticallyImplyLeading: false,
    leading:
        showBack
            ? Center(
              child: InkWell(
                onTap: () => Navigator.maybePop(context),
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: AsliStitch.surfaceContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    size: 20,
                    color: AsliStitch.primary,
                  ),
                ),
              ),
            )
            : null,
    titleSpacing: showBack ? 4 : 16,
    backgroundColor: AsliStitch.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    systemOverlayStyle: AppTheme.lightStatusBar,
    shape:
        bottom == null
            ? const Border(bottom: BorderSide(color: AsliStitch.borderSubtle))
            : null,
    title:
        subtitle == null
            ? Text(title, style: AsliTextStyles.appBarTitle())
            : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AsliTextStyles.appBarTitle(compact: true),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AsliTextStyles.badge(
                    weight: AsliFontWeight.semiBold,
                    color: AsliStitch.textSecondary,
                  ),
                ),
              ],
            ),
    actions: actions,
    bottom: bottom,
  );
}

InputDecoration asliInput(
  String label, {
  String? hint,
  String? error,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) => InputDecoration(
  labelText: label.isEmpty ? null : label,
  hintText: hint,
  errorText: error,
  prefixIcon: prefixIcon,
  suffixIcon: suffixIcon,
  isDense: true,
  filled: true,
  fillColor: AsliStitch.surfaceDim,
  hintStyle: AsliTextStyles.subtitle(
    size: AsliFontSize.body,
    color: AsliStitch.textMuted,
  ),
  labelStyle: AsliTextStyles.body(
    size: AsliFontSize.body,
    weight: AsliFontWeight.semiBold,
    color: AsliStitch.textSecondary,
  ),
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AsliStitch.border),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AsliStitch.border),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AsliStitch.primary, width: 1.5),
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
      child:
          u.isEmpty
              ? Icon(fallbackIcon, color: MyTheme.navy, size: size * 0.45)
              : Image.network(
                u,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder:
                    (_, __, ___) => Icon(
                      fallbackIcon,
                      color: MyTheme.navy,
                      size: size * 0.45,
                    ),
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
        showDragHandle: false,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
    final pngUrl =
        (_qr?.pngUrl.isNotEmpty ?? false)
            ? _qr!.pngUrl
            : _repo.productQrPngUrl(p.id);
    final passportId =
        (_qr?.passportId.isNotEmpty ?? false) ? _qr!.passportId : p.passportTag;
    final verificationUrl = _qr?.verificationUrl ?? "";

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        asliModalHeader(
          context,
          icon: Icons.qr_code_2_rounded,
          title: "Product Passport",
          subtitle: passportId.isNotEmpty ? passportId : "Asli 100% Provenance",
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(
                        size: 17,
                        weight: FontWeight.w800,
                        color: AsliStitch.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AsliStitch.accent.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      "Asli 100%",
                      style: AppTheme.body(
                        size: 13,
                        weight: FontWeight.w700,
                        color: AsliStitch.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color:
                      _isPublished
                          ? AsliStitch.success.withValues(alpha: 0.12)
                          : AsliStitch.secondary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color:
                        _isPublished
                            ? AsliStitch.success.withValues(alpha: 0.30)
                            : AsliStitch.secondary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isPublished
                          ? Icons.verified_rounded
                          : Icons.hourglass_top_rounded,
                      size: 18,
                      color:
                          _isPublished
                              ? AsliStitch.success
                              : AsliStitch.secondary,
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
                          size: 12,
                          weight: FontWeight.w500,
                          color:
                              _isPublished
                                  ? AsliStitch.primary
                                  : AsliStitch.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AsliStitch.surfaceDim,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AsliStitch.border),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AsliStitch.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AsliStitch.borderSubtle),
                      ),
                      child:
                          _loading && pngUrl.isEmpty
                              ? const SizedBox(
                                width: 176,
                                height: 176,
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                              : Image.network(
                                pngUrl,
                                width: 176,
                                height: 176,
                                headers: AsliApi.imageHeaders(),
                                loadingBuilder:
                                    (_, child, prog) =>
                                        prog == null
                                            ? child
                                            : const SizedBox(
                                              width: 176,
                                              height: 176,
                                              child: Center(
                                                child:
                                                    CircularProgressIndicator(),
                                              ),
                                            ),
                                errorBuilder:
                                    (_, __, ___) => const SizedBox(
                                      width: 176,
                                      height: 176,
                                      child: Center(
                                        child: Icon(
                                          Icons.qr_code_2_rounded,
                                          size: 96,
                                          color: AsliStitch.primary,
                                        ),
                                      ),
                                    ),
                              ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Scan to verify product origin & halal seal",
                      style: AppTheme.body(
                        size: 13.5,
                        weight: FontWeight.w500,
                        color: AsliStitch.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (verificationUrl.isNotEmpty)
          Container(
            padding: EdgeInsets.fromLTRB(
              24,
              10,
              24,
              MediaQuery.of(context).padding.bottom + 18,
            ),
            decoration: const BoxDecoration(
              color: AsliStitch.surface,
              border: Border(top: BorderSide(color: AsliStitch.borderSubtle)),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: verificationUrl));
                  asliToast("Verification URL copied.");
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AsliStitch.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.content_copy_rounded, size: 18),
                label: Text(
                  "Copy Verification Link",
                  style: AppTheme.body(
                    size: 15,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
