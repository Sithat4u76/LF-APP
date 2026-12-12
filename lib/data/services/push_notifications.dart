import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../firebase_options.dart';
import 'auth_api.dart';

const _notificationChannelId = 'nubb_notifications';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
}

class PushNotifications {
  PushNotifications._();

  static final PushNotifications instance = PushNotifications._();

  FirebaseMessaging? _firebaseMessaging;
  FirebaseMessaging get _messaging =>
      _firebaseMessaging ??= FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  StreamSubscription<String>? _tokenSubscription;
  Completer<String>? _registrationCompleter;
  String? _registeredToken;
  String? _authToken;
  bool _pendingNotificationTap = false;
  void Function()? _onNotificationTap;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _isReady => _isAndroid && Firebase.apps.isNotEmpty;

  Future<void> initialize() async {
    if (!_isAndroid) return;

    await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const channel = AndroidNotificationChannel(
      _notificationChannelId,
      'Notifications',
      description: 'Updates about your lost and found reports',
      importance: Importance.high,
    );
    final androidNotifications = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidNotifications?.createNotificationChannel(channel);
    await _localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (_) => _handleNotificationTap(),
    );

    FirebaseMessaging.onMessage.listen(
      (message) => unawaited(_showForegroundNotificationSafely(message)),
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('FCM foreground listener failed: $error');
      },
    );
    FirebaseMessaging.onMessageOpenedApp.listen(
      (_) => _handleNotificationTap(),
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('FCM notification tap listener failed: $error');
      },
    );

    final initialMessage = await _messaging.getInitialMessage();
    final localLaunch = await _localNotifications
        .getNotificationAppLaunchDetails();
    _pendingNotificationTap =
        initialMessage != null || localLaunch?.didNotificationLaunchApp == true;
  }

  void setNotificationTapHandler(void Function() handler) {
    _onNotificationTap = handler;
    if (_pendingNotificationTap) {
      _pendingNotificationTap = false;
      handler();
    }
  }

  Future<void> registerDevice(String authToken) async {
    if (!_isReady) return;

    final settings = await _messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) return;

    _authToken = authToken;
    _tokenSubscription ??= _messaging.onRegistered.listen(
      (token) {
        _registeredToken = token;
        final completer = _registrationCompleter;
        if (completer != null && !completer.isCompleted) {
          completer.complete(token);
        } else {
          unawaited(_registerTokenSafely(token));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('FCM registration listener failed: $error');
      },
    );

    final completer = Completer<String>();
    _registrationCompleter = completer;
    try {
      await _messaging.register();
      final token = await completer.future.timeout(const Duration(seconds: 30));
      await _registerToken(token);
    } finally {
      if (identical(_registrationCompleter, completer)) {
        _registrationCompleter = null;
      }
    }
  }

  Future<void> unregisterDevice(String authToken) async {
    if (!_isReady) return;

    _authToken = null;
    final token = _registeredToken;
    try {
      if (token != null) {
        await Dio(
          BaseOptions(
            baseUrl: defaultApiBaseUrl,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
          ),
        ).delete('/me/fcm-token', data: {'token': token});
      }
    } finally {
      await _messaging.unregister();
      _registeredToken = null;
    }
  }

  Future<void> _registerToken(String token) async {
    final authToken = _authToken;
    if (authToken == null) return;

    await Dio(
      BaseOptions(
        baseUrl: defaultApiBaseUrl,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      ),
    ).post('/me/fcm-token', data: {'token': token, 'platform': 'android'});
  }

  Future<void> _registerTokenSafely(String token) async {
    try {
      await _registerToken(token);
    } on Exception catch (error) {
      debugPrint('Could not update refreshed FCM device token: $error');
    }
  }

  Future<void> _showForegroundNotificationSafely(RemoteMessage message) async {
    try {
      await _showForegroundNotification(message);
    } on Exception catch (error) {
      debugPrint('Could not display foreground FCM notification: $error');
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final title =
        message.notification?.title ?? message.data['title']?.toString();
    final body = message.notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    await _localNotifications.show(
      message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title ?? 'NUBB Lost & Found',
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _notificationChannelId,
          'Notifications',
          channelDescription: 'Updates about your lost and found reports',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: message.data['notification_id']?.toString(),
    );
  }

  void _handleNotificationTap() {
    final handler = _onNotificationTap;
    if (handler == null) {
      _pendingNotificationTap = true;
    } else {
      handler();
    }
  }
}
