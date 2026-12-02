import 'package:active_ecommerce_seller_app/asli_100/asli_models.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_repository.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_session.dart';
import 'package:active_ecommerce_seller_app/asli_100/asli_ui.dart';
import 'package:active_ecommerce_seller_app/asli_100/screens/asli_main.dart';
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
      backgroundColor: AsliStitch.surfaceContainer,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: InkWell(
              onTap: () => ServiceChooser.open(context),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AsliStitch.surfaceContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.apps_rounded,
                  color: AsliStitch.primary,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
        backgroundColor: AsliStitch.surface,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AsliStitch.borderSubtle),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Asli 100% Producer",
              style: AsliTextStyles.appBarTitle(compact: true),
            ),
            Text(
              "Producer Onboarding",
              style: AsliTextStyles.badge(
                weight: AsliFontWeight.semiBold,
                color: AsliStitch.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: () => AsliSession.signOut(context),
              child: Text(
                "Sign out",
                style: AsliTextStyles.subtitle(
                  weight: AsliFontWeight.bold,
                  color: AsliStitch.primary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: a == null
          ? (_error != null
              ? AsliErrorView(message: asliErrorText(_error!), onRetry: _load)
              : const Center(
                  child: CircularProgressIndicator(color: AsliStitch.primary),
                ))
          : RefreshIndicator(
              color: AsliStitch.primary,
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
                          style: AsliTextStyles.appBarTitle(),
                        ),
                        const SizedBox(height: 8),
                        if (a.isRejected)
                          const AsliPill(
                            "Not approved",
                            bg: Color(0xFFFEE2E2),
                            fg: AsliStitch.error,
                          )
                        else if (a.isPending)
                          const AsliPill(
                            "Under review",
                            bg: Color(0xFFFEF3C7),
                            fg: AsliStitch.secondary,
                          )
                        else
                          const AsliPill(
                            "Admin activation required",
                            bg: AsliStitch.accent,
                            fg: AsliStitch.primary,
                          ),
                        if (a.appliedAt != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            "Updated ${asliDateTime(a.appliedAt)}",
                            style: AsliTextStyles.badge(
                              weight: AsliFontWeight.medium,
                              color: AsliStitch.textMuted,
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
                        "Our team is reviewing your Asli 100% producer profile. You'll get access to add products and process videos once approved in the Admin Panel.",
                        style: AsliTextStyles.body(
                          weight: AsliFontWeight.medium,
                          color: AsliStitch.textSecondary,
                        ),
                      ),
                    )
                  else if (a.isRejected)
                    AsliCard(
                      color: const Color(0xFFFEF2F2),
                      borderColor: AsliStitch.error.withValues(alpha: 0.25),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Admin Notes",
                            style: AsliTextStyles.subtitle(
                              weight: AsliFontWeight.bold,
                              color: AsliStitch.error,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            a.adminNotes ??
                                "Your producer registration needs updates in the Admin Panel.",
                            style: AsliTextStyles.body(
                              weight: AsliFontWeight.medium,
                              color: AsliStitch.error,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    AsliCard(
                      child: Text(
                        "Asli 100% producer registration is managed from the Dokan Admin Panel. Once an administrator activates your farm account, pull down to refresh.",
                        style: AsliTextStyles.body(
                          weight: AsliFontWeight.medium,
                          color: AsliStitch.textSecondary,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  AsliButton(
                    label: "Refresh Status",
                    icon: Icons.refresh_rounded,
                    outlined: true,
                    onPressed: _load,
                  ),
                  const SizedBox(height: 10),
                  AsliButton(
                    label: "Switch Dashboard",
                    icon: Icons.apps_rounded,
                    onPressed: () => ServiceChooser.open(context),
                  ),
                ],
              ),
            ),
    );
  }
}
