import 'dart:convert';

import 'package:active_ecommerce_seller_app/api_request.dart';
import 'package:active_ecommerce_seller_app/app_config.dart';
import 'package:active_ecommerce_seller_app/data_model/seller_wallet_response.dart';
import 'package:active_ecommerce_seller_app/helpers/shared_value_helper.dart';

class WalletRepository {
  Map<String, String> get _headers => {
        "Authorization": "Bearer ${access_token.$}",
        "App-Language": app_language.$ ?? "en",
        "Accept": "application/json",
      };

  /// Fetches the seller's accumulated master wallet balance (Dokan Points / wallet).
  /// `GET /api/v2/wallet/balance`
  Future<SellerWalletBalance> getBalance() async {
    final url = "${AppConfig.BASE_URL}/wallet/balance";
    final response = await ApiRequest.get(url: url, headers: _headers);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception("Failed to load wallet balance (${response.statusCode})");
    }
    final decoded = json.decode(response.body);
    if (decoded is Map<String, dynamic>) {
      return SellerWalletBalance.fromJson(decoded);
    }
    throw Exception("Invalid wallet balance response");
  }

  /// Fetches paginated wallet transactions across all modules.
  /// `GET /api/v2/wallet/history?page={page}`
  Future<WalletHistoryResponse> getHistory({int page = 1}) async {
    final url = "${AppConfig.BASE_URL}/wallet/history?page=$page";
    final response = await ApiRequest.get(url: url, headers: _headers);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception("Failed to load wallet history (${response.statusCode})");
    }
    return WalletHistoryResponse.fromJsonString(response.body);
  }
}

