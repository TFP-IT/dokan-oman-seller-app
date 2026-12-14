import 'dart:math' as math;

import 'package:active_ecommerce_seller_app/al_murshid/am_models.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_ui.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_trip_detail.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/master_wallet_screen.dart';
import 'package:flutter/material.dart';

/// Record of completed trips & earnings (`GET /earnings`).
class AmEarningsScreen extends StatefulWidget {
  final bool showBack;

  const AmEarningsScreen({super.key, this.showBack = true});

  @override
  State<AmEarningsScreen> createState() => _AmEarningsScreenState();
}

class _AmEarningsScreenState extends State<AmEarningsScreen> {
  static const _periods = <(String key, String label)>[
    ("month", "This month"),
    ("last_month", "Last month"),
    ("quarter", "Quarter"),
    ("year", "Year"),
    ("custom", "Custom"),
  ];

  String _period = "month";
  String? _from;
  String? _to;

  AmEarningsPage? _page;
  final List<AmTrip> _trips = [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    amRefreshTick.addListener(_onRefreshTick);
    _load(page: 1);
  }

  @override
  void dispose() {
    amRefreshTick.removeListener(_onRefreshTick);
    super.dispose();
  }

  void _onRefreshTick() => _load(page: 1);

  Future<void> _load({required int page}) async {
    if (page == 1) {
      setState(() {
        _loading = _page == null;
        _error = null;
      });
    } else {
      setState(() => _loadingMore = true);
    }

    try {
      final res = await AmRepository.earnings(
        period: _period,
        from: _period == "custom" ? _from : null,
        to: _period == "custom" ? _to : null,
        page: page,
      );
      if (!mounted) return;
      setState(() {
        _page = res;
        if (page == 1) {
          _trips
            ..clear()
            ..addAll(res.trips);
        } else {
          _trips.addAll(res.trips);
        }
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = amErrorText(e);
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final initialStart = DateTime.tryParse(_from ?? "") ??
        now.subtract(const Duration(days: 30));
    final initialEnd = DateTime.tryParse(_to ?? "") ?? now;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: initialStart.isAfter(now) ? now : initialStart,
        end: initialEnd.isAfter(now) ? now : initialEnd,
      ),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _period = "custom";
      _from = _fmtYmd(picked.start);
      _to = _fmtYmd(picked.end);
    });
    _load(page: 1);
  }

  String _fmtYmd(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  String _fmtMinutes(int minutes) {
    if (minutes <= 0) return "0m";
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return "${m}m";
    if (m == 0) return "${h}h";
    return "${h}h ${m}m";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: amAppBar("Earnings", showBack: widget.showBack),
      body: RefreshIndicator(
        color: MyTheme.navy,
        onRefresh: () => _load(page: 1),
        child: _loading && _page == null
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _page == null
                ? AmEmptyView(
                    icon: Icons.bar_chart_outlined,
                    text: _error!,
                    onRetry: () => _load(page: 1),
                  )
                : _buildBody(_page!),
      ),
    );
  }

  Widget _buildBody(AmEarningsPage page) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        OutlinedButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const MasterWalletScreen(
                moduleId: 'al_murshid',
                moduleTitle: 'Al Murshid Wallet',
                returnToChooser: false,
              ),
            ),
          ),
          icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
          label: const Text("Al Murshid Wallet"),
        ),
        const SizedBox(height: 10),
        _periodSelector(),
        if (_period == "custom" && _from != null && _to != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.date_range_outlined,
                  size: 16, color: MyTheme.dark_grey),
              const SizedBox(width: 6),
              Text(
                "$_from to $_to",
                style: AppTheme.body(
                  size: 12.5,
                  weight: FontWeight.w600,
                  color: MyTheme.dark_grey,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _pickCustomRange,
                child: const Text("Change"),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        _heroSummary(page),
        const SizedBox(height: 10),
        _infoNote(),
        if (page.chart.isNotEmpty) ...[
          const SizedBox(height: 16),
          _chartCard(page),
        ],
        if (page.services.isNotEmpty) ...[
          const SizedBox(height: 16),
          _servicesCard(page),
        ],
        const SizedBox(height: 18),
        Text(
          "Completed Trips (${page.count})",
          style: AppTheme.body(
            size: 15,
            weight: FontWeight.w700,
            color: MyTheme.ink,
          ),
        ),
        const SizedBox(height: 10),
        if (_trips.isEmpty)
          AmCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Column(
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 34, color: MyTheme.medium_grey),
                  const SizedBox(height: 8),
                  Text(
                    "No completed trips in this period.",
                    style: AppTheme.body(size: 13.5, color: MyTheme.dark_grey),
                  ),
                ],
              ),
            ),
          )
        else ...[
          for (final trip in _trips) ...[
            _tripRow(trip, page.currency),
            const SizedBox(height: 10),
          ],
          if (page.hasMore)
            Center(
              child: _loadingMore
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : OutlinedButton(
                      onPressed: () => _load(page: page.currentPage + 1),
                      child: const Text("Load more trips"),
                    ),
            ),
        ],
      ],
    );
  }

  Widget _periodSelector() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _periods.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final item = _periods[i];
          final selected = _period == item.$1;
          return ChoiceChip(
            label: Text(item.$2),
            selected: selected,
            selectedColor: MyTheme.navy,
            backgroundColor: Colors.white,
            side: BorderSide(
              color: selected ? MyTheme.navy : MyTheme.hairline,
            ),
            labelStyle: AppTheme.body(
              size: 12.5,
              weight: FontWeight.w600,
              color: selected ? Colors.white : MyTheme.ink,
            ),
            onSelected: (_) {
              if (item.$1 == "custom") {
                _pickCustomRange();
              } else if (_period != item.$1) {
                setState(() => _period = item.$1);
                _load(page: 1);
              }
            },
          );
        },
      ),
    );
  }

  Widget _heroSummary(AmEarningsPage page) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MyTheme.navy,
        borderRadius: BorderRadius.circular(MyTheme.radius_card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "Total Earnings",
                style: AppTheme.body(
                  size: 13,
                  color: Colors.white.withOpacity(0.75),
                ),
              ),
              const Spacer(),
              if (page.from.isNotEmpty && page.to.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    "${page.from} – ${page.to}",
                    style: AppTheme.body(
                      size: 11,
                      weight: FontWeight.w600,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            amOmr(page.total, currency: page.currency),
            style: AppTheme.figure(28, color: Colors.white),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _heroMetric("Trips", "${page.count}"),
                ),
                _heroDivider(),
                Expanded(
                  child: _heroMetric(
                    "Avg / trip",
                    page.average.toStringAsFixed(3),
                  ),
                ),
                _heroDivider(),
                Expanded(
                  child: _heroMetric("Driven", _fmtMinutes(page.minutes)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroMetric(String label, String value) => Column(
        children: [
          Text(
            value,
            style: AppTheme.figure(15, color: Colors.white),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTheme.body(
              size: 11.5,
              color: Colors.white.withOpacity(0.72),
            ),
          ),
        ],
      );

  Widget _heroDivider() => Container(
        width: 1,
        height: 26,
        color: Colors.white.withOpacity(0.16),
      );

  Widget _infoNote() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: MyTheme.blue_tint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 17, color: MyTheme.navy),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "Earnings reflect your completed Al Murshid trips.",
              style: AppTheme.body(
                size: 12.5,
                weight: FontWeight.w500,
                color: MyTheme.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chartCard(AmEarningsPage page) {
    final maxVal = page.chart.fold<double>(
      0,
      (prev, e) => math.max(prev, e.total),
    );
    final divisor = maxVal > 0 ? maxVal : 1.0;

    return AmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "Earnings Trend",
                style: AppTheme.body(
                  size: 14.5,
                  weight: FontWeight.w700,
                  color: MyTheme.ink,
                ),
              ),
              const Spacer(),
              if (page.chartUnit.isNotEmpty)
                AmPill(page.chartUnit.toUpperCase()),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 136,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: page.chart.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final pt = page.chart[i];
                final frac = (pt.total / divisor).clamp(0.0, 1.0);
                final shortLabel = pt.date.length >= 5
                    ? pt.date.substring(pt.date.length - 5)
                    : pt.date;
                return SizedBox(
                  width: 44,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        pt.total > 0 ? pt.total.toStringAsFixed(1) : "0",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.figure(10.5, color: MyTheme.dark_grey),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 22,
                            height: math.max(4, frac * 84),
                            decoration: BoxDecoration(
                              color: pt.total > 0
                                  ? MyTheme.navy
                                  : MyTheme.hairline,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        shortLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          size: 10,
                          color: MyTheme.dark_grey,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _servicesCard(AmEarningsPage page) {
    final total = page.total > 0 ? page.total : 1.0;
    return AmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "By Service",
            style: AppTheme.body(
              size: 14.5,
              weight: FontWeight.w700,
              color: MyTheme.ink,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < page.services.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _serviceRow(page.services[i], total, page.currency),
          ],
        ],
      ),
    );
  }

  Widget _serviceRow(AmEarningsService s, double total, String currency) {
    final ratio = (s.total / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                "${s.name} (${s.trips})",
                style: AppTheme.body(
                  size: 13.5,
                  weight: FontWeight.w600,
                  color: MyTheme.ink,
                ),
              ),
            ),
            Text(
              amOmr(s.total, currency: currency),
              style: AppTheme.figure(13.5, color: MyTheme.navy),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: MyTheme.blue_tint,
            valueColor: const AlwaysStoppedAnimation(MyTheme.navy),
          ),
        ),
      ],
    );
  }

  Widget _tripRow(AmTrip trip, String currency) {
    return AmCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AmTripDetailScreen(tripId: trip.id)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: MyTheme.blue_tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.directions_car_outlined,
              size: 20,
              color: MyTheme.navy,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip.serviceTitle.isNotEmpty
                      ? trip.serviceTitle
                      : trip.reference,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: MyTheme.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "${trip.reference} · ${trip.formattedPickupAt}",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(size: 12, color: MyTheme.dark_grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                trip.formattedPayableFare.isNotEmpty
                    ? trip.formattedPayableFare
                    : amOmr(trip.payableFare, currency: currency),
                style: AppTheme.figure(13.5, color: MyTheme.green),
              ),
              if (trip.billedMinutes != null)
                Text(
                  _fmtMinutes(trip.billedMinutes!),
                  style: AppTheme.body(size: 11.5, color: MyTheme.dark_grey),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
