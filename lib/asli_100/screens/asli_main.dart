import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_home.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_orders.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_products.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_profile_screen.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Main shell for Asli 100% Seller matching Stitch 4-tab layout.
class AsliMain extends StatefulWidget {
  final int initialTab;

  const AsliMain({super.key, this.initialTab = 0});

  static _AsliMainState? _activeState;
  static ModalRoute<dynamic>? _activeRoute;

  /// Switches tab cleanly from pushed child screens (preserving `AsliMain`).
  static void switchToTab(BuildContext context, int index) {
    final target = index.clamp(0, 3);
    if (_activeState != null &&
        _activeState!.mounted &&
        _activeRoute != null) {
      _activeState!._setTab(target);
      Navigator.of(context).popUntil((route) => route == _activeRoute);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => AsliMain(initialTab: target)),
    );
  }

  @override
  State<AsliMain> createState() => _AsliMainState();
}

class _AsliMainState extends State<AsliMain> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialTab.clamp(0, 3);
    AsliMain._activeState = this;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AsliMain._activeRoute = ModalRoute.of(context);
  }

  @override
  void dispose() {
    if (AsliMain._activeState == this) {
      AsliMain._activeState = null;
      AsliMain._activeRoute = null;
    }
    super.dispose();
  }

  void _setTab(int i) {
    if (mounted) setState(() => _index = i.clamp(0, 3));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AsliHome(onSwitchTab: _setTab),
      const AsliProductsScreen(showBack: false, showBottomNav: false),
      const AsliOrdersScreen(showBack: false, showBottomNav: false),
      const AsliProfileScreen(showBack: false, showBottomNav: false),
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
        backgroundColor: AsliStitch.surfaceContainer,
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: AsliBottomNav(
          currentIndex: _index,
          onSelectTab: _setTab,
        ),
      ),
    );
  }
}
