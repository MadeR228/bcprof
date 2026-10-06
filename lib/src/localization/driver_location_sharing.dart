import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../app_controller.dart';
import '../models/models.dart';
import 'app_localizations.dart';

class DriverWorkdayButton extends StatefulWidget {
  const DriverWorkdayButton({super.key, required this.controller});

  final AppController controller;

  @override
  State<DriverWorkdayButton> createState() => _DriverWorkdayButtonState();
}

class _DriverWorkdayButtonState extends State<DriverWorkdayButton> {
  StreamSubscription<Position>? _positionSubscription;
  DateTime? _lastPublishedAt;
  DateTime? _lastErrorShownAt;
  bool _changing = false;
  bool _publishing = false;
  bool _observedTracking = false;
  int _streamGeneration = 0;

  bool get _sharing =>
      widget.controller.myDriverTracking?.sharingEnabled ?? false;

  bool get _workdayOpen => widget.controller.currentWorkday?.isOpen ?? false;
  bool get _tracking => _workdayOpen && _sharing;

  bool get _supportsBackgroundLocation =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  LocationSettings get _streamLocationSettings {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
        intervalDuration: const Duration(seconds: 5),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: S.of(context).m446,
          notificationText: S.of(context).m447,
          notificationChannelName: S.of(context).m448,
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.automotiveNavigation,
        distanceFilter: 15,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 15,
    );
  }

  @override
  void initState() {
    super.initState();
    _observedTracking = _tracking;
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _workdayOpen) unawaited(_resumeSharing());
    });
  }

  @override
  void didUpdateWidget(covariant DriverWorkdayButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      unawaited(_cancelPositionStream());
      _observedTracking = _tracking;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _workdayOpen) unawaited(_resumeSharing());
      });
    }
  }

  void _onControllerChanged() {
    if (!mounted || _observedTracking == _tracking) return;
    _observedTracking = _tracking;
    if (!_tracking) {
      unawaited(_cancelPositionStream());
    } else if (!_changing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tracking) unawaited(_resumeSharing());
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _streamGeneration++;
    _positionSubscription?.cancel();
    super.dispose();
  }

  Future<void> _resumeSharing() async {
    if (_positionSubscription != null ||
        !mounted ||
        _changing ||
        !_workdayOpen) {
      return;
    }
    setState(() => _changing = true);
    try {
      if (!await _ensureLocationAccess()) {
        if (mounted) await widget.controller.setDriverLocationSharing(false);
        return;
      }
      if (!_sharing) {
        final enabled = await widget.controller.setDriverLocationSharing(true);
        if (!enabled || !_tracking) {
          if (mounted) {
            _showError(widget.controller.error ?? S.of(context).m450);
          }
          return;
        }
      }
      if (mounted && _tracking) await _startPositionStream();
    } catch (error) {
      _handleLocationError(error);
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Future<void> _toggleWorkday() async {
    if (_changing || widget.controller.actionLoading) return;
    setState(() => _changing = true);
    try {
      if (_workdayOpen) {
        final success = await widget.controller.finishWorkday();
        if (!mounted) return;
        if (success) {
          await _cancelPositionStream();
        } else {
          _showError(widget.controller.error ?? S.of(context).m535);
        }
        return;
      }

      if (!await _ensureLocationAccess()) return;
      if (!mounted) return;
      final started = await widget.controller.startWorkday();
      if (!mounted) return;
      if (!started) {
        _showError(widget.controller.error ?? S.of(context).m535);
        return;
      }
      await _startPositionStream();
    } catch (error) {
      _handleLocationError(error);
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Future<bool> _ensureLocationAccess() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!mounted) return false;
    if (!serviceEnabled) {
      if (mounted) {
        _showSettingsMessage(
          S.of(context).m451,
          openSettings: Geolocator.openLocationSettings,
        );
      }
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (!mounted) return false;
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      permission = await Geolocator.requestPermission();
    }
    if (!mounted) return false;
    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        _showSettingsMessage(
          S.of(context).m452,
          openSettings: Geolocator.openAppSettings,
        );
      }
      return false;
    }
    if (permission == LocationPermission.denied) {
      if (mounted) {
        _showError(S.of(context).m453);
      }
      return false;
    }
    if (_supportsBackgroundLocation &&
        permission == LocationPermission.whileInUse) {
      permission = await Geolocator.requestPermission();
      if (!mounted) return false;
      if (permission == LocationPermission.whileInUse) {
        if (mounted) {
          _showSettingsMessage(
            S.of(context).m454,
            openSettings: Geolocator.openAppSettings,
          );
        }
      }
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  Future<void> _startPositionStream() async {
    await _cancelPositionStream();
    if (!mounted || !_tracking) return;
    final generation = _streamGeneration;
    _positionSubscription =
        Geolocator.getPositionStream(
          locationSettings: _streamLocationSettings,
        ).listen(
          (position) {
            if (generation == _streamGeneration) {
              unawaited(_publishPosition(position));
            }
          },
          onError: (Object error) {
            if (generation == _streamGeneration) _handleLocationError(error);
          },
          cancelOnError: false,
        );
    unawaited(_publishInitialPosition(generation));
  }

  Future<void> _publishInitialPosition(int generation) async {
    try {
      final current = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (mounted && generation == _streamGeneration) {
        await _publishPosition(current);
      }
    } on TimeoutException {
      // The position stream continues waiting for the first available fix.
    } catch (error) {
      if (mounted && generation == _streamGeneration) {
        _handleLocationError(error);
      }
    }
  }

  Future<void> _cancelPositionStream() async {
    _streamGeneration++;
    _lastPublishedAt = null;
    final subscription = _positionSubscription;
    _positionSubscription = null;
    await subscription?.cancel();
  }

  Future<void> _publishPosition(Position position) async {
    if (!mounted || _publishing || !_tracking) return;
    final now = DateTime.now();
    if (_lastPublishedAt != null &&
        now.difference(_lastPublishedAt!) < const Duration(seconds: 5)) {
      return;
    }

    _publishing = true;
    _lastPublishedAt = now;
    try {
      final success = await widget.controller.publishDriverLocation(
        DriverLocationInput(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracyMeters:
              position.accuracy.isFinite &&
                  position.accuracy >= 0 &&
                  position.accuracy <= 10000
              ? position.accuracy
              : null,
          headingDegrees:
              position.heading.isFinite &&
                  position.heading >= 0 &&
                  position.heading <= 360
              ? position.heading
              : null,
          speedKph:
              position.speed.isFinite &&
                  position.speed >= 0 &&
                  position.speed * 3.6 <= 400
              ? position.speed * 3.6
              : null,
          capturedAt: position.timestamp,
        ),
      );
      if (!success && mounted && _tracking) {
        final lastShown = _lastErrorShownAt;
        if (lastShown == null ||
            now.difference(lastShown) >= const Duration(seconds: 30)) {
          _lastErrorShownAt = now;
          _showError(widget.controller.error ?? S.of(context).m455);
        }
      }
    } finally {
      _publishing = false;
    }
  }

  void _handleLocationError(Object error) {
    if (!mounted) return;
    final message = switch (error) {
      LocationServiceDisabledException() => S.of(context).m456,
      PermissionDeniedException() => S.of(context).m457,
      _ => S.of(context).m458,
    };
    _showError(message);
    if (error is LocationServiceDisabledException ||
        error is PermissionDeniedException) {
      unawaited(_cancelPositionStream());
      unawaited(widget.controller.setDriverLocationSharing(false));
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showSettingsMessage(
    String message, {
    required Future<bool> Function() openSettings,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: S.of(context).m459,
            onPressed: openSettings,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final busy = _changing || widget.controller.actionLoading;
        return FilledButton.icon(
          key: const ValueKey('driver-workday-toggle'),
          onPressed: busy ? null : _toggleWorkday,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 52),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            backgroundColor: _workdayOpen ? scheme.primaryContainer : null,
            foregroundColor: _workdayOpen ? scheme.onPrimaryContainer : null,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  _workdayOpen
                      ? Icons.stop_circle_outlined
                      : Icons.play_arrow_rounded,
                  size: 22,
                ),
          label: Text(_workdayOpen ? S.of(context).m544 : S.of(context).m545),
        );
      },
    );
  }
}
