import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app_controller.dart';
import '../../driver_positions_feed.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../admin/admin_components.dart';
import '../theme/surface_theme.dart';

class DriverTrackingMapCard extends StatefulWidget {
  const DriverTrackingMapCard({super.key, required this.controller});

  final AppController controller;

  @override
  State<DriverTrackingMapCard> createState() => _DriverTrackingMapCardState();
}

class _DriverTrackingMapCardState extends State<DriverTrackingMapCard> {
  final MapController mapController = MapController();
  String selectedDriverId = 'all';
  bool mapReady = false;

  /// Whether the map was fitted to the buses since they were last asked for.
  bool _fitted = false;

  /// Whether the map is seen: a page of the dashboard that is not on screen
  /// stays built, and its map asks for nothing.
  bool _watching = false;

  DriverPositionsFeed get _feed => widget.controller.driverPositions;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final seen = Visibility.of(context);
    if (seen == _watching) return;
    if (seen) {
      _watch();
    } else {
      _unwatch(widget.controller);
    }
  }

  @override
  void didUpdateWidget(covariant DriverTrackingMapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller && _watching) {
      _unwatch(oldWidget.controller);
      _watch();
    }
  }

  @override
  void dispose() {
    if (_watching) _unwatch(widget.controller);
    mapController.dispose();
    super.dispose();
  }

  // The buses come while the map is seen: the live connection sends what
  // changes, and only this card is rebuilt for it.
  void _watch() {
    _watching = true;
    _fitted = false;
    _feed.addListener(_positionsChanged);
    widget.controller.watchDriverPositions();
  }

  void _unwatch(AppController controller) {
    _watching = false;
    controller.driverPositions.removeListener(_positionsChanged);
    controller.unwatchDriverPositions();
  }

  void _positionsChanged() {
    if (!mounted) return;
    final shown = _feed.items.map((location) => location.driverId).toSet();
    setState(() {
      if (selectedDriverId != 'all' && !shown.contains(selectedDriverId)) {
        selectedDriverId = 'all';
      }
    });
    if (!_fitted && _feed.items.isNotEmpty) {
      _fitted = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _fitVisibleLocations(),
      );
    }
  }

  List<DriverLocation> get visibleLocations {
    final items = _feed.items;
    if (selectedDriverId == 'all') return items;
    return items
        .where((location) => location.driverId == selectedDriverId)
        .toList(growable: false);
  }

  Future<void> _refresh() async {
    _fitted = false;
    await widget.controller.refreshDriverPositions();
  }

  void _fitVisibleLocations() {
    if (!mapReady || visibleLocations.isEmpty) return;
    final points = visibleLocations
        .map((location) => LatLng(location.latitude, location.longitude))
        .toList(growable: false);
    if (points.length == 1) {
      mapController.move(points.first, 14);
      return;
    }
    mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.all(54),
        maxZoom: 15,
      ),
    );
  }

  void _selectDriver(String driverId) {
    setState(() => selectedDriverId = driverId);
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitVisibleLocations());
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: compactSurfaceTheme(Theme.of(context)),
    child: Builder(builder: _buildCard),
  );

  Widget _buildCard(BuildContext context) {
    final allLocations = _feed.items;
    final locations = visibleLocations;
    final error = _feed.error;
    final compact = MediaQuery.sizeOf(context).width < 720;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final title = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (compact)
                      Row(
                        children: [
                          const AdminIconBadge(icon: Icons.radar_rounded),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              S.of(context).m436,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        S.of(context).m436,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    const SizedBox(height: 6),
                    Text(
                      S.of(context).m437,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                );
                final controls = Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (allLocations.isNotEmpty)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: (constraints.maxWidth - 48).clamp(100, 260),
                        ),
                        child: DropdownButton<String>(
                          value: selectedDriverId,
                          isExpanded: true,
                          items: [
                            DropdownMenuItem(
                              value: 'all',
                              child: Text(S.of(context).m438),
                            ),
                            for (final location in allLocations)
                              DropdownMenuItem(
                                value: location.driverId,
                                child: Text(
                                  location.displayName,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) {
                            if (value != null) _selectDriver(value);
                          },
                        ),
                      ),
                    IconButton(
                      tooltip: S.of(context).m439,
                      onPressed: _feed.loading ? null : _refresh,
                      icon: _feed.loading
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded),
                    ),
                  ],
                );
                if (constraints.maxWidth < 720) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [title, const SizedBox(height: 12), controls],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: title),
                    const SizedBox(width: 18),
                    controls,
                  ],
                );
              },
            ),
          ),
          if (locations.isEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: compact ? 230 : 310),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (compact)
                        const AdminIconBadge(
                          icon: Icons.location_searching_rounded,
                          size: 64,
                        )
                      else
                        Icon(
                          Icons.location_searching_rounded,
                          size: 48,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      const SizedBox(height: 14),
                      Text(
                        S.of(context).m440,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        error ?? S.of(context).m441,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: compact
                  ? (MediaQuery.sizeOf(context).height * .48).clamp(280, 520)
                  : 420,
              child: FlutterMap(
                mapController: mapController,
                options: MapOptions(
                  initialCenter: LatLng(
                    locations.first.latitude,
                    locations.first.longitude,
                  ),
                  initialZoom: locations.length == 1 ? 14 : 10,
                  minZoom: 3,
                  maxZoom: 19,
                  onMapReady: () {
                    mapReady = true;
                    _fitVisibleLocations();
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'app.formeyou.bcprof',
                    maxNativeZoom: 19,
                  ),
                  MarkerLayer(
                    markers: [
                      for (final location in locations)
                        // A compact 34px pin inside a 44px touch target.
                        Marker(
                          point: LatLng(location.latitude, location.longitude),
                          width: 44,
                          height: 44,
                          child: Tooltip(
                            message:
                                '${location.displayName}\n${location.routeLabel}',
                            child: GestureDetector(
                              key: ValueKey(
                                'driver-marker-${location.driverId}',
                              ),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _selectDriver(location.driverId),
                              child: Center(
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        blurRadius: 6,
                                        color: Color(0x44000000),
                                      ),
                                    ],
                                  ),
                                  child: _DriverBadge(
                                    location: location,
                                    controller: widget.controller,
                                    size: 30,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  RichAttributionWidget(
                    showFlutterMapAttribution: false,
                    attributions: [
                      TextSourceAttribution(
                        'OpenStreetMap contributors',
                        onTap: () => launchUrl(
                          Uri.parse('https://openstreetmap.org/copyright'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final location in locations)
                    ActionChip(
                      key: ValueKey('driver-chip-${location.driverId}'),
                      avatar: _DriverBadge(
                        location: location,
                        controller: widget.controller,
                        size: 24,
                      ),
                      label: Text(
                        '${location.displayName} · ${_locationAge(location)}',
                      ),
                      onPressed: () => _selectDriver(location.driverId),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The profile picture of a driver as a round badge: the photo when the
/// driver has one, the initials otherwise.
class _DriverBadge extends StatefulWidget {
  const _DriverBadge({
    required this.location,
    required this.controller,
    required this.size,
  });

  final DriverLocation location;
  final AppController controller;
  final double size;

  @override
  State<_DriverBadge> createState() => _DriverBadgeState();
}

class _DriverBadgeState extends State<_DriverBadge> {
  Future<Uint8List?>? _photo;
  String? _requestedUrl;

  @override
  Widget build(BuildContext context) {
    // The map is drawn again with every position: the photo is asked for
    // once, and again only when the driver changes it.
    final url = widget.location.avatarUrl;
    if (_photo == null || url != _requestedUrl) {
      _requestedUrl = url;
      _photo = widget.controller.loadDirectoryAvatar(url);
    }
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<Uint8List?>(
      future: _photo,
      initialData: widget.controller.keptDirectoryAvatar(url),
      builder: (context, snapshot) {
        final photo = snapshot.data;
        return CircleAvatar(
          radius: widget.size / 2,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          foregroundImage: photo == null ? null : MemoryImage(photo),
          // The badge has one size whatever the size of the text is set to.
          child: MediaQuery.withNoTextScaling(
            child: Text(
              _initials(widget.location.displayName),
              maxLines: 1,
              style: TextStyle(
                fontSize: widget.size * .4,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The first letters of the first two words of [name].
String _initials(String name) {
  final letters = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part.characters.first.toUpperCase())
      .join();
  return letters.isEmpty ? '?' : letters;
}

String _locationAge(DriverLocation location) {
  final capturedAt = location.capturedDateTime;
  if (capturedAt == null) return S.current.m442;
  final seconds = DateTime.now()
      .difference(capturedAt)
      .inSeconds
      .clamp(0, 9999);
  if (seconds < 10) return S.current.m443;
  if (seconds < 60) return S.current.m444(seconds);
  return S.current.m445(seconds ~/ 60);
}
