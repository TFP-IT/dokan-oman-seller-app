import 'package:active_ecommerce_seller_app/data_model/commission_history_response.dart';
import 'package:active_ecommerce_seller_app/data_model/seller_wallet_response.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/repositories/commission_repository.dart';
import 'package:active_ecommerce_seller_app/repositories/wallet_repository.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MasterWalletScreen extends StatefulWidget {
  const MasterWalletScreen({super.key});

  @override
  State<MasterWalletScreen> createState() => _MasterWalletScreenState();
}

class _MasterWalletScreenState extends State<MasterWalletScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final WalletRepository _walletRepo = WalletRepository();
  final CommissionRepository _commissionRepo = CommissionRepository();

  SellerWalletBalance? _balance;
  bool _loadingBalance = true;
  String? _balanceError;

  final List<WalletTransaction> _transactions = [];
  bool _loadingTx = true;
  bool _loadingMoreTx = false;
  int _txPage = 1;
  bool _txHasMore = false;
  String? _txError;

  final List<Commission> _commissions = [];
  bool _loadingComm = true;
  bool _loadingMoreComm = false;
  int _commPage = 1;
  bool _commHasMore = false;
  String? _commError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _refreshAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _loadBalance(),
      _loadTransactions(reset: true),
      _loadCommissions(reset: true),
    ]);
  }

  Future<void> _loadBalance() async {
    if (mounted) {
      setState(() {
        _loadingBalance = _balance == null;
        _balanceError = null;
      });
    }
    try {
      final res = await _walletRepo.getBalance();
      if (!mounted) return;
      setState(() {
        _balance = res;
        _loadingBalance = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _balanceError = e.toString().replaceFirst('Exception: ', '');
        _loadingBalance = false;
      });
    }
  }

  Future<void> _loadTransactions({bool reset = false}) async {
    if (reset) {
      _txPage = 1;
      if (mounted) {
        setState(() {
          _loadingTx = true;
          _txError = null;
        });
      }
    } else {
      if (_loadingMoreTx || !_txHasMore) return;
      if (mounted) setState(() => _loadingMoreTx = true);
    }

    try {
      final res = await _walletRepo.getHistory(page: _txPage);
      if (!mounted) return;
      setState(() {
        if (reset) _transactions.clear();
        _transactions.addAll(res.items);
        _txHasMore = res.hasMore;
        _txPage++;
        _loadingTx = false;
        _loadingMoreTx = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _txError = e.toString().replaceFirst('Exception: ', '');
        _loadingTx = false;
        _loadingMoreTx = false;
      });
    }
  }

  Future<void> _loadCommissions({bool reset = false}) async {
    if (reset) {
      _commPage = 1;
      if (mounted) {
        setState(() {
          _loadingComm = true;
          _commError = null;
        });
      }
    } else {
      if (_loadingMoreComm || !_commHasMore) return;
      if (mounted) setState(() => _loadingMoreComm = true);
    }

    try {
      final res = await _commissionRepo.getList(page: _commPage);
      if (!mounted) return;
      final items = res.data ?? <Commission>[];
      final current = res.meta?.currentPage ?? _commPage;
      final last = res.meta?.lastPage ?? _commPage;
      setState(() {
        if (reset) _commissions.clear();
        _commissions.addAll(items);
        _commHasMore = current < last;
        _commPage++;
        _loadingComm = false;
        _loadingMoreComm = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _commError = e.toString().replaceFirst('Exception: ', '');
        _loadingComm = false;
        _loadingMoreComm = false;
      });
    }
  }

  String _formatSource(String raw) {
    if (raw.trim().isEmpty) return 'Wallet Transaction';
    return raw
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  double _parseNumeric(dynamic raw) {
    if (raw == null) return 0;
    final cleaned = raw.toString().replaceAll(RegExp(r'[^0-9.\-]'), '');
    return double.tryParse(cleaned) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    double totalCommission = 0;
    double totalNetEarning = 0;
    for (final c in _commissions) {
      totalCommission += _parseNumeric(c.adminCommission);
      totalNetEarning += _parseNumeric(c.sellerEarning);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ServiceChooser.open(context);
      },
      child: Scaffold(
        backgroundColor: MyTheme.paper,
        appBar: AppBar(
          systemOverlayStyle: SystemUiOverlayStyle.light,
          backgroundColor: MyTheme.navy,
          surfaceTintColor: Colors.transparent,
          foregroundColor: Colors.white,
          iconTheme: const IconThemeData(color: Colors.white),
          actionsIconTheme: const IconThemeData(color: Colors.white),
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
            onPressed: () => ServiceChooser.open(context),
          ),
          title: const Text(
            'Master Wallet',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 18,
              letterSpacing: 0.2,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(
                Icons.refresh_rounded,
                color: Colors.white,
                size: 22,
              ),
              onPressed: _refreshAll,
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    MyTheme.navy,
                    const Color(0xFF123E6B),
                    const Color(0xFF0E607A),
                  ],
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: MyTheme.navy.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'ALL MODULES ACCUMULATED BALANCE',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_loadingBalance)
                      const SizedBox(
                        height: 30,
                        width: 30,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    else if (_balanceError != null)
                      Text(
                        _balanceError!,
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 13,
                        ),
                      )
                    else
                      Text(
                        _balance?.balance ?? '0.000',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Last activity: ${_balance?.lastRecharged ?? 'Not Available'}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryPill(
                            icon: Icons.south_west_rounded,
                            label: 'Net Credited',
                            value: '+${totalNetEarning.toStringAsFixed(3)}',
                            color: const Color(0xFF4ADE80),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SummaryPill(
                            icon: Icons.percent_rounded,
                            label: 'Commission',
                            value: '-${totalCommission.toStringAsFixed(3)}',
                            color: const Color(0xFFFBBF24),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MyTheme.light_grey),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: MyTheme.navy,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: MyTheme.dark_grey,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  tabs: const [
                    Tab(text: 'Transactions'),
                    Tab(text: 'Commissions'),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTransactionsTab(),
                  _buildCommissionsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsTab() {
    if (_loadingTx) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_txError != null && _transactions.isEmpty) {
      return _ErrorEmpty(
        icon: Icons.cloud_off_outlined,
        message: _txError!,
        onRetry: () => _loadTransactions(reset: true),
      );
    }
    if (_transactions.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadTransactions(reset: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            Icon(Icons.account_balance_wallet_outlined,
                size: 48, color: MyTheme.grey_153),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'No wallet transactions yet',
                style: TextStyle(color: MyTheme.dark_grey, fontSize: 14),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadTransactions(reset: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _transactions.length + (_txHasMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, index) {
          if (index == _transactions.length) {
            return Center(
              child: TextButton(
                onPressed: _loadingMoreTx
                    ? null
                    : () => _loadTransactions(reset: false),
                child: _loadingMoreTx
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Load more'),
              ),
            );
          }
          final tx = _transactions[index];
          final isDebit = tx.isDebit;
          final color = isDebit ? MyTheme.red : MyTheme.green;
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MyTheme.light_grey),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isDebit
                        ? Icons.north_east_rounded
                        : Icons.south_west_rounded,
                    color: color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatSource(tx.paymentMethod),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: MyTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tx.date,
                        style: TextStyle(
                          fontSize: 12,
                          color: MyTheme.dark_grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      tx.amount,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: color,
                      ),
                    ),
                    if (tx.approvalString.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: MyTheme.paper,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tx.approvalString,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: MyTheme.dark_grey,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCommissionsTab() {
    if (_loadingComm) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_commError != null && _commissions.isEmpty) {
      return _ErrorEmpty(
        icon: Icons.cloud_off_outlined,
        message: _commError!,
        onRetry: () => _loadCommissions(reset: true),
      );
    }
    if (_commissions.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadCommissions(reset: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            Icon(Icons.percent_rounded, size: 48, color: MyTheme.grey_153),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'No commission records yet',
                style: TextStyle(color: MyTheme.dark_grey, fontSize: 14),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadCommissions(reset: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _commissions.length + (_commHasMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, index) {
          if (index == _commissions.length) {
            return Center(
              child: TextButton(
                onPressed: _loadingMoreComm
                    ? null
                    : () => _loadCommissions(reset: false),
                child: _loadingMoreComm
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Load more'),
              ),
            );
          }
          final item = _commissions[index];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MyTheme.light_grey),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: MyTheme.blue_tint,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.receipt_long_rounded,
                        size: 16,
                        color: MyTheme.navy,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.orderCode ?? 'Order',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: MyTheme.navy,
                        ),
                      ),
                    ),
                    Text(
                      item.createdAt ?? '',
                      style: TextStyle(
                        fontSize: 11,
                        color: MyTheme.dark_grey,
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Commission Deducted',
                            style: TextStyle(
                              fontSize: 11,
                              color: MyTheme.dark_grey,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '- ${item.adminCommission ?? '0.000'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: MyTheme.amber_ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Net to Wallet',
                            style: TextStyle(
                              fontSize: 11,
                              color: MyTheme.dark_grey,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '+ ${item.sellerEarning ?? '0.000'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: MyTheme.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SummaryPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.76),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorEmpty extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback onRetry;

  const _ErrorEmpty({
    required this.icon,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: MyTheme.grey_153),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: MyTheme.dark_grey, fontSize: 13),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
