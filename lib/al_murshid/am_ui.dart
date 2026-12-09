import 'package:active_ecommerce_seller_app/al_murshid/am_api.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/custom/toast_component.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:toast/toast.dart';
import 'package:url_launcher/url_launcher.dart';

/// OMR formatted with 3 decimals per `al-murshid-driver-app.md` §1.
String amOmr(num? v, {String currency = "OMR"}) =>
    "$currency ${(v ?? 0).toStringAsFixed(3)}";

String amErrorText(Object e) => e is AmApiException
    ? e.message
    : "Something went wrong. Please try again.";

void amToast(String msg) {
  try {
    ToastComponent.showDialog(msg, gravity: Toast.center, duration: 3);
  } catch (_) {}
}

Future<void> amCallPhone(String phone) async {
  final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (clean.isEmpty) return;
  final uri = Uri(scheme: "tel", path: clean);
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) {
    await Clipboard.setData(ClipboardData(text: phone));
    amToast("Copied: $phone");
  }
}

Future<bool> amConfirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
  bool danger = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        title,
        style: AppTheme.body(size: 17, weight: FontWeight.w700, color: MyTheme.ink),
      ),
      content: Text(
        text,
        style: AppTheme.body(size: 14, color: MyTheme.dark_grey, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text("Back"),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: danger ? MyTheme.red : MyTheme.navy,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}

AppBar amAppBar(
  String title, {
  bool showBack = true,
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
}) =>
    AppBar(
      automaticallyImplyLeading: showBack,
      backgroundColor: MyTheme.navy,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: AppTheme.darkStatusBar,
      iconTheme: const IconThemeData(color: Colors.white),
      title: Text(
        title,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.body(size: 18, weight: FontWeight.w600, color: Colors.white),
      ),
      actions: actions,
      bottom: bottom,
    );

InputDecoration amInput(String label, {String? hint, String? error}) {
  OutlineInputBorder border(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(MyTheme.radius_control),
        borderSide: BorderSide(color: c),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: error,
    errorMaxLines: 2,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: border(MyTheme.hairline),
    enabledBorder: border(MyTheme.hairline),
    focusedBorder: border(MyTheme.navy),
    errorBorder: border(MyTheme.red),
  );
}

BoxDecoration amSurface({Color? color, Color? borderColor}) => BoxDecoration(
      color: color ?? MyTheme.white,
      borderRadius: BorderRadius.circular(MyTheme.radius_card),
      border: Border.all(color: borderColor ?? MyTheme.hairline),
    );

class AmCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  const AmCard({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.borderColor,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) => Material(
        color: color ?? MyTheme.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MyTheme.radius_card),
          side: BorderSide(color: borderColor ?? MyTheme.hairline),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: padding,
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      );
}

class AmPill extends StatelessWidget {
  final String text;
  final Color fg;
  final Color bg;

  const AmPill(
    this.text, {
    super.key,
    this.fg = MyTheme.navy,
    this.bg = MyTheme.blue_tint,
  });

  factory AmPill.status(String status, [String? label]) {
    final text = (label != null && label.isNotEmpty) ? label : status;
    return switch (status) {
      "pending" => AmPill(text, fg: MyTheme.amber_ink, bg: MyTheme.amber_soft),
      "confirmed" => AmPill(text, fg: MyTheme.navy, bg: MyTheme.blue_tint),
      "in_progress" =>
        AmPill(text, fg: MyTheme.green, bg: const Color(0xFFDCFCE7)),
      "completed" =>
        AmPill(text, fg: MyTheme.green, bg: const Color(0xFFDCFCE7)),
      "cancelled" =>
        AmPill(text, fg: MyTheme.red, bg: const Color(0xFFFEE2E2)),
      _ => AmPill(text, fg: MyTheme.dark_grey, bg: const Color(0xFFF1F5F9)),
    };
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: AppTheme.body(size: 11.5, weight: FontWeight.w700, color: fg),
        ),
      );
}

class AmButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final Color? color;
  final IconData? icon;

  const AmButton({
    super.key,
    required this.label,
    this.onPressed,
    this.busy = false,
    this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppTheme.body(
                  size: 15,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          );

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? MyTheme.navy,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MyTheme.radius_control),
          ),
        ),
        child: child,
      ),
    );
  }
}

class AmEmptyView extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback? onRetry;

  const AmEmptyView({
    super.key,
    required this.text,
    this.icon = Icons.directions_car_outlined,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(32, 88, 32, 32),
        children: [
          Icon(icon, size: 46, color: MyTheme.medium_grey),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTheme.body(size: 14.5, color: MyTheme.dark_grey, height: 1.4),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 10),
            Center(
              child: TextButton(onPressed: onRetry, child: const Text("Try again")),
            ),
          ],
        ],
      );
}

