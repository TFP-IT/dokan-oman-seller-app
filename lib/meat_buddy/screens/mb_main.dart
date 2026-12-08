import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_farm.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_groups.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_home.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_offers.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_orders.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// The vendor dashboard: Home, Animals, Groups, Orders, Farm.
/// Styled to match Hal Al Mushkila (`HmMain`).
class MbMain extends StatefulWidget {
  const MbMain({super.key});

  @override
  State<MbMain> createState() => _MbMainState();
}

class _MbMainState extends State<MbMain> {
  int _index = 0;

  void _setTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _index == 0 ? ServiceChooser.open(context) : _setTab(0);
      },
      child: Scaffold(
        backgroundColor: MyTheme.paper,
        body: IndexedStack(index: _index, children: [
          MbHomeScreen(onSwitchTab: _setTab),
          const MbOffersScreen(),
          const MbGroupsScreen(),
          const MbOrdersScreen(),
          const MbFarmScreen(),
        ]),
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
              onDestinationSelected: _setTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.pets_outlined),
                  selectedIcon: Icon(Icons.pets_rounded),
                  label: 'Animals',
                ),
                NavigationDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups_rounded),
                  label: 'Groups',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: 'Orders',
                ),
                NavigationDestination(
                  icon: Icon(Icons.storefront_outlined),
                  selectedIcon: Icon(Icons.storefront_rounded),
                  label: 'Farm',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
