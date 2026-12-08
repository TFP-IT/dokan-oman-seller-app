import 'dart:io';

import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:flutter/foundation.dart';

/// Raised after every change and every Meat Buddy push; open screens reload.
final ValueNotifier<int> mbRefreshTick = ValueNotifier(0);

/// One method per endpoint in docs/MEAT_BUDDY_SELLER_BACKEND_API.md.
class MbRepository {
  static Map<String, dynamic> _data(Map<String, dynamic> res) =>
      mbMap(res["data"]);

  static Future<MbPage<T>> _page<T>(String path, Map<String, String> query,
      int page, T Function(Map<String, dynamic>) parse) async {
    final res = await MbApi.get(path, query: {...query, "page": "$page"});
    return MbPage(mbListOf(res["data"], parse), page,
        mbInt(mbMap(res["meta"])["last_page"]));
  }

  // ---- account

  static Future<MbApplication> application(
          {bool signOutOnAuthError = true}) async =>
      MbApplication.fromJson(_data(await MbApi.get("application",
          signOutOnAuthError: signOutOnAuthError)));

  static Future<MbDashboard> dashboard(
          {bool signOutOnAuthError = true}) async =>
      MbDashboard.fromJson(_data(await MbApi.get("dashboard",
          signOutOnAuthError: signOutOnAuthError)));

  static Future<MbEarnings> earnings() async =>
      MbEarnings.fromJson(_data(await MbApi.get("earnings")));

  static Future<void> registerDevice(String token) async {
    await MbApi.post("device",
        body: {
          "device_token": token,
          "device_type": Platform.isIOS ? "ios" : "android",
        },
        signOutOnAuthError: false);
  }

  // ---- animals

  static Future<MbPage<MbOffer>> offers(String status, int page) =>
      _page("offers", {"status": status}, page, MbOffer.fromJson);

  /// Creates when [id] is null. [newPhotos] are local paths; [removedPhotos]
  /// are URLs from [MbOffer.photos].
  static Future<void> saveOffer({
    int? id,
    required Map<String, String> fields,
    required List<String> newPhotos,
    required List<String> removedPhotos,
    String? newVideo,
    bool removeVideo = false,
    required String key,
  }) =>
      MbApi.multipart(id == null ? "offers" : "offers/$id",
          fields: {
            ...fields,
            for (final (i, url) in removedPhotos.indexed)
              "remove_photos[$i]": url,
            if (removeVideo) "remove_video": "1",
          },
          files: {
            for (final (i, path) in newPhotos.indexed) "photos[$i]": path,
            if (newVideo != null) "video": newVideo,
          },
          key: key);

  static Future<void> setOfferActive(int id, bool active, String key) =>
      MbApi.post("offers/$id/visibility", body: {"active": active}, key: key);

  static Future<void> deleteOffer(int id, String key) =>
      MbApi.delete("offers/$id", key: key);

  // ---- groups

  static Future<MbPage<MbGroup>> groups(String tab, int page) =>
      _page("groups", {"tab": tab}, page, MbGroup.fromJson);

  static Future<MbGroup> group(int id) async =>
      MbGroup.fromJson(_data(await MbApi.get("groups/$id")));

  static Future<List<MbChatMessage>> groupMessages(int id,
          {int afterId = 0}) async =>
      mbListOf(
          (await MbApi.get("groups/$id/messages",
              query: {"after_id": "$afterId"}))["data"],
          MbChatMessage.fromJson);

  static Future<void> sendGroupMessage(int id, String text, String key) =>
      MbApi.post("groups/$id/messages", body: {"text": text}, key: key);

  static Future<void> answerFinalOffer(
          int id, double amount, bool accept, String key) =>
      MbApi.post("groups/$id/final-offer/${accept ? "accept" : "decline"}",
          body: {"amount": amount}, key: key);

  // ---- orders

  static Future<MbPage<MbOrder>> orders(String tab, int page) =>
      _page("orders", {"tab": tab}, page, MbOrder.fromJson);

  static Future<MbOrder> order(int id) async =>
      MbOrder.fromJson(_data(await MbApi.get("orders/$id")));

  /// [slaughterDate] is `yyyy-MM-dd`.
  static Future<void> setOrderStatus(int id, String status, String key,
          {String? slaughterDate}) =>
      MbApi.post("orders/$id/status",
          body: {
            "status": status,
            if (slaughterDate != null) "slaughter_date": slaughterDate,
          },
          key: key);

  static Future<void> cancelOrder(int id, String reason, String key) =>
      MbApi.post("orders/$id/cancel", body: {"reason": reason}, key: key);
}
