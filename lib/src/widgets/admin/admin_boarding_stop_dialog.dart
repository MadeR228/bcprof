import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import 'admin_components.dart';

Future<void> showAdminBoardingStopDialog(
  BuildContext context,
  AppController controller,
  AppUser user,
) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _BoardingStopDialog(controller: controller, user: user),
  );
  if (!context.mounted || result == null) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        result
            ? S.of(context).boardingStopSaved
            : S.of(context).boardingStopRemoved,
      ),
    ),
  );
}

class _BoardingStopDialog extends StatefulWidget {
  const _BoardingStopDialog({required this.controller, required this.user});
  final AppController controller;
  final AppUser user;

  @override
  State<_BoardingStopDialog> createState() => _BoardingStopDialogState();
}

class _BoardingStopDialogState extends State<_BoardingStopDialog> {
  bool _loading = true;
  bool _saving = false;
  bool _loadFailed = false;
  String? _error;
  String? _routeId;
  String? _stopId;
  UserRouteStopAssignment? _current;

  List<TransportRoute> get _routes => widget.controller.routes
      .where(
        (route) =>
            route.active &&
            route.workplaceId == widget.user.workplaceId &&
            widget.user.workplaceId != null,
      )
      .toList();
  TransportRoute? get _route =>
      _routes.where((r) => r.id == _routeId).firstOrNull;
  List<RouteStop> get _stops => _route?.allStops ?? const [];
  RouteStop? get _stop => _stops.where((s) => s.id == _stopId).firstOrNull;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _loadFailed = false;
    });
    try {
      final assignments = await widget.controller.getUserRouteStops(
        widget.user.id,
      );
      if (!mounted) return;
      final today = dateOnly(DateTime.now());
      _current = assignments
          .where(
            (a) =>
                a.isActive &&
                a.validFrom.compareTo(today) <= 0 &&
                (a.validUntil == null || a.validUntil!.compareTo(today) >= 0),
          )
          .firstOrNull;
      _routeId =
          _routes.where((r) => r.id == _current?.routeId).firstOrNull?.id ??
          _routes.firstOrNull?.id;
      _stopId = _stops
          .where((s) => s.id == _current?.routeStopId)
          .firstOrNull
          ?.id;
    } catch (error) {
      if (!mounted) return;
      _error = error is RepositoryException
          ? error.message
          : S.of(context).m113;
      _loadFailed = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save({bool remove = false}) async {
    if (_loading || _saving || _loadFailed || (!remove && _stop == null)) {
      return;
    }
    if (remove && _current == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final success = remove
        ? await widget.controller.deleteUserRouteStop(
            widget.user.id,
            _current!.id,
          )
        : await widget.controller.setUserRouteStop(
            widget.user.id,
            routeStopId: _stopId!,
          );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, !remove);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).m64;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final stop = _stop;
    return PopScope(
      canPop: !_saving,
      child: AdminDialog(
        title: Text(s.boardingStopTitle),
        scrollable: true,
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.user.displayName,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (widget.user.workplaceName != null)
                Text(widget.user.workplaceName!),
              if (widget.user.address?.isNotEmpty == true)
                Text(widget.user.address!),
              const SizedBox(height: 12),
              Text(s.boardingStopHint),
              const SizedBox(height: 16),
              if (_loading)
                const LinearProgressIndicator()
              else if (_loadFailed) ...[
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                TextButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: Text(s.m376),
                ),
              ] else ...[
                if (_routes.isEmpty)
                  Text(s.boardingStopNoRoutes)
                else ...[
                  DropdownButtonFormField<String>(
                    key: const ValueKey('boarding-route'),
                    initialValue: _routeId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.m40),
                    items: [
                      for (final route in _routes)
                        DropdownMenuItem(
                          value: route.id,
                          child: Text(
                            route.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => setState(() {
                            _routeId = value;
                            _stopId = null;
                          }),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: ValueKey('boarding-stop-$_routeId'),
                    initialValue: _stopId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: s.m153,
                      hintText: s.boardingStopNone,
                    ),
                    items: [
                      for (final item in _stops)
                        DropdownMenuItem(
                          value: item.id,
                          child: Text(
                            item.placeLabel,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _stopId = value),
                  ),
                  if (_stops.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(s.m86),
                    ),
                ],
                if (stop != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      '${stop.placeLabel}\n${s.m83}: ${stop.arrivalTime ?? arrivalTimeFromOffset(_route!.plannedDepartureTime, stop.plannedOffsetMinutes)}',
                    ),
                  ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ],
          ),
        ),
        actions: [
          if (!_loading && !_loadFailed && _current != null)
            TextButton(
              key: const ValueKey('boarding-remove'),
              onPressed: _saving ? null : () => _save(remove: true),
              child: Text(s.boardingStopRemove),
            ),
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(s.m62),
          ),
          FilledButton(
            key: const ValueKey('boarding-save'),
            onPressed: _loading || _saving || _loadFailed || stop == null
                ? null
                : _save,
            child: Text(s.m105),
          ),
        ],
      ),
    );
  }
}
