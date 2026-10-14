import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../app_dialog.dart';
import '../app_date_picker.dart';
import '../keyboard_action.dart';

Future<void> showSickLeaveDialog(
  BuildContext context,
  AppController controller, {
  SickLeaveRequest? request,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _SickLeaveDialog(controller: controller, request: request),
);

class _SickLeaveDialog extends StatefulWidget {
  const _SickLeaveDialog({required this.controller, this.request});
  final AppController controller;
  final SickLeaveRequest? request;
  @override
  State<_SickLeaveDialog> createState() => _SickLeaveDialogState();
}

class _SickLeaveDialogState extends State<_SickLeaveDialog> {
  late final String? _session = widget.controller.token;
  late DateTime _from =
      DateTime.tryParse(widget.request?.from ?? '') ??
      DateUtils.dateOnly(DateTime.now());
  late DateTime _through =
      DateTime.tryParse(widget.request?.through ?? '') ?? _from;
  Uint8List? _photo;
  bool _busy = false;
  String? _error;
  String _note = '';
  Future<void> _pickPhoto() async {
    setState(() => _busy = true);
    try {
      final selected = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (!mounted) return;
      if (selected.isNotEmpty) {
        final file = selected.single;
        final size = await file.length();
        if (!mounted) return;
        if (size > 5 * 1024 * 1024) {
          setState(() => _error = S.of(context).sickLeavePhotoLimit);
        } else {
          final bytes = await file.readAsBytes();
          if (mounted) {
            setState(() {
              _photo = bytes;
              _error = null;
            });
          }
        }
      }
    } catch (_) {
      if (mounted) setState(() => _error = S.of(context).sickLeavePhotoFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save([bool? approved]) async {
    if (_busy || widget.controller.token != _session) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final success = widget.request == null
        ? await widget.controller.requestSickLeave(
            from: dateOnly(_from),
            through: dateOnly(_through),
            note: _note,
            photo: _photo,
          )
        : await widget.controller.reviewSickLeave(
            widget.request!,
            approved: approved!,
            note: _note,
          );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = widget.controller.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final request = widget.request;
    return PopScope(
      canPop: !_busy,
      child: AppDialog(
        key: const ValueKey('sick-leave-dialog'),
        icon: Icons.medical_services_outlined,
        title: Text(s.sickLeaveRequest),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (request != null)
                Text(
                  '${request.userName}\n${request.from} — ${request.through}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              if (request == null) ...[
                Text(s.sickLeaveHint),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const ValueKey('sick-leave-dates'),
                  icon: const Icon(Icons.date_range_outlined),
                  label: Text('${dateOnly(_from)} — ${dateOnly(_through)}'),
                  onPressed: _busy
                      ? null
                      : () async {
                          final range = await showAppDateRangePicker(
                            context: context,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2200),
                            initialDateRange: DateTimeRange(
                              start: _from,
                              end: _through,
                            ),
                          );
                          if (range != null && mounted) {
                            setState(() {
                              _from = range.start;
                              _through = range.end;
                            });
                          }
                        },
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey('sick-leave-photo'),
                  onPressed: _busy ? null : _pickPhoto,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(s.sickLeaveAttach),
                ),
                Text(
                  s.sickLeavePhotoLimit,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_photo != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      _photo!,
                      height: 180,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Text(s.sickLeavePhotoFailed),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () => setState(() => _photo = null),
                    icon: const Icon(Icons.close),
                    label: Text(s.sickLeaveRemovePhoto),
                  ),
                ],
              ],
              if (request?.requestNote?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(request!.requestNote!),
                ),
              if (request?.hasPhoto == true)
                SickLeavePhotoButton(
                  controller: widget.controller,
                  request: request!,
                ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('sick-leave-note'),
                enabled: !_busy,
                maxLength: 1000,
                minLines: 2,
                maxLines: 4,
                keyboardType: multilineKeyboardType,
                textInputAction: multilineInputAction,
                onChanged: (v) => _note = v,
                decoration: InputDecoration(
                  labelText: s.requestOptionalComment,
                ),
              ),
              Text(
                s.sickLeavePrivacy,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_busy) const LinearProgressIndicator(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(s.m62),
          ),
          if (request != null)
            OutlinedButton(
              onPressed: _busy ? null : () => _save(false),
              child: Text(s.requestStatusRejected),
            ),
          FilledButton(
            key: const ValueKey('sick-leave-submit'),
            onPressed: _busy
                ? null
                : () => _save(request == null ? null : true),
            child: Text(request == null ? s.m105 : s.requestStatusApproved),
          ),
        ],
      ),
    );
  }
}

class SickLeavePhotoButton extends StatefulWidget {
  const SickLeavePhotoButton({
    super.key,
    required this.controller,
    required this.request,
  });
  final AppController controller;
  final SickLeaveRequest request;
  @override
  State<SickLeavePhotoButton> createState() => _SickLeavePhotoButtonState();
}

class _SickLeavePhotoButtonState extends State<SickLeavePhotoButton> {
  bool _loading = false;
  Future<void> _open() async {
    final token = widget.controller.token;
    if (token == null) return;
    setState(() => _loading = true);
    try {
      final bytes = await widget.controller.repository.getSickLeavePhoto(
        token,
        widget.request.id,
      );
      if (!mounted || widget.controller.token != token) return;
      await showDialog<void>(
        context: context,
        builder: (context) => ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) => AppDialog(
            title: Text(S.of(context).sickLeavePhoto),
            scrollable: false,
            content: SizedBox(
              width: 600,
              height: MediaQuery.sizeOf(context).height * .65,
              child: widget.controller.token == token
                  ? InteractiveViewer(
                      minScale: .5,
                      maxScale: 5,
                      child: Image.memory(bytes, fit: BoxFit.contain),
                    )
                  : const SizedBox.shrink(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(MaterialLocalizations.of(context).closeButtonLabel),
              ),
            ],
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.of(context).sickLeavePhotoFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: _loading ? null : _open,
    icon: const Icon(Icons.image_outlined),
    label: Text(S.of(context).sickLeavePhoto),
  );
}
