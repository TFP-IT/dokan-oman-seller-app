import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_session.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_main.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Read-only status gate when producer account is not yet activated in Admin Panel
/// (`HmApplicationStatus` / `ChApplicationStatus` pattern — registration happens in Admin Panel).
class AsliApplicationScreen extends StatefulWidget {
  final AsliApplication? initial;

  const AsliApplicationScreen({super.key, this.initial});

  @override
  State<AsliApplicationScreen> createState() => _AsliApplicationScreenState();
}

class _AsliApplicationScreenState extends State<AsliApplicationScreen> {
  final _repo = AsliRepository();
  AsliApplication? _app;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _app = widget.initial;
    _load();
  }

  Future<void> _load() async {
    try {
      final a = await _repo.application(signOutOnAuthError: false);
      if (!mounted) return;
      if (a.isApproved) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const AsliMain()),
          (r) => false,
        );
        return;
      }
      if (a.isNotApplied) {
        try {
          await _repo.profile(signOutOnAuthError: false);
          if (!mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const AsliMain()),
            (r) => false,
          );
          return;
        } catch (_) {}
      }
      setState(() {
        _app = a;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = _app;
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: "Switch dashboard",
          icon: const Icon(Icons.apps_rounded, color: MyTheme.ink),
          onPressed: () => ServiceChooser.open(context),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          "Asli 100% Producer",
          style: AppTheme.body(
            size: 18,
            weight: FontWeight.w600,
            color: MyTheme.ink,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => AsliSession.signOut(context),
            child: const Text("Sign out"),
          ),
        ],
      ),
      body: a == null
          ? (_error != null
              ? AsliErrorView(message: asliErrorText(_error!), onRetry: _load)
              : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              color: MyTheme.navy,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AsliCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.farmName.isNotEmpty
                              ? a.farmName
                              : "Asli 100% Producer",
                          style: AppTheme.display(size: 20),
                        ),
                        const SizedBox(height: 8),
                        if (a.isRejected)
                          const AsliPill(
                            "Not approved",
                            bg: Color(0xFFFBE7E4),
                            fg: MyTheme.red,
                          )
                        else if (a.isPending)
                          const AsliPill(
                            "Under review",
                            bg: MyTheme.amber_soft,
                            fg: MyTheme.amber_ink,
                          )
                        else
                          const AsliPill(
                            "Admin activation required",
                            bg: MyTheme.blue_tint,
                            fg: MyTheme.navy,
                          ),
                        if (a.appliedAt != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            "Updated ${asliDateTime(a.appliedAt)}",
                            style: AppTheme.body(
                              size: 12,
                              color: MyTheme.medium_grey,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (a.isPending)
                    AsliCard(
                      child: Text(
                        "Our team is reviewing your Asli 100% producer profile. You'll get access to add organic batches and process videos once approved in the Admin Panel.",
                        style: AppTheme.body(size: 14),
                      ),
                    )
                  else if (a.isRejected)
                    AsliCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Admin Notes",
                            style: AppTheme.body(
                              size: 13,
                              weight: FontWeight.w600,
                              color: MyTheme.medium_grey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            a.adminNotes ??
                                "Your producer registration needs updates in the Admin Panel.",
                            style: AppTheme.body(size: 14, color: MyTheme.red),
                          ),
                        ],
                      ),
                    )
                  else
                    AsliCard(
                      child: Text(
                        "Asli 100% producer registration is managed from the Dokan Admin Panel. Once an administrator activates your farm account, pull down to refresh.",
                        style: AppTheme.body(size: 14),
                      ),
                    ),
                  const SizedBox(height: 16),
                  AsliButton(
                    label: "Refresh Status",
                    outlined: true,
                    onPressed: _load,
                  ),
                  const SizedBox(height: 10),
                  AsliButton(
                    label: "Switch Dashboard",
                    onPressed: () => ServiceChooser.open(context),
                  ),
                ],
              ),
            ),
    );
  }
}
