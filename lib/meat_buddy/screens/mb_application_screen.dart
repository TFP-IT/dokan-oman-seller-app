import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_session.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_main.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Shown until the admin approves this seller as a Meat Buddy vendor, and
/// when the check itself failed.
class MbApplicationScreen extends StatefulWidget {
  final MbApplication? initial;

  const MbApplicationScreen({super.key, this.initial});

  @override
  State<MbApplicationScreen> createState() => _MbApplicationScreenState();
}

class _MbApplicationScreenState extends State<MbApplicationScreen> {
  late MbApplication? _app = widget.initial;
  Object? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (_app == null) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final app = await MbRepository.application();
      if (!mounted) return;
      if (app.isApproved) {
        Navigator.pushAndRemoveUntil(context,
            MaterialPageRoute(builder: (_) => const MbMain()), (r) => false);
        return;
      }
      setState(() {
        _app = app;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  (String, String) get _text {
    final e = _error;
    if (e is MbApiException && e.status == 404) {
      return (
        "Not available yet",
        "Meat Buddy for vendors is not switched on yet. Please check again later."
      );
    }
    if (e != null) return ("Could not check your account", mbErrorText(e));
    final app = _app;
    if (app == null) return ("Checking your account", "");
    if (app.isPending) {
      return (
        "Application under review",
        "The Dokan team is checking your farm. You can add animals as soon as it is approved."
      );
    }
    if (app.isRejected) {
      return (
        "Application needs changes",
        app.adminNotes.isEmpty
            ? "Please contact the Dokan team to find out what to change."
            : app.adminNotes
      );
    }
    return (
      "Sell on Meat Buddy",
      "This account is not a Meat Buddy vendor yet. Ask the Dokan team to add your farm, then check again here."
    );
  }

  @override
  Widget build(BuildContext context) {
    final (title, text) = _text;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ServiceChooser.open(context);
      },
      child: Scaffold(
        backgroundColor: MbColors.surface,
        appBar: mbAppBar("Meat Buddy"),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            MbCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_app != null && _app!.farmName.isNotEmpty)
                    Text(_app!.farmName, style: mbMuted),
                  Text(title, style: mbText(20, weight: FontWeight.w700)),
                  if (text.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(text,
                        style:
                            mbText(15, color: MbColors.muted, height: 1.4)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            MbButton(label: "Check again", busy: _loading, onPressed: _load),
            TextButton(
                onPressed: () => ServiceChooser.open(context),
                child: const Text("Switch dashboard")),
            TextButton(
                onPressed: () => MbSession.signOut(context),
                child: const Text("Sign out")),
          ],
        ),
      ),
    );
  }
}
