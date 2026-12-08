import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/custom/toast_component.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:toast/toast.dart';

export 'package:active_ecommerce_seller_app/meat_buddy/mb_theme.dart';

/// "457 OMR", or "434.150 OMR" when there are baisa.
String mbMoney(num? v) {
  final s = (v ?? 0).toStringAsFixed(3);
  return "${s.endsWith('.000') ? s.substring(0, s.length - 4) : s} OMR";
}

/// "150" or "42.9".
String mbPlain(num v) {
  final s = v.toStringAsFixed(3);
  return s.replaceFirst(RegExp(r'\.?0+$'), '');
}

String mbKg(num v) => "${mbPlain((v * 10).round() / 10)} kg";

String mbCount(int n, String one, [String? many]) =>
    "$n ${n == 1 ? one : many ?? '${one}s'}";

String mbDay(DateTime? d) => d == null ? "" : DateFormat("d MMM yyyy").format(d);

String mbTime(DateTime? d) =>
    d == null ? "" : DateFormat("d MMM, h:mm a").format(d);

/// "13h left", "25 min left", "" without a deadline.
String mbTimeLeft(DateTime? deadline) {
  if (deadline == null) return "";
  final left = deadline.difference(DateTime.now());
  if (left.isNegative) return "Closing now";
  if (left.inHours > 0) return "${left.inHours}h left";
  return "${left.inMinutes + 1} min left";
}

String mbErrorText(Object e) => e is MbApiException
    ? e.message
    : "Something went wrong. Please try again.";

void mbToast(String msg) {
  try {
    ToastComponent.showDialog(msg, gravity: Toast.center, duration: 3);
  } catch (_) {}
}

TextStyle mbText(double size,
        {FontWeight weight = FontWeight.w400,
        Color color = MbColors.ink,
        double? height}) =>
    AppTheme.body(size: size, weight: weight, color: color, height: height);

final TextStyle mbMuted = mbText(13, color: MbColors.muted);
final TextStyle mbTitle = mbText(16, weight: FontWeight.w700);

AppBar mbAppBar(String title,
        {List<Widget>? actions, PreferredSizeWidget? bottom}) =>
    AppBar(
      backgroundColor: MbColors.primary,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      iconTheme: const IconThemeData(color: Colors.white),
      elevation: 0,
      centerTitle: false,
      title: Text(title,
          style: mbText(19, weight: FontWeight.w700, color: Colors.white)),
      actions: actions,
      bottom: bottom,
    );

/// Asks before something that cannot be undone.
Future<bool> mbConfirm(BuildContext context,
    {required String title,
    required String text,
    required String action,
    bool danger = false}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: mbText(18, weight: FontWeight.w700)),
      content: Text(text, style: mbText(14, color: MbColors.muted)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Back")),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(
              foregroundColor: danger ? MbColors.error : MbColors.primary),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}

class MbCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;

  const MbCard(
      {super.key, required this.child, this.onTap, this.color = MbColors.card});

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: MbColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      );
}

enum MbTone { good, wait, bad, info, quiet }

class MbPill extends StatelessWidget {
  final String text;
  final MbTone tone;

  const MbPill(this.text, this.tone, {super.key});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      MbTone.good => (MbColors.success, MbColors.successTint),
      MbTone.wait => (const Color(0xFF92400E), MbColors.accentTint),
      MbTone.bad => (MbColors.error, MbColors.errorTint),
      MbTone.info => (MbColors.primary, MbColors.primaryContainer),
      MbTone.quiet => (MbColors.muted, MbColors.surfaceLow),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child:
          Text(text, style: mbText(12, weight: FontWeight.w700, color: fg)),
    );
  }
}

class MbPhoto extends StatelessWidget {
  final String url;
  final double size;

  const MbPhoto(this.url, {super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final empty = Container(
      width: size,
      height: size,
      color: MbColors.surfaceLow,
      child: const Icon(Icons.pets_rounded, color: MbColors.muted),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url.isEmpty
          ? empty
          : Image.network(url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => empty),
    );
  }
}

/// A label on the left and its value on the right.
class MbRow extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const MbRow(this.label, this.value, {super.key, this.strong = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: mbMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: mbText(strong ? 16 : 14,
                      weight: strong ? FontWeight.w700 : FontWeight.w600)),
            ),
          ],
        ),
      );
}

class MbButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  const MbButton(
      {super.key, required this.label, this.onPressed, this.busy = false});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
          onPressed: busy ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: MbColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: MbColors.primary))
              : Text(label,
                  style: mbText(16,
                      weight: FontWeight.w700, color: Colors.white)),
        ),
      );
}

/// Centred text with an optional retry, still scrollable for pull-to-refresh.
class MbMessage extends StatelessWidget {
  final String text;
  final VoidCallback? onRetry;

  const MbMessage(this.text, {super.key, this.onRetry});

  @override
  Widget build(BuildContext context) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(32, 96, 32, 32),
        children: [
          Text(text,
              textAlign: TextAlign.center,
              style: mbText(15, color: MbColors.muted, height: 1.4)),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text("Try again")),
        ],
      );
}

/// Loads one object, reloads on pull and on [mbRefreshTick]. Data already on
/// screen stays there if a reload fails.
class MbLoader<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;

  const MbLoader({super.key, required this.load, required this.builder});

  @override
  State<MbLoader<T>> createState() => _MbLoaderState<T>();
}

class _MbLoaderState<T> extends State<MbLoader<T>> {
  T? _data;
  Object? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    mbRefreshTick.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    mbRefreshTick.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    try {
      final data = await widget.load();
      if (!mounted || request != _request) return;
      setState(() {
        _data = data;
        _error = null;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      if (_data != null) mbToast(mbErrorText(e));
      setState(() => _error = e);
    }
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null && _error == null) {
      return const Center(
          child: CircularProgressIndicator(color: MbColors.primary));
    }
    return RefreshIndicator(
      color: MbColors.primary,
      onRefresh: _load,
      child: data == null
          ? MbMessage(mbErrorText(_error!), onRetry: _retry)
          : widget.builder(context, data),
    );
  }
}

/// A paginated list that loads more near its end.
class MbPagedList<T> extends StatefulWidget {
  final Future<MbPage<T>> Function(int page) load;
  final Widget Function(T item) itemBuilder;
  final String empty;

  const MbPagedList(
      {super.key,
      required this.load,
      required this.itemBuilder,
      required this.empty});

  @override
  State<MbPagedList<T>> createState() => _MbPagedListState<T>();
}

class _MbPagedListState<T> extends State<MbPagedList<T>>
    with AutomaticKeepAliveClientMixin {
  final List<T> _items = [];
  MbPage<T>? _last;
  Object? _error;
  bool _loadingMore = false;
  int _request = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    mbRefreshTick.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    mbRefreshTick.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() => _fetch(1);

  Future<void> _fetch(int page) async {
    final request = ++_request;
    _loadingMore = page > 1;
    try {
      final res = await widget.load(page);
      if (!mounted || request != _request) return;
      setState(() {
        if (page == 1) _items.clear();
        _items.addAll(res.items);
        _last = res;
        _error = null;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      if (_last != null && page == 1) mbToast(mbErrorText(e));
      setState(() {
        _error = e;
        _loadingMore = false;
      });
    }
  }

  void _retry(int page) {
    setState(() => _error = null);
    _fetch(page);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final last = _last;
    if (last == null && _error == null) {
      return const Center(
          child: CircularProgressIndicator(color: MbColors.primary));
    }
    return RefreshIndicator(
      color: MbColors.primary,
      onRefresh: _reload,
      child: last == null
          ? MbMessage(mbErrorText(_error!), onRetry: () => _retry(1))
          : _items.isEmpty
              ? MbMessage(widget.empty)
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                  itemCount: _items.length + (last.hasMore ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    if (i < _items.length) return widget.itemBuilder(_items[i]);
                    if (_error != null) {
                      return TextButton(
                          onPressed: () => _retry(last.page + 1),
                          child: const Text("Could not load more. Try again"));
                    }
                    if (!_loadingMore) {
                      _loadingMore = true;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _fetch(last.page + 1);
                      });
                    }
                    return const Center(
                        child: CircularProgressIndicator(
                            color: MbColors.primary));
                  },
                ),
    );
  }
}

/// A main tab with sub-tabs, one [MbPagedList] each.
class MbTabsScaffold extends StatelessWidget {
  final String title;

  /// Label to list.
  final Map<String, Widget> tabs;
  final Widget? action;

  const MbTabsScaffold(
      {super.key, required this.title, required this.tabs, this.action});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: tabs.length,
        child: Scaffold(
          backgroundColor: MbColors.surface,
          appBar: mbAppBar(title,
              bottom: TabBar(
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: MbColors.accent,
                dividerColor: Colors.transparent,
                labelStyle: mbText(14, weight: FontWeight.w700),
                unselectedLabelStyle: mbText(14, weight: FontWeight.w500),
                tabs: [for (final t in tabs.keys) Tab(text: t)],
              )),
          floatingActionButton: action,
          body: TabBarView(children: tabs.values.toList()),
        ),
      );
}
