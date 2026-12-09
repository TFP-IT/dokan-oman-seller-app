import 'dart:async';

import 'package:active_ecommerce_seller_app/al_murshid/am_api.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_models.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_ui.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';

/// Trip detail screen (`GET /trips/{id}`) with Call customer (LTR phone),
/// Accept, Decline (reason sheet), End trip, and 15s polling while running.
class AmTripDetailScreen extends StatefulWidget {
  final int tripId;
  final bool canWork;

  const AmTripDetailScreen({
    super.key,
    required this.tripId,
    this.canWork = true,
  });

  @override
  State<AmTripDetailScreen> createState() => _AmTripDetailScreenState();
}

class _AmTripDetailScreenState extends State<AmTripDetailScreen> {
  AmTrip? _trip;
  Object? _error;
  bool _loading = true;
  bool _busy = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _syncPolling(AmTrip t) {
    _pollTimer?.cancel();
    if (t.status == "in_progress") {
      _pollTimer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => _load(silent: true),
      );
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final t = await AmRepository.trip(widget.tripId);
      if (!mounted) return;
      _syncPolling(t);
      setState(() {
        _trip = t;
        _loading = false;
      });
    } on AmApiException catch (e) {
      if (!mounted) return;
      if (e.status == 404 && !silent) {
        amToast(e.message);
        Navigator.pop(context);
        return;
      }
      if (!silent) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted && !silent) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _accept() async {
    if (_busy || !widget.canWork) return;
    setState(() => _busy = true);
    try {
      final (msg, updated) = await AmRepository.acceptTrip(widget.tripId);
      if (!mounted) return;
      _syncPolling(updated);
      setState(() {
        _trip = updated;
        _busy = false;
      });
      amRefreshTick.value++;
      amToast(msg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      amToast(amErrorText(e));
      _load(silent: true);
    }
  }

  Future<void> _decline() async {
    if (_busy || !widget.canWork) return;
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _DeclineTripSheet(),
    );
    if (reason == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final msg = await AmRepository.declineTrip(widget.tripId, reason);
      if (!mounted) return;
      amRefreshTick.value++;
      amToast(msg);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      amToast(amErrorText(e));
      _load(silent: true);
    }
  }

  Future<void> _endTrip() async {
    if (_busy || !widget.canWork) return;
    final ok = await amConfirm(
      context,
      title: "End trip?",
      text: "The fare will be finalised and your status will return to available.",
      action: "End trip",
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      final (msg, updated) = await AmRepository.endTrip(widget.tripId);
      if (!mounted) return;
      _syncPolling(updated);
      setState(() {
        _trip = updated;
        _busy = false;
      });
      amRefreshTick.value++;
      amToast(msg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      amToast(amErrorText(e));
      _load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _trip;
    final showActions = t != null && (t.canAccept || t.canDecline || t.canEnd);

    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: amAppBar(t?.reference.isNotEmpty == true ? t!.reference : "Trip"),
      bottomNavigationBar: showActions ? _actionBar(t) : null,
      body: _loading && t == null
          ? const Center(child: CircularProgressIndicator(color: MyTheme.navy))
          : _error != null && t == null
              ? AmEmptyView(
                  text: amErrorText(_error!),
                  icon: Icons.error_outline_rounded,
                  onRetry: _load,
                )
              : RefreshIndicator(
                  color: MyTheme.navy,
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      _summaryCard(t!),
                      const SizedBox(height: 12),
                      _customerCard(t),
                      const SizedBox(height: 12),
                      _routeAndVehicleCard(t),
                      const SizedBox(height: 12),
                      _fareCard(t),
                      if (t.review != null) ...[
                        const SizedBox(height: 12),
                        _reviewCard(t.review!),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _summaryCard(AmTrip t) => AmCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AmPill.status(t.status, t.statusLabel),
                const Spacer(),
                Text(
                  t.formattedPayableFare.isNotEmpty
                      ? t.formattedPayableFare
                      : amOmr(t.payableFare),
                  style: AppTheme.figure(24, color: MyTheme.navy),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              t.serviceTitle.isNotEmpty ? t.serviceTitle : t.service,
              style: AppTheme.body(
                size: 18,
                weight: FontWeight.w700,
                color: MyTheme.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              t.formattedPickupAt,
              style: AppTheme.body(size: 13.5, color: MyTheme.dark_grey),
            ),
            if (t.status == "in_progress" && t.timeBilled) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Running · ${t.minutesSoFar ?? 0} min",
                      style: AppTheme.body(
                        size: 13.5,
                        weight: FontWeight.w700,
                        color: MyTheme.green,
                      ),
                    ),
                    Text(
                      amOmr(t.fareSoFar ?? t.payableFare),
                      style: AppTheme.body(
                        size: 14,
                        weight: FontWeight.w700,
                        color: MyTheme.green,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (t.cancelledReason.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                "Cancelled: ${t.cancelledReason}",
                style: AppTheme.body(size: 13, color: MyTheme.red),
              ),
            ],
          ],
        ),
      );

  Widget _customerCard(AmTrip t) => AmCard(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: MyTheme.blue_tint,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person_rounded, color: MyTheme.navy),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.customer.name.isNotEmpty ? t.customer.name : "Customer",
                    style: AppTheme.body(
                      size: 15.5,
                      weight: FontWeight.w700,
                      color: MyTheme.ink,
                    ),
                  ),
                  if (t.customer.phone.isNotEmpty)
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        t.customer.phone,
                        style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
                      ),
                    ),
                ],
              ),
            ),
            if (t.customer.phone.isNotEmpty)
              ElevatedButton.icon(
                onPressed: () => amCallPhone(t.customer.phone),
                icon: const Icon(Icons.call_rounded, size: 16),
                label: const Text("Call"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.navy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _routeAndVehicleCard(AmTrip t) {
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 110,
                child: Text(label,
                    style: AppTheme.body(size: 13, color: MyTheme.dark_grey)),
              ),
              Expanded(
                child: Text(
                  value,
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

    return AmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Trip details",
            style: AppTheme.body(
                size: 15, weight: FontWeight.w700, color: MyTheme.navy),
          ),
          const SizedBox(height: 8),
          if (t.pickup.isNotEmpty) row("Pick-up", t.pickup),
          if (t.dropoff.isNotEmpty) row("Drop-off", t.dropoff),
          if (t.hours != null) row("Hours", "${t.hours} hr"),
          if (t.carModel.isNotEmpty) row("Car", t.carModel),
          if (t.transmission.isNotEmpty) row("Gearbox", t.transmission),
          if (t.notes.isNotEmpty) row("Notes", t.notes),
        ],
      ),
    );
  }

  Widget _fareCard(AmTrip t) => AmCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Fare summary",
              style: AppTheme.body(
                  size: 15, weight: FontWeight.w700, color: MyTheme.navy),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Unit rate",
                    style: AppTheme.body(size: 13, color: MyTheme.dark_grey)),
                Text(amOmr(t.unitRate),
                    style: AppTheme.body(
                        size: 13.5, weight: FontWeight.w600, color: MyTheme.ink)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Estimated fare",
                    style: AppTheme.body(size: 13, color: MyTheme.dark_grey)),
                Text(amOmr(t.estimatedFare),
                    style: AppTheme.body(
                        size: 13.5, weight: FontWeight.w600, color: MyTheme.ink)),
              ],
            ),
            if (t.billedMinutes != null) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Billed time",
                      style: AppTheme.body(size: 13, color: MyTheme.dark_grey)),
                  Text("${t.billedMinutes} min",
                      style: AppTheme.body(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: MyTheme.ink)),
                ],
              ),
            ],
            const Divider(height: 20, color: MyTheme.hairline),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(t.finalFare != null ? "Final fare" : "Payable fare",
                    style: AppTheme.body(
                        size: 14.5, weight: FontWeight.w700, color: MyTheme.ink)),
                Text(
                  amOmr(t.payableFare),
                  style: AppTheme.body(
                      size: 16, weight: FontWeight.w700, color: MyTheme.navy),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _reviewCard(AmReview r) => AmCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text("Customer review",
                    style: AppTheme.body(
                        size: 15, weight: FontWeight.w700, color: MyTheme.navy)),
                const Spacer(),
                const Icon(Icons.star_rounded, color: MyTheme.amber, size: 18),
                const SizedBox(width: 3),
                Text("${r.rating}.0",
                    style: AppTheme.body(
                        size: 14, weight: FontWeight.w700, color: MyTheme.ink)),
              ],
            ),
            if (r.comment.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(r.comment,
                  style: AppTheme.body(size: 13.5, color: MyTheme.dark_grey)),
            ],
          ],
        ),
      );

  Widget _actionBar(AmTrip t) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: MyTheme.hairline)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!widget.canWork)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    "Actions disabled while your account is paused.",
                    style: AppTheme.body(size: 12, color: MyTheme.red),
                  ),
                ),
              Row(
                children: [
                  if (t.canDecline) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: (!widget.canWork || _busy) ? null : _decline,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: MyTheme.red,
                          side: const BorderSide(color: MyTheme.red),
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(MyTheme.radius_control),
                          ),
                        ),
                        child: const Text("Decline"),
                      ),
                    ),
                    if (t.canAccept || t.canEnd) const SizedBox(width: 10),
                  ],
                  if (t.canAccept)
                    Expanded(
                      flex: 2,
                      child: AmButton(
                        label: "Accept trip",
                        color: MyTheme.green,
                        busy: _busy,
                        onPressed: widget.canWork ? _accept : null,
                      ),
                    ),
                  if (t.canEnd)
                    Expanded(
                      flex: 2,
                      child: AmButton(
                        label: "End trip",
                        color: MyTheme.navy,
                        busy: _busy,
                        onPressed: widget.canWork ? _endTrip : null,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
}

class _DeclineTripSheet extends StatefulWidget {
  const _DeclineTripSheet();

  @override
  State<_DeclineTripSheet> createState() => _DeclineTripSheetState();
}

class _DeclineTripSheetState extends State<_DeclineTripSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Decline trip",
            style: AppTheme.body(
              size: 18,
              weight: FontWeight.w700,
              color: MyTheme.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Tell Al Murshid why you cannot take this trip (3–500 characters). The trip will be offered to another driver.",
            style: AppTheme.body(size: 13, color: MyTheme.dark_grey),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            maxLines: 3,
            maxLength: 500,
            autofocus: true,
            decoration: amInput("Reason"),
          ),
          const SizedBox(height: 12),
          AmButton(
            label: "Decline trip",
            color: MyTheme.red,
            onPressed: () {
              final text = _ctrl.text.trim();
              if (text.length < 3) {
                amToast("Please enter at least 3 characters.");
                return;
              }
              FocusScope.of(context).unfocus();
              Navigator.pop(context, text);
            },
          ),
        ],
      ),
    );
  }
}

