import 'dart:async';

import 'package:active_ecommerce_seller_app/al_murshid/am_api.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_models.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_ui.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_rates_reviews_timeoff.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_status_screen.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_trip_detail.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/custom/customDateTimes.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_session.dart';
import 'package:flutter/material.dart';

/// Al Murshid Driver Home styled after Hal Al Mushkila (`HmHome`),
/// polling `GET /dashboard` every 30s and refreshing on app resume.
class AmHomeScreen extends StatefulWidget {
  final ValueChanged<int> onSwitchTab;
  final AmStatusResponse? statusOptions;

  const AmHomeScreen({
    super.key,
    required this.onSwitchTab,
    this.statusOptions,
  });

  @override
  State<AmHomeScreen> createState() => _AmHomeScreenState();
}

class _AmHomeScreenState extends State<AmHomeScreen>
    with WidgetsBindingObserver {
  AmDashboard? _dash;
  Object? _error;
  bool _toggling = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    amRefreshTick.addListener(_load);
    _load();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    amRefreshTick.removeListener(_load);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load(silent: true);
    }
  }

  Future<void> _load({bool silent = false}) async {
    try {
      final d = await AmRepository.dashboard();
      if (!mounted) return;
      setState(() {
        _dash = d;
        _error = null;
      });
    } on AmApiException catch (e) {
      if (!mounted) return;
      if (e.status == 403 && !silent) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AmStatusScreen()),
        );
        return;
      }
      if (!silent) setState(() => _error = e);
    } catch (e) {
      if (mounted && !silent) setState(() => _error = e);
    }
  }

  Future<void> _setAvailability(String status) async {
    if (_toggling) return;
    setState(() => _toggling = true);
    try {
      await AmRepository.setAvailability(status);
      amToast("Status set to $status.");
      await _load();
    } catch (e) {
      amToast(amErrorText(e));
    } finally {
      if (mounted) setState(() => _toggling = false);
    }
  }

  void _openTrip(AmTrip t) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AmTripDetailScreen(
          tripId: t.id,
          canWork: _dash?.canWork ?? true,
        ),
      ),
    );
    _load(silent: true);
  }

  EdgeInsets get _gutter => const EdgeInsets.symmetric(horizontal: 16);

  @override
  Widget build(BuildContext context) {
    final dateStyle =
        AppTheme.body(size: 11, color: Colors.white.withValues(alpha: 0.72));

    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: MyTheme.navy,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: AppTheme.darkStatusBar,
        titleSpacing: 4,
        leading: IconButton(
          tooltip: "Switch dashboard",
          onPressed: () => ServiceChooser.open(context),
          icon: const Icon(Icons.apps_rounded, color: Colors.white),
        ),
        title: Text(
          "Al Murshid Driver",
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(
            size: 18,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: TextButton.icon(
                onPressed: () => AmSession.signOut(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: const Size(0, 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded,
                    size: 15, color: Colors.white),
                label: const Text(
                  "Logout",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: MyTheme.navy,
        backgroundColor: Colors.white,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            _hero(),
            if (_error != null && _dash == null) ...[
              const SizedBox(height: 16),
              Padding(
                padding: _gutter,
                child: AmCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          amErrorText(_error!),
                          style:
                              AppTheme.body(size: 14, color: MyTheme.dark_grey),
                        ),
                      ),
                      TextButton(
                          onPressed: _load, child: const Text("Try again")),
                    ],
                  ),
                ),
              ),
            ],
            if (_dash != null && !_dash!.canWork) ...[
              const SizedBox(height: 16),
              _suspendedBanner(),
            ],
            const SizedBox(height: 16),
            _availabilityCard(),
            if (_dash?.timeOff != null) ...[
              const SizedBox(height: 12),
              _timeOffBanner(_dash!.timeOff!),
            ],
            _sectionTitle("Shortcuts"),
            _shortcuts(),
            if (_dash != null && _dash!.toEnd.isNotEmpty) ...[
              _sectionTitle("Trips to end"),
              Padding(
                padding: _gutter,
                child: Column(
                  children: [
                    for (final t in _dash!.toEnd) ...[
                      AmTripCard(
                        trip: t,
                        highlight: true,
                        onTap: () => _openTrip(t),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ],
            if (_dash != null && _dash!.requests.isNotEmpty) ...[
              _sectionTitle(
                "Waiting requests",
                action: "See all",
                onAction: () => widget.onSwitchTab(1),
              ),
              Padding(
                padding: _gutter,
                child: Column(
                  children: [
                    for (final t in _dash!.requests) ...[
                      AmTripCard(trip: t, onTap: () => _openTrip(t)),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ],
            if (_dash != null && _dash!.upcoming.isNotEmpty) ...[
              _sectionTitle(
                "Upcoming trips",
                action: "See all",
                onAction: () => widget.onSwitchTab(1),
              ),
              Padding(
                padding: _gutter,
                child: Column(
                  children: [
                    for (final t in _dash!.upcoming) ...[
                      AmTripCard(trip: t, onTap: () => _openTrip(t)),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _figure(String? value, TextStyle style) {
    final loaded = value != null && value.isNotEmpty;
    final color = style.color ?? MyTheme.navy;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        loaded ? value : "–",
        maxLines: 1,
        style: style.copyWith(
          color: loaded ? color : color.withValues(alpha: 0.35),
        ),
      ),
    );
  }

  Widget _hero() {
    final d = _dash;
    final name = widget.statusOptions?.driver?.name ?? "";

    Widget stat(String label, String? value, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            splashColor: Colors.white24,
            borderRadius: BorderRadius.circular(MyTheme.radius_control),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _figure(value, AppTheme.figure(30, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 13.5,
                      weight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return Container(
      color: MyTheme.navy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => widget.onSwitchTab(2),
            splashColor: Colors.white24,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (name.isNotEmpty) ...[
                          Text(
                            "Hello, $name",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          "Earnings this month",
                          style: AppTheme.body(
                            size: 16,
                            weight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                        _figure(
                          d == null
                              ? null
                              : d.earnings.month.toStringAsFixed(3),
                          AppTheme.figure(58, color: Colors.white),
                        ),
                        Text(
                          d == null
                              ? "OMR"
                              : "${d.currency} · ${d.earnings.monthTrips} trips · Week: ${amOmr(d.earnings.week, currency: d.currency)}",
                          style: AppTheme.body(
                            size: 12.5,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12, left: 12),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: MyTheme.amber,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: MyTheme.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stat(
                  "Requests",
                  d?.requestsCount.toString(),
                  () => widget.onSwitchTab(1),
                ),
                stat(
                  "Upcoming",
                  d?.upcomingCount.toString(),
                  () => widget.onSwitchTab(1),
                ),
                stat(
                  "Rating",
                  d == null ? null : d.rating.toStringAsFixed(1),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          AmReviewsScreen(canWork: _dash?.canWork ?? true),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _suspendedBanner() => Container(
        margin: _gutter,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: MyTheme.amber_soft,
          borderRadius: BorderRadius.circular(MyTheme.radius_card),
          border: Border.all(color: MyTheme.amber.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.pause_circle_outline_rounded,
                color: MyTheme.amber_ink, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                "Your driver account is paused by Al Murshid. Read-only mode is active.",
                style: AppTheme.body(
                  size: 13.5,
                  weight: FontWeight.w600,
                  color: MyTheme.ink,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _availabilityCard() {
    final av = _dash?.availability ?? "offline";
    final canWork = _dash?.canWork ?? false;
    final onTrip = av == "on_trip";

    Widget chip(String key, String label, Color dot) {
      final selected = av == key;
      return Expanded(
        child: InkWell(
          onTap: (!canWork || onTrip || _toggling || selected)
              ? null
              : () => _setAvailability(key),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: selected ? MyTheme.navy : MyTheme.paper,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? MyTheme.navy : MyTheme.hairline,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTheme.body(
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: selected ? Colors.white : MyTheme.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: _gutter,
      child: AmCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    onTrip ? "Currently on a trip" : "Driver availability",
                    style: AppTheme.body(
                      size: 15,
                      weight: FontWeight.w700,
                      color: MyTheme.ink,
                    ),
                  ),
                ),
                if (_toggling)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                chip("available", "Available", MyTheme.green),
                const SizedBox(width: 8),
                chip("busy", "Busy", MyTheme.amber),
                const SizedBox(width: 8),
                chip("offline", "Offline", MyTheme.medium_grey),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeOffBanner(AmTimeOff t) => Padding(
        padding: _gutter,
        child: AmCard(
          color: MyTheme.blue_tint.withValues(alpha: 0.45),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AmTimeOffScreen(canWork: _dash?.canWork ?? true),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.beach_access_outlined,
                  color: MyTheme.navy, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Time off: ${t.label}",
                      style: AppTheme.body(
                        size: 14,
                        weight: FontWeight.w700,
                        color: MyTheme.navy,
                      ),
                    ),
                    if (t.note.isNotEmpty)
                      Text(
                        t.note,
                        style: AppTheme.body(
                          size: 12.5,
                          color: MyTheme.dark_grey,
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: MyTheme.navy),
            ],
          ),
        ),
      );

  Widget _sectionTitle(String text, {String? action, VoidCallback? onAction}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 12, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              text,
              style: AppTheme.body(
                size: 18,
                weight: FontWeight.w600,
                color: MyTheme.navy,
              ),
            ),
            if (action != null && onAction != null)
              TextButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      );

  Widget _shortcuts() {
    Widget tile(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(MyTheme.radius_control),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: MyTheme.blue_tint,
                      borderRadius:
                          BorderRadius.circular(MyTheme.radius_control),
                    ),
                    child: Icon(icon, color: MyTheme.navy),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 13,
                      weight: FontWeight.w500,
                      color: MyTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    final row1 = [
      (Icons.directions_car_outlined, "Trips", () => widget.onSwitchTab(1)),
      (
        Icons.sell_outlined,
        "Rates",
        () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AmRatesScreen(
                  services: widget.statusOptions?.services ?? const [],
                  canWork: _dash?.canWork ?? true,
                ),
              ),
            ),
      ),
      (
        Icons.account_balance_wallet_outlined,
        "Earnings",
        () => widget.onSwitchTab(2),
      ),
      (
        Icons.star_outline_rounded,
        "Reviews",
        () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    AmReviewsScreen(canWork: _dash?.canWork ?? true),
              ),
            ),
      ),
    ];

    final row2 = [
      (
        Icons.event_busy_outlined,
        "Time Off",
        () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    AmTimeOffScreen(canWork: _dash?.canWork ?? true),
              ),
            ),
      ),
      (Icons.person_outline_rounded, "Profile", () => widget.onSwitchTab(3)),
    ];

    return Container(
      margin: _gutter,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: amSurface(),
      child: Column(
        children: [
          Row(children: [for (final it in row1) tile(it.$1, it.$2, it.$3)]),
          Row(children: [
            for (final it in row2) tile(it.$1, it.$2, it.$3),
            const Expanded(child: SizedBox.shrink()),
            const Expanded(child: SizedBox.shrink()),
          ]),
        ],
      ),
    );
  }
}

/// Reusable trip summary card used on Home and Trips tabs.
class AmTripCard extends StatelessWidget {
  final AmTrip trip;
  final VoidCallback onTap;
  final bool highlight;

  const AmTripCard({
    super.key,
    required this.trip,
    required this.onTap,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return AmCard(
      onTap: onTap,
      color: highlight ? MyTheme.amber_soft : MyTheme.white,
      borderColor: highlight ? MyTheme.amber : MyTheme.hairline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AmPill.status(trip.status, trip.statusLabel),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  trip.reference,
                  style: AppTheme.body(
                    size: 12,
                    weight: FontWeight.w600,
                    color: MyTheme.dark_grey,
                  ),
                ),
              ),
              Text(
                trip.formattedPayableFare.isNotEmpty
                    ? trip.formattedPayableFare
                    : amOmr(trip.payableFare),
                style: AppTheme.body(
                  size: 15,
                  weight: FontWeight.w700,
                  color: MyTheme.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            trip.serviceTitle.isNotEmpty ? trip.serviceTitle : trip.service,
            style: AppTheme.body(
              size: 15,
              weight: FontWeight.w700,
              color: MyTheme.ink,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.schedule_rounded,
                  size: 14, color: MyTheme.dark_grey),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  trip.formattedPickupAt,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
                ),
              ),
            ],
          ),
          if (trip.pickup.isNotEmpty) ...[
            const SizedBox(height: 3),
            Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 14, color: MyTheme.dark_grey),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    trip.dropoff.isNotEmpty
                        ? "${trip.pickup} → ${trip.dropoff}"
                        : trip.pickup,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
                  ),
                ),
              ],
            ),
          ],
          if (trip.customer.name.isNotEmpty) ...[
            const SizedBox(height: 3),
            Row(
              children: [
                Icon(Icons.person_outline_rounded,
                    size: 14, color: MyTheme.dark_grey),
                const SizedBox(width: 5),
                Text(
                  trip.customer.name,
                  style: AppTheme.body(size: 12.5, color: MyTheme.dark_grey),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
