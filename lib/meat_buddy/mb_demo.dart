import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A small fake server for `--dart-define=MB_DEMO=true` and the tests. It
/// answers with the JSON from docs/MEAT_BUDDY_SELLER_BACKEND_API.md. Changes
/// are kept in memory only.
http.Client mbDemoClient() {
  final now = DateTime.now().toUtc();
  String at(int hours) => now.add(Duration(hours: hours)).toIso8601String();
  const img = "https://dokan.om/assets/img/meat_buddy";

  Map<String, dynamic> offer(int id, String title, String photo, num live,
          num meat, List<num> prices, int quantity,
          {int reserved = 0,
          int groups = 0,
          bool hidden = false,
          String? breed,
          int? ageMonths,
          String? gender,
          String? feedingType,
          String? healthStatus,
          String? videoUrl}) =>
      {
        "id": id,
        "animal_title": title,
        "photos": ["$img/$photo"],
        "live_weight_kg": live,
        "meat_kg": meat,
        "location": "Nizwa, Ad Dakhiliyah",
        "description": "Grass-fed, vet checked.",
        "price_omr": prices[0],
        "deal_price": prices[0],
        "floor_price": prices[0],
        "quantity": quantity,
        "reserved": reserved,
        "available": quantity - reserved,
        "status": hidden
            ? "hidden"
            : quantity == reserved
                ? "sold_out"
                : "active",
        "live_groups": groups,
        "breed": breed,
        "age_months": ageMonths,
        "gender": gender,
        "feeding_type": feedingType,
        "health_status": healthStatus,
        "video_url": videoUrl,
      };

  final offers = [
    offer(3, "Dhofari Cow", "cow.jpg", 300, 150, [490], 3,
        reserved: 1,
        groups: 2,
        breed: "Dhofari",
        ageMonths: 24,
        gender: "female",
        feedingType: "Grass-fed",
        healthStatus: "Vet checked, vaccinated"),
    offer(4, "Mountain Goat", "sheep.jpg", 38, 19, [92], 6,
        groups: 1, breed: "Jabal Akhdar", ageMonths: 14, gender: "male"),
    offer(5, "Young Camel", "camel.jpg", 380, 210, [680], 1, reserved: 1),
    offer(6, "Batinah Bull", "cow_2.jpg", 310, 175, [520], 2, hidden: true),
  ];

  Map<String, dynamic> ref(int id) {
    final o = offers.firstWhere((o) => o["id"] == id);
    return {
      "id": id,
      "animal_title": o["animal_title"],
      "photo_url": (o["photos"] as List).first,
      "meat_kg": o["meat_kg"],
    };
  }

  Map<String, dynamic> group(int id, String title, int offerId, String status,
          String result, num asking, num price, Map<String, dynamic> more) =>
      {
        "id": id,
        "post_id": 100 + id,
        "title": title,
        "total_shares": 7,
        "members_count": 5,
        "target_meat_kg": 160,
        "status": status,
        "deadline": null,
        "offer": ref(offerId),
        "asking_price": asking,
        "my_price": price,
        "accepted": false,
        "rank": 2,
        "candidates_count": 12,
        "lowest_price": 450,
        "my_votes": 0,
        "votes_cast": 0,
        "result": result,
        "final_price": null,
        "winner_price": null,
        "paid_count": null,
        "order_id": null,
        "is_chosen": false,
        "final_offer": null,
        "final_offer_status": null,
        "rounds": const [],
        ...more,
      };

  final groups = [
    group(1, "Eid share, family of 7", 3, "voting", "pending", 490, 490,
        {"deadline": at(13), "my_votes": 2, "votes_cast": 4}),
    group(2, "Office lunch group", 3, "bargaining", "pending", 490, 490, {
      "deadline": at(20),
      "is_chosen": true,
      "final_offer": 450,
      "final_offer_status": "pending",
      "my_votes": 4,
      "votes_cast": 5,
    }),
    group(3, "Al Khuwair neighbours", 5, "paying", "won", 680, 660, {
      "deadline": at(6),
      "is_chosen": true,
      "final_offer": 660,
      "final_offer_status": "accepted",
      "final_price": 660,
      "paid_count": 3,
      "accepted": true,
      "rank": 1,
      "lowest_price": 660,
      "my_votes": 4,
      "votes_cast": 5,
    }),
    group(4, "Ramadan family share", 3, "ordered", "won", 490, 457, {
      "is_chosen": true,
      "final_offer": 457,
      "final_offer_status": "accepted",
      "final_price": 457,
      "order_id": 88,
      "my_votes": 4,
      "votes_cast": 5,
    }),
    group(5, "Seeb friends", 3, "ordered", "lost", 490, 490,
        {"winner_price": 430, "my_votes": 1, "votes_cast": 5}),
  ];

  var nextMsgId = 5540;
  final messagesByGroup = <int, List<Map<String, dynamic>>>{
    2: [
      {
        "id": 5530,
        "type": "winner",
        "name": "",
        "is_me": false,
        "text": "The group chose your Dhofari Cow. Agree on a final price here.",
        "amount": null,
        "created_at": at(-3),
      },
      {
        "id": 5531,
        "type": "offer",
        "name": "Yousuf B.",
        "is_me": false,
        "text": "Can you do 430 OMR for our 7-share group?",
        "amount": 430,
        "created_at": at(-2),
      },
      {
        "id": 5532,
        "type": "vendor",
        "name": "Nizwa Livestock",
        "is_me": true,
        "text": "I can go down to 450 OMR, fresh and vet checked.",
        "amount": null,
        "created_at": at(-1),
      },
      {
        "id": 5533,
        "type": "final_offer",
        "name": "Yousuf B.",
        "is_me": false,
        "text": "Final offer: 450 OMR",
        "amount": 450,
        "created_at": at(-1),
      },
    ],
    3: [
      {
        "id": 5501,
        "type": "winner",
        "name": "",
        "is_me": false,
        "text": "The group chose your Young Camel.",
        "amount": null,
        "created_at": at(-10),
      },
      {
        "id": 5502,
        "type": "deal",
        "name": "",
        "is_me": false,
        "text": "Price agreed at 660 OMR. Members are paying now.",
        "amount": 660,
        "created_at": at(-8),
      },
    ],
  };

  const next = {
    "placed": ["confirmed", "cancel"],
    "confirmed": ["slaughtered", "cancel"],
    "slaughtered": ["out_for_delivery"],
    "out_for_delivery": ["delivered"],
  };

  Map<String, dynamic> order(int id, String status, String payout) => {
        "id": id,
        "order_ref": "MB-104-7F$id",
        "group_title": "Ramadan family share",
        "offer": ref(3),
        "total_shares": 7,
        "final_price": 457,
        "status": status,
        "slaughter_date": null,
        "members": [
          {
            "name": "Yousuf B.",
            "phone": "+968 9000 0001",
            "shares": 4,
            "meat_kg": 85.7,
            "amount_paid": 261.143,
            "address": "House 12, Al Khuwair, Muscat",
          },
          {
            "name": "Hamed S.",
            "phone": "+968 9000 0002",
            "shares": 3,
            "meat_kg": 64.3,
            "amount_paid": 195.857,
            "address": null,
          },
        ],
        "payout": {
          "gross": 457,
          "commission": 22.85,
          "net": 434.15,
          "status": payout,
        },
        "timeline": <Map<String, dynamic>>[
          {"status": "placed", "at": at(-5), "note": null},
          if (status == "delivered")
            {"status": "delivered", "at": at(-1), "note": null},
        ],
        "next_actions": next[status] ?? [],
        "created_at": at(-5),
      };

  final orders = [order(88, "placed", "held"), order(80, "delivered", "released")];

  bool isActive(Map<String, dynamic> o) =>
      o["status"] != "delivered" && o["status"] != "cancelled";

  double payouts(String status) => orders
      .where((o) => o["payout"]["status"] == status)
      .fold(0.0, (sum, o) => sum + (o["payout"]["net"] as num));

  dynamic answer(http.Request req) {
    final path = req.url.pathSegments
        .skipWhile((s) => s != "meat-buddy")
        .skip(1)
        .toList();
    final q = req.url.queryParameters;
    final id = path.length > 1 ? int.tryParse(path[1]) : null;
    final json = (req.headers["content-type"] ?? "").contains("json") &&
            req.body.isNotEmpty
        ? jsonDecode(req.body) as Map<String, dynamic>
        : const <String, dynamic>{};

    switch (path.first) {
      case "application":
        return {"status": "approved", "farm_name": "Nizwa Livestock"};
      case "dashboard":
        return {
          "vendor": {
            "name": "Nizwa Livestock",
            "photo_url": "",
            "location": "Nizwa, Ad Dakhiliyah",
            "rating": 4.6,
          },
          "active_offers": offers.where((o) => o["status"] == "active").length,
          "live_groups": groups.where((g) => g["result"] == "pending").length,
          "won_awaiting_payment":
              groups.where((g) => g["status"] == "paying").length,
          "orders_to_handle": orders.where(isActive).length,
          "pending_payout": payouts("held"),
          "released_total": payouts("released"),
          "action_orders": orders.where(isActive).toList(),
          "recent_results":
              groups.where((g) => g["result"] != "pending").toList(),
        };
      case "earnings":
        return {
          "pending": payouts("held"),
          "released": payouts("released"),
          "commission_total": 22.85,
          "recent": [
            for (final o in orders)
              {
                "order_id": o["id"],
                "order_ref": o["order_ref"],
                "net": o["payout"]["net"],
                "status": o["payout"]["status"],
                "at": o["created_at"],
              }
          ],
        };
      case "offers":
        if (id == null) {
          if (req.method == "POST") return null; // the demo does not keep it
          return offers.where((o) => o["status"] == q["status"]).toList();
        }
        final o = offers.firstWhere((o) => o["id"] == id);
        if (req.method == "DELETE") {
          offers.remove(o);
        } else if (path.last == "visibility") {
          o["status"] = json["active"] == true ? "active" : "hidden";
        }
        return o;
      case "groups":
        if (id != null) {
          final g = groups.firstWhere((g) => g["id"] == id);
          final msgs = messagesByGroup.putIfAbsent(id, () => []);
          if (path.last == "messages") {
            if (req.method == "POST") {
              final msg = {
                "id": ++nextMsgId,
                "type": "vendor",
                "name": "Nizwa Livestock",
                "is_me": true,
                "text": json["text"] ?? "",
                "amount": null,
                "created_at": at(0),
              };
              msgs.add(msg);
              return msg;
            }
            final afterId = int.tryParse(q["after_id"] ?? "0") ?? 0;
            return msgs.where((m) => (m["id"] as int) > afterId).toList();
          }
          if (path.last == "accept") {
            final amount = json["amount"] ?? g["final_offer"];
            g["status"] = "paying";
            g["result"] = "won";
            g["final_offer_status"] = "accepted";
            g["final_price"] = amount;
            g["my_price"] = amount;
            g["accepted"] = true;
            g["paid_count"] = 0;
            msgs.add({
              "id": ++nextMsgId,
              "type": "deal",
              "name": "",
              "is_me": false,
              "text": "Price agreed at $amount OMR. Members can pay now.",
              "amount": amount,
              "created_at": at(0),
            });
            return g;
          }
          if (path.last == "decline") {
            final amount = json["amount"] ?? g["final_offer"];
            g["final_offer_status"] = "declined";
            msgs.add({
              "id": ++nextMsgId,
              "type": "vendor",
              "name": "Nizwa Livestock",
              "is_me": true,
              "text": "Declined $amount OMR",
              "amount": null,
              "created_at": at(0),
            });
            return g;
          }
          return g;
        }
        return groups.where((g) {
          final r = g["result"];
          return switch (q["tab"]) {
            "live" => r == "pending",
            "won" => r == "won",
            _ => r != "pending" && r != "won",
          };
        }).toList();
      case "orders":
        if (id == null) {
          return orders
              .where((o) =>
                  q["tab"] == "active" ? isActive(o) : o["status"] == q["tab"])
              .toList();
        }
        final o = orders.firstWhere((o) => o["id"] == id);
        if (req.method == "POST") {
          final status =
              path.last == "cancel" ? "cancelled" : json["status"] as String;
          o["status"] = status;
          o["next_actions"] = next[status] ?? [];
          o["slaughter_date"] = json["slaughter_date"] ?? o["slaughter_date"];
          (o["timeline"] as List)
              .add({"status": status, "at": at(0), "note": json["reason"]});
          if (status == "delivered") o["payout"]["status"] = "released";
          if (status == "cancelled") o["payout"]["status"] = "refunded";
        }
        return o;
    }
    return null;
  }

  return MockClient((req) async => http.Response(
        jsonEncode({
          "success": true,
          "message": "",
          "data": answer(req),
          "meta": {"current_page": 1, "last_page": 1},
        }),
        200,
        headers: {"content-type": "application/json; charset=utf-8"},
      ));
}
