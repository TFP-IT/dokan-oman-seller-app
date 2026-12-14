import 'dart:convert';

class SellerWalletBalance {
  final String balance;
  final String lastRecharged;

  const SellerWalletBalance({
    required this.balance,
    required this.lastRecharged,
  });

  factory SellerWalletBalance.fromJson(Map<String, dynamic> json) {
    return SellerWalletBalance(
      balance: json['balance']?.toString() ?? '0.000',
      lastRecharged: json['last_recharged']?.toString() ?? 'Not Available',
    );
  }
}

class WalletTransaction {
  final String amount;
  final String paymentMethod;
  final String approvalString;
  final String date;
  final String? details;

  const WalletTransaction({
    required this.amount,
    required this.paymentMethod,
    required this.approvalString,
    required this.date,
    this.details,
  });

  bool get isDebit {
    final lower = amount.trim().toLowerCase();
    final method = paymentMethod.toLowerCase();
    return lower.startsWith('-') ||
        method.contains('debit') ||
        method.contains('withdraw') ||
        method.contains('order_payment');
  }

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      amount: json['amount']?.toString() ?? '0.000',
      paymentMethod: json['payment_method']?.toString() ??
          json['type']?.toString() ??
          'Wallet',
      approvalString: json['approval_string']?.toString() ??
          json['status']?.toString() ??
          '',
      date: json['date']?.toString() ?? json['created_at']?.toString() ?? '',
      details: json['payment_details']?.toString(),
    );
  }
}

class WalletHistoryResponse {
  final List<WalletTransaction> items;
  final int currentPage;
  final int lastPage;
  final int total;

  const WalletHistoryResponse({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  bool get hasMore => currentPage < lastPage;

  factory WalletHistoryResponse.fromJsonString(String body) {
    final decoded = json.decode(body);
    if (decoded is! Map<String, dynamic>) {
      return const WalletHistoryResponse(
        items: [],
        currentPage: 1,
        lastPage: 1,
        total: 0,
      );
    }
    final rawData = decoded['data'];
    final items = rawData is List
        ? rawData
            .whereType<Map<String, dynamic>>()
            .map(WalletTransaction.fromJson)
            .toList()
        : <WalletTransaction>[];
    final meta = decoded['meta'];
    final currentPage = meta is Map && meta['current_page'] is int
        ? meta['current_page'] as int
        : 1;
    final lastPage = meta is Map && meta['last_page'] is int
        ? meta['last_page'] as int
        : 1;
    final total =
        meta is Map && meta['total'] is int ? meta['total'] as int : items.length;
    return WalletHistoryResponse(
      items: items,
      currentPage: currentPage,
      lastPage: lastPage,
      total: total,
    );
  }
}

