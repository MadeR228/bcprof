import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../app_dialog.dart';

Future<void> showOvertimeRequestDialog(
  BuildContext context,
  AppController controller,
) async {
  final sent = await showDialog<bool>(
    context: context,
    builder: (_) => _OvertimeRequestDialog(controller: controller),
  );
  if (context.mounted && sent == true) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.of(context).overtimeRequestSent)));
  }
}

class _OvertimeRequestDialog extends StatefulWidget {
  const _OvertimeRequestDialog({required this.controller});
  final AppController controller;
  @override
  State<_OvertimeRequestDialog> createState() => _OvertimeRequestDialogState();
}

class _OvertimeRequestDialogState extends State<_OvertimeRequestDialog> {
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  ShiftType? _shift;
  TimeOfDay? _actualEnd;
  String _note = '';
  String? _error;
  bool _loading = true;
  bool _saving = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _loadShift();
  }

  Future<void> _loadShift() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _shift = null;
      _actualEnd = null;
      _error = null;
    });
    try {
      final schedule = await widget.controller.repository.getShiftSchedule(
        widget.controller.token!,
        from: _date,
        days: 1,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _shift = schedule.items.firstOrNull?.baseShift;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _error = S.of(context).overtimeScheduleFailed;
      });
    }
  }

  int? get _minutes {
    if (_shift == null || _actualEnd == null) return null;
    final end = _shift!.plannedEndClock.split(':').map(int.parse).toList();
    return (_actualEnd!.hour * 60 +
            _actualEnd!.minute -
            end[0] * 60 -
            end[1] +
            1440) %
        1440;
  }

  Future<void> _submit() async {
    if (_saving ||
        _shift == null ||
        _minutes == null ||
        _minutes! < 1 ||
        _minutes! > 720) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final time =
        '${_actualEnd!.hour.toString().padLeft(2, '0')}:${_actualEnd!.minute.toString().padLeft(2, '0')}';
    final success = await widget.controller.requestOvertime(
      workDate: dateOnly(_date),
      actualEndTime: time,
      requestNote: _note,
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).requestReviewFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final minutes = _minutes;
    final valid = minutes != null && minutes > 0 && minutes <= 720;
    return PopScope(
      canPop: !_saving,
      child: AppDialog(
        icon: Icons.more_time_rounded,
        key: const ValueKey('overtime-request-dialog'),
        scrollable: true,
        title: Text(s.requestOvertime),
        content: SizedBox(
          width: 440,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.overtimeRequestHint),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                key: const ValueKey('overtime-request-date'),
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  s.requestShiftDate(
                    MaterialLocalizations.of(context).formatMediumDate(_date),
                  ),
                ),
                onPressed: _saving
                    ? null
                    : () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _date,
                          firstDate: DateTime(2000),
                          lastDate: DateUtils.dateOnly(DateTime.now()),
                        );
                        if (!mounted || date == null) return;
                        _date = date;
                        await _loadShift();
                      },
              ),
              const SizedBox(height: 12),
              if (_loading)
                const LinearProgressIndicator()
              else if (_shift == null)
                Text(_error ?? s.overtimeNoShift)
              else ...[
                Text(
                  '${_shift!.name} · ${_shift!.scheduleLabel}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const ValueKey('overtime-actual-end'),
                  icon: const Icon(Icons.more_time_rounded),
                  label: Text(
                    _actualEnd == null
                        ? s.overtimeActualEnd
                        : '${s.overtimeActualEnd}: ${MaterialLocalizations.of(context).formatTimeOfDay(_actualEnd!, alwaysUse24HourFormat: true)}',
                  ),
                  onPressed: _saving
                      ? null
                      : () async {
                          final parts = _shift!.plannedEndClock
                              .split(':')
                              .map(int.parse)
                              .toList();
                          final time = await showTimePicker(
                            context: context,
                            initialTime:
                                _actualEnd ??
                                TimeOfDay(hour: parts[0], minute: parts[1]),
                            builder: (context, child) => MediaQuery(
                              data: MediaQuery.of(
                                context,
                              ).copyWith(alwaysUse24HourFormat: true),
                              child: child!,
                            ),
                          );
                          if (mounted && time != null) {
                            setState(() => _actualEnd = time);
                          }
                        },
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final hours in [1, 2, 4])
                      ActionChip(
                        key: ValueKey('overtime-add-$hours'),
                        label: Text(s.overtimePlusHours(hours)),
                        onPressed: _saving
                            ? null
                            : () {
                                final parts = _shift!.plannedEndClock
                                    .split(':')
                                    .map(int.parse)
                                    .toList();
                                setState(
                                  () => _actualEnd = TimeOfDay(
                                    hour: (parts[0] + hours) % 24,
                                    minute: parts[1],
                                  ),
                                );
                              },
                      ),
                  ],
                ),
                if (minutes != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      valid
                          ? s.overtimeRequestedMinutes(
                              formatWorkedMinutes(minutes),
                            )
                          : s.overtimeInvalidTime,
                      key: const ValueKey('overtime-request-total'),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: valid
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('overtime-request-note'),
                  enabled: !_saving,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 1000,
                  onChanged: (value) => _note = value,
                  decoration: InputDecoration(
                    labelText: s.requestOptionalComment,
                    alignLabelWithHint: true,
                  ),
                ),
              ],
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const ValueKey('overtime-request-submit'),
            onPressed: _saving || _loading || !valid ? null : _submit,
            child: Text(s.requestSend),
          ),
        ],
      ),
    );
  }
}
