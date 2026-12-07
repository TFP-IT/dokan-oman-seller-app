import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_farm.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_groups.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_home.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_offers.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_orders.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// The vendor dashboard: Home, Animals, Groups, Orders, Farm.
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
    BottomNavigationBarItem item(IconData icon, IconData active, String label) =>
        BottomNavigationBarItem(
            icon: Icon(icon), activeIcon: Icon(active), label: label);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _index == 0 ? ServiceChooser.open(context) : _setTab(0);
      },
      child: Scaffold(
        backgroundColor: MbColors.surface,
        body: IndexedStack(index: _index, children: [
          MbHomeScreen(onSwitchTab: _setTab),
          const MbOffersScreen(),
          const MbGroupsScreen(),
          const MbOrdersScreen(),
          const MbFarmScreen(),
        ]),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: MbColors.border))),
          child: BottomNavigationBar(
            currentIndex: _index,
            onTap: _setTab,
            type: BottomNavigationBarType.fixed,
            backgroundColor: MbColors.card,
            elevation: 0,
            selectedItemColor: MbColors.primary,
            unselectedItemColor: MbColors.muted,
            selectedLabelStyle: mbText(12, weight: FontWeight.w700),
            unselectedLabelStyle: mbText(12),
            items: [
              item(Icons.dashboard_outlined, Icons.dashboard_rounded, 'Home'),
              item(Icons.pets_outlined, Icons.pets_rounded, 'Animals'),
              item(Icons.groups_outlined, Icons.groups_rounded, 'Groups'),
              item(Icons.receipt_long_outlined, Icons.receipt_long_rounded,
                  'Orders'),
              item(Icons.storefront_outlined, Icons.storefront_rounded, 'Farm'),
            ],
          ),
        ),
      ),
    );
  }
}
