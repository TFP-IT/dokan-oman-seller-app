import 'package:active_ecommerce_seller_app/al_murshid/am_api.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_main.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_status_screen.dart';
import 'package:active_ecommerce_seller_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/login.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Entry point & ServiceChooser live status for Al Murshid Driver.
class AmSession {
  /// Called when the seller picks "Al Murshid Driver" in [ServiceChooser].
  /// Calls `GET /status` first as required by `al-murshid-driver-app.md` §4.
  static Future<Widget> startScreen() async {
    try {
      final st = await AmRepository.status(signOutOnAuthError: false);
      if (st.isActive || st.isSuspended) {
        return AmMain(initialStatus: st);
      }
      return AmStatusScreen(initial: st);
    } on AmApiException catch (e) {
      return AmStatusScreen(initialError: e);
    } catch (e) {
      return AmStatusScreen(initialError: e);
    }
  }

  /// Short live status line shown on the ServiceChooser card.
  static Future<ServiceStatus?> getStatus() async {
    try {
      final st = await AmRepository.status(signOutOnAuthError: false);
      if (st.isPending) {
        return const ServiceStatus("Application under review", MyTheme.amber_ink);
      }
      if (st.isRejected) {
        return const ServiceStatus("Application needs changes", MyTheme.red);
      }
      if (st.isSuspended) {
        return const ServiceStatus("Account paused", MyTheme.red);
      }
      if (st.isNotApplied) {
        return const ServiceStatus("Apply as a driver", MyTheme.navy);
      }
      final d = await AmRepository.dashboard(signOutOnAuthError: false);
      final reqs = d.requestsCount == 1
          ? "1 request"
          : "${d.requestsCount} requests";
      return d.availability == "available"
          ? ServiceStatus("Available · $reqs", MyTheme.green)
          : ServiceStatus(
              "${d.availability[0].toUpperCase()}${d.availability.substring(1)} · $reqs",
              MyTheme.dark_grey,
            );
    } catch (_) {
      return null;
    }
  }

  static Future<void> signOut(BuildContext context) async {
    await AuthHelper().clearUserData();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => Login()),
      (route) => false,
    );
  }
}

