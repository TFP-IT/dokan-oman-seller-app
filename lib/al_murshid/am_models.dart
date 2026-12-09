// Models for `/api/v2/al-murshid/driver/*` (docs/al-murshid-driver-app.md).

Map<String, dynamic> amMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<T> amListOf<T>(dynamic v, T Function(Map<String, dynamic>) parse) =>
    v is List ? v.map((e) => parse(amMap(e))).toList() : <T>[];

List<String> amStrList(dynamic v) => v is List
    ? v.map((e) => e?.toString().trim() ?? "").where((s) => s.isNotEmpty).toList()
    : const [];

String amStr(dynamic v) => v?.toString().trim() ?? "";

int amInt(dynamic v) => amNum(v)?.toInt() ?? 0;

double? amNum(dynamic v) => v is num ? v.toDouble() : double.tryParse(amStr(v));

bool amBool(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.toLowerCase().trim();
    if (s == "true" || s == "1" || s == "yes") return true;
    if (s == "false" || s == "0" || s == "no") return false;
  }
  return fallback;
}

DateTime? amDate(dynamic v) => DateTime.tryParse(amStr(v))?.toLocal();

Map<String, double> amRatesMap(dynamic v) {
  final out = <String, double>{};
  if (v is Map) {
    v.forEach((k, val) {
      final n = amNum(val);
      if (n != null) out[k.toString()] = n;
    });
  }
  return out;
}

Map<int, int> amBreakdownMap(dynamic v) {
  final out = <int, int>{};
  if (v is Map) {
    v.forEach((k, val) {
      final star = int.tryParse(k.toString());
      if (star != null) out[star] = amInt(val);
    });
  }
  return out;
}

class AmServiceOption {
  final String key;
  final String title;
  final String pricing;
  final String unit;
  final double minRate;
  final double maxRate;

  AmServiceOption.fromJson(Map<String, dynamic> j)
      : key = amStr(j["key"]),
        title = amStr(j["title"]),
        pricing = amStr(j["pricing"]),
        unit = amStr(j["unit"]),
        minRate = amNum(j["min_rate"]) ?? 0,
        maxRate = amNum(j["max_rate"]) ?? 9999;
}

class AmChecklistItem {
  final bool done;
  final String label;

  AmChecklistItem.fromJson(Map<String, dynamic> j)
      : done = amBool(j["done"]),
        label = amStr(j["label"]);
}

class AmDriver {
  final int id;
  final String slug;
  final String name;
  final String photo;
  final int? photoId;
  final String phone;
  final String area;
  final int years;
  final List<String> languages;
  final bool manual;
  final String bio;
  final String licenceNumber;
  final String licenceExpiry;
  final double rating;
  final int reviews;
  final int trips;
  final String accountStatus; // active | pending | rejected | suspended
  final bool canWork;
  final String adminNote;
  final String availability; // available | busy | offline | on_trip
  final Map<String, double> rates;
  final List<AmChecklistItem> checklist;

  AmDriver.fromJson(Map<String, dynamic> j)
      : id = amInt(j["id"]),
        slug = amStr(j["slug"]),
        name = amStr(j["name"]),
        photo = amStr(j["photo"]),
        photoId = amNum(j["photo_id"])?.toInt(),
        phone = amStr(j["phone"]),
        area = amStr(j["area"]),
        years = amInt(j["years"]),
        languages = amStrList(j["languages"]),
        manual = amBool(j["manual"]),
        bio = amStr(j["bio"]),
        licenceNumber = amStr(j["licence_number"]),
        licenceExpiry = amStr(j["licence_expiry"]),
        rating = amNum(j["rating"]) ?? 0,
        reviews = amInt(j["reviews"]),
        trips = amInt(j["trips"]),
        accountStatus = amStr(j["account_status"]),
        canWork = amBool(j["can_work"], true),
        adminNote = amStr(j["admin_note"]),
        availability = amStr(j["availability"]).isEmpty
            ? "offline"
            : amStr(j["availability"]),
        rates = amRatesMap(j["rates"]),
        checklist = amListOf(j["checklist"], AmChecklistItem.fromJson);
}

class AmStatusResponse {
  /// not_applied | pending | active | rejected | suspended
  final String status;
  final bool canApply;
  final AmDriver? driver;
  final List<AmServiceOption> services;
  final List<String> languages;

  AmStatusResponse.fromJson(Map<String, dynamic> j)
      : status = amStr(j["status"]),
        canApply = amBool(j["can_apply"]),
        driver = j["data"] is Map ? AmDriver.fromJson(amMap(j["data"])) : null,
        services = amListOf(j["services"], AmServiceOption.fromJson),
        languages = amStrList(j["languages"]);

  bool get isActive => status == "active";
  bool get isSuspended => status == "suspended";
  bool get isPending => status == "pending";
  bool get isRejected => status == "rejected";
  bool get isNotApplied => status == "not_applied" || status.isEmpty;
}

class AmUploadedPhoto {
  final int id;
  final String url;

  AmUploadedPhoto.fromJson(Map<String, dynamic> j)
      : id = amInt(j["id"]),
        url = amStr(j["url"]);
}

class AmTimeOff {
  final int id;
  final String startsOn;
  final String endsOn;
  final String label;
  final String note;

  AmTimeOff.fromJson(Map<String, dynamic> j)
      : id = amInt(j["id"]),
        startsOn = amStr(j["starts_on"]),
        endsOn = amStr(j["ends_on"]),
        label = amStr(j["label"]).isNotEmpty
            ? amStr(j["label"])
            : "${amStr(j["starts_on"])} – ${amStr(j["ends_on"])}",
        note = amStr(j["note"]);
}

class AmTimeOffData {
  final String today;
  final String maxDate;
  final int maxLengthDays;
  final List<AmTimeOff> upcoming;
  final List<AmTimeOff> past;

  AmTimeOffData.fromJson(Map<String, dynamic> j)
      : today = amStr(j["today"]),
        maxDate = amStr(j["max_date"]),
        maxLengthDays = amInt(j["max_length_days"]),
        upcoming = amListOf(j["upcoming"], AmTimeOff.fromJson),
        past = amListOf(j["past"], AmTimeOff.fromJson);
}

class AmTripCustomer {
  final String name;
  final String phone;

  AmTripCustomer.fromJson(Map<String, dynamic> j)
      : name = amStr(j["name"]),
        phone = amStr(j["phone"]);
}

class AmReview {
  final int id;
  final int rating;
  final String comment;
  final String reviewer;
  final String bookingReference;
  final String serviceTitle;
  final String reply;
  final DateTime? repliedAt;
  final DateTime? createdAt;

  AmReview.fromJson(Map<String, dynamic> j)
      : id = amInt(j["id"]),
        rating = amInt(j["rating"]),
        comment = amStr(j["comment"]),
        reviewer = amStr(j["reviewer"]),
        bookingReference = amStr(j["booking_reference"]),
        serviceTitle = amStr(j["service_title"]),
        reply = amStr(j["reply"]),
        repliedAt = amDate(j["replied_at"]),
        createdAt = amDate(j["created_at"]);
}

class AmTrip {
  final int id;
  final String reference;
  final String status; // pending | confirmed | in_progress | completed | cancelled
  final String statusLabel;
  final String service;
  final String serviceTitle;
  final String pickup;
  final String dropoff;
  final DateTime? pickupAt;
  final String formattedPickupAt;
  final int? hours;
  final String carModel;
  final String transmission;
  final String notes;
  final AmTripCustomer customer;
  final bool canAccept;
  final bool canDecline;
  final bool canEnd;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final double estimatedFare;
  final double unitRate;
  final bool timeBilled;
  final int? minutesSoFar;
  final double? fareSoFar;
  final int? billedMinutes;
  final double? finalFare;
  final double payableFare;
  final String formattedPayableFare;
  final String cancelledReason;
  final AmReview? review;
  final DateTime? confirmedAt;
  final DateTime? createdAt;

  AmTrip.fromJson(Map<String, dynamic> j)
      : id = amInt(j["id"]),
        reference = amStr(j["reference"]),
        status = amStr(j["status"]),
        statusLabel = amStr(j["status_label"]).isNotEmpty
            ? amStr(j["status_label"])
            : amStr(j["status"]),
        service = amStr(j["service"]),
        serviceTitle = amStr(j["service_title"]),
        pickup = amStr(j["pickup"]),
        dropoff = amStr(j["dropoff"]),
        pickupAt = amDate(j["pickup_at"]),
        formattedPickupAt = amStr(j["formatted_pickup_at"]),
        hours = amNum(j["hours"])?.toInt(),
        carModel = amStr(j["car_model"]),
        transmission = amStr(j["transmission"]),
        notes = amStr(j["notes"]),
        customer = AmTripCustomer.fromJson(amMap(j["customer"])),
        canAccept = amBool(j["can_accept"]),
        canDecline = amBool(j["can_decline"]),
        canEnd = amBool(j["can_end"]),
        startedAt = amDate(j["started_at"]),
        completedAt = amDate(j["completed_at"]),
        estimatedFare = amNum(j["estimated_fare"]) ?? 0,
        unitRate = amNum(j["unit_rate"]) ?? 0,
        timeBilled = amBool(j["time_billed"]),
        minutesSoFar = amNum(j["minutes_so_far"])?.toInt(),
        fareSoFar = amNum(j["fare_so_far"]),
        billedMinutes = amNum(j["billed_minutes"])?.toInt(),
        finalFare = amNum(j["final_fare"]),
        payableFare = amNum(j["payable_fare"]) ?? 0,
        formattedPayableFare = amStr(j["formatted_payable_fare"]),
        cancelledReason = amStr(j["cancelled_reason"]),
        review = j["review"] is Map ? AmReview.fromJson(amMap(j["review"])) : null,
        confirmedAt = amDate(j["confirmed_at"]),
        createdAt = amDate(j["created_at"]);
}

class AmEarningsPoint {
  final String date;
  final double total;
  final int trips;

  AmEarningsPoint.fromJson(Map<String, dynamic> j)
      : date = amStr(j["date"]),
        total = amNum(j["total"]) ?? 0,
        trips = amInt(j["trips"]);
}

class AmEarningsService {
  final String name;
  final double total;
  final int trips;

  AmEarningsService.fromJson(Map<String, dynamic> j)
      : name = amStr(j["name"]),
        total = amNum(j["total"]) ?? 0,
        trips = amInt(j["trips"]);
}

class AmDashboardEarnings {
  final double month;
  final int monthTrips;
  final double lastMonth;
  final double week;
  final List<AmEarningsPoint> days;

  AmDashboardEarnings.fromJson(Map<String, dynamic> j)
      : month = amNum(j["month"]) ?? 0,
        monthTrips = amInt(j["month_trips"]),
        lastMonth = amNum(j["last_month"]) ?? 0,
        week = amNum(j["week"]) ?? 0,
        days = amListOf(j["days"], AmEarningsPoint.fromJson);
}

class AmDashboard {
  final String accountStatus;
  final bool canWork;
  final String availability;
  final double rating;
  final AmTimeOff? timeOff;
  final List<AmTrip> toEnd;
  final List<AmTrip> requests;
  final int requestsCount;
  final List<AmTrip> upcoming;
  final int upcomingCount;
  final AmDashboardEarnings earnings;
  final Map<int, int> ratingBreakdown;
  final String currency;

  AmDashboard.fromJson(Map<String, dynamic> j)
      : accountStatus = amStr(j["account_status"]),
        canWork = amBool(j["can_work"], true),
        availability = amStr(j["availability"]).isEmpty
            ? "offline"
            : amStr(j["availability"]),
        rating = amNum(j["rating"]) ?? 0,
        timeOff =
            j["time_off"] is Map ? AmTimeOff.fromJson(amMap(j["time_off"])) : null,
        toEnd = amListOf(j["to_end"], AmTrip.fromJson),
        requests = amListOf(j["requests"], AmTrip.fromJson),
        requestsCount = amInt(j["requests_count"]),
        upcoming = amListOf(j["upcoming"], AmTrip.fromJson),
        upcomingCount = amInt(j["upcoming_count"]),
        earnings = AmDashboardEarnings.fromJson(amMap(j["earnings"])),
        ratingBreakdown = amBreakdownMap(j["rating_breakdown"]),
        currency = amStr(j["currency"]).isEmpty ? "OMR" : amStr(j["currency"]);
}

class AmTripsPage {
  final String tab;
  final int requestsCount;
  final int upcomingCount;
  final int pastCount;
  final List<AmTrip> items;
  final int currentPage;
  final int lastPage;
  final int total;

  AmTripsPage.fromJson(Map<String, dynamic> j)
      : tab = amStr(j["tab"]),
        requestsCount = amInt(amMap(j["counts"])["requests"]),
        upcomingCount = amInt(amMap(j["counts"])["upcoming"]),
        pastCount = amInt(amMap(j["counts"])["past"]),
        items = amListOf(j["data"], AmTrip.fromJson),
        currentPage = amInt(amMap(j["meta"])["current_page"]).clamp(1, 999999),
        lastPage = amInt(amMap(j["meta"])["last_page"]).clamp(1, 999999),
        total = amInt(amMap(j["meta"])["total"]);

  bool get hasMore => currentPage < lastPage;
}

class AmEarningsPage {
  final String period;
  final String from;
  final String to;
  final String currency;
  final double total;
  final int count;
  final double average;
  final int minutes;
  final List<AmEarningsPoint> chart;
  final String chartUnit;
  final List<AmEarningsService> services;
  final List<AmTrip> trips;
  final int currentPage;
  final int lastPage;

  AmEarningsPage.fromJson(Map<String, dynamic> j)
      : period = amStr(j["period"]),
        from = amStr(j["from"]),
        to = amStr(j["to"]),
        currency = amStr(j["currency"]).isEmpty ? "OMR" : amStr(j["currency"]),
        total = amNum(amMap(j["summary"])["total"]) ?? 0,
        count = amInt(amMap(j["summary"])["count"]),
        average = amNum(amMap(j["summary"])["average"]) ?? 0,
        minutes = amInt(amMap(j["summary"])["minutes"]),
        chart = amListOf(amMap(j["summary"])["chart"], AmEarningsPoint.fromJson),
        chartUnit = amStr(amMap(j["summary"])["chart_unit"]),
        services = amListOf(
            amMap(j["summary"])["services"], AmEarningsService.fromJson),
        trips = amListOf(j["data"], AmTrip.fromJson),
        currentPage = amInt(amMap(j["meta"])["current_page"]).clamp(1, 999999),
        lastPage = amInt(amMap(j["meta"])["last_page"]).clamp(1, 999999);

  bool get hasMore => currentPage < lastPage;
}

class AmReviewsPage {
  final double rating;
  final int unanswered;
  final Map<int, int> breakdown;
  final List<AmReview> items;
  final int currentPage;
  final int lastPage;
  final int total;

  AmReviewsPage.fromJson(Map<String, dynamic> j)
      : rating = amNum(j["rating"]) ?? 0,
        unanswered = amInt(j["unanswered"]),
        breakdown = amBreakdownMap(j["breakdown"]),
        items = amListOf(j["data"], AmReview.fromJson),
        currentPage = amInt(amMap(j["meta"])["current_page"]).clamp(1, 999999),
        lastPage = amInt(amMap(j["meta"])["last_page"]).clamp(1, 999999),
        total = amInt(amMap(j["meta"])["total"]);

  bool get hasMore => currentPage < lastPage;
}

