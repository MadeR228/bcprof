import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../app_dialog.dart';
import '../keyboard_action.dart';

Future<bool> showRequestRejectionDialog(
  BuildContext context, {
  required AppController controller,
  required String subject,
  required Future<bool> Function(String? note) onSubmit,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RejectionDialog(
        controller: controller,
        subject: subject,
        onSubmit: onSubmit,
      ),
    ) ??
    false;

class _RejectionDialog extends StatefulWidget {
  const _RejectionDialog({
    required this.controller,
    required this.subject,
    required this.onSubmit,
  });
  final AppController controller;
  final String subject;
  final Future<bool> Function(String? note) onSubmit;

  @override
  State<_RejectionDialog> createState() => _RejectionDialogState();
}

class _RejectionDialogState extends State<_RejectionDialog> {
  String _note = '';
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final success = await widget.onSubmit(
      _note.trim().isEmpty ? null : _note.trim(),
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = widget.controller.error ?? S.of(context).requestReviewFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return PopScope(
      canPop: !_busy,
      child: AppDialog(
        icon: Icons.edit_note_rounded,
        key: const ValueKey('request-rejection-dialog'),
        scrollable: true,
        title: Text(s.requestRejectTitle),
        content: SizedBox(
          width: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.subject),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('request-rejection-note'),
                enabled: !_busy,
                minLines: 3,
                maxLines: 5,
                keyboardType: multilineKeyboardType,
                textInputAction: multilineInputAction,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (value) => _note = value,
                decoration: InputDecoration(
                  labelText: s.requestOptionalComment,
                  hintText: s.requestRejectionHint,
                  alignLabelWithHint: true,
                ),
              ),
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
            key: const ValueKey('request-rejection-cancel'),
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const ValueKey('request-rejection-submit'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(s.reject),
          ),
        ],
      ),
    );
  }
}
