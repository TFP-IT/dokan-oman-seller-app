import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_home.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_orders.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_products.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_profile_screen.dart';
import 'package:active_ecommerce_seller_app/custom/customDateTimes.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Main shell for Asli 100% Seller: 4-tab navigation mirroring `HmMain`.
class AsliMain extends StatefulWidget {
  final int initialTab;

  const AsliMain({super.key, this.initialTab = 0});

  @override
  State<AsliMain> createState() => _AsliMainState();
}

class _AsliMainState extends State<AsliMain> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialTab.clamp(0, 3);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _DashboardTab(onSwitchTab: (i) => setState(() => _index = i)),
      const AsliProductsScreen(showBack: false),
      const AsliOrdersScreen(showBack: false),
      const AsliProfileScreen(showBack: false),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (_index != 0) {
            setState(() => _index = 0);
          } else {
            ServiceChooser.open(context);
          }
        }
      },
      child: Scaffold(
        backgroundColor: MyTheme.paper,
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: MyTheme.hairline)),
          ),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: Colors.white,
              elevation: 0,
              height: 64,
              indicatorColor: MyTheme.blue_tint,
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return AppTheme.body(
                  size: 11.5,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? MyTheme.navy : MyTheme.medium_grey,
                );
              }),
              iconTheme: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return IconThemeData(
                  size: 22,
                  color: selected ? MyTheme.navy : MyTheme.medium_grey,
                );
              }),
            ),
            child: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view_rounded),
                  label: "Home",
                ),
                NavigationDestination(
                  icon: Icon(Icons.eco_outlined),
                  selectedIcon: Icon(Icons.eco_rounded),
                  label: "Products",
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: "Orders",
                ),
                NavigationDestination(
                  icon: Icon(Icons.storefront_outlined),
                  selectedIcon: Icon(Icons.storefront_rounded),
                  label: "Farm",
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final ValueChanged<int> onSwitchTab;

  const _DashboardTab({required this.onSwitchTab});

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
          icon: const Icon(Icons.apps_rounded, color: Colors.white),
          onPressed: () => ServiceChooser.open(context),
        ),
        title: Text(
          "Asli 100%",
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(
            size: 18,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  CustomDateTime.getDayName,
                  style: dateStyle.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(CustomDateTime.getDate, style: dateStyle),
              ],
            ),
          ),
        ],
      ),
      body: AsliHome(onSwitchTab: onSwitchTab),
    );
  }
}

