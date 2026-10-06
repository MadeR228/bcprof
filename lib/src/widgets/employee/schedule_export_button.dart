import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../app_dialog.dart';
import '../app_date_picker.dart';

class ScheduleExportButton extends StatelessWidget {
  const ScheduleExportButton({
    super.key,
    required this.controller,
    this.initialMonth,
  });
  final AppController controller;
  final DateTime? initialMonth;
  @override
  Widget build(BuildContext context) {
    void open() => showDialog<void>(
      context: context,
      builder: (_) =>
          _ExportDialog(controller: controller, initialMonth: initialMonth),
    );
    if (MediaQuery.sizeOf(context).width < 720) {
      return IconButton(
        key: const ValueKey('worker-schedule-export'),
        tooltip: S.of(context).scheduleExport,
        onPressed: open,
        icon: const Icon(Icons.picture_as_pdf_outlined),
      );
    }
    return OutlinedButton.icon(
      key: const ValueKey('worker-schedule-export'),
      icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
      label: Text(S.of(context).scheduleExport),
      onPressed: open,
    );
  }
}

class _ExportDialog extends StatefulWidget {
  const _ExportDialog({required this.controller, this.initialMonth});
  final AppController controller;
  final DateTime? initialMonth;
  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  late DateTime _month;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    final month = widget.initialMonth ?? DateTime.now();
    _month = DateTime(month.year, month.month);
  }

  Future<void> _export() async {
    final user = widget.controller.currentUser;
    final token = widget.controller.token;
    if (user == null || _busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await widget.controller.downloadShiftSchedulePdf(
        user: user,
        month: _month,
      );
      if (!mounted || widget.controller.token != token) return;
      if (bytes == null) {
        setState(() => _error = widget.controller.error);
        return;
      }
      final saved = await FilePicker.saveFile(
        dialogTitle: S.of(context).scheduleExport,
        fileName:
            'rozpis-smen-${user.login}-${dateOnly(_month).substring(0, 7)}.pdf',
        mimeType: 'application/pdf',
        bytes: bytes,
      );
      if (mounted && saved != null) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = S.of(context).m185);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AppDialog(
      title: Text(S.of(context).scheduleExport),
      icon: Icons.picture_as_pdf_outlined,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(
              MaterialLocalizations.of(context).formatMonthYear(_month),
            ),
            onPressed: _busy
                ? null
                : () async {
                    final date = await showAppDatePicker(
                      context: context,
                      initialDate: _month,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2200),
                    );
                    if (date != null && mounted) {
                      setState(() => _month = DateTime(date.year, date.month));
                    }
                  },
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (_busy) const LinearProgressIndicator(),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(S.of(context).m62),
        ),
        FilledButton(
          onPressed: _busy ? null : _export,
          child: Text(S.of(context).scheduleExport),
        ),
      ],
    ),
  );
}
