import 'package:active_ecommerce_seller_app/al_murshid/am_api.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_models.dart';
import 'package:flutter/foundation.dart';

/// Raised after any driver mutation so open Al Murshid screens refresh.
final ValueNotifier<int> amRefreshTick = ValueNotifier(0);

/// Raised when navigating to the Trips tab so it reloads fresh requests/trips.
final ValueNotifier<int> amTripsRefreshTick = ValueNotifier(0);

/// Repository covering every endpoint in `docs/al-murshid-driver-app.md`.
class AmRepository {
  // ---- Onboarding & status --------------------------------------------------

  static Future<AmStatusResponse> status({bool signOutOnAuthError = true}) async =>
      AmStatusResponse.fromJson(
        await AmApi.get("status", signOutOnAuthError: signOutOnAuthError),
      );

  static Future<AmUploadedPhoto> uploadPhoto(String filePath) async =>
      AmUploadedPhoto.fromJson(await AmApi.uploadPhoto(filePath));

  static Future<AmDriver> apply(Map<String, dynamic> body) async {
    final res = await AmApi.post("apply", body: body);
    return AmDriver.fromJson(amMap(res["data"]));
  }

  // ---- Dashboard & availability ---------------------------------------------

  static Future<AmDashboard> dashboard({bool signOutOnAuthError = true}) async =>
      AmDashboard.fromJson(
        await AmApi.get("dashboard", signOutOnAuthError: signOutOnAuthError),
      );

  static Future<String> setAvailability(String status) async {
    final res = await AmApi.post("availability", body: {"status": status});
    return amStr(res["availability"]).isEmpty
        ? status
        : amStr(res["availability"]);
  }

  // ---- Profile & rates ------------------------------------------------------

  static Future<AmDriver> profile() async {
    final res = await AmApi.get("profile");
    return AmDriver.fromJson(amMap(res["data"]));
  }

  static Future<AmDriver> updateProfile(Map<String, dynamic> body) async {
    final res = await AmApi.put("profile", body: body);
    return AmDriver.fromJson(amMap(res["data"]));
  }

  static Future<Map<String, double>> rates() async {
    final res = await AmApi.get("rates");
    return amRatesMap(res["rates"] ?? res["data"]);
  }

  static Future<Map<String, double>> updateRates(
    Map<String, double?> rates,
  ) async {
    final res = await AmApi.put("rates", body: {"rates": rates});
    return amRatesMap(res["rates"] ?? res["data"]);
  }

  // ---- Trips ----------------------------------------------------------------

  static Future<AmTripsPage> trips({
    String tab = "requests",
    int page = 1,
  }) async =>
      AmTripsPage.fromJson(
        await AmApi.get("trips", query: {"tab": tab, "page": "$page"}),
      );

  static Future<AmTrip> trip(int id) async {
    final res = await AmApi.get("trips/$id");
    return AmTrip.fromJson(amMap(res["data"]));
  }

  static Future<(String message, AmTrip trip)> acceptTrip(int id) async {
    final res = await AmApi.post("trips/$id/accept");
    return (
      amStr(res["message"]).isEmpty ? "Trip accepted." : amStr(res["message"]),
      AmTrip.fromJson(amMap(res["data"])),
    );
  }

  static Future<String> declineTrip(int id, String reason) async {
    final res = await AmApi.post("trips/$id/decline", body: {"reason": reason});
    return amStr(res["message"]).isEmpty
        ? "Trip declined."
        : amStr(res["message"]);
  }

  static Future<(String message, AmTrip trip)> endTrip(int id) async {
    final res = await AmApi.post("trips/$id/end");
    return (
      amStr(res["message"]).isEmpty ? "Trip completed." : amStr(res["message"]),
      AmTrip.fromJson(amMap(res["data"])),
    );
  }

  // ---- Earnings -------------------------------------------------------------

  static Future<AmEarningsPage> earnings({
    String period = "month",
    String? from,
    String? to,
    int page = 1,
  }) async =>
      AmEarningsPage.fromJson(
        await AmApi.get("earnings", query: {
          "period": period,
          if (from != null && from.isNotEmpty) "from": from,
          if (to != null && to.isNotEmpty) "to": to,
          "page": "$page",
        }),
      );

  // ---- Reviews --------------------------------------------------------------

  static Future<AmReviewsPage> reviews({
    String filter = "all",
    int? stars,
    int page = 1,
  }) async =>
      AmReviewsPage.fromJson(
        await AmApi.get("reviews", query: {
          "filter": filter,
          if (stars != null) "stars": "$stars",
          "page": "$page",
        }),
      );

  static Future<AmReview> replyReview(int id, String reply) async {
    final res = await AmApi.put("reviews/$id/reply", body: {"reply": reply});
    return AmReview.fromJson(amMap(res["data"]));
  }

  static Future<AmReview> deleteReviewReply(int id) async {
    final res = await AmApi.delete("reviews/$id/reply");
    return AmReview.fromJson(amMap(res["data"]));
  }

  // ---- Time off -------------------------------------------------------------

  static Future<AmTimeOffData> timeOff() async =>
      AmTimeOffData.fromJson(await AmApi.get("time-off"));

  static Future<AmTimeOff> addTimeOff({
    required String startsOn,
    required String endsOn,
    String note = "",
  }) async {
    final res = await AmApi.post("time-off", body: {
      "starts_on": startsOn,
      "ends_on": endsOn,
      if (note.isNotEmpty) "note": note,
    });
    return AmTimeOff.fromJson(amMap(res["data"]));
  }

  static Future<void> deleteTimeOff(int id) async {
    await AmApi.delete("time-off/$id");
  }
}

