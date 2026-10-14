import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import '../admin/transport_editor_widgets.dart';
import '../app_dialog.dart';
import '../keyboard_action.dart';

Future<void> showDriverRouteAction(
  BuildContext context,
  AppController controller,
  DriverAssignment trip, {
  required bool handover,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DriverRouteActionDialog(
      controller: controller,
      trip: trip,
      handover: handover,
    ),
  );
  if (result == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          handover
              ? S.of(context).driverHandoverDone
              : S.of(context).driverDelaySent,
        ),
      ),
    );
    await controller.refreshDriverAssignments();
    if (handover) await controller.refreshHandoverRequests();
  }
}

class _DriverRouteActionDialog extends StatefulWidget {
  const _DriverRouteActionDialog({
    required this.controller,
    required this.trip,
    required this.handover,
  });
  final AppController controller;
  final DriverAssignment trip;
  final bool handover;
  @override
  State<_DriverRouteActionDialog> createState() =>
      _DriverRouteActionDialogState();
}

class _DriverRouteActionDialogState extends State<_DriverRouteActionDialog> {
  final _message = TextEditingController();
  final _customMinutes = TextEditingController();
  List<ReplacementDriver> _drivers = [];
  String? _driverId, _error;
  int? _minutes = 10;
  bool _loading = false, _saving = false;
  late final _token = widget.controller.token;
  @override
  void initState() {
    super.initState();
    if (widget.handover) _load();
  }

  @override
  void dispose() {
    _message.dispose();
    _customMinutes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_token == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final drivers = await widget.controller.repository.getReplacementDrivers(
        _token,
        widget.trip.id,
      );
      if (mounted) setState(() => _drivers = drivers);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is RepositoryException
              ? error.message
              : S.of(context).m462,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    if (_saving || _token == null || widget.controller.token != _token) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.handover) {
        await widget.controller.repository.handoverRoute(
          _token,
          widget.trip.id,
          _driverId!,
        );
      } else {
        await widget.controller.repository.sendRouteDelay(
          _token,
          widget.trip.id,
          minutes: _minutes,
          message: _message.text.trim().isEmpty ? null : _message.text.trim(),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is RepositoryException
              ? error.message
              : S.of(context).m462,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AppDialog(
      title: Text(
        widget.handover ? s.driverHandoverAction : s.driverDelayAction,
      ),
      icon: widget.handover
          ? Icons.swap_horiz_rounded
          : Icons.more_time_rounded,
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.trip.routeName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.trip.transportDirection == 'outbound' ? s.transportOutbound : s.transportInbound} · ${widget.trip.serviceDate} · ${widget.trip.departureDateTime == null ? '' : TimeOfDay.fromDateTime(widget.trip.departureDateTime!).format(context)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (widget.handover) ...[
              Text(s.driverHandoverHint),
              const SizedBox(height: 16),
              if (_loading)
                const LinearProgressIndicator()
              else if (_drivers.isEmpty)
                Text(s.driverNoReplacement)
              else
                TransportSearchField(
                  label: s.driverReplacement,
                  hint: s.transportDriverSearch,
                  icon: Icons.person_outline,
                  value: _driverId,
                  choices: [
                    for (final driver in _drivers)
                      TransportChoice(
                        id: driver.id,
                        title: driver.fullName,
                        icon: Icons.person_outline,
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _driverId = value),
                ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(children: [
                  const Icon(Icons.schedule_rounded),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s.driverDelayMinutes(_minutes ?? 0),
                    style: Theme.of(context).textTheme.titleSmall)),
                ]),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final minutes in [10, 15, 30, 60])
                    ChoiceChip(
                      label: Text(s.driverDelayMinutes(minutes)),
                      selected: _minutes == minutes,
                      onSelected: _saving
                          ? null
                          : (selected) => setState(() {
                              _minutes = selected ? minutes : null;
                              _customMinutes.clear();
                            }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _customMinutes,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                onChanged: (value) => setState(() {
                  final parsed = int.tryParse(value);
                  _minutes = parsed != null && parsed >= 1 && parsed <= 240
                      ? parsed : null;
                }),
                decoration: InputDecoration(
                  labelText: s.driverDelayMinutes(0),
                  prefixIcon: const Icon(Icons.edit_calendar_outlined),
                  helperText: '1–240 ${s.m330}',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _message,
                enabled: !_saving,
                maxLength: 500,
                minLines: 2,
                maxLines: 4,
                keyboardType: multilineKeyboardType,
                textInputAction: multilineInputAction,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: s.driverDelayMessage),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              if (widget.handover && _drivers.isEmpty)
                TextButton(
                  onPressed: _loading ? null : _load,
                  child: Text(s.m464),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(s.m62),
        ),
        FilledButton(
          onPressed:
              _saving ||
                  _loading ||
                  (widget.handover
                      ? _driverId == null
                      : _minutes == null && _message.text.trim().isEmpty)
              ? null
              : _send,
          child: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  widget.handover
                      ? s.driverHandoverSendRequest
                      : s.driverDelaySend,
                ),
        ),
      ],
    );
  }
}
