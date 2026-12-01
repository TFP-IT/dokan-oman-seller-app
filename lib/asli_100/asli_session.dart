import 'package:active_ecommerce_seller_app/asli_100/asli_api.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_application_screen.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_main.dart';
import 'package:active_ecommerce_seller_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/repositories/auth_repository.dart';
import 'package:active_ecommerce_seller_app/screens/login.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Admin-managed gate, ServiceChooser status and sign-out for Asli 100% Seller.
class AsliSession {
  /// Checks approval/activation status (admin panel manages registration, mirrors `HmSession`).
  static Future<Widget> startScreen() async {
    final repo = AsliRepository();
    try {
      final app = await repo.application(signOutOnAuthError: false);
      if (app.isApproved) return const AsliMain();
      if (app.isPending || app.isRejected) {
        return AsliApplicationScreen(initial: app);
      }
      // If `not_applied`, check if admin activated the farm directly via profile endpoint.
      try {
        await repo.profile(signOutOnAuthError: false);
        return const AsliMain();
      } catch (_) {
        return AsliApplicationScreen(initial: app);
      }
    } on AsliApiException catch (e) {
      if (e.status == 403 || e.status == 404) {
        return const AsliApplicationScreen();
      }
    } catch (e) {
      debugPrint("asli-100 status check: $e");
    }
    return const AsliMain();
  }

  /// Silent status summary shown under the Asli 100% card in [ServiceChooser].
  static Future<ServiceStatus?> getStatus() async {
    try {
      final repo = AsliRepository();
      final app = await repo.application(signOutOnAuthError: false);
      if (app.isPending) {
        return const ServiceStatus(
          "Application under review",
          MyTheme.amber_ink,
        );
      }
      if (app.isRejected) {
        return const ServiceStatus("Application needs changes", MyTheme.red);
      }
      if (app.isNotApplied) {
        // Check silently if directly activated in Admin Panel
        try {
          await repo.profile(signOutOnAuthError: false);
        } catch (_) {
          return null;
        }
      }
      final res = await repo.orders(
        status: "all",
        page: 1,
        perPage: 1,
        signOutOnAuthError: false,
      );
      final k = res.kpis;
      if (k.actionRequired > 0) {
        return ServiceStatus(
          "Verified, ${k.actionRequired} order${k.actionRequired > 1 ? 's' : ''} need action",
          MyTheme.amber_ink,
        );
      }
      return const ServiceStatus("Verified Producer", MyTheme.green);
    } catch (_) {
      return null;
    }
  }

  static Future<void> signOut(BuildContext context) async {
    try {
      await AuthRepository().getLogoutResponse();
    } catch (_) {}
    AuthHelper().clearUserData();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => Login()),
      (r) => false,
    );
  }
}
