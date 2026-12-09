import 'package:active_ecommerce_seller_app/al_murshid/am_models.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_earnings.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_home.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_profile.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_trips.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Main 4-tab shell for Al Murshid Driver matching Hal Al Mushkila (`HmMain`).
class AmMain extends StatefulWidget {
  final AmStatusResponse? initialStatus;
  final int initialTab;

  const AmMain({super.key, this.initialStatus, this.initialTab = 0});

  @override
  State<AmMain> createState() => _AmMainState();
}

class _AmMainState extends State<AmMain> {
  late int _index = widget.initialTab.clamp(0, 3);

  void _setTab(int i) {
    final next = i.clamp(0, 3);
    setState(() => _index = next);
    if (next == 1) {
      amTripsRefreshTick.value++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AmHomeScreen(
        onSwitchTab: _setTab,
        statusOptions: widget.initialStatus,
      ),
      const AmTripsScreen(showBack: false),
      const AmEarningsScreen(showBack: false),
      AmProfileScreen(
        showBack: false,
        statusOptions: widget.initialStatus,
      ),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (_index != 0) {
            _setTab(0);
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
              onDestinationSelected: _setTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view_rounded),
                  label: "Home",
                ),
                NavigationDestination(
                  icon: Icon(Icons.directions_car_outlined),
                  selectedIcon: Icon(Icons.directions_car_rounded),
                  label: "Trips",
                ),
                NavigationDestination(
                  icon: Icon(Icons.account_balance_wallet_outlined),
                  selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                  label: "Earnings",
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: "Profile",
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

