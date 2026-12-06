import 'package:active_ecommerce_seller_app/meat_buddy/mb_theme.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_animals.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_home.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_orders.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_profile.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Main 4-tab shell for MeatBuddy Seller module.
class MbMain extends StatefulWidget {
  final int initialTab;

  const MbMain({super.key, this.initialTab = 0});

  @override
  State<MbMain> createState() => _MbMainState();
}

class _MbMainState extends State<MbMain> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialTab.clamp(0, 3);
  }

  void _setTab(int i) {
    if (mounted) setState(() => _index = i.clamp(0, 3));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      MbHomeScreen(onSwitchTab: _setTab),
      const MbAnimalsScreen(),
      const MbOrdersScreen(),
      const MbProfileScreen(),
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
        backgroundColor: MbColors.surface,
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: MbColors.card,
            border: Border(top: BorderSide(color: MbColors.border)),
          ),
          child: BottomNavigationBar(
            currentIndex: _index,
            onTap: _setTab,
            type: BottomNavigationBarType.fixed,
            backgroundColor: MbColors.card,
            elevation: 0,
            selectedItemColor: MbColors.primary,
            unselectedItemColor: MbColors.muted,
            selectedFontSize: 11.5,
            unselectedFontSize: 11.5,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard_rounded),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.pets_outlined),
                activeIcon: Icon(Icons.pets_rounded),
                label: 'Animals',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                activeIcon: Icon(Icons.receipt_long_rounded),
                label: 'Orders',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.storefront_outlined),
                activeIcon: Icon(Icons.storefront_rounded),
                label: 'Farm',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

