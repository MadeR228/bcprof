import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart' show dateOnly;
import '../../models/transport_models.dart';
import 'admin_components.dart';
import 'stop_widgets.dart';
import '../app_date_picker.dart';

/// Gives a worker a stop of the shared list from a date on, and shows the
/// stops the worker has had. The stop depends on no route and on no
/// workplace; a move adds a period and leaves the earlier ones as they were.
Future<void> showAdminBoardingStopDialog(
  BuildContext context,
  AppController controller, {
  required String userId,
  required String userName,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _BoardingStopDialog(
      controller: controller,
      userId: userId,
      userName: userName,
    ),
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
  const _BoardingStopDialog({
    required this.controller,
    required this.userId,
    required this.userName,
  });
  final AppController controller;
  final String userId;
  final String userName;

  @override
  State<_BoardingStopDialog> createState() => _BoardingStopDialogState();
}

class _BoardingStopDialogState extends State<_BoardingStopDialog> {
  bool _loading = true;
  bool _saving = false;
  bool _loadFailed = false;
  String? _error;
  List<UserStopAssignment> _history = const [];
  TransportStop? _stop;
  late DateTime _from = _today;

  static DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  UserStopAssignment? get _current =>
      _history.where((item) => item.isCurrent).firstOrNull;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final history = await widget.controller.getUserStops(widget.userId);
      if (!mounted) return;
      setState(() {
        _history = history;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _pickStop() async {
    final stop = await showStopPicker(
      context,
      widget.controller,
      selectedId: _stop?.id ?? _current?.stopId,
    );
    if (stop != null && mounted) setState(() => _stop = stop);
  }

  Future<void> _pickFrom() async {
    final value = await showAppDatePicker(
      context: context,
      initialDate: _from,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (value != null && mounted) setState(() => _from = value);
  }

  Future<void> _save() async {
    final stop = _stop;
    if (stop == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final success = await widget.controller.setUserStop(
      widget.userId,
      stopId: stop.id,
      validFrom: dateOnly(_from),
    );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error;
      });
    }
  }

  Future<void> _remove() async {
    final current = _current;
    if (current == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final success = await widget.controller.endUserStop(
      widget.userId,
      current.id,
    );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, false);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error;
      });
    }
  }

  String _date(String iso) {
    final date = DateTime.tryParse(iso);
    return date == null ? iso : DateFormat('dd.MM.yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final current = _current;
    final chosen = _stop;
    return AdminDialog(
      title: Text(s.boardingStopTitle),
      content: SizedBox(
        width: 460,
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            : _loadFailed
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(s.stopsLoadFailed),
                  TextButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(s.retryAction),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(widget.userName, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(s.userStopHint, style: muted),
                  const SizedBox(height: 14),
                  InkWell(
                    key: const ValueKey('user-stop-choose'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: _saving ? null : _pickStop,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: s.boardingStop,
                        prefixIcon: const Icon(Icons.place_outlined),
                        suffixIcon: const Icon(Icons.search_rounded),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            chosen?.name ??
                                current?.stopName ??
                                s.boardingStopNone,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if ((chosen?.addressLabel ??
                                  current?.addressLabel ??
                                  '')
                              .isNotEmpty)
                            Text(
                              chosen?.addressLabel ??
                                  current?.addressLabel ??
                                  '',
                              style: muted,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    key: const ValueKey('user-stop-from'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: _saving ? null : _pickFrom,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: s.userStopFrom,
                        prefixIcon: const Icon(Icons.event_outlined),
                      ),
                      child: Text(DateFormat('dd.MM.yyyy').format(_from)),
                    ),
                  ),
                  if (_history.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(s.userStopHistory, style: theme.textTheme.labelLarge),
                    const SizedBox(height: 4),
                    for (final item in _history.take(6))
                      Padding(
                        key: ValueKey('user-stop-period-${item.id}'),
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              item.isCurrent
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              size: 16,
                              color: item.isCurrent
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outline,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${item.stopName} · ${_date(item.validFrom)} — ${item.validUntil == null ? s.userStopOpenEnd : _date(item.validUntil!)}',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                ],
              ),
      ),
      actions: [
        if (current != null)
          TextButton(
            key: const ValueKey('user-stop-remove'),
            onPressed: _saving ? null : _remove,
            child: Text(s.boardingStopRemove),
          ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(s.m62),
        ),
        FilledButton(
          key: const ValueKey('user-stop-save'),
          onPressed: _saving || chosen == null ? null : _save,
          child: Text(s.m105),
        ),
      ],
    );
  }
}
