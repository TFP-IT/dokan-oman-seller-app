import 'dart:io';
import 'dart:ui' as ui;

import 'package:active_ecommerce_seller_app/meat_buddy/mb_api.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_demo.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_application_screen.dart';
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

  test("answers offers like the backend's worked example", () {
    var current = 490.0;
    final replies = <String>[];
    final prices = <double>[];
    for (final offer in [400.0, 440.0, 455.0]) {
      final a = mbAnswerOffer(
          offer: offer, current: current, deal: 465, floor: 440);
      current = a.price;
      replies.add(a.reply);
      prices.add(a.price);
    }
    expect(replies, ["too_low", "counter", "counter"]);
    expect(prices, [478, 459, 457]);
    expect(mbAnswerOffer(offer: 470, current: 490, deal: 465, floor: 440),
        (reply: "accepted", price: 470.0));
  });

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

  test("saving an animal sends the documented fields", () async {
    late http.Request sent;
    MbApi.client = MockClient((r) async {
      sent = r;
      return http.Response('{"success":true,"data":{}}', 200);
    });
    await MbRepository.saveOffer(
        id: 3,
        fields: {"deal_price": "465"},
        newPhotos: ["assets/logo/app_logo.png"],
        removedPhotos: ["https://x/a.jpg"],
        key: "k");
    expect(sent.url.path, endsWith("/api/v2/seller/meat-buddy/offers/3"));
    expect(sent.headers["Idempotency-Key"], "k");
    final body = String.fromCharCodes(sent.bodyBytes);
    for (final name in ["deal_price", "photos[0]", "remove_photos[0]"]) {
      expect(body, contains('name="$name"'));
    }
  });

  testWidgets("every tab shows its data", (t) async {
    await open(t, const MbMain());
    expect(find.text("Nizwa Livestock"), findsWidgets);
    await shot(t, "1_home");
    for (final (tab, text) in [
      ("Animals", "Mountain Goat"),
      ("Groups", "Office lunch group"),
      ("Orders", "New order"),
      ("Farm", "Paid out to you"),
    ]) {
      await t.tap(find.descendant(
          of: find.byType(BottomNavigationBar), matching: find.text(tab)));
      await t.pumpAndSettle();
      expect(find.text(text), findsWidgets);
      await shot(t, "2_$tab");
    }
  });

  testWidgets("group detail shows the rounds", (t) async {
    await open(t, const MbGroupDetailScreen(groupId: 1));
    expect(find.text("Too low, you answered 478 OMR"), findsOneWidget);
    await shot(t, "3_group");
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

  testWidgets("the animal form shows what the prices will do", (t) async {
    final cow = (await MbRepository.offers("active", 1)).items.first;
    await open(t, MbOfferForm(existing: cow));
    await shot(t, "5_form_top");
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(find.text("You accept"), findsOneWidget);
    await shot(t, "6_form_prices");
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
