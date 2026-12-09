import 'package:active_ecommerce_seller_app/al_murshid/am_models.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_ui.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_home.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_trip_detail.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';

/// 3-tab Trip List: Requests · Upcoming · Past (`GET /trips?tab=...`).
class AmTripsScreen extends StatefulWidget {
  final bool showBack;
  final int initialTab;

  const AmTripsScreen({super.key, this.showBack = true, this.initialTab = 0});

  @override
  State<AmTripsScreen> createState() => _AmTripsScreenState();
}

class _AmTripsScreenState extends State<AmTripsScreen> {
  int _requestsCount = 0;
  int _upcomingCount = 0;
  int _pastCount = 0;

  void _updateCounts(AmTripsPage p) {
    if (!mounted) return;
    setState(() {
      _requestsCount = p.requestsCount;
      _upcomingCount = p.upcomingCount;
      _pastCount = p.pastCount;
    });
  }

  String _badge(String label, int count) => count > 0 ? "$label ($count)" : label;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      child: Scaffold(
        backgroundColor: MyTheme.paper,
        appBar: AppBar(
          automaticallyImplyLeading: widget.showBack,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: AppTheme.lightStatusBar,
          iconTheme: const IconThemeData(color: MyTheme.ink),
          title: Text(
            "Trips",
            style: AppTheme.body(
              size: 18,
              weight: FontWeight.w600,
              color: MyTheme.ink,
            ),
          ),
          bottom: TabBar(
            labelColor: MyTheme.navy,
            unselectedLabelColor: MyTheme.medium_grey,
            indicatorColor: MyTheme.navy,
            tabs: [
              Tab(text: _badge("Requests", _requestsCount)),
              Tab(text: _badge("Upcoming", _upcomingCount)),
              Tab(text: _badge("Past", _pastCount)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _TripsTabList(tab: "requests", onCounts: _updateCounts),
            _TripsTabList(tab: "upcoming", onCounts: _updateCounts),
            _TripsTabList(tab: "past", onCounts: _updateCounts),
          ],
        ),
      ),
    );
  }
}

class _TripsTabList extends StatefulWidget {
  final String tab;
  final ValueChanged<AmTripsPage> onCounts;

  const _TripsTabList({required this.tab, required this.onCounts});

  @override
  State<_TripsTabList> createState() => _TripsTabListState();
}

class _TripsTabListState extends State<_TripsTabList>
    with AutomaticKeepAliveClientMixin {
  final _scroll = ScrollController();
  final List<AmTrip> _items = [];
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    amRefreshTick.addListener(_refresh);
    amTripsRefreshTick.addListener(_refresh);
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
        _loadMore();
      }
    });
    _refresh();
  }

  @override
  void dispose() {
    amRefreshTick.removeListener(_refresh);
    amTripsRefreshTick.removeListener(_refresh);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    _page = 1;
    _hasMore = true;
    _error = null;
    await _fetch(reset: true);
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    _page++;
    await _fetch();
  }

  Future<void> _fetch({bool reset = false}) async {
    setState(() => _loading = true);
    try {
      final p = await AmRepository.trips(tab: widget.tab, page: _page);
      if (!mounted) return;
      widget.onCounts(p);
      setState(() {
        if (reset) _items.clear();
        _items.addAll(p.items);
        _hasMore = p.hasMore;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator(color: MyTheme.navy));
    }
    if (_items.isEmpty && _error != null) {
      return AmEmptyView(
        text: amErrorText(_error!),
        icon: Icons.error_outline_rounded,
        onRetry: _refresh,
      );
    }
    return RefreshIndicator(
      color: MyTheme.navy,
      onRefresh: _refresh,
      child: _items.isEmpty
          ? AmEmptyView(text: "No ${widget.tab} trips right now.")
          : ListView.separated(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _items.length + (_hasMore ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                if (i >= _items.length) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final trip = _items[i];
                return AmTripCard(
                  trip: trip,
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AmTripDetailScreen(tripId: trip.id),
                      ),
                    );
                    _refresh();
                  },
                );
              },
            ),
    );
  }
}

