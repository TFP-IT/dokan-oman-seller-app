import 'package:active_ecommerce_seller_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_seller_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_application_screen.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_main.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/repositories/auth_repository.dart';
import 'package:active_ecommerce_seller_app/screens/login.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

/// Access check, chooser status, push registration and sign-out.
class MbSession {
  static bool _tokenListener = false;

  /// Only approved vendors get the dashboard. Anything else, an error too,
  /// goes to the status screen, which explains it and can try again.
  static Future<Widget> startScreen() async {
    try {
      final app = await MbRepository.application(signOutOnAuthError: false);
      if (app.isApproved) return const MbMain();
      return MbApplicationScreen(initial: app);
    } catch (e) {
      debugPrint("meat-buddy application check: $e");
      return const MbApplicationScreen();
    }
  }

  /// The line under the Meat Buddy card; null shows nothing.
  static Future<ServiceStatus?> getStatus() async {
    try {
      final app = await MbRepository.application(signOutOnAuthError: false);
      if (app.isPending) {
        return const ServiceStatus(
            "Application under review", MyTheme.amber_ink);
      }
      if (app.isRejected) {
        return const ServiceStatus("Application needs changes", MyTheme.red);
      }
      if (!app.isApproved) return null;
      final d = await MbRepository.dashboard(signOutOnAuthError: false);
      if (d.ordersToHandle > 0) {
        return ServiceStatus(
            d.ordersToHandle == 1
                ? "1 order to handle"
                : "${d.ordersToHandle} orders to handle",
            MyTheme.amber_ink);
      }
      if (d.liveGroups > 0) {
        return ServiceStatus(
            d.liveGroups == 1
                ? "In 1 live group"
                : "In ${d.liveGroups} live groups",
            MyTheme.green);
      }
      return const ServiceStatus("Active", MyTheme.green);
    } catch (_) {
      return null;
    }
  }

  static Future<void> registerPush() async {
    if (is_logged_in.$ != true || (access_token.$ ?? "").isEmpty) return;
    if (Firebase.apps.isEmpty) return;
    try {
      if (!_tokenListener) {
        _tokenListener = true;
        FirebaseMessaging.instance.onTokenRefresh.listen((t) {
          if (is_logged_in.$ == true) {
            MbRepository.registerDevice(t).catchError((_) {});
          }
        });
      }
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await MbRepository.registerDevice(token);
    } catch (e) {
      debugPrint("meat-buddy push register: $e");
    }
  }

  static Future<void> signOut(BuildContext context) async {
    try {
      await AuthRepository().getLogoutResponse();
    } catch (_) {}
    AuthHelper().clearUserData();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
        context, MaterialPageRoute(builder: (_) => Login()), (r) => false);
  }
}
