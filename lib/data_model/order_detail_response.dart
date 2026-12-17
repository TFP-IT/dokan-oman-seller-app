// To parse this JSON data, do
//
//     final orderDetailResponse = orderDetailResponseFromJson(jsonString);

import 'dart:convert';

OrderDetailResponse orderDetailResponseFromJson(String str) =>
    OrderDetailResponse.fromJson(json.decode(str));

String orderDetailResponseToJson(OrderDetailResponse data) =>
    json.encode(data.toJson());

class OrderDetailResponse {
  OrderDetailResponse({this.data});

  List<DetailedOrder>? data;

  factory OrderDetailResponse.fromJson(Map<String, dynamic> json) =>
      OrderDetailResponse(
        data:
            json["data"] != null
                ? List<DetailedOrder>.from(
                  json["data"].map((x) => DetailedOrder.fromJson(x)),
                )
                : [],
      );

  Map<String, dynamic> toJson() => {
    "data":
        data != null ? List<dynamic>.from(data!.map((x) => x.toJson())) : [],
  };
}

class DetailedOrder {
  DetailedOrder({
    this.orderCode,
    this.total,
    this.orderDate,
    this.paymentStatus,
    this.paymentType,
    this.deliveryStatus,
    this.shippingType,
    this.paymentMethod,
    this.shippingAddress,
    this.shippingAddresses = const [],
    this.shippingCost,
    this.subtotal,
    this.couponDiscount,
    this.tax,
    this.orderItems,
  });

  String? orderCode;
  String? total;
  String? orderDate;
  String? paymentStatus;
  String? paymentType;
  String? deliveryStatus;
  String? shippingType;
  String? paymentMethod;
  ShippingAddress? shippingAddress;
  // API may send one address (map) or several (list, for shared orders).
  List<ShippingAddress> shippingAddresses;
  String? shippingCost;
  String? subtotal;
  String? couponDiscount;
  String? tax;
  List<OrderItem>? orderItems;

  factory DetailedOrder.fromJson(Map<String, dynamic> json) {
    final addresses = ShippingAddress.listFrom(json["shipping_address"]);
    return DetailedOrder(
      orderCode: json["order_code"],
      total: json["total"],
      orderDate: json["order_date"],
      paymentStatus: json["payment_status"],
      paymentType: json["payment_type"],
      deliveryStatus: json["delivery_status"],
      shippingType: json["shipping_type"],
      paymentMethod: json["payment_method"],
      shippingAddress: addresses.isNotEmpty ? addresses.first : null,
      shippingAddresses: addresses,
      shippingCost: json["shipping_cost"],
      subtotal: json["subtotal"],
      couponDiscount: json["coupon_discount"],
      tax: json["tax"],
      orderItems:
          json["order_items"] != null
              ? List<OrderItem>.from(
                json["order_items"].map((x) => OrderItem.fromJson(x)),
              )
              : [],
    );
  }

  Map<String, dynamic> toJson() => {
    "order_code": orderCode,
    "total": total,
    "order_date": orderDate,
    "payment_status": paymentStatus,
    "payment_type": paymentType,
    "delivery_status": deliveryStatus,
    "shipping_type": shippingType,
    "payment_method": paymentMethod,
    "shipping_address":
        shippingAddresses.length > 1
            ? shippingAddresses.map((x) => x.toJson()).toList()
            : shippingAddress?.toJson(),
    "shipping_cost": shippingCost,
    "subtotal": subtotal,
    "coupon_discount": couponDiscount,
    "tax": tax,
    "order_items":
        orderItems != null
            ? List<dynamic>.from(orderItems!.map((x) => x.toJson()))
            : [],
  };
}

class OrderItem {
  OrderItem({this.name, this.description, this.price, this.deliveryStatus});

  var name;
  var description;
  String? price;
  String? deliveryStatus;

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    name: json["name"] ?? "",
    description: json["description"],
    price: json["price"],
    deliveryStatus: json["delivery_status"],
  );

  Map<String, dynamic> toJson() => {
    "name": name ?? "",
    "description": description,
    "price": price,
    "delivery_status": deliveryStatus,
  };
}

class ShippingAddress {
  ShippingAddress({
    this.name,
    this.email,
    this.address,
    this.country,
    this.state,
    this.city,
    this.postalCode,
    this.phone,
    this.userId,
    this.shares,
  });

  String? name;
  dynamic email;
  String? address;
  String? country;
  String? state;
  String? city;
  String? postalCode;
  String? phone;
  int? userId;
  int? shares;

  static String? _str(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  /// Accepts a map, a list of maps, or anything else (returns empty).
  static List<ShippingAddress> listFrom(dynamic raw) {
    if (raw is Map) {
      return [ShippingAddress.fromJson(Map<String, dynamic>.from(raw))];
    }
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => ShippingAddress.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  factory ShippingAddress.fromJson(Map<String, dynamic> json) =>
      ShippingAddress(
        name: _str(json["name"]),
        email: json["email"],
        address: _str(json["address"]),
        country: _str(json["country"]),
        state: _str(json["state"]),
        city: _str(json["city"]),
        postalCode: _str(json["postal_code"]),
        phone: _str(json["phone"]),
        userId: int.tryParse("${json["user_id"]}"),
        shares: int.tryParse("${json["shares"]}"),
      );

  Map<String, dynamic> toJson() => {
    "name": name,
    "email": email,
    "address": address,
    "country": country,
    "state": state,
    "city": city,
    "postal_code": postalCode,
    "phone": phone,
    "user_id": userId,
    "shares": shares,
  };
}
