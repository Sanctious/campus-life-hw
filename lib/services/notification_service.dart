import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Thin wrapper over flutter_local_notifications (Android only).
///
/// Times are absolute instants, so they are scheduled as UTC [tz.TZDateTime]s:
/// no device-timezone lookup is needed to fire at the right moment.
class NotificationService {
  NotificationService();

  static const String channelId = 'campuslife_reminders';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final StreamController<String> _taps = StreamController<String>.broadcast();
  bool _initialized = false;

  /// Payload of the notification that launched the app, if any.
  String? launchPayload;

  /// Payloads of notifications the user taps while the app runs.
  Stream<String> get taps => _taps.stream;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    try {
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) _taps.add(payload);
        },
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch != null && launch.didNotificationLaunchApp) {
        launchPayload = launch.notificationResponse?.payload;
      }
      _initialized = true;
    } on PlatformException {
      // Plugin unavailable (e.g. widget tests): reminders silently disabled.
      _initialized = false;
    } on MissingPluginException {
      _initialized = false;
    }
  }

  bool get isReady => _initialized;

  /// Asks for POST_NOTIFICATIONS (Android 13+). Returns true when allowed.
  Future<bool> requestPermission() async {
    if (!_initialized) return false;
    final granted = await _android?.requestNotificationsPermission();
    return granted ?? true;
  }

  /// Opens the "Alarms & reminders" screen so exact alarms can be allowed.
  Future<void> requestExactAlarmPermission() async {
    if (!_initialized) return;
    await _android?.requestExactAlarmsPermission();
  }

  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    required String payload,
    required String channelName,
    required String channelDescription,
  }) async {
    if (!_initialized) return;
    final when = tz.TZDateTime.from(at.toUtc(), tz.UTC);
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(body),
      ),
    );
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    } on PlatformException {
      // Exact alarms not permitted (Android 14+ default): fall back to inexact.
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    }
  }

  Future<void> cancel(int id) async {
    if (!_initialized) return;
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
  }

  void dispose() => _taps.close();
}
