import 'package:active_ecommerce_seller_app/cook_habibi/ch_session.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/screens/ch_order_chat.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/screens/ch_order_detail.dart';
import 'package:active_ecommerce_seller_app/cook_habibi/screens/ch_orders.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/hm_session.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_session.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_repository.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_farm.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_groups.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/screens/mb_order_detail.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/screens/hm_booking_detail.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/screens/hm_bookings.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/screens/hm_chat.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/screens/hm_earnings.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/screens/hm_instant_requests_sheet.dart';
import 'package:active_ecommerce_seller_app/hal_al_muskila/screens/hm_job_board.dart';
import 'package:active_ecommerce_seller_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_seller_app/repositories/push_notification_repository.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:one_context/one_context.dart';
import 'package:toast/toast.dart';

import '../custom/toast_component.dart';
import '../screens/login.dart';
import '../screens/order_details.dart';

final FirebaseMessaging _fcm = FirebaseMessaging.instance;

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  '0', // id
  'High Importance Notifications', // title
  importance: Importance.max,
);

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

class PushNotificationService {
  Future initialise() async {
    await _fcm.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    String? fcmToken = await _fcm.getToken();

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // print("--fcm token--");
    // print(fcmToken);
    if (is_logged_in.$ == true && fcmToken != null) {
      // update device token (old endpoint + Cook Habibi & Hal Al Mushkila devices)
      PushNotificationRepository()
          .getDeviceTokenUpdateResponse(fcmToken)
          .catchError((_) {});
      ChSession.registerPush();
      HmSession.registerPush();
      MbSession.registerPush();
    }

    FirebaseMessaging.onMessage.listen((event) {
      //print("onLaunch: " + event.toString());
      if (_isCookOrder(event.data)) {
        // pushes are best-effort: refresh any open order screen
        chOrdersRefreshTick.value++;
      } else if (_isCookChat(event.data)) {
        // refresh the chat if it is open (the push never carries the text)
        _bumpChat(event.data);
      } else if (_isHmBooking(event.data) || _isHmEscrow(event.data)) {
        hmBookingsRefreshTick.value++;
      } else if (_isHmChat(event.data)) {
        _bumpHmChat(event.data);
      } else if (_isMeatBuddy(event.data)) {
        mbRefreshTick.value++;
      }
      _showMessage(event);
      //(Map<String, dynamic> message) async => _showMessage(message);

      RemoteNotification? notification = event.notification;
      AndroidNotification? android = event.notification?.android;
      FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
          FlutterLocalNotificationsPlugin();
      var initializationSettingsAndroid = AndroidInitializationSettings(
          '@mipmap/ic_launcher'); // <- default icon name is @mipmap/ic_launcher

      var initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);

      flutterLocalNotificationsPlugin.initialize(initializationSettings);

      if (notification != null && android != null) {
        flutterLocalNotificationsPlugin.show(
            notification.hashCode,
            notification.title,
            notification.body,
            NotificationDetails(
              android: AndroidNotificationDetails(
                channel.id,
                channel.name,
                icon: android.smallIcon,
                // other properties...
              ),
            ));
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _serialiseAndNavigate({"data": message.data});
    });

    // app opened from a push while it was closed
    final initial = await _fcm.getInitialMessage();
    if (initial != null) {
      Future.delayed(const Duration(seconds: 2),
          () => _serialiseAndNavigate({"data": initial.data}));
    }
  }

  static bool _isCookOrder(Map<String, dynamic> data) =>
      data['type'] == 'cook_habibi_order' && data['order_id'] != null;

  static bool _isCookChat(Map<String, dynamic> data) =>
      data['type'] == 'cook_habibi_chat' && data['order_id'] != null;

  static void _bumpChat(Map<String, dynamic> data) {
    final id = int.tryParse(data['order_id'].toString());
    if (id == null) return;
    // reset first so the same order fires the listener again
    chChatPushOrderId.value = null;
    chChatPushOrderId.value = id;
  }

  static void _openCookChat(Map<String, dynamic> data) {
    final id = int.tryParse(data['order_id'].toString());
    if (id == null) return;
    _bumpChat(data);
    OneContext().push(MaterialPageRoute(builder: (_) {
      return ChOrderChat(orderId: id);
    }));
  }

  static void _openCookOrder(Map<String, dynamic> data) {
    final id = int.tryParse(data['order_id'].toString());
    if (id == null) return;
    chOrdersRefreshTick.value++;
    OneContext().push(MaterialPageRoute(builder: (_) {
      return ChOrderDetail(orderId: id);
    }));
  }

  static bool _isHmBooking(Map<String, dynamic> data) =>
      data['type'] == 'muskila_booking' && data['booking_id'] != null;

  static bool _isHmInstantRequest(Map<String, dynamic> data) =>
      data['type'] == 'muskila_instant_request';

  static bool _isHmChat(Map<String, dynamic> data) =>
      (data['type'] == 'muskila_chat' || data['type'] == 'muskila_offer') &&
      data['thread_id'] != null;

  static bool _isHmJobLead(Map<String, dynamic> data) =>
      data['type'] == 'muskila_job_lead';

  static bool _isHmEscrow(Map<String, dynamic> data) =>
      data['type'] == 'muskila_escrow';

  static bool _isHmType(Map<String, dynamic> data) =>
      _isHmBooking(data) ||
      _isHmInstantRequest(data) ||
      _isHmChat(data) ||
      _isHmJobLead(data) ||
      _isHmEscrow(data);

  static void _bumpHmChat(Map<String, dynamic> data) {
    final tid = data['thread_id']?.toString();
    if (tid == null || tid.isEmpty) return;
    hmChatPushThreadId.value = null;
    hmChatPushThreadId.value = tid;
  }

  static void _openHmRoute(Map<String, dynamic> data) {
    if (_isHmBooking(data)) {
      final id = data['booking_id'].toString();
      if (id.isEmpty) return;
      hmBookingsRefreshTick.value++;
      OneContext().push(MaterialPageRoute(builder: (_) {
        return HmBookingDetail(bookingId: id);
      }));
    } else if (_isHmInstantRequest(data)) {
      final ctx = OneContext().context;
      if (ctx != null) {
        HmInstantRequestsSheet.show(ctx);
      }
    } else if (_isHmChat(data)) {
      final tid = data['thread_id'].toString();
      if (tid.isEmpty) return;
      _bumpHmChat(data);
      OneContext().push(MaterialPageRoute(builder: (_) {
        return HmThreadChat(threadId: tid);
      }));
    } else if (_isHmJobLead(data)) {
      OneContext().push(MaterialPageRoute(builder: (_) {
        return const HmJobBoardScreen();
      }));
    } else if (_isHmEscrow(data)) {
      hmBookingsRefreshTick.value++;
      OneContext().push(MaterialPageRoute(builder: (_) {
        return const HmEarningsScreen();
      }));
    }
  }

  static bool _isMeatBuddy(Map<String, dynamic> data) =>
      data['type'].toString().startsWith('meat_buddy_');

  /// The order if the push names one, else the group, else earnings.
  static void _openMeatBuddy(Map<String, dynamic> data) {
    final orderId = int.tryParse('${data['order_id']}');
    final groupId = int.tryParse('${data['group_id']}');
    mbRefreshTick.value++;
    OneContext().push(MaterialPageRoute(builder: (_) {
      if (data['type'] == 'meat_buddy_payout') return const MbFarmScreen();
      if (orderId != null) return MbOrderDetailScreen(orderId: orderId);
      if (groupId != null) return MbGroupDetailScreen(groupId: groupId);
      return const MbFarmScreen();
    }));
  }

  void _showMessage(RemoteMessage message) {
    //print("onMessage: $message");

    OneContext().showDialog(
      // barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: ListTile(
          title: Text(message.notification?.title ?? "Cook Habibi"),
          subtitle: Text(message.notification?.body ?? ""),
        ),
        actions: <Widget>[
          TextButton(
            child: Text('close'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          TextButton(
            child: Text('GO'),
            onPressed: () {
              if (is_logged_in.$ == false) {
                ToastComponent.showDialog("You are not logged in",
                    gravity: Toast.top, duration: Toast.lengthLong);
                return;
              }
              //print(message);
              Navigator.of(context).pop();
              if (_isCookOrder(message.data)) {
                _openCookOrder(message.data);
              } else if (_isCookChat(message.data)) {
                _openCookChat(message.data);
              } else if (_isHmType(message.data)) {
                _openHmRoute(message.data);
              } else if (_isMeatBuddy(message.data)) {
                _openMeatBuddy(message.data);
              } else if (message.data['item_type'] == 'order') {
                OneContext().push(MaterialPageRoute(builder: (_) {
                  return OrderDetails(
                    id: int.parse(message.data['item_type_id']),
                  );
                }));
              }
            },
          ),
        ],
      ),
    );
  }

  void _serialiseAndNavigate(Map<String, dynamic> message) {
    print(message.toString());
    if (is_logged_in.$ == false) {
      OneContext().showDialog(
          // barrierDismissible: false,
          builder: (context) => AlertDialog(
                title: Text("You are not logged in"),
                content: Text("Please log in"),
                actions: <Widget>[
                  TextButton(
                    child: Text('close'),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  TextButton(
                      child: Text('Login'),
                      onPressed: () {
                        Navigator.of(context).pop();
                        OneContext().push(MaterialPageRoute(builder: (_) {
                          return Login();
                        }));
                      }),
                ],
              ));
      return;
    }
    final data = Map<String, dynamic>.from(message['data'] ?? {});
    if (_isCookOrder(data)) {
      _openCookOrder(data);
    } else if (_isCookChat(data)) {
      _openCookChat(data);
    } else if (_isHmType(data)) {
      _openHmRoute(data);
    } else if (_isMeatBuddy(data)) {
      _openMeatBuddy(data);
    } else if (data['item_type'] == 'order') {
      OneContext().push(MaterialPageRoute(builder: (_) {
        return OrderDetails(
          id: int.parse(data['item_type_id'].toString()),
        );
      }));
    } // If there's no view it'll just open the app on the first view    }
  }
}
