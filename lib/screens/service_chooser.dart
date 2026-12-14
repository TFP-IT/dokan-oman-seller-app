import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_session.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_session.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/ch_api.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/ch_session.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/hm_repository.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/hm_session.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_session.dart';
import 'package:active_ecommerce_seller_app/custom/CommonFunctoins.dart';
import 'package:active_ecommerce_seller_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_seller_app/helpers/shop_info_helper.dart';
import 'package:active_ecommerce_seller_app/helpers/system_config.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/repositories/wallet_repository.dart';
import 'package:active_ecommerce_seller_app/screens/main.dart';
import 'package:active_ecommerce_seller_app/screens/master_wallet_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A short live line under a service ("Open, 3 active orders").
class ServiceStatus {
  final String text;
  final Color color;

  const ServiceStatus(this.text, this.color);
}

/// One service the seller can open. Add new services to [SellerServices.all].
class SellerService {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  /// The service's own colour: the stripe and icon tile on its card.
  final Color accent;
  final Color tint;

  /// Builds the service's dashboard (may check access first).
  final Future<Widget> Function() open;

  /// Optional live status; return null to show nothing.
  final Future<ServiceStatus?> Function()? status;

  /// Checks via live API whether this module is currently active for the seller.
  /// If null, the module is always shown (e.g. Master Wallet).
  final Future<bool> Function()? isActive;

  const SellerService({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.tint,
    required this.open,
    this.status,
    this.isActive,
  });
}

class SellerServices {
  static const Color _saffron = Color(0xFFB86E00);
  static const Color _saffronTint = Color(0xFFFFF2DE);

  static List<SellerService> get all => [
    SellerService(
      id: "ecommerce",
      title: "E-commerce",
      subtitle: "Products, orders, coupons and shop settings",
      icon: Icons.storefront_outlined,
      accent: MyTheme.royal,
      tint: MyTheme.blue_tint,
      open: () async => const Main(),
      status: _ecommerceStatus,
      isActive: _isEcommerceActive,
    ),
    SellerService(
      id: "cook_habibi",
      title: "Cook Habibi",
      subtitle: "Home kitchen dishes, food orders, stories and earnings",
      icon: Icons.soup_kitchen_outlined,
      accent: _saffron,
      tint: _saffronTint,
      open: ChSession.startScreen,
      status: _cookStatus,
      isActive: _isCookActive,
    ),
    SellerService(
      id: "hal_al_muskila",
      title: "Hal Al Mushkila",
      subtitle: "On-demand services, bookings, job board, quotes and earnings",
      icon: Icons.handyman_outlined,
      accent: MyTheme.navy,
      tint: MyTheme.blue_tint,
      open: HmSession.startScreen,
      status: HmSession.getStatus,
      isActive: _isHmActive,
    ),
    SellerService(
      id: "asli_100",
      title: "Asli 100%",
      subtitle: "Organic produce batches, process video proof, QR & cold-chain orders",
      icon: Icons.eco_outlined,
      accent: MyTheme.green,
      tint: const Color(0xFFE2F3EC),
      open: AsliSession.startScreen,
      status: AsliSession.getStatus,
      isActive: _isAsliActive,
    ),
    SellerService(
      id: "meat_buddy",
      title: "Meat Buddy",
      subtitle: "Sell whole animals to customer groups, orders and earnings",
      icon: Icons.set_meal_outlined,
      accent: const Color(0xFF0F766E),
      tint: const Color(0xFFE6F4F1),
      open: MbSession.startScreen,
      status: MbSession.getStatus,
      isActive: _isMeatBuddyActive,
    ),
    SellerService(
      id: "al_murshid",
      title: "Al Murshid Driver",
      subtitle: "Chauffeur trips, driver rates, time off, reviews and earnings",
      icon: Icons.directions_car_outlined,
      accent: const Color(0xFF1D4ED8),
      tint: MyTheme.blue_tint,
      open: AmSession.startScreen,
      status: AmSession.getStatus,
      isActive: _isAlMurshidActive,
    ),
    SellerService(
      id: "wallet",
      title: "Wallet",
      subtitle: "Master wallet balance, commissions and transactions across all modules",
      icon: Icons.account_balance_wallet_outlined,
      accent: const Color(0xFF0E7490),
      tint: const Color(0xFFE0F2FE),
      open: () async => const MasterWalletScreen(),
      status: _walletStatus,
    ),
  ];

  static Future<bool> _isEcommerceActive() async {
    return shop_name.$.trim().isNotEmpty;
  }

  static Future<bool> _isCookActive() async {
    try {
      await ChApi.get(ChApi.seller("dashboard"), signOutOnAuthError: false);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _isHmActive() async {
    try {
      final repo = HmRepository();
      final app = await repo.application(signOutOnAuthError: false);
      if (app.id != null && !app.isApproved) return false;
      await repo.dashboard(signOutOnAuthError: false);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _isAsliActive() async {
    try {
      final repo = AsliRepository();
      final app = await repo.application(signOutOnAuthError: false);
      if (app.isApproved) return true;
      if (app.isNotApplied) {
        await repo.profile(signOutOnAuthError: false);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _isMeatBuddyActive() async {
    try {
      final app = await MbRepository.application(signOutOnAuthError: false);
      if (!app.isApproved) return false;
      await MbRepository.dashboard(signOutOnAuthError: false);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _isAlMurshidActive() async {
    try {
      final st = await AmRepository.status(signOutOnAuthError: false);
      return st.isActive;
    } catch (_) {
      return false;
    }
  }

  static Future<ServiceStatus?> _walletStatus() async {
    try {
      final res = await WalletRepository().getMasterSummary();
      return ServiceStatus("Balance: ${res.formattedBalance}", MyTheme.green);
    } catch (_) {
      return null;
    }
  }

  static Future<ServiceStatus?> _ecommerceStatus() async {
    final rating = double.tryParse(shop_rating.$);
    final verified = shop_verify.$;
    final parts = [
      verified ? "Verified shop" : "Shop not verified yet",
      if (rating != null && rating > 0) "${rating.toStringAsFixed(1)} rating",
    ];
    return ServiceStatus(
        parts.join(", "), verified ? MyTheme.green : MyTheme.amber_ink);
  }

  /// Silent checks: a seller without a kitchen just sees no status.
  static Future<ServiceStatus?> _cookStatus() async {
    try {
      final app = chMap(chMap(await ChApi.get(ChApi.seller("application"),
          signOutOnAuthError: false))["data"]);
      final appStatus = chStr(app["status"]);
      if (appStatus == "pending") {
        return const ServiceStatus(
            "Application under review", MyTheme.amber_ink);
      }
      if (appStatus == "rejected") {
        return const ServiceStatus(
            "Application needs changes", MyTheme.red);
      }
      final d = chMap(chMap(await ChApi.get(ChApi.seller("dashboard"),
          signOutOnAuthError: false))["data"]);
      final open = chBool(d["is_open"]);
      final active = chInt(d["active_orders"]) ?? 0;
      final orders = active == 1 ? "1 active order" : "$active active orders";
      return open
          ? ServiceStatus("Open, $orders", MyTheme.green)
          : ServiceStatus(
              active > 0 ? "Closed, $orders" : "Closed for orders",
              MyTheme.dark_grey);
    } catch (_) {
      return null;
    }
  }
}

/// Shown after splash and sign-in: the seller picks which dashboard to open.
class ServiceChooser extends StatefulWidget {
  const ServiceChooser({super.key});

  /// Goes back to the chooser from any dashboard.
  static void open(BuildContext context) {
    Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const ServiceChooser()), (r) => false);
  }

  @override
  State<ServiceChooser> createState() => _ServiceChooserState();
}

class _ServiceChooserState extends State<ServiceChooser>
    with WidgetsBindingObserver {
  String? _opening;
  bool _checkingModules = true;
  List<SellerService> _visibleServices = [];
  final Map<String, Future<ServiceStatus?>> _status = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    await ShopInfoHelper.loadShopInfo();
    try {
      await ShopInfoHelper().setShopInfo();
    } catch (_) {
      // shop info is optional here (a kitchen-only seller has no shop)
    }

    final all = SellerServices.all;
    final checks = await Future.wait(all.map((s) async {
      if (s.isActive == null) return true;
      try {
        return await s.isActive!();
      } catch (_) {
        return false;
      }
    }));

    if (!mounted) return;
    final activeList = <SellerService>[];
    for (int i = 0; i < all.length; i++) {
      if (checks[i]) activeList.add(all[i]);
    }

    setState(() {
      _visibleServices = activeList;
      _checkingModules = false;
      for (final s in activeList) {
        if (s.status != null) _status[s.id] = s.status!();
      }
    });
  }

  Future<void> _choose(SellerService s) async {
    if (_opening != null) return;
    setState(() => _opening = s.id);
    try {
      final page = await s.open();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
          context, MaterialPageRoute(builder: (_) => page), (r) => false);
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  /// The signed-in person's name (falls back to the shop name).
  String get _name {
    final user = SystemConfig.systemUser?.name?.trim() ?? "";
    return user.isNotEmpty ? user : shop_name.$;
  }

  @override
  Widget build(BuildContext context) {
    final businessModules =
        _visibleServices.where((s) => s.id != "wallet").toList();
    final walletService = _visibleServices
        .cast<SellerService?>()
        .firstWhere((s) => s?.id == "wallet", orElse: () => null);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) CommonFunctions(context).appExitDialog();
        },
        child: Scaffold(
          backgroundColor: MyTheme.paper,
          body: RefreshIndicator(
            color: MyTheme.navy,
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _ChooserHeaderDelegate(
                    topInset: MediaQuery.of(context).padding.top,
                    name: _name,
                    walletService: walletService,
                    walletStatus:
                        walletService != null ? _status[walletService.id] : null,
                    walletBusy:
                        walletService != null && _opening == walletService.id,
                    walletDisabled: _opening != null,
                    onWalletTap: walletService != null
                        ? () => _choose(walletService)
                        : null,
                    onLogout: () => ChSession.signOut(context),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  sliver: _checkingModules && businessModules.isEmpty
                      ? const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                        )
                      : SliverList.separated(
                          itemCount: businessModules.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) => _ServiceCard(
                            service: businessModules[i],
                            status: _status[businessModules[i].id],
                            busy: _opening == businessModules[i].id,
                            disabled: _opening != null,
                            onTap: () => _choose(businessModules[i]),
                          ),
                        ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 32, 16, 12),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text.rich(
                            TextSpan(children: [
                              const TextSpan(text: "Switch any time with "),
                              const WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Icon(Icons.apps_rounded,
                                    size: 16, color: MyTheme.grey_153),
                              ),
                              const TextSpan(text: " on each dashboard."),
                            ]),
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                                size: 13, color: MyTheme.medium_grey),
                          ),
                          const SizedBox(height: 4),
                          TextButton(
                            onPressed: _opening == null
                                ? () => ChSession.signOut(context)
                                : null,
                            style: TextButton.styleFrom(
                                foregroundColor: MyTheme.dark_grey),
                            child: const Text("Sign out"),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}

class _ChooserHeaderDelegate extends SliverPersistentHeaderDelegate {
  static const double _titleBlockHeight = 124.0;

  final double topInset;
  final String name;
  final SellerService? walletService;
  final Future<ServiceStatus?>? walletStatus;
  final bool walletBusy;
  final bool walletDisabled;
  final VoidCallback? onWalletTap;
  final VoidCallback onLogout;

  const _ChooserHeaderDelegate({
    required this.topInset,
    required this.name,
    required this.walletService,
    required this.walletStatus,
    required this.walletBusy,
    required this.walletDisabled,
    required this.onWalletTap,
    required this.onLogout,
  });

  bool get _hasWallet => walletService != null && onWalletTap != null;

  @override
  double get minExtent => topInset + (_hasWallet ? 174.0 : 80.0);

  @override
  double get maxExtent => minExtent + _titleBlockHeight;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final range = maxExtent - minExtent;
    final progress =
        range > 0 ? (shrinkOffset / range).clamp(0.0, 1.0) : 0.0;
    final titleOpacity = (1.0 - progress * 1.35).clamp(0.0, 1.0);
    final currentTitleHeight = _titleBlockHeight * (1.0 - progress);

    return Container(
      decoration: BoxDecoration(
        color: MyTheme.navy,
        boxShadow: progress > 0.05
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16 * progress),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      padding: EdgeInsets.fromLTRB(20, topInset + 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 48,
              height: 48,
              padding: const EdgeInsets.all(7),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Image.asset("assets/logo/app_logo_small.png",
                  fit: BoxFit.contain, semanticLabel: "Dokan"),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(name.isEmpty ? "Welcome back" : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                      size: 16, weight: FontWeight.w600, color: Colors.white)),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: walletDisabled ? null : onLogout,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 34),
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
          ]),
          ClipRect(
            child: SizedBox(
              height: currentTitleHeight,
              width: double.infinity,
              child: OverflowBox(
                alignment: Alignment.topLeft,
                minHeight: 0,
                maxHeight: _titleBlockHeight,
                child: Opacity(
                  opacity: titleOpacity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 18),
                      Text("Which business are you running now?",
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.display(
                              size: 25, color: Colors.white, height: 1.15)),
                      const SizedBox(height: 6),
                      Text(
                          "Each one has its own dashboard, orders and money.",
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                              size: 13.5,
                              color: Colors.white.withValues(alpha: 0.72))),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_hasWallet) ...[
            const SizedBox(height: 14),
            _HeaderWalletCard(
              status: walletStatus,
              busy: walletBusy,
              disabled: walletDisabled,
              onTap: onWalletTap!,
            ),
          ],
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _ChooserHeaderDelegate oldDelegate) {
    return topInset != oldDelegate.topInset ||
        name != oldDelegate.name ||
        walletService?.id != oldDelegate.walletService?.id ||
        walletStatus != oldDelegate.walletStatus ||
        walletBusy != oldDelegate.walletBusy ||
        walletDisabled != oldDelegate.walletDisabled;
  }
}

class _HeaderWalletCard extends StatelessWidget {
  final Future<ServiceStatus?>? status;
  final bool busy;
  final bool disabled;
  final VoidCallback onTap;

  const _HeaderWalletCard({
    required this.status,
    required this.busy,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.20)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: disabled ? null : onTap,
        splashColor: Colors.white.withValues(alpha: 0.14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Master Wallet",
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FutureBuilder<ServiceStatus?>(
                      future: status,
                      builder: (_, snap) {
                        final loading =
                            snap.connectionState != ConnectionState.done;
                        final raw = snap.data?.text ?? "View balance";
                        final balanceText = raw.replaceFirst("Balance: ", "");
                        return Text(
                          loading ? "Loading..." : balanceText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              if (busy)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white,
                  size: 24,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final SellerService service;
  final Future<ServiceStatus?>? status;
  final bool busy;
  final bool disabled;
  final VoidCallback onTap;

  const _ServiceCard({
    required this.service,
    required this.status,
    required this.busy,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = service;
    return Semantics(
      button: true,
      label: "Open ${s.title} dashboard",
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MyTheme.radius_card),
            side: const BorderSide(color: MyTheme.hairline)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled ? null : onTap,
          splashColor: s.tint,
          highlightColor: s.tint.withValues(alpha: 0.5),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 6, color: s.accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 16, 12, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                              color: s.tint,
                              borderRadius: BorderRadius.circular(
                                  MyTheme.radius_control)),
                          child: Icon(s.icon, color: s.accent, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.title,
                                  style: AppTheme.display(
                                      size: 20, color: MyTheme.ink)),
                              const SizedBox(height: 2),
                              Text(s.subtitle,
                                  style: AppTheme.body(
                                      size: 13,
                                      color: MyTheme.dark_grey,
                                      height: 1.35)),
                              _statusLine(),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: busy
                              ? SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: s.accent))
                              : const Icon(Icons.chevron_right_rounded,
                                  color: MyTheme.grey_153),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusLine() {
    if (status == null) return const SizedBox.shrink();
    return FutureBuilder<ServiceStatus?>(
      future: status,
      builder: (context, snap) {
        final st = snap.data;
        final loading = snap.connectionState != ConnectionState.done;
        if (!loading && st == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: loading ? MyTheme.hairline : st!.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: loading
                  ? Container(
                      width: 120,
                      height: 10,
                      decoration: BoxDecoration(
                          color: MyTheme.shimmer_base,
                          borderRadius: BorderRadius.circular(4)),
                    )
                  : Text(st!.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: st.color)),
            ),
          ]),
        );
      },
    );
  }
}
