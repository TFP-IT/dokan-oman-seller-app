import 'dart:async';

import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_ui.dart';
import 'package:active_ecommerce_seller_app/my_theme.dart';
import 'package:flutter/material.dart';

/// Group bargaining chat with Accept / Decline for the pilot's final offer.
class MbGroupChatScreen extends StatefulWidget {
  final int groupId;

  const MbGroupChatScreen({super.key, required this.groupId});

  @override
  State<MbGroupChatScreen> createState() => _MbGroupChatScreenState();
}

class _MbGroupChatScreenState extends State<MbGroupChatScreen> {
  final _scroll = ScrollController();
  final _input = TextEditingController();
  final _sendIdempotency = MbIdempotency();
  final _offerIdempotency = MbIdempotency();

  final List<MbChatMessage> _messages = [];
  final Set<int> _seenIds = {};

  MbGroup? _group;
  Object? _initialError;
  bool _loading = true;
  bool _sending = false;
  bool _answering = false;
  bool _kicked = false;
  String? _closedMessage;
  Timer? _timer;
  bool _polling = false;

  int get _lastId => _messages.isEmpty ? 0 : _messages.last.id;

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _initialError = null;
    });
    try {
      final results = await Future.wait([
        MbRepository.group(widget.groupId),
        MbRepository.groupMessages(widget.groupId, afterId: 0),
      ]);
      if (!mounted) return;
      final g = results[0] as MbGroup;
      final msgs = results[1] as List<MbChatMessage>;
      setState(() {
        _group = g;
        _mergeMessages(msgs);
        _loading = false;
      });
      _scrollToBottom();
    } on MbApiException catch (e) {
      if (!mounted) return;
      if (e.status == 403) {
        _stopForForbidden(e.message);
      } else {
        setState(() {
          _initialError = e;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initialError = e;
        _loading = false;
      });
    }
  }

  Future<void> _poll() async {
    if (_polling || _kicked || !mounted) return;
    _polling = true;
    try {
      final results = await Future.wait([
        MbRepository.group(widget.groupId),
        MbRepository.groupMessages(widget.groupId, afterId: _lastId),
      ]);
      if (!mounted) return;
      final g = results[0] as MbGroup;
      final msgs = results[1] as List<MbChatMessage>;
      final hadNew = _mergeMessages(msgs);
      setState(() {
        _group = g;
        if (!g.canChat) {
          _timer?.cancel();
        }
      });
      if (hadNew) _scrollToBottom();
    } on MbApiException catch (e) {
      if (!mounted) return;
      if (e.status == 403) {
        _stopForForbidden(e.message);
      }
      // Stay quiet on transient poll failures and keep what is on screen.
    } catch (_) {
      // Stay quiet on transient poll failures.
    } finally {
      _polling = false;
    }
  }

  void _stopForForbidden(String message) {
    _timer?.cancel();
    mbToast(message);
    setState(() {
      _kicked = true;
      _closedMessage = message;
      _loading = false;
    });
  }

  bool _mergeMessages(List<MbChatMessage> incoming) {
    var added = false;
    for (final m in incoming) {
      if (_seenIds.add(m.id)) {
        _messages.add(m);
        added = true;
      }
    }
    return added;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _sendIdempotency.run(
        "msg:${widget.groupId}:$text:${_messages.length}",
        (key) => MbRepository.sendGroupMessage(widget.groupId, text, key),
      );
      if (!mounted) return;
      _input.clear();
      await _poll();
      mbRefreshTick.value++;
    } on MbApiException catch (e) {
      if (!mounted) return;
      if (e.status == 403) {
        _stopForForbidden(e.message);
      } else {
        mbToast(e.message);
        await _poll();
      }
    } catch (e) {
      if (mounted) mbToast(mbErrorText(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _answerFinalOffer(double amount, bool accept) async {
    if (_answering) return;
    final money = mbMoney(amount);
    final ok = await mbConfirm(
      context,
      title: accept ? "Accept $money?" : "Decline $money?",
      text: accept
          ? "Sell for $money? The group can pay right away and you cannot change the price."
          : "Decline $money? The group may choose another vendor.",
      action: accept ? "Accept" : "Decline",
      danger: !accept,
    );
    if (!ok || !mounted) return;

    setState(() => _answering = true);
    try {
      await _offerIdempotency.run(
        "final:${widget.groupId}:$accept:$amount",
        (key) => MbRepository.answerFinalOffer(
            widget.groupId, amount, accept, key),
      );
      if (!mounted) return;
      mbToast(accept ? "Offer accepted." : "Offer declined.");
    } on MbApiException catch (e) {
      if (!mounted) return;
      if (e.status == 403) {
        _stopForForbidden(e.message);
      } else {
        mbToast(e.message);
      }
    } catch (e) {
      if (mounted) mbToast(mbErrorText(e));
    } finally {
      if (mounted) {
        await _poll();
        mbRefreshTick.value++;
        setState(() => _answering = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = _group;
    final canChat = g != null && g.canChat && !_kicked;
    final mustAnswer = g != null && g.mustAnswer && g.finalOffer != null && !_kicked;

    return Scaffold(
      backgroundColor: MbColors.surface,
      appBar: mbAppBar(g?.title.isNotEmpty == true ? g!.title : "Group chat"),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: MbColors.primary))
          : _initialError != null && g == null
              ? MbMessage(mbErrorText(_initialError!), onRetry: _loadInitial)
              : Column(
                  children: [
                    if (g != null) _headerStrip(g),
                    Expanded(
                      child: _messages.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  "No messages yet. Say hello to the group leader.",
                                  textAlign: TextAlign.center,
                                  style: mbMuted,
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: _scroll,
                              padding:
                                  const EdgeInsets.fromLTRB(16, 14, 16, 16),
                              itemCount: _messages.length,
                              itemBuilder: (_, i) =>
                                  _MessageBubble(_messages[i]),
                            ),
                    ),
                    if (mustAnswer) _finalOfferBar(g.finalOffer!),
                    if (canChat)
                      _inputBar()
                    else
                      _closedBar(
                          _closedMessage ?? "You are no longer in this group."),
                  ],
                ),
    );
  }

  Widget _headerStrip(MbGroup g) {
    final price = g.finalPrice ?? g.myPrice;
    final left = mbTimeLeft(g.deadline);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: MyTheme.navy,
      ),
      child: Row(
        children: [
          MbPhoto(g.offer.photoUrl, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${g.offer.title} · your price ${mbMoney(price)}",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    size: 13.5,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                if (left.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded,
                          size: 13, color: Colors.white.withValues(alpha: 0.75)),
                      const SizedBox(width: 4),
                      Text(
                        left,
                        style: AppTheme.body(
                          size: 12,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _finalOfferBar(double amount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: MyTheme.amber_soft,
        border: Border(
          top: BorderSide(color: MyTheme.amber),
          bottom: BorderSide(color: MyTheme.hairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.gavel_rounded,
                  size: 18, color: MyTheme.amber_ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Final offer: ${mbMoney(amount)}",
                  style: AppTheme.body(
                    size: 16,
                    weight: FontWeight.w700,
                    color: MyTheme.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _answering
                      ? null
                      : () => _answerFinalOffer(amount, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MbColors.error,
                    side: const BorderSide(color: MbColors.error),
                    backgroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    "Decline",
                    style: mbText(15,
                        weight: FontWeight.w700, color: MbColors.error),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _answering
                      ? null
                      : () => _answerFinalOffer(amount, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MbColors.success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _answering
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          "Accept",
                          style: mbText(15,
                              weight: FontWeight.w700, color: Colors.white),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: MyTheme.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                maxLength: 500,
                maxLines: 3,
                minLines: 1,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: mbText(15),
                decoration: InputDecoration(
                  hintText: "Write a message…",
                  hintStyle: mbMuted,
                  counterText: "",
                  filled: true,
                  fillColor: MbColors.surface,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: MyTheme.hairline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: MyTheme.hairline),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: MyTheme.navy),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 44,
              height: 44,
              child: ElevatedButton(
                onPressed: _sending ? null : _send,
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.navy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: EdgeInsets.zero,
                  shape: const CircleBorder(),
                ),
                child: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _closedBar(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: MbColors.surfaceLow,
        border: Border(top: BorderSide(color: MyTheme.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: mbText(13.5, weight: FontWeight.w600, color: MbColors.muted),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final MbChatMessage m;

  const _MessageBubble(this.m);

  @override
  Widget build(BuildContext context) {
    final time = mbTime(m.createdAt);

    // Centred note: winner, system, or unknown types
    if (m.type == "winner" ||
        m.type == "system" ||
        !const ["text", "vendor", "offer", "final_offer", "deal"]
            .contains(m.type)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: m.type == "winner"
                  ? MyTheme.blue_tint
                  : MbColors.surfaceLow,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              m.text,
              textAlign: TextAlign.center,
              style: mbText(
                12.5,
                weight: m.type == "winner" ? FontWeight.w600 : FontWeight.w500,
                color: m.type == "winner" ? MyTheme.navy : MbColors.muted,
              ),
            ),
          ),
        ),
      );
    }

    // Green deal card
    if (m.type == "deal") {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: MbColors.successTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: MbColors.success.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: MbColors.success, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.amount != null
                          ? "Deal agreed · ${mbMoney(m.amount)}"
                          : "Deal agreed",
                      style: mbText(15,
                          weight: FontWeight.w700, color: MbColors.success),
                    ),
                    if (m.text.isNotEmpty)
                      Text(
                        m.text,
                        style: mbText(13, color: MbColors.ink),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Right bubble: vendor (isMe)
    if (m.type == "vendor" || m.isMe) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              decoration: const BoxDecoration(
                color: MyTheme.navy,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    m.text,
                    style: mbText(14.5, color: Colors.white, height: 1.35),
                  ),
                  if (time.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      time,
                      style: mbText(11,
                          color: Colors.white.withValues(alpha: 0.65)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Highlighted left bubble: offer / final_offer
    if (m.type == "offer" || m.type == "final_offer") {
      final isFinal = m.type == "final_offer";
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (m.name.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 3),
                    child: Text(m.name,
                        style: mbText(12,
                            weight: FontWeight.w600, color: MbColors.muted)),
                  ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isFinal ? MyTheme.amber_soft : MyTheme.blue_tint,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                    border: Border.all(
                      color: isFinal
                          ? MyTheme.amber
                          : MyTheme.navy.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isFinal ? "Final offer" : "Offer",
                        style: mbText(
                          12,
                          weight: FontWeight.w700,
                          color: isFinal ? MyTheme.amber_ink : MyTheme.navy,
                        ),
                      ),
                      if (m.amount != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          mbMoney(m.amount),
                          style: AppTheme.figure(26, color: MyTheme.navy),
                        ),
                      ],
                      if (m.text.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(m.text,
                            style: mbText(13.5,
                                color: MbColors.ink, height: 1.35)),
                      ],
                      if (time.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(time, style: mbText(11, color: MbColors.muted)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Standard left bubble: text
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (m.name.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 3),
                  child: Text(m.name,
                      style: mbText(12,
                          weight: FontWeight.w600, color: MbColors.muted)),
                ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  border: Border.all(color: MyTheme.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.text,
                        style:
                            mbText(14.5, color: MbColors.ink, height: 1.35)),
                    if (time.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(time, style: mbText(11, color: MbColors.muted)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

