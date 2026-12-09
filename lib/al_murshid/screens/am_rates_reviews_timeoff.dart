import 'package:active_ecommerce_seller_app/al_murshid/am_api.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_models.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_ui.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';

// =============================================================================
// 1. Service Rates (`GET /rates`, `PUT /rates`)
// =============================================================================

class AmRatesScreen extends StatefulWidget {
  final List<AmServiceOption> services;
  final bool canWork;

  const AmRatesScreen({
    super.key,
    this.services = const [],
    this.canWork = true,
  });

  @override
  State<AmRatesScreen> createState() => _AmRatesScreenState();
}

class _AmRatesScreenState extends State<AmRatesScreen> {
  List<AmServiceOption> _services = [];
  final Map<String, TextEditingController> _controllers = {};
  Map<String, String> _fieldErrors = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _services = List.of(widget.services);
    _load();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_services.isEmpty) {
        final st = await AmRepository.status(signOutOnAuthError: false);
        _services = st.services;
      }
      final currentRates = await AmRepository.rates();
      if (!mounted) return;

      for (final c in _controllers.values) {
        c.dispose();
      }
      _controllers.clear();

      for (final svc in _services) {
        final val = currentRates[svc.key];
        _controllers[svc.key] = TextEditingController(
          text: val != null ? val.toStringAsFixed(3) : "",
        );
      }

      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = amErrorText(e);
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (!widget.canWork || _saving) return;

    final payload = <String, double?>{};
    final localErrors = <String, String>{};

    for (final svc in _services) {
      final raw = _controllers[svc.key]?.text.trim() ?? "";
      if (raw.isEmpty) {
        payload[svc.key] = null;
        continue;
      }
      final parsed = double.tryParse(raw);
      if (parsed == null) {
        localErrors["rates.${svc.key}"] = "Enter a valid number.";
      } else if (parsed < svc.minRate || parsed > svc.maxRate) {
        localErrors["rates.${svc.key}"] =
            "Allowed range: ${svc.minRate.toStringAsFixed(3)} – ${svc.maxRate.toStringAsFixed(3)} OMR";
      } else {
        payload[svc.key] = parsed;
      }
    }

    if (localErrors.isNotEmpty) {
      setState(() => _fieldErrors = localErrors);
      return;
    }

    setState(() {
      _saving = true;
      _fieldErrors = {};
    });

    try {
      await AmRepository.updateRates(payload);
      if (!mounted) return;
      amRefreshTick.value++;
      amToast("Rates updated.");
      setState(() => _saving = false);
    } on AmApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _fieldErrors = e.errors;
      });
      amToast(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      amToast(amErrorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: amAppBar("Service Rates"),
      body: RefreshIndicator(
        color: MyTheme.navy,
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? AmEmptyView(
                    icon: Icons.payments_outlined,
                    text: _error!,
                    onRetry: _load,
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: MyTheme.blue_tint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          "Set your OMR rate for each service you offer. Leave a field blank to disable that service.",
                          style: AppTheme.body(
                            size: 13,
                            color: MyTheme.navy,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (final svc in _services) ...[
                        AmCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      svc.title,
                                      style: AppTheme.body(
                                        size: 15,
                                        weight: FontWeight.w700,
                                        color: MyTheme.ink,
                                      ),
                                    ),
                                  ),
                                  if (svc.unit.isNotEmpty)
                                    AmPill("per ${svc.unit}"),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Range: ${amOmr(svc.minRate)} – ${amOmr(svc.maxRate)}",
                                style: AppTheme.body(
                                  size: 12,
                                  color: MyTheme.dark_grey,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _controllers[svc.key],
                                enabled: widget.canWork,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: amInput(
                                  "Rate (OMR)",
                                  hint: "Leave empty to disable",
                                  error: _fieldErrors["rates.${svc.key}"] ??
                                      _fieldErrors[svc.key],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 6),
                      AmButton(
                        label: "Save Rates",
                        busy: _saving,
                        onPressed: widget.canWork ? _save : null,
                      ),
                    ],
                  ),
      ),
    );
  }
}

// =============================================================================
// 2. Customer Reviews (`GET /reviews`, `PUT /reviews/{id}/reply`, `DELETE`)
// =============================================================================

class AmReviewsScreen extends StatefulWidget {
  final bool canWork;

  const AmReviewsScreen({super.key, this.canWork = true});

  @override
  State<AmReviewsScreen> createState() => _AmReviewsScreenState();
}

class _AmReviewsScreenState extends State<AmReviewsScreen> {
  String _filter = "all"; // all | unanswered
  int? _stars;

  AmReviewsPage? _page;
  final List<AmReview> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(page: 1);
  }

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
      final res = await AmRepository.reviews(
        filter: _filter,
        stars: _stars,
        page: page,
      );
      if (!mounted) return;
      setState(() {
        _page = res;
        if (page == 1) {
          _items
            ..clear()
            ..addAll(res.items);
        } else {
          _items.addAll(res.items);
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

  Future<void> _openReplyDialog(AmReview review) async {
    final ctrl = TextEditingController(text: review.reply);
    String? err;
    var saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            review.reply.isEmpty ? "Reply to Review" : "Edit Reply",
            style: AppTheme.body(
              size: 17,
              weight: FontWeight.w700,
              color: MyTheme.ink,
            ),
          ),
          content: TextField(
            controller: ctrl,
            maxLines: 4,
            maxLength: 600,
            decoration: amInput(
              "Your reply",
              hint: "Write a polite response (2–600 characters)",
              error: err,
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final text = ctrl.text.trim();
                      if (text.length < 2) {
                        setDlg(() => err = "Reply must be at least 2 characters.");
                        return;
                      }
                      setDlg(() {
                        saving = true;
                        err = null;
                      });
                      try {
                        await AmRepository.replyReview(review.id, text);
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setDlg(() {
                          saving = false;
                          err = amErrorText(e);
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: MyTheme.navy,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text("Send"),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 500), ctrl.dispose);

    if (saved == true && mounted) {
      amToast("Reply saved.");
      _load(page: 1);
    }
  }

  Future<void> _deleteReply(AmReview review) async {
    final ok = await amConfirm(
      context,
      title: "Delete reply?",
      text: "This will remove your public reply from this review.",
      action: "Delete",
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await AmRepository.deleteReviewReply(review.id);
      if (!mounted) return;
      amToast("Reply deleted.");
      _load(page: 1);
    } catch (e) {
      amToast(amErrorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: amAppBar("Customer Reviews"),
      body: RefreshIndicator(
        color: MyTheme.navy,
        onRefresh: () => _load(page: 1),
        child: _loading && _page == null
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _page == null
                ? AmEmptyView(
                    icon: Icons.star_outline_rounded,
                    text: _error!,
                    onRetry: () => _load(page: 1),
                  )
                : _buildBody(_page!),
      ),
    );
  }

  Widget _buildBody(AmReviewsPage page) {
    final totalBreakdown =
        page.breakdown.values.fold<int>(0, (a, b) => a + b);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        AmCard(
          child: Row(
            children: [
              Column(
                children: [
                  Text(
                    page.rating.toStringAsFixed(1),
                    style: AppTheme.figure(34, color: MyTheme.navy),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      5,
                      (i) => Icon(
                        i < page.rating.round()
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 16,
                        color: MyTheme.amber,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${page.total} review(s)",
                    style: AppTheme.body(size: 12, color: MyTheme.dark_grey),
                  ),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    for (var star = 5; star >= 1; star--)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              child: Text(
                                "$star★",
                                style: AppTheme.body(
                                  size: 11.5,
                                  weight: FontWeight.w600,
                                  color: MyTheme.dark_grey,
                                ),
                              ),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: totalBreakdown > 0
                                      ? (page.breakdown[star] ?? 0) /
                                          totalBreakdown
                                      : 0,
                                  minHeight: 6,
                                  backgroundColor: MyTheme.blue_tint,
                                  valueColor: const AlwaysStoppedAnimation(
                                    MyTheme.amber,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 22,
                              child: Text(
                                "${page.breakdown[star] ?? 0}",
                                textAlign: TextAlign.end,
                                style: AppTheme.figure(
                                  11.5,
                                  color: MyTheme.dark_grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text("All"),
              selected: _filter == "all",
              selectedColor: MyTheme.navy,
              labelStyle: AppTheme.body(
                size: 12.5,
                weight: FontWeight.w600,
                color: _filter == "all" ? Colors.white : MyTheme.ink,
              ),
              onSelected: (_) {
                if (_filter != "all") {
                  setState(() => _filter = "all");
                  _load(page: 1);
                }
              },
            ),
            ChoiceChip(
              label: Text("Unanswered (${page.unanswered})"),
              selected: _filter == "unanswered",
              selectedColor: MyTheme.navy,
              labelStyle: AppTheme.body(
                size: 12.5,
                weight: FontWeight.w600,
                color: _filter == "unanswered" ? Colors.white : MyTheme.ink,
              ),
              onSelected: (_) {
                if (_filter != "unanswered") {
                  setState(() => _filter = "unanswered");
                  _load(page: 1);
                }
              },
            ),
            for (var s = 5; s >= 1; s--)
              FilterChip(
                label: Text("$s★"),
                selected: _stars == s,
                selectedColor: MyTheme.amber_soft,
                checkmarkColor: MyTheme.amber_ink,
                onSelected: (sel) {
                  setState(() => _stars = sel ? s : null);
                  _load(page: 1);
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (_items.isEmpty)
          AmCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                "No reviews match this filter.",
                textAlign: TextAlign.center,
                style: AppTheme.body(size: 13.5, color: MyTheme.dark_grey),
              ),
            ),
          )
        else ...[
          for (final r in _items) ...[
            _reviewCard(r),
            const SizedBox(height: 12),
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
                      child: const Text("Load more reviews"),
                    ),
            ),
        ],
      ],
    );
  }

  Widget _reviewCard(AmReview r) {
    return AmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.reviewer.isNotEmpty ? r.reviewer : "Customer",
                  style: AppTheme.body(
                    size: 14.5,
                    weight: FontWeight.w700,
                    color: MyTheme.ink,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < r.rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 16,
                    color: MyTheme.amber,
                  ),
                ),
              ),
            ],
          ),
          if (r.serviceTitle.isNotEmpty || r.bookingReference.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              [
                if (r.serviceTitle.isNotEmpty) r.serviceTitle,
                if (r.bookingReference.isNotEmpty) r.bookingReference,
              ].join(" · "),
              style: AppTheme.body(size: 12, color: MyTheme.dark_grey),
            ),
          ],
          if (r.comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              r.comment,
              style: AppTheme.body(size: 13.5, color: MyTheme.ink, height: 1.4),
            ),
          ],
          if (r.reply.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: MyTheme.blue_tint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Your Reply",
                    style: AppTheme.body(
                      size: 11.5,
                      weight: FontWeight.w700,
                      color: MyTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    r.reply,
                    style: AppTheme.body(
                      size: 13,
                      color: MyTheme.ink,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (widget.canWork) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (r.reply.isNotEmpty)
                  TextButton(
                    onPressed: () => _deleteReply(r),
                    style: TextButton.styleFrom(foregroundColor: MyTheme.red),
                    child: const Text("Delete reply"),
                  ),
                TextButton.icon(
                  onPressed: () => _openReplyDialog(r),
                  icon: const Icon(Icons.reply_rounded, size: 17),
                  label: Text(r.reply.isEmpty ? "Reply" : "Edit reply"),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// 3. Time Off (`GET /time-off`, `POST /time-off`, `DELETE /time-off/{id}`)
// =============================================================================

class AmTimeOffScreen extends StatefulWidget {
  final bool canWork;

  const AmTimeOffScreen({super.key, this.canWork = true});

  @override
  State<AmTimeOffScreen> createState() => _AmTimeOffScreenState();
}

class _AmTimeOffScreenState extends State<AmTimeOffScreen> {
  AmTimeOffData? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _data == null;
      _error = null;
    });
    try {
      final res = await AmRepository.timeOff();
      if (!mounted) return;
      setState(() {
        _data = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = amErrorText(e);
        _loading = false;
      });
    }
  }

  String _fmtYmd(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  Future<void> _addTimeOff() async {
    final data = _data;
    if (data == null || !widget.canWork) return;

    final today = DateTime.tryParse(data.today) ?? DateTime.now();
    final maxDate = DateTime.tryParse(data.maxDate) ??
        today.add(const Duration(days: 365));

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: maxDate,
    );
    if (picked == null || !mounted) return;

    final days = picked.end.difference(picked.start).inDays + 1;
    if (data.maxLengthDays > 0 && days > data.maxLengthDays) {
      amToast("Time off cannot exceed ${data.maxLengthDays} days.");
      return;
    }

    final noteCtrl = TextEditingController();
    var saving = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            "Add Time Off",
            style: AppTheme.body(
              size: 17,
              weight: FontWeight.w700,
              color: MyTheme.ink,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AmPill("${_fmtYmd(picked.start)} – ${_fmtYmd(picked.end)}"),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: amInput("Note (optional)", hint: "e.g. Family trip"),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setDlg(() => saving = true);
                      try {
                        await AmRepository.addTimeOff(
                          startsOn: _fmtYmd(picked.start),
                          endsOn: _fmtYmd(picked.end),
                          note: noteCtrl.text.trim(),
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setDlg(() => saving = false);
                        amToast(amErrorText(e));
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: MyTheme.navy,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text("Save"),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 500), noteCtrl.dispose);

    if (ok == true && mounted) {
      amRefreshTick.value++;
      amToast("Time off scheduled.");
      _load();
    }
  }

  Future<void> _deleteTimeOff(AmTimeOff item) async {
    final ok = await amConfirm(
      context,
      title: "Remove time off?",
      text: "Remove ${item.label}? Customers will be able to book you on these dates.",
      action: "Remove",
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await AmRepository.deleteTimeOff(item.id);
      if (!mounted) return;
      amRefreshTick.value++;
      amToast("Time off removed.");
      _load();
    } catch (e) {
      amToast(amErrorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: amAppBar("Time Off"),
      floatingActionButton: widget.canWork && _data != null
          ? FloatingActionButton.extended(
              onPressed: _addTimeOff,
              backgroundColor: MyTheme.navy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text("Add Time Off"),
            )
          : null,
      body: RefreshIndicator(
        color: MyTheme.navy,
        onRefresh: _load,
        child: _loading && _data == null
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _data == null
                ? AmEmptyView(
                    icon: Icons.event_busy_outlined,
                    text: _error!,
                    onRetry: _load,
                  )
                : _buildBody(_data!),
      ),
    );
  }

  Widget _buildBody(AmTimeOffData data) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        Text(
          "Upcoming (${data.upcoming.length})",
          style: AppTheme.body(
            size: 14.5,
            weight: FontWeight.w700,
            color: MyTheme.ink,
          ),
        ),
        const SizedBox(height: 10),
        if (data.upcoming.isEmpty)
          AmCard(
            child: Text(
              "No upcoming time off scheduled.",
              style: AppTheme.body(size: 13.5, color: MyTheme.dark_grey),
            ),
          )
        else
          for (final item in data.upcoming) ...[
            _timeOffCard(item, canDelete: widget.canWork),
            const SizedBox(height: 10),
          ],
        if (data.past.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            "Past (${data.past.length})",
            style: AppTheme.body(
              size: 14.5,
              weight: FontWeight.w700,
              color: MyTheme.dark_grey,
            ),
          ),
          const SizedBox(height: 10),
          for (final item in data.past) ...[
            _timeOffCard(item, canDelete: false),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  Widget _timeOffCard(AmTimeOff item, {required bool canDelete}) {
    return AmCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: canDelete ? MyTheme.amber_soft : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.event_busy_outlined,
              size: 20,
              color: canDelete ? MyTheme.amber_ink : MyTheme.dark_grey,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: AppTheme.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: MyTheme.ink,
                  ),
                ),
                if (item.note.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    item.note,
                    style: AppTheme.body(size: 12.5, color: MyTheme.dark_grey),
                  ),
                ],
              ],
            ),
          ),
          if (canDelete)
            IconButton(
              tooltip: "Remove",
              onPressed: () => _deleteTimeOff(item),
              icon: const Icon(Icons.delete_outline, color: MyTheme.red),
            ),
        ],
      ),
    );
  }
}
