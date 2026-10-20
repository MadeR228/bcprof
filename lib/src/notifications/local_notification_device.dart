import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'notification_device.dart';
import 'notification_models.dart';

class LocalNotificationDevice extends NotificationDevice {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _storage = const FlutterSecureStorage();
  Future<void>? _initialization;

  @override
  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        linux: LinuxInitializationSettings(defaultActionName: 'Open'),
        windows: WindowsInitializationSettings(
          appName: 'BC',
          appUserModelId: 'BCProfession.App',
          guid: '31d511c6-f87c-4578-931d-032dc8cf8d51',
        ),
        web: WebInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (response) => _tap(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _tap(launch?.notificationResponse?.payload);
    }
  }

  void _tap(String? payload) {
    try {
      final data = jsonDecode(payload ?? '') as Map<String, dynamic>;
      final user = data['userId'];
      if (user is String) {
        pendingTapUserId = user;
        onTap?.call(user);
      }
    } catch (_) {
      /* Ignore foreign or obsolete OS payloads. */
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (kIsWeb) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                WebFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        await _plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission() ??
            false,
      TargetPlatform.iOS =>
        await _plugin
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, badge: true, sound: true) ??
            false,
      TargetPlatform.macOS =>
        await _plugin
                .resolvePlatformSpecificImplementation<
                  MacOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, badge: true, sound: true) ??
            false,
      _ => true,
    };
  }

  @override
  Future<bool> isAllowed() async {
    if (kIsWeb) {
      return _plugin
              .resolvePlatformSpecificImplementation<
                WebFlutterLocalNotificationsPlugin
              >()
              ?.permissionStatus ==
          WebNotificationPermission.granted;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.areNotificationsEnabled() ??
          false;
    }
    // Asks the system what it allows; never prompts, so it is safe from a
    // timer.
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS =>
        (await _plugin
                    .resolvePlatformSpecificImplementation<
                      IOSFlutterLocalNotificationsPlugin
                    >()
                    ?.checkPermissions())
                ?.isEnabled ??
            false,
      TargetPlatform.macOS =>
        (await _plugin
                    .resolvePlatformSpecificImplementation<
                      MacOSFlutterLocalNotificationsPlugin
                    >()
                    ?.checkPermissions())
                ?.isEnabled ??
            false,
      _ => true,
    };
  }

  @override
  Future<bool> readMuted() async =>
      await _storage.read(key: 'notification_device_muted_v1') == '1';

  @override
  Future<void> writeMuted(bool muted) => _storage.write(
    key: 'notification_device_muted_v1',
    value: muted ? '1' : '0',
  );

  @override
  Future<String?> readCursor(String userId) =>
      _storage.read(key: 'notification_cursor_v1_$userId');

  @override
  Future<void> writeCursor(String userId, String id) =>
      _storage.write(key: 'notification_cursor_v1_$userId', value: id);

  @override
  Future<void> show(
    String userId,
    AppNotification item,
    String title,
    String body,
  ) => _plugin.show(
    id: (BigInt.parse(item.id) % BigInt.from(2147483647)).toInt(),
    title: title,
    body: body,
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'bc_profession_updates',
        'BC',
        importance: Importance.high,
        priority: Priority.high,
        visibility: NotificationVisibility.private,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
      linux: LinuxNotificationDetails(),
      windows: WindowsNotificationDetails(),
      web: WebNotificationDetails(),
    ),
    payload: jsonEncode({'userId': userId, 'id': item.id}),
  );

  @override
  Future<void> clear() async {
    // Avoid registering native plugins in tests or before the first login.
    if (_initialization == null) return;
    await _initialization;
    await _plugin.cancelAll();
  }
}
