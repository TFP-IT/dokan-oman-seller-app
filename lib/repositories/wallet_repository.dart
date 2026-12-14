import 'dart:convert';

import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/api_request.dart';
import 'package:active_ecommerce_seller_app/app_config.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/ch_models.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/ch_repository.dart';
import 'package:active_ecommerce_seller_app/data_model/commission_history_response.dart';
import 'package:active_ecommerce_seller_app/data_model/seller_wallet_response.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/hm_repository.dart';
import 'package:active_ecommerce_seller_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/repositories/commission_repository.dart';
import 'package:active_ecommerce_seller_app/repositories/shop_repository.dart';

class WalletRepository {
  Map<String, String> get _headers => {
        "Authorization": "Bearer ${access_token.$}",
        "App-Language": app_language.$ ?? "en",
        "Accept": "application/json",
      };

  static double parseAmount(dynamic raw) {
    if (raw == null) return 0;
    final cleaned = raw.toString().replaceAll(RegExp(r'[^0-9.\-]'), '');
    return double.tryParse(cleaned) ?? 0;
  }

  /// Fetches the user's Dokan Points / wallet balance (`GET /api/v2/wallet/balance`).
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

  /// Fetches paginated wallet transactions (`GET /api/v2/wallet/history?page={page}`).
  Future<WalletHistoryResponse> getHistory({int page = 1}) async {
    final url = "${AppConfig.BASE_URL}/wallet/history?page=$page";
    final response = await ApiRequest.get(url: url, headers: _headers);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception("Failed to load wallet history (${response.statusCode})");
    }
    return WalletHistoryResponse.fromJsonString(response.body);
  }

  /// Aggregates real seller earnings, commissions, and transactions across all
  /// modules, or scoped to a single [moduleId] (`ecommerce`, `cook_habibi`,
  /// `hal_al_muskila`, `asli_100`, `meat_buddy`, `al_murshid`).
  Future<MasterWalletSummary> getMasterSummary({String? moduleId}) async {
    final bool all = moduleId == null;
    final List<ModuleWalletBreakdown> modules = [];
    final List<WalletTransaction> extraTx = [];
    final List<Commission> commissions = [];
    String currency = 'OMR';
    String lastActivity = 'Not Available';

    final futures = <Future<void>>[];

    if (all || moduleId == 'ecommerce') {
      futures.add(() async {
        double adminToPay = 0;
        double net = 0;
        double comm = 0;
        try {
          final shop = await ShopRepository().getShopInfo();
          adminToPay = parseAmount(shop.shopInfo?.adminToPay);
        } catch (_) {}
        try {
          final res = await CommissionRepository().getList(page: 1);
          final list = res.data ?? <Commission>[];
          commissions.addAll(list);
          for (final c in list) {
            net += parseAmount(c.sellerEarning);
            comm += parseAmount(c.adminCommission);
            extraTx.add(WalletTransaction(
              amount: c.sellerEarning ?? 'OMR 0.000',
              paymentMethod: 'Order ${c.orderCode ?? ''}'.trim(),
              approvalString:
                  'Commission -${c.adminCommission ?? '0.000'}',
              date: c.createdAt ?? '',
              moduleTag: 'E-commerce',
            ));
          }
        } catch (_) {}
        final bal = adminToPay > 0 ? adminToPay : net;
        modules.add(ModuleWalletBreakdown(
          id: 'ecommerce',
          title: 'E-commerce',
          balance: bal,
          netCredited: net > 0 ? net : adminToPay,
          commissionDeducted: comm,
        ));
      }());
    }

    if (all || moduleId == 'cook_habibi') {
      futures.add(() async {
        try {
          final ChEarnings e = await ChRepository().earnings();
          if (e.currency.isNotEmpty) currency = e.currency;
          final net = e.releasedEarning > 0 ? e.releasedEarning : e.balanceDue;
          modules.add(ModuleWalletBreakdown(
            id: 'cook_habibi',
            title: 'Cook Habibi',
            balance: e.balanceDue,
            netCredited: net,
            commissionDeducted: e.releasedCommission,
          ));
          for (final r in e.recentReleases) {
            final dt = r.releasedAt != null
                ? '${r.releasedAt!.day.toString().padLeft(2, '0')}-${r.releasedAt!.month.toString().padLeft(2, '0')}-${r.releasedAt!.year}'
                : '';
            commissions.add(Commission(
              orderCode: r.code,
              adminCommission: r.commission.toStringAsFixed(3),
              sellerEarning: '$currency ${r.yourEarning.toStringAsFixed(3)}',
              createdAt: dt,
            ));
            extraTx.add(WalletTransaction(
              amount: '$currency ${r.yourEarning.toStringAsFixed(3)}',
              paymentMethod: 'Cook Habibi ${r.code}',
              approvalString: 'Commission -${r.commission.toStringAsFixed(3)}',
              date: dt,
              moduleTag: 'Cook Habibi',
            ));
          }
        } catch (_) {}
      }());
    }

    if (all || moduleId == 'hal_al_muskila') {
      futures.add(() async {
        try {
          final e = await HmRepository().earnings();
          if (e.currency.isNotEmpty) currency = e.currency;
          final net = e.releasedEarning > 0 ? e.releasedEarning : e.balanceDue;
          modules.add(ModuleWalletBreakdown(
            id: 'hal_al_muskila',
            title: 'Hal Al Mushkila',
            balance: e.balanceDue,
            netCredited: net,
            commissionDeducted: e.releasedCommission,
          ));
          for (final r in e.recentReleases) {
            final dt = r.releasedAt != null
                ? '${r.releasedAt!.day.toString().padLeft(2, '0')}-${r.releasedAt!.month.toString().padLeft(2, '0')}-${r.releasedAt!.year}'
                : '';
            commissions.add(Commission(
              orderCode: r.code,
              adminCommission: r.commission.toStringAsFixed(3),
              sellerEarning: '$currency ${r.yourEarning.toStringAsFixed(3)}',
              createdAt: dt,
            ));
            extraTx.add(WalletTransaction(
              amount: '$currency ${r.yourEarning.toStringAsFixed(3)}',
              paymentMethod: 'Service ${r.code}',
              approvalString: 'Commission -${r.commission.toStringAsFixed(3)}',
              date: dt,
              moduleTag: 'Hal Al Mushkila',
            ));
          }
        } catch (_) {}
      }());
    }

    if (all || moduleId == 'meat_buddy') {
      futures.add(() async {
        try {
          final e = await MbRepository.earnings();
          modules.add(ModuleWalletBreakdown(
            id: 'meat_buddy',
            title: 'Meat Buddy',
            balance: e.released,
            netCredited: e.released,
            commissionDeducted: e.commissionTotal,
          ));
          for (final r in e.recent) {
            final dt = r.at != null
                ? '${r.at!.day.toString().padLeft(2, '0')}-${r.at!.month.toString().padLeft(2, '0')}-${r.at!.year}'
                : '';
            extraTx.add(WalletTransaction(
              amount: '$currency ${r.net.toStringAsFixed(3)}',
              paymentMethod: 'Meat Buddy ${r.orderRef}',
              approvalString: r.status,
              date: dt,
              moduleTag: 'Meat Buddy',
            ));
          }
        } catch (_) {}
      }());
    }

    if (all || moduleId == 'asli_100') {
      futures.add(() async {
        try {
          final res = await AsliRepository().orders(status: "all", perPage: 50);
          double released = 0;
          for (final o in res.page.items) {
            if (o.escrowStatus.toLowerCase() == 'released' ||
                o.status == 'escrow_released') {
              released += o.totalEscrowOmr;
              final dt = o.createdAt != null
                  ? '${o.createdAt!.day.toString().padLeft(2, '0')}-${o.createdAt!.month.toString().padLeft(2, '0')}-${o.createdAt!.year}'
                  : '';
              extraTx.add(WalletTransaction(
                amount: '$currency ${o.totalEscrowOmr.toStringAsFixed(3)}',
                paymentMethod: 'Asli 100% ${o.orderCode}',
                approvalString: 'Released',
                date: dt,
                moduleTag: 'Asli 100%',
              ));
            }
          }
          modules.add(ModuleWalletBreakdown(
            id: 'asli_100',
            title: 'Asli 100%',
            balance: released,
            netCredited: released,
            commissionDeducted: 0,
          ));
        } catch (_) {}
      }());
    }

    if (all || moduleId == 'al_murshid') {
      futures.add(() async {
        try {
          final e = await AmRepository.earnings(period: 'all');
          if (e.currency.isNotEmpty) currency = e.currency;
          modules.add(ModuleWalletBreakdown(
            id: 'al_murshid',
            title: 'Al Murshid Driver',
            balance: e.total,
            netCredited: e.total,
            commissionDeducted: 0,
          ));
        } catch (_) {}
      }());
    }

    if (all) {
      futures.add(() async {
        try {
          final bal = await getBalance();
          lastActivity = bal.lastRecharged;
          final walletAmt = parseAmount(bal.balance);
          if (walletAmt > 0) {
            modules.add(ModuleWalletBreakdown(
              id: 'dokan_points',
              title: 'Dokan Points',
              balance: walletAmt,
              netCredited: walletAmt,
              commissionDeducted: 0,
            ));
          }
        } catch (_) {}
        try {
          final hist = await getHistory(page: 1);
          extraTx.addAll(hist.items);
        } catch (_) {}
      }());
    }

    await Future.wait(futures);

    double totalBalance = 0;
    double totalNet = 0;
    double totalComm = 0;
    for (final m in modules) {
      totalBalance += m.balance;
      totalNet += m.netCredited;
      totalComm += m.commissionDeducted;
    }

    if (lastActivity == 'Not Available' && extraTx.isNotEmpty) {
      final firstDate = extraTx.first.date;
      if (firstDate.isNotEmpty) lastActivity = firstDate;
    }

    return MasterWalletSummary(
      totalBalance: totalBalance,
      totalNetCredited: totalNet,
      totalCommission: totalComm,
      currency: currency,
      lastActivity: lastActivity,
      modules: modules,
      transactions: extraTx,
      commissions: commissions,
    );
  }
}
