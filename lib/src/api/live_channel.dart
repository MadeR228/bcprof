import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../localization/api_error_localizations.dart';
import '../models/models.dart';

/// What the live connection to the server says. The server answers no
/// questions here: it tells what changed, and the application reads more
/// only when it needs to.
sealed class LiveEvent {
  const LiveEvent();
}

/// The connection is open and signed in.
class LiveReady extends LiveEvent {
  const LiveReady();
}

/// Something of the account changed: its schedule, requests, trips, pay.
class LiveUpdate extends LiveEvent {
  const LiveUpdate([this.reason = '']);
  final String reason;
}

/// The inbox has something new.
class LiveNotifications extends LiveEvent {
  const LiveNotifications();
}

/// Every bus a map shows, sent when the positions are asked for.
class LivePositions extends LiveEvent {
  const LivePositions(this.items, {this.freshnessSeconds = 300});
  final List<DriverLocation> items;
  final int freshnessSeconds;
}

/// The buses that changed since: each with only what changed, as JSON, and
/// the drivers whose buses left the map.
class LivePositionChanges extends LiveEvent {
  const LivePositionChanges(this.items, this.removed);
  final List<Map<String, dynamic>> items;
  final List<String> removed;
}

/// Thrown when something is asked of a connection that is not open.
class LiveUnavailable implements Exception {
  const LiveUnavailable();
  @override
  String toString() => 'The live connection is not open';
}

/// One live connection. [events] ends when the connection does; a new one
/// is opened for a new connection.
abstract class LiveChannel {
  Stream<LiveEvent> get events;

  /// Whether the connection is open and signed in.
  bool get ready;

  /// Whether the server sends the bus positions as they change; otherwise
  /// they have to be read again from time to time.
  bool get pushesPositions;

  /// Whether the server says when the inbox has news.
  bool get pushesNotifications;

  /// Starts or stops the bus positions. Kept across the moment of signing
  /// in: asked before, they start once the connection is ready.
  void watchPositions(bool watch);

  /// Sends a driver's position; answers it as stored. Throws
  /// [RepositoryException] when the server refuses it, and
  /// [LiveUnavailable] or [TimeoutException] when it could not be sent.
  Future<DriverLocation> sendLocation(DriverLocationInput input);

  Future<void> close();
}

/// A live connection made of a stream of updates, such as the server's
/// event stream or the demo: ready at once, updates as the stream brings
/// them, positions read on request with [loadPositions], positions sent
/// with [publish].
class StreamLiveChannel implements LiveChannel {
  StreamLiveChannel(
    Stream<void> updates, {
    required Future<DriverTrackingFeed> Function() loadPositions,
    required Future<DriverLocation> Function(DriverLocationInput input) publish,
  }) : _loadPositions = loadPositions,
       _publish = publish {
    _events.onListen = () {
      _ready = true;
      _events.add(const LiveReady());
      _updates = updates.listen(
        (_) => _events.add(const LiveUpdate()),
        onError: (Object error, StackTrace stack) {
          _events.addError(error, stack);
          unawaited(close());
        },
        onDone: () => unawaited(close()),
        cancelOnError: true,
      );
    };
    _events.onCancel = () => close();
  }

  final Future<DriverTrackingFeed> Function() _loadPositions;
  final Future<DriverLocation> Function(DriverLocationInput input) _publish;
  final _events = StreamController<LiveEvent>();
  StreamSubscription<void>? _updates;
  bool _ready = false;
  bool _closed = false;

  @override
  Stream<LiveEvent> get events => _events.stream;

  @override
  bool get ready => _ready && !_closed;

  @override
  bool get pushesPositions => false;

  @override
  bool get pushesNotifications => false;

  @override
  void watchPositions(bool watch) {
    if (!watch || _closed) return;
    unawaited(
      _loadPositions().then((feed) {
        if (!_closed) {
          _events.add(
            LivePositions(feed.items, freshnessSeconds: feed.freshnessSeconds),
          );
        }
      }, onError: (Object _) {}),
    );
  }

  @override
  Future<DriverLocation> sendLocation(DriverLocationInput input) =>
      _publish(input);

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _ready = false;
    final updates = _updates;
    _updates = null;
    await updates?.cancel();
    if (!_events.isClosed) await _events.close();
  }
}

/// The live connection of the server: a WebSocket at `live`, signed in with
/// the session token in its first message.
class WebSocketLiveChannel implements LiveChannel {
  WebSocketLiveChannel(Uri uri, String token) {
    _events.onListen = () => unawaited(_connect(uri, token));
    _events.onCancel = () => close();
  }

  static const _signInWithin = Duration(seconds: 15);
  static const _answerWithin = Duration(seconds: 10);

  // A connection that lost its network without a word - on a phone that
  // changed networks, say - is noticed by asking now and then: one that
  // hears nothing for [_silenceLimit] is given up and opened again.
  static const _pingEvery = Duration(seconds: 30);
  static const _silenceLimit = Duration(seconds: 75);

  final _events = StreamController<LiveEvent>();
  WebSocketChannel? _socket;
  StreamSubscription<dynamic>? _messages;
  Timer? _signInTimer;
  Timer? _pingTimer;
  DateTime _heardAt = DateTime.now();
  bool _ready = false;
  bool _closed = false;
  bool _watchPositions = false;
  int _lastId = 0;
  final _waiting = <int, Completer<DriverLocation>>{};

  @override
  Stream<LiveEvent> get events => _events.stream;

  @override
  bool get ready => _ready && !_closed;

  @override
  bool get pushesPositions => true;

  @override
  bool get pushesNotifications => true;

  Future<void> _connect(Uri uri, String token) async {
    try {
      final socket = WebSocketChannel.connect(uri);
      _socket = socket;
      await socket.ready.timeout(_signInWithin);
      if (_closed) {
        unawaited(socket.sink.close());
        return;
      }
      _messages = socket.stream.listen(
        _receive,
        onError: (Object error) => unawaited(_finish(error)),
        onDone: () => unawaited(_finish()),
        cancelOnError: true,
      );
      socket.sink.add(jsonEncode({'type': 'auth', 'token': token}));
      _heardAt = DateTime.now();
      _signInTimer = Timer(_signInWithin, () {
        if (!_ready) unawaited(_finish(TimeoutException('Sign-in timed out')));
      });
      _pingTimer = Timer.periodic(_pingEvery, (_) {
        if (DateTime.now().difference(_heardAt) > _silenceLimit) {
          unawaited(_finish(TimeoutException('The server went silent')));
          return;
        }
        try {
          _send({'type': 'ping'});
        } on LiveUnavailable {
          // Ended meanwhile.
        }
      });
    } catch (error) {
      await _finish(error);
    }
  }

  void _receive(dynamic data) {
    _heardAt = DateTime.now();
    if (data is! String) return;
    final Object? decoded;
    try {
      decoded = jsonDecode(data);
    } on FormatException {
      return;
    }
    if (decoded is! Map) return;
    final message = Map<String, dynamic>.from(decoded);
    switch (message['type']) {
      case 'ready':
        _ready = true;
        _signInTimer?.cancel();
        _events.add(const LiveReady());
        if (_watchPositions) _send({'type': 'positions', 'subscribe': true});
      case 'update':
        _events.add(LiveUpdate('${message['reason'] ?? ''}'));
      case 'notifications':
        _events.add(const LiveNotifications());
      case 'positions':
        final feed = DriverTrackingFeed.fromJson(message);
        _events.add(
          LivePositions(feed.items, freshnessSeconds: feed.freshnessSeconds),
        );
      case 'positions-changed':
        _events.add(
          LivePositionChanges(
            [
              for (final item in message['items'] as List? ?? const [])
                if (item is Map) Map<String, dynamic>.from(item),
            ],
            [
              for (final driverId in message['removed'] as List? ?? const [])
                '$driverId',
            ],
          ),
        );
      case 'location-ack':
        final waiting = _waiting.remove(message['id']);
        final location = message['location'];
        if (waiting != null && location is Map) {
          waiting.complete(
            DriverLocation.fromJson(Map<String, dynamic>.from(location)),
          );
        }
      case 'error':
        final status = (message['status'] as num?)?.toInt() ?? 400;
        final code = message['code']?.toString();
        final failure = RepositoryException(
          localizedApiError(code, status),
          statusCode: status,
          code: code,
        );
        final waiting = _waiting.remove(message['id']);
        if (waiting != null) {
          waiting.completeError(failure);
        } else if (failure.isAuthenticationFailure) {
          unawaited(_finish(failure));
        }
    }
  }

  void _send(Map<String, dynamic> message) {
    final socket = _socket;
    if (socket == null || _closed) throw const LiveUnavailable();
    socket.sink.add(jsonEncode(message));
  }

  @override
  void watchPositions(bool watch) {
    _watchPositions = watch;
    if (!ready) return;
    try {
      _send({'type': 'positions', 'subscribe': watch});
    } on LiveUnavailable {
      // Asked again when the next connection is ready.
    }
  }

  @override
  Future<DriverLocation> sendLocation(DriverLocationInput input) {
    if (!ready) return Future.error(const LiveUnavailable());
    final id = ++_lastId;
    final answer = Completer<DriverLocation>();
    _waiting[id] = answer;
    try {
      _send({'type': 'location', 'id': id, ...input.toJson()});
    } on LiveUnavailable catch (error) {
      _waiting.remove(id);
      return Future.error(error);
    }
    return answer.future.timeout(
      _answerWithin,
      onTimeout: () {
        _waiting.remove(id);
        throw TimeoutException('The position was not answered');
      },
    );
  }

  @override
  Future<void> close() => _finish();

  /// Ends the connection once; [error] is passed on to the listener first,
  /// as an authentication failure when the server ended the session.
  Future<void> _finish([Object? error]) async {
    if (_closed) return;
    _closed = true;
    _ready = false;
    _signInTimer?.cancel();
    _pingTimer?.cancel();
    final socket = _socket;
    final code = socket?.closeCode;
    for (final waiting in _waiting.values) {
      waiting.completeError(const LiveUnavailable());
    }
    _waiting.clear();
    final failure = code == 4401
        ? RepositoryException(
            localizedApiError('unauthorized', 401),
            statusCode: 401,
            code: 'unauthorized',
          )
        : error;
    if (failure != null && !_events.isClosed) _events.addError(failure);
    await _messages?.cancel();
    _messages = null;
    if (socket != null) unawaited(socket.sink.close().catchError((_) {}));
    if (!_events.isClosed) await _events.close();
  }
}
