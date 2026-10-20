import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../generated/intl/messages_all.dart';
import '../localization/app_localizations.dart';
import 'notification_device.dart';
import 'notification_messages.dart';
import 'notification_models.dart';

class NotificationsController extends ChangeNotifier {
  NotificationsController(
    this.repository, {
    NotificationDevice? device,
    this.pollInterval = const Duration(seconds: 15),
    this.autoPoll = true,
  }) : device = device ?? NoopNotificationDevice();

  final NotificationsRepository repository;
  final NotificationDevice device;
  final Duration pollInterval;
  final bool autoPoll;
  bool get signedIn => _token != null;
  String? get userId => _userId;
  List<AppNotification> items = const [];
  int unreadCount = 0;
  bool loading = false;
  bool clearing = false;
  bool failed = false;
  bool permissionDenied = false;

  /// Whether this device shows alerts: allowed and not switched off here.
  bool deviceEnabled = false;

  /// Whether alerts were switched off in the settings, as the device keeps
  /// it; null until it has been read.
  bool? _deviceMuted;
  String language = 'cs';
  String? nextBefore;
  String? _watermark;
  String? get latestId => _watermark;
  String? _token;
  String? _userId;
  Timer? _timer;
  int _generation = 0;
  bool _disposed = false;
  bool _refreshPending = false;
  final _reading = <String>{};
  // Serialize platform operations so a stale show cannot finish after logout's clear.
  Future<void> _delivery = Future<void>.value();

  void bind(String token, String userId, String locale) {
    language = locale;
    if (_token == token && _userId == userId) return;
    clear();
    _token = token;
    _userId = userId;
    _startPolling();
    unawaited(refresh());
  }

  /// How often the inbox is read while the server tells it of news itself:
  /// only in case a word was lost.
  static const pushedPollInterval = Duration(seconds: 60);
  bool _livePush = false;

  /// Whether the live connection tells this inbox of news. While it does,
  /// the inbox is read every [pushedPollInterval] instead of [pollInterval].
  bool get livePush => _livePush;
  set livePush(bool value) {
    if (_livePush == value) return;
    _livePush = value;
    if (_timer != null) _startPolling();
  }

  void _startPolling() {
    _timer?.cancel();
    _timer = null;
    if (!autoPoll || _disposed) return;
    _timer = Timer.periodic(
      _livePush ? pushedPollInterval : pollInterval,
      (_) => unawaited(refresh()),
    );
  }

  /// [deviceEnabled] as the device has it now: the system allows alerts and
  /// they were not switched off here. Asks nothing of the person.
  Future<void> _syncDeviceState(bool allowed) async {
    final muted = _deviceMuted ??= await device.readMuted();
    final enabled = allowed && !muted;
    if (_disposed || enabled == deviceEnabled) return;
    deviceEnabled = enabled;
    notifyListeners();
  }

  void clear() {
    _generation++;
    _timer?.cancel();
    _timer = null;
    _token = null;
    _userId = null;
    items = const [];
    unreadCount = 0;
    nextBefore = _watermark = null;
    loading = clearing = failed = permissionDenied = false;
    _refreshPending = false;
    _reading.clear();
    _delivery = _delivery.then((_) => device.clear()).catchError((Object _) {});
    if (!_disposed) notifyListeners();
  }

  bool _valid(int generation) =>
      !_disposed && generation == _generation && _token != null;

  Future<void> refresh({bool more = false}) async {
    final token = _token;
    final user = _userId;
    if (_disposed ||
        clearing ||
        token == null ||
        user == null ||
        (more && nextBefore == null)) {
      return;
    }
    if (loading) {
      if (!more) _refreshPending = true;
      return;
    }
    final generation = _generation;
    loading = true;
    notifyListeners();
    try {
      final feed = await repository.getNotifications(
        token,
        before: more ? nextBefore : null,
      );
      if (!_valid(generation)) return;
      items = more
          ? [
              ...items,
              ...feed.items.where((n) => !items.any((old) => old.id == n.id)),
            ]
          : feed.items;
      unreadCount = feed.unreadCount;
      nextBefore = feed.nextBefore;
      _watermark = feed.watermark;
      failed = false;
      if (!more) {
        _delivery = _delivery
            .then((_) async {
              if (!_valid(generation)) return;
              await device.initialize();
              final cursor = await device.readCursor(user);
              final baseline = BigInt.tryParse(cursor ?? '');
              final allowed = await device.isAllowed();
              if (!_valid(generation)) return;
              // The switch in the settings follows the system and the choice
              // made on this device, also after a restart.
              await _syncDeviceState(allowed);
              if (!_valid(generation)) return;
              // On first login, retain history without a burst of historical alerts.
              if (baseline != null && baseline >= BigInt.zero && allowed) {
                final fresh = feed.items
                    .where((n) => n.unread && BigInt.parse(n.id) > baseline)
                    .toList();
                // OS alerts use the account language, not the current UI
                // locale, so its intl messages are loaded and applied here.
                final locale = Intl.canonicalizedLocale(language);
                await initializeMessages(locale);
                final s = S();
                // A reconnect may bring many changes: at most 3 OS alerts; all stay in the inbox.
                for (final item in fresh.take(3).toList().reversed) {
                  if (!_valid(generation)) return;
                  final (title, body) = Intl.withLocale(locale, () {
                    final message = notificationMessage(s, item);
                    return (
                      notificationTitle(s, item.kind),
                      message.isNotEmpty ? message : s.notificationBody,
                    );
                  });
                  if (_deviceMuted != true) {
                    await device.show(user, item, title, body);
                  }
                }
              }
              if (_valid(generation)) {
                await device.writeCursor(user, feed.watermark ?? '0');
              }
            })
            .catchError((Object _) {});
      }
    } catch (_) {
      if (_valid(generation)) failed = true;
    } finally {
      if (_valid(generation)) {
        loading = false;
        notifyListeners();
        if (_refreshPending) {
          _refreshPending = false;
          unawaited(refresh());
        }
      }
    }
  }

  Future<void> markRead(AppNotification item) async {
    final token = _token;
    if (token == null || clearing || !item.unread || !_reading.add(item.id)) {
      return;
    }
    final generation = _generation;
    try {
      await repository.readNotification(token, item.id);
      if (!_valid(generation)) return;
      items = items.map((n) => n.id == item.id ? n.asRead() : n).toList();
      unreadCount = (unreadCount - 1).clamp(0, 1 << 31);
      failed = false;
      notifyListeners();
      await refresh();
    } catch (_) {
      if (_valid(generation)) {
        failed = true;
        notifyListeners();
      }
    } finally {
      if (_valid(generation)) _reading.remove(item.id);
    }
  }

  Future<void> markAllRead() async {
    final token = _token;
    final through = _watermark;
    if (token == null || through == null || clearing) return;
    final generation = _generation;
    try {
      await repository.readAllNotifications(token, through);
      if (!_valid(generation)) return;
      items = items
          .map(
            (n) => BigInt.parse(n.id) <= BigInt.parse(through) ? n.asRead() : n,
          )
          .toList();
      await refresh();
    } catch (_) {
      if (_valid(generation)) {
        failed = true;
        notifyListeners();
      }
    }
  }

  Future<bool> clearInbox(String throughId) async {
    final token = _token;
    if (_disposed || token == null || clearing) return false;
    // Invalidate outstanding polls/reads so a late response cannot restore
    // deleted cards or mutate a different account after a session switch.
    final generation = ++_generation;
    clearing = true;
    loading = failed = _refreshPending = false;
    _reading.clear();
    notifyListeners();
    var success = false;
    try {
      await repository.clearNotifications(token, throughId);
      if (!_valid(generation)) return false;
      final boundary = BigInt.parse(throughId);
      items = items.where((n) => BigInt.parse(n.id) > boundary).toList();
      unreadCount = items.where((n) => n.unread).length;
      nextBefore = null;
      _watermark = items.firstOrNull?.id;
      _delivery = _delivery
          .then((_) async {
            if (_valid(generation)) await device.clear();
          })
          .catchError((Object _) {});
      success = true;
      return true;
    } catch (_) {
      if (_valid(generation)) failed = true;
      return false;
    } finally {
      if (_valid(generation)) {
        clearing = false;
        notifyListeners();
        if (success) await refresh();
      }
    }
  }

  Future<bool> enableDeviceNotifications() async {
    final generation = _generation;
    try {
      await device.initialize();
      final allowed = await device.requestPermission();
      if (allowed) {
        _deviceMuted = false;
        try {
          await device.writeMuted(false);
        } catch (_) {
          // On for this run; a muted choice kept earlier wins after restart.
        }
      }
      if (_valid(generation)) {
        permissionDenied = !allowed;
        deviceEnabled = allowed;
        notifyListeners();
      }
      return allowed;
    } catch (_) {
      if (_valid(generation)) {
        permissionDenied = true;
        notifyListeners();
      }
      return false;
    }
  }

  /// Stops device alerts, also after a restart; the in-app inbox keeps
  /// receiving everything.
  Future<void> disableDeviceNotifications() async {
    deviceEnabled = false;
    _deviceMuted = true;
    permissionDenied = false;
    notifyListeners();
    try {
      await device.writeMuted(true);
    } catch (_) {
      // Muted for this run; the next start shows alerts again.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    clear();
    device.onTap = null;
    super.dispose();
  }
}
