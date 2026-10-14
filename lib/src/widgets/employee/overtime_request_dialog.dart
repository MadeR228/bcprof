import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../app_dialog.dart';
import '../app_date_picker.dart';
import '../keyboard_action.dart';
import '../overtime_times.dart';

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
  /// How far ahead a shift can be chosen; the same as for an extra shift.
  static const _daysAhead = 90;

  DateTime _date = DateUtils.dateOnly(DateTime.now());
  ShiftType? _shift;
  OvertimeTimes _times = const OvertimeTimes();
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
      _times = const OvertimeTimes();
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

  Future<void> _submit() async {
    final shift = _shift;
    if (_saving || shift == null || !_times.isValidFor(shift)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final success = await widget.controller.requestOvertime(
      workDate: dateOnly(_date),
      actualStartTime: _times.startClock,
      actualEndTime: _times.endClock(shift),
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
    final colors = Theme.of(context).colorScheme;
    final shift = _shift;
    final valid = shift != null && _times.isValidFor(shift);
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
              const SizedBox(height: 4),
              OvertimeShiftDateField(
                key: const ValueKey('overtime-request-date'),
                date: _date,
                shift: shift,
                onTap: _saving
                    ? null
                    : () async {
                        // A shift still to come can be asked for as well as
                        // one that is over.
                        final today = DateUtils.dateOnly(DateTime.now());
                        final date = await showAppDatePicker(
                          context: context,
                          initialDate: _date,
                          firstDate: DateTime(2000),
                          lastDate: today.add(const Duration(days: _daysAhead)),
                        );
                        if (!mounted || date == null) return;
                        _date = date;
                        await _loadShift();
                      },
              ),
              const SizedBox(height: 14),
              if (_loading)
                const LinearProgressIndicator()
              else if (shift == null)
                Text(_error ?? s.overtimeNoShift)
              else ...[
                OvertimeTimesEditor(
                  shift: shift,
                  times: _times,
                  enabled: !_saving,
                  totalLabel: s.overtimeTotalLabel,
                  emptyHint: s.overtimeEmptyHint,
                  onChanged: (times) => setState(() => _times = times),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey('overtime-request-note'),
                  enabled: !_saving,
                  minLines: 2,
                  maxLines: 4,
                  keyboardType: multilineKeyboardType,
                  textInputAction: multilineInputAction,
                  maxLength: 1000,
                  onChanged: (value) => _note = value,
                  decoration: InputDecoration(
                    labelText: s.requestOptionalComment,
                    alignLabelWithHint: true,
                  ),
                ),
              ],
              if (_error != null && shift != null)
                Text(_error!, style: TextStyle(color: colors.error)),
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
