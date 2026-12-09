import 'package:active_ecommerce_seller_app/al_murshid/am_models.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_repository.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_session.dart';
import 'package:active_ecommerce_seller_app/al_murshid/am_ui.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_join_form.dart';
import 'package:active_ecommerce_seller_app/al_murshid/screens/am_main.dart';
import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:active_ecommerce_seller_app/screens/service_chooser.dart';
import 'package:flutter/material.dart';

/// Account gate screen handling `not_applied`, `pending`, `rejected`, and errors.
class AmStatusScreen extends StatefulWidget {
  final AmStatusResponse? initial;
  final Object? initialError;

  const AmStatusScreen({super.key, this.initial, this.initialError});

  @override
  State<AmStatusScreen> createState() => _AmStatusScreenState();
}

class _AmStatusScreenState extends State<AmStatusScreen> {
  AmStatusResponse? _status;
  Object? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _status = widget.initial;
    _error = widget.initialError;
    if (_status == null && _error == null) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final st = await AmRepository.status();
      if (!mounted) return;
      if (st.isActive || st.isSuspended) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => AmMain(initialStatus: st)),
        );
        return;
      }
      setState(() {
        _status = st;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _openJoin(AmStatusResponse st) async {
    final submitted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AmJoinFormScreen(status: st)),
    );
    if (submitted == true) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyTheme.paper,
      appBar: amAppBar(
        "Al Murshid Driver",
        showBack: false,
        actions: [
          IconButton(
            tooltip: "Switch dashboard",
            onPressed: () => ServiceChooser.open(context),
            icon: const Icon(Icons.apps_rounded, color: Colors.white),
          ),
          IconButton(
            tooltip: "Sign out",
            onPressed: () => AmSession.signOut(context),
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: MyTheme.navy,
        onRefresh: _refresh,
        child: _loading && _status == null
            ? const Center(child: CircularProgressIndicator(color: MyTheme.navy))
            : _error != null && _status == null
                ? AmEmptyView(
                    text: amErrorText(_error!),
                    icon: Icons.error_outline_rounded,
                    onRetry: _refresh,
                  )
                : _buildContent(_status!),
      ),
    );
  }

  Widget _buildContent(AmStatusResponse st) {
    final (icon, color, bg, title, body) = st.isPending
        ? (
            Icons.hourglass_top_rounded,
            MyTheme.amber_ink,
            MyTheme.amber_soft,
            "Application under review",
            "Your Al Murshid driver application has been sent. Our team usually reviews applications within 2 working days."
          )
        : st.isRejected
            ? (
                Icons.cancel_outlined,
                MyTheme.red,
                const Color(0xFFFEE2E2),
                "Application needs changes",
                st.driver?.adminNote.isNotEmpty == true
                    ? st.driver!.adminNote
                    : "Your application was declined. Please update your details and apply again."
              )
            : (
                Icons.directions_car_rounded,
                MyTheme.navy,
                MyTheme.blue_tint,
                "Join Al Murshid as a Driver",
                "Set your own hourly or daily rates, manage your availability, and accept chauffeur trips directly from customers."
              );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
      children: [
        AmCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, size: 34, color: color),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  size: 19,
                  weight: FontWeight.w700,
                  color: MyTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  size: 14,
                  color: MyTheme.dark_grey,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              if (st.canApply && (st.isNotApplied || st.isRejected))
                AmButton(
                  label: st.isRejected ? "Update & Re-apply" : "Apply as a Driver",
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => _openJoin(st),
                )
              else
                AmButton(
                  label: "Check status",
                  icon: Icons.refresh_rounded,
                  busy: _loading,
                  onPressed: _refresh,
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => ServiceChooser.open(context),
          icon: const Icon(Icons.apps_rounded, size: 18),
          label: const Text("All services"),
          style: OutlinedButton.styleFrom(
            foregroundColor: MyTheme.navy,
            side: const BorderSide(color: MyTheme.hairline),
            backgroundColor: Colors.white,
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(MyTheme.radius_control),
            ),
          ),
        ),
      ],
    );
  }
}

