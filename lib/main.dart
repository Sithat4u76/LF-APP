import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/app.dart';
import 'data/services/push_notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushNotifications.instance.initialize();
  final prefs = await SharedPreferences.getInstance();
  runApp(App(prefs: prefs));
}
