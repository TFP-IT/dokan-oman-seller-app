import 'dart:io';
import 'dart:ui' as ui;

import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_demo.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_application_screen.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_group_chat.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_groups.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_main.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_offer_form.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_order_detail.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Set MB_SHOTS to a folder to save a picture of every screen.
final String? shots = Platform.environment["MB_SHOTS"];

Future<void> open(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(360, 760);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
      child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: "AnekBangla"),
          home: screen)));
  await t.pumpAndSettle();
}

Future<void> shot(WidgetTester t, String name) async {
  if (shots == null) return;
  final b = t.firstRenderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first);
  await t.runAsync(() async {
    final image = await b.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    await File("$shots/$name.png").writeAsBytes(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    final font = FontLoader("AnekBangla")
      ..addFont(rootBundle.load("assets/fonts/AnekBangla.ttf"));
    final icons = FontLoader("MaterialIcons")
      ..addFont(rootBundle.load("fonts/MaterialIcons-Regular.otf"));
    await font.load();
    await icons.load();
  });

  setUp(() => MbApi.client = mbDemoClient());

  test("an unknown route sent as HTTP 200 is a 404", () async {
    MbApi.client = MockClient((_) async => http.Response(
        '{"data":[],"success":false,"status":404,"message":"Invalid Route"}',
        200));
    await expectLater(MbRepository.dashboard(),
        throwsA(isA<MbApiException>().having((e) => e.status, "status", 404)));
  });

  test("the idempotency key is kept only while the outcome is unknown",
      () async {
    final keys = <String>[];
    final i = MbIdempotency();
    Future<void> attempt(int? status) async {
      try {
        await i.run("a", (key) async {
          keys.add(key);
          if (status != null) throw MbApiException(status, "");
        });
      } on MbApiException catch (_) {}
    }

    await attempt(0); // timeout
    await attempt(422); // same key, refused
    await attempt(null); // new key
    expect(keys[1], keys[0]);
    expect(keys[2], isNot(keys[1]));
  });

  test("saving an animal sends the documented fields including optional details and video",
      () async {
    late http.Request sent;
    MbApi.client = MockClient((r) async {
      sent = r;
      return http.Response('{"success":true,"data":{}}', 200);
    });
    await MbRepository.saveOffer(
        id: 3,
        fields: {
          "price_omr": "490",
          "deal_price": "490",
          "floor_price": "490",
          "breed": "Dhofari",
          "age_months": "24",
          "gender": "female",
          "feeding_type": "Grass-fed",
          "health_status": "Vet checked",
        },
        newPhotos: ["assets/logo/app_logo.png"],
        removedPhotos: ["https://x/a.jpg"],
        newVideo: "assets/logo/app_logo.png",
        removeVideo: true,
        key: "k");
    expect(sent.url.path, endsWith("/api/v2/seller/meat-buddy/offers/3"));
    expect(sent.headers["Idempotency-Key"], "k");
    final body = String.fromCharCodes(sent.bodyBytes);
    for (final name in [
      "price_omr",
      "deal_price",
      "floor_price",
      "breed",
      "age_months",
      "gender",
      "feeding_type",
      "health_status",
      "photos[0]",
      "remove_photos[0]",
      "video",
      "remove_video",
    ]) {
      expect(body, contains('name="$name"'));
    }
  });

  test("group vote-first getters and chat message parsing work", () async {
    final live = (await MbRepository.groups("live", 1)).items;
    final chosen = live.firstWhere((g) => g.id == 2);
    expect(chosen.isChosen, isTrue);
    expect(chosen.isBargaining, isTrue);
    expect(chosen.mustAnswer, isTrue);
    expect(chosen.canChat, isTrue);
    expect(chosen.finalOffer, 450);

    final voting = live.firstWhere((g) => g.id == 1);
    expect(voting.isChosen, isFalse);
    expect(voting.canChat, isFalse);

    final msgs = await MbRepository.groupMessages(2);
    expect(msgs.length, 4);
    expect(msgs.first.type, "winner");
    expect(msgs.last.type, "final_offer");
    expect(msgs.last.amount, 450);
  });

  testWidgets("every tab shows its data", (t) async {
    await open(t, const MbMain());
    expect(find.text("Nizwa Livestock"), findsWidgets);
    expect(find.text("Groups talking to you"), findsOneWidget);
    await shot(t, "1_home");
    for (final (tab, text) in [
      ("Animals", "Mountain Goat"),
      ("Groups", "Office lunch group"),
      ("Orders", "New order"),
      ("Farm", "Paid out to you"),
    ]) {
      await t.tap(find.descendant(
          of: find.byType(NavigationBar), matching: find.text(tab)));
      await t.pumpAndSettle();
      expect(find.text(text), findsWidgets);
      await shot(t, "2_$tab");
    }
  });

  testWidgets("group detail shows Open chat for a chosen group", (t) async {
    await open(t, const MbGroupDetailScreen(groupId: 2));
    expect(find.text("Open chat"), findsOneWidget);
    expect(find.text("Answer the final offer"), findsOneWidget);
    await shot(t, "3_group");
  });

  testWidgets("group chat sends messages and accepts a final offer", (t) async {
    await open(t, const MbGroupChatScreen(groupId: 2));
    expect(find.text("Final offer: 450 OMR"), findsWidgets);
    expect(find.text("Accept"), findsOneWidget);
    expect(find.text("Decline"), findsOneWidget);
    await t.enterText(find.byType(TextField), "Ready for tomorrow");
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pumpAndSettle();
    expect(find.text("Ready for tomorrow"), findsOneWidget);

    await t.tap(find.text("Accept"));
    await t.pumpAndSettle();
    await t.tap(find.text("Accept").last);
    await t.pumpAndSettle();
    final updated = await MbRepository.group(2);
    expect(updated.status, "paying");
    expect(updated.result, "won");
    expect(updated.finalPrice, 450);
  });

  testWidgets("an order goes from new to delivered", (t) async {
    await open(t, const MbOrderDetailScreen(orderId: 88));
    await shot(t, "4_order");
    for (final (button, confirm) in [
      ("Confirm order", "OK"),
      ("Mark slaughtered", "OK"),
      ("Start delivery", null),
      ("Mark delivered", "Yes, delivered"),
    ]) {
      await t.tap(find.text(button));
      await t.pumpAndSettle();
      if (confirm != null) {
        await t.tap(find.text(confirm));
        await t.pumpAndSettle();
      }
    }
    final o = await MbRepository.order(88);
    expect(o.status, "delivered");
    expect(o.slaughterDate, isNotNull);
    expect(o.payout.status, "released");
  });

  testWidgets("cancelling needs a reason", (t) async {
    await open(t, const MbOrderDetailScreen(orderId: 88));
    await t.scrollUntilVisible(find.text("Cancel order"), 200,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text("Cancel order"));
    await t.pumpAndSettle();
    await t.tap(find.text("Cancel order").last);
    await t.pumpAndSettle();
    expect((await MbRepository.order(88)).status, "placed");
    await t.enterText(find.byType(TextField), "Animal is sick");
    await t.pump();
    await t.tap(find.text("Cancel order").last);
    await t.pumpAndSettle();
    expect((await MbRepository.order(88)).status, "cancelled");
  });

  testWidgets("the animal form shows single price and optional details",
      (t) async {
    final cow = (await MbRepository.offers("active", 1)).items.first;
    await open(t, MbOfferForm(existing: cow));
    await shot(t, "5_form_top");
    expect(find.text("Deal price (OMR)"), findsNothing);
    expect(find.text("Floor price (OMR)"), findsNothing);
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(find.text("Animal details (optional)"), findsOneWidget);
    expect(find.text("Video (optional)"), findsOneWidget);
    await shot(t, "6_form_details");
  });

  testWidgets("without the backend it says so", (t) async {
    MbApi.client = MockClient((_) async => http.Response(
        '{"data":[],"success":false,"status":404,"message":"Invalid Route"}',
        200));
    await open(t, const MbApplicationScreen());
    expect(find.text("Not available yet"), findsOneWidget);
    await shot(t, "7_gate");
  });
}
