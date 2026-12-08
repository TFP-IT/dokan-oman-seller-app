// Models for `/seller/meat-buddy/*`. The JSON is described in
// docs/MEAT_BUDDY_SELLER_BACKEND_API.md.

Map<String, dynamic> mbMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<T> mbListOf<T>(dynamic v, T Function(Map<String, dynamic>) parse) =>
    v is List ? v.map((e) => parse(mbMap(e))).toList() : <T>[];

String mbStr(dynamic v) => v?.toString().trim() ?? "";
int mbInt(dynamic v) => mbNum(v)?.toInt() ?? 0;
double? mbNum(dynamic v) => v is num ? v.toDouble() : double.tryParse(mbStr(v));
bool mbBool(dynamic v) => v == true || v == 1 || v == "1";

/// Server times are UTC; the app shows local time.
DateTime? mbDate(dynamic v) => DateTime.tryParse(mbStr(v))?.toLocal();

class MbApplication {
  /// not_applied | pending | approved | rejected
  final String status;
  final String farmName;
  final String adminNotes;

  MbApplication.fromJson(Map<String, dynamic> j)
      : status = mbStr(j["status"]),
        farmName = mbStr(j["farm_name"]),
        adminNotes = mbStr(j["admin_notes"]);

  bool get isApproved => status == "approved";
  bool get isPending => status == "pending";
  bool get isRejected => status == "rejected";
}

/// What customers see about this vendor.
class MbVendor {
  final String name;
  final String photoUrl;
  final String location;
  final double rating;

  MbVendor.fromJson(Map<String, dynamic> j)
      : name = mbStr(j["name"]),
        photoUrl = mbStr(j["photo_url"]),
        location = mbStr(j["location"]),
        rating = mbNum(j["rating"]) ?? 0;
}

class MbDashboard {
  final MbVendor vendor;
  final int activeOffers;
  final int liveGroups;
  final int wonAwaitingPayment;
  final int ordersToHandle;
  final double pendingPayout;
  final double releasedTotal;
  final List<MbOrder> actionOrders;
  final List<MbGroup> recentResults;

  MbDashboard.fromJson(Map<String, dynamic> j)
      : vendor = MbVendor.fromJson(mbMap(j["vendor"])),
        activeOffers = mbInt(j["active_offers"]),
        liveGroups = mbInt(j["live_groups"]),
        wonAwaitingPayment = mbInt(j["won_awaiting_payment"]),
        ordersToHandle = mbInt(j["orders_to_handle"]),
        pendingPayout = mbNum(j["pending_payout"]) ?? 0,
        releasedTotal = mbNum(j["released_total"]) ?? 0,
        actionOrders = mbListOf(j["action_orders"], MbOrder.fromJson),
        recentResults = mbListOf(j["recent_results"], MbGroup.fromJson);
}

/// An animal the vendor sells whole.
class MbOffer {
  final int id;
  final String title;
  final List<String> photos;
  final double liveWeightKg;
  final double meatKg;
  final String location;
  final String description;
  final double price;
  final int quantity;
  final int reserved;
  final int available;

  /// active | hidden | sold_out
  final String status;
  final int liveGroups;

  // Optional animal details (shown on the customer animal page before voting)
  final String breed;
  final int? ageMonths;
  final String gender;
  final String feedingType;
  final String healthStatus;
  final String videoUrl;

  MbOffer.fromJson(Map<String, dynamic> j)
      : id = mbInt(j["id"]),
        title = mbStr(j["animal_title"]),
        photos = j["photos"] is List
            ? (j["photos"] as List).map(mbStr).where((u) => u != "").toList()
            : const [],
        liveWeightKg = mbNum(j["live_weight_kg"]) ?? 0,
        meatKg = mbNum(j["meat_kg"]) ?? 0,
        location = mbStr(j["location"]),
        description = mbStr(j["description"]),
        price = mbNum(j["price_omr"]) ?? 0,
        quantity = mbInt(j["quantity"]),
        reserved = mbInt(j["reserved"]),
        available = mbInt(j["available"]),
        status = mbStr(j["status"]),
        liveGroups = mbInt(j["live_groups"]),
        breed = mbStr(j["breed"]),
        ageMonths = mbNum(j["age_months"])?.toInt(),
        gender = mbStr(j["gender"]),
        feedingType = mbStr(j["feeding_type"]),
        healthStatus = mbStr(j["health_status"]),
        videoUrl = mbStr(j["video_url"]);

  bool get isHidden => status == "hidden";
  String get photoUrl => photos.isEmpty ? "" : photos.first;
}

/// The short animal object inside groups and orders.
class MbOfferRef {
  final int id;
  final String title;
  final String photoUrl;
  final double meatKg;

  MbOfferRef.fromJson(Map<String, dynamic> j)
      : id = mbInt(j["id"]),
        title = mbStr(j["animal_title"]),
        photoUrl = mbStr(j["photo_url"]),
        meatKg = mbNum(j["meat_kg"]) ?? 0;
}

/// A message in a chosen group's chat.
class MbChatMessage {
  final int id;
  final String type;
  final String name;
  final bool isMe;
  final String text;
  final double? amount;
  final DateTime? createdAt;

  MbChatMessage.fromJson(Map<String, dynamic> j)
      : id = mbInt(j["id"]),
        type = mbStr(j["type"]),
        name = mbStr(j["name"]),
        isMe = mbBool(j["is_me"]),
        text = mbStr(j["text"]),
        amount = mbNum(j["amount"]),
        createdAt = mbDate(j["created_at"]);
}

/// One of the vendor's animals taking part in one customer group. A group
/// with two of the vendor's animals gives two of these.
class MbGroup {
  final int id;
  final String title;
  final int totalShares;
  final int membersCount;
  final double? targetMeatKg;

  /// The group's status: bargaining | voting | paying | ordered | cancelled
  final String status;
  final DateTime? deadline;
  final MbOfferRef offer;
  final double askingPrice;
  final double myPrice;
  final bool accepted;
  final int rank;
  final int candidatesCount;
  final double? lowestPrice;
  final int myVotes;
  final int votesCast;

  /// pending | won | lost | rejected | removed | cancelled
  final String result;
  final double? finalPrice;
  final double? winnerPrice;
  final int paidCount;
  final int? orderId;

  /// Vote-first flow fields
  final bool isChosen;
  final double? finalOffer;

  /// "" | pending | accepted | declined
  final String finalOfferStatus;

  MbGroup.fromJson(Map<String, dynamic> j)
      : id = mbInt(j["id"]),
        title = mbStr(j["title"]),
        totalShares = mbInt(j["total_shares"]),
        membersCount = mbInt(j["members_count"]),
        targetMeatKg = mbNum(j["target_meat_kg"]),
        status = mbStr(j["status"]),
        deadline = mbDate(j["deadline"]),
        offer = MbOfferRef.fromJson(mbMap(j["offer"])),
        askingPrice = mbNum(j["asking_price"]) ?? 0,
        myPrice = mbNum(j["my_price"]) ?? 0,
        accepted = mbBool(j["accepted"]),
        rank = mbInt(j["rank"]),
        candidatesCount = mbInt(j["candidates_count"]),
        lowestPrice = mbNum(j["lowest_price"]),
        myVotes = mbInt(j["my_votes"]),
        votesCast = mbInt(j["votes_cast"]),
        result = mbStr(j["result"]),
        finalPrice = mbNum(j["final_price"]),
        winnerPrice = mbNum(j["winner_price"]),
        paidCount = mbInt(j["paid_count"]),
        orderId = mbNum(j["order_id"])?.toInt(),
        isChosen = mbBool(j["is_chosen"]),
        finalOffer = mbNum(j["final_offer"]),
        finalOfferStatus = mbStr(j["final_offer_status"]);

  bool get isPending => result == "pending";
  bool get isWon => result == "won";
  bool get isBargaining => isChosen && status == "bargaining";
  bool get mustAnswer => isBargaining && finalOfferStatus == "pending";
  bool get canChat =>
      isChosen && const ["bargaining", "paying", "ordered"].contains(status);
}

class MbOrderMember {
  final String name;
  final String phone;
  final int shares;
  final double meatKg;
  final double amountPaid;
  final String address;

  MbOrderMember.fromJson(Map<String, dynamic> j)
      : name = mbStr(j["name"]),
        phone = mbStr(j["phone"]),
        shares = mbInt(j["shares"]),
        meatKg = mbNum(j["meat_kg"]) ?? 0,
        amountPaid = mbNum(j["amount_paid"]) ?? 0,
        address = mbStr(j["address"]);
}

class MbPayout {
  final double gross;
  final double commission;
  final double net;

  /// held | released | refunded
  final String status;

  MbPayout.fromJson(Map<String, dynamic> j)
      : gross = mbNum(j["gross"]) ?? 0,
        commission = mbNum(j["commission"]) ?? 0,
        net = mbNum(j["net"]) ?? 0,
        status = mbStr(j["status"]);
}

class MbOrderEvent {
  final String status;
  final DateTime? at;
  final String note;

  MbOrderEvent.fromJson(Map<String, dynamic> j)
      : status = mbStr(j["status"]),
        at = mbDate(j["at"]),
        note = mbStr(j["note"]);
}

/// A won group where everyone has paid: one whole animal to deliver in parts.
class MbOrder {
  final int id;
  final String ref;
  final String groupTitle;
  final MbOfferRef offer;
  final int totalShares;
  final double finalPrice;

  /// placed | confirmed | slaughtered | out_for_delivery | delivered | cancelled
  final String status;

  /// Planned date once confirmed; the real date once slaughtered.
  final DateTime? slaughterDate;
  final List<MbOrderMember> members;
  final MbPayout payout;
  final List<MbOrderEvent> timeline;

  /// What the server allows now: the next status and/or "cancel".
  final List<String> nextActions;
  final DateTime? createdAt;

  MbOrder.fromJson(Map<String, dynamic> j)
      : id = mbInt(j["id"]),
        ref = mbStr(j["order_ref"]),
        groupTitle = mbStr(j["group_title"]),
        offer = MbOfferRef.fromJson(mbMap(j["offer"])),
        totalShares = mbInt(j["total_shares"]),
        finalPrice = mbNum(j["final_price"]) ?? 0,
        status = mbStr(j["status"]),
        slaughterDate = mbDate(j["slaughter_date"]),
        members = mbListOf(j["members"], MbOrderMember.fromJson),
        payout = MbPayout.fromJson(mbMap(j["payout"])),
        timeline = mbListOf(j["timeline"], MbOrderEvent.fromJson),
        nextActions = j["next_actions"] is List
            ? (j["next_actions"] as List).map(mbStr).toList()
            : const [],
        createdAt = mbDate(j["created_at"]);

  bool get canCancel => nextActions.contains("cancel");

  /// The next status the vendor can set, or null.
  String? get nextStatus {
    for (final a in nextActions) {
      if (mbNextLabels.containsKey(a)) return a;
    }
    return null;
  }
}

const Map<String, String> mbNextLabels = {
  "confirmed": "Confirm order",
  "slaughtered": "Mark slaughtered",
  "out_for_delivery": "Start delivery",
  "delivered": "Mark delivered",
};

const Map<String, String> mbOrderLabels = {
  "placed": "New order",
  "confirmed": "Confirmed",
  "slaughtered": "Slaughtered",
  "out_for_delivery": "Out for delivery",
  "delivered": "Delivered",
  "cancelled": "Cancelled",
};

class MbEarningRow {
  final int orderId;
  final String orderRef;
  final double net;
  final String status;
  final DateTime? at;

  MbEarningRow.fromJson(Map<String, dynamic> j)
      : orderId = mbInt(j["order_id"]),
        orderRef = mbStr(j["order_ref"]),
        net = mbNum(j["net"]) ?? 0,
        status = mbStr(j["status"]),
        at = mbDate(j["at"]);
}

class MbEarnings {
  final double pending;
  final double released;
  final double commissionTotal;
  final List<MbEarningRow> recent;

  MbEarnings.fromJson(Map<String, dynamic> j)
      : pending = mbNum(j["pending"]) ?? 0,
        released = mbNum(j["released"]) ?? 0,
        commissionTotal = mbNum(j["commission_total"]) ?? 0,
        recent = mbListOf(j["recent"], MbEarningRow.fromJson);
}
