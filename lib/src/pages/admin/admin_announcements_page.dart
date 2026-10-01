import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/announcement_models.dart';
import '../../models/models.dart';
import '../../notifications/announcement_request_id.dart';
import '../../widgets/theme/surface_theme.dart';

class AdminAnnouncementsPage extends StatefulWidget {
  const AdminAnnouncementsPage({super.key, required this.controller});
  final AppController controller;
  @override
  State<AdminAnnouncementsPage> createState() => _AdminAnnouncementsPageState();
}

class _AdminAnnouncementsPageState extends State<AdminAnnouncementsPage> {
  final _message = TextEditingController();
  final _search = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _selected = <String>{};
  String _mode = 'all';
  String? _workplaceId, _shiftTypeId, _error, _requestId;
  late final String? _userId;
  late final String? _token;
  DateTime _date = DateTime.now();
  AnnouncementPreview? _preview;
  bool _busy = false;
  int _generation = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _userId = widget.controller.currentUser?.id;
    _token = widget.controller.token;
    widget.controller.addListener(_checkSession);
  }

  void _checkSession() {
    if (!_sameSession && !_closing) {
      _closing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context);
        }
      });
    }
  }

  bool get _sameSession =>
      mounted &&
      _token != null &&
      widget.controller.token == _token &&
      widget.controller.currentUser?.id == _userId &&
      widget.controller.activeExperienceKind == AccountKind.admin;
  @override
  void dispose() {
    widget.controller.removeListener(_checkSession);
    _message.dispose();
    _search.dispose();
    super.dispose();
  }

  void _changed(VoidCallback update) => setState(() {
    update();
    _preview = null;
    _requestId = null;
    _error = null;
    _generation++;
  });
  AnnouncementAudience get _audience => AnnouncementAudience(
    mode: _mode,
    workplaceId: _mode == 'group' ? _workplaceId : null,
    shiftTypeId: _mode == 'group' ? _shiftTypeId : null,
    date: _mode == 'group' && _shiftTypeId != null ? dateOnly(_date) : null,
    userIds: _mode == 'users' ? (_selected.toList()..sort()) : const [],
  );

  Future<void> _previewRecipients() async {
    if (_form.currentState?.validate() != true) return;
    if ((_mode == 'group' && _workplaceId == null && _shiftTypeId == null) ||
        (_mode == 'users' && _selected.isEmpty)) {
      setState(() => _error = S.of(context).announcementAudienceRequired);
      return;
    }
    FocusScope.of(context).unfocus();
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final preview = await widget.controller.repository.previewAnnouncement(
        widget.controller.token!,
        _audience,
      );
      if (_sameSession && generation == _generation) {
        final requestId = newAnnouncementRequestId();
        setState(() {
          _preview = preview;
          _requestId = requestId;
          if (preview.items.isEmpty) {
            _error = S.of(context).announcementNoRecipients;
          }
        });
      }
    } on RepositoryException catch (error) {
      if (_sameSession) setState(() => _error = error.message);
    } catch (_) {
      if (_sameSession) {
        setState(() {
          _preview = null;
          _requestId = null;
          _error = S.of(context).announcementPrepareFailed;
        });
      }
    } finally {
      if (_sameSession) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    final preview = _preview;
    if (_busy ||
        preview == null ||
        preview.items.isEmpty ||
        _requestId == null) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final count = await widget.controller.repository.sendAnnouncement(
        widget.controller.token!,
        audience: _audience,
        message: _message.text.trim(),
        requestId: _requestId!,
        recipientRevision: preview.recipientRevision,
      );
      if (!mounted || !_sameSession) return;
      _changed(() {
        _message.clear();
        _selected.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context).announcementSent(count))),
      );
      await widget.controller.notifications.refresh();
    } on RepositoryException catch (error) {
      if (_sameSession) {
        setState(() {
          _error = error.message;
          if (error.statusCode == 409) {
            _preview = null;
            _requestId = null;
          }
        });
      }
    } finally {
      if (_sameSession) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context), controller = widget.controller;
    final users = controller.users.where((user) => user.active).toList();
    final query = _search.text.trim().toLowerCase();
    final matches = users
        .where(
          (user) =>
              query.isNotEmpty &&
              [
                user.displayName,
                user.login,
                user.workplaceName ?? '',
              ].any((value) => value.toLowerCase().contains(query)),
        )
        .toList();
    return Theme(
      data: compactSurfaceTheme(Theme.of(context)),
      child: Scaffold(
        appBar: AppBar(title: Text(s.announcementTitle)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          key: const ValueKey('announcement-message'),
                          controller: _message,
                          enabled: !_busy,
                          minLines: 4,
                          maxLines: 8,
                          maxLength: 2000,
                          decoration: InputDecoration(
                            labelText: s.announcementMessage,
                            alignLabelWithHint: true,
                          ),
                          onChanged: (_) => _changed(() {}),
                          validator: (value) =>
                              (value?.trim().isEmpty ?? true) ||
                                  (value?.length ?? 0) > 2000
                              ? s.announcementMessageRequired
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Column(
                          key: const ValueKey('announcement-audience'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              s.announcementAudience,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            for (final option in [
                              ('all', s.announcementAll, Icons.public_rounded),
                              (
                                'group',
                                s.announcementGroup,
                                Icons.groups_outlined,
                              ),
                              (
                                'users',
                                s.announcementUsers,
                                Icons.person_outline,
                              ),
                            ])
                              Card(
                                margin: const EdgeInsets.only(bottom: 6),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  key: ValueKey(
                                    'announcement-audience-${option.$1}',
                                  ),
                                  leading: Icon(option.$3),
                                  title: Text(option.$2),
                                  selected: _mode == option.$1,
                                  trailing: Icon(
                                    _mode == option.$1
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off,
                                  ),
                                  onTap: _busy
                                      ? null
                                      : () => _changed(() => _mode = option.$1),
                                ),
                              ),
                          ],
                        ),
                        if (_mode == 'group') ...[
                          const SizedBox(height: 12),
                          Text(
                            s.announcementGroupHint,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            key: const ValueKey('announcement-workplace'),
                            initialValue: _workplaceId ?? '',
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: s.announcementWorkplace,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: '',
                                child: Text(s.announcementAny),
                              ),
                              for (final workplace in controller.workplaces)
                                DropdownMenuItem(
                                  value: workplace.id,
                                  child: Text(
                                    workplace.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: _busy
                                ? null
                                : (value) => _changed(
                                    () => _workplaceId = value == ''
                                        ? null
                                        : value,
                                  ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            key: const ValueKey('announcement-shift'),
                            initialValue: _shiftTypeId ?? '',
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: s.announcementShift,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: '',
                                child: Text(s.announcementAny),
                              ),
                              for (final shift in controller.shiftTypes.where(
                                (shift) => shift.active,
                              ))
                                DropdownMenuItem(
                                  value: shift.id,
                                  child: Text(
                                    '${shift.name} · ${shift.scheduleLabel}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: _busy
                                ? null
                                : (value) => _changed(
                                    () => _shiftTypeId = value == ''
                                        ? null
                                        : value,
                                  ),
                          ),
                          if (_shiftTypeId != null)
                            OutlinedButton.icon(
                              key: const ValueKey('announcement-date'),
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      final date = await showDatePicker(
                                        context: context,
                                        initialDate: _date,
                                        firstDate: DateTime(1900),
                                        lastDate: DateTime(2200),
                                      );
                                      if (date != null && mounted) {
                                        _changed(() => _date = date);
                                      }
                                    },
                              icon: const Icon(Icons.calendar_month_outlined),
                              label: Text(
                                '${s.announcementDate}: ${MaterialLocalizations.of(context).formatMediumDate(_date)}',
                              ),
                            ),
                        ],
                        if (_mode == 'users') ...[
                          const SizedBox(height: 12),
                          TextField(
                            key: const ValueKey('announcement-user-search'),
                            controller: _search,
                            enabled: !_busy,
                            decoration: InputDecoration(
                              labelText: s.announcementSearch,
                              prefixIcon: const Icon(Icons.search),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 8),
                          Text(s.announcementSelected(_selected.length)),
                          Wrap(
                            spacing: 6,
                            children: [
                              for (final user in users.where(
                                (user) => _selected.contains(user.id),
                              ))
                                InputChip(
                                  label: Text(user.displayName),
                                  onDeleted: _busy
                                      ? null
                                      : () => _changed(
                                          () => _selected.remove(user.id),
                                        ),
                                ),
                            ],
                          ),
                          for (final user in matches.take(50))
                            CheckboxListTile(
                              key: ValueKey('announcement-user-${user.id}'),
                              contentPadding: EdgeInsets.zero,
                              value: _selected.contains(user.id),
                              title: Text(user.displayName),
                              subtitle: Text(
                                [
                                  user.login,
                                  user.workplaceName,
                                ].whereType<String>().join(' · '),
                              ),
                              onChanged: _busy
                                  ? null
                                  : (selected) => _changed(() {
                                      if (selected == true) {
                                        _selected.add(user.id);
                                      } else {
                                        _selected.remove(user.id);
                                      }
                                    }),
                            ),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          s.announcementDeliveryHint,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              _error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          key: const ValueKey('announcement-preview'),
                          onPressed: _busy ? null : _previewRecipients,
                          icon: const Icon(Icons.people_outline),
                          label: Text(s.announcementPreview),
                        ),
                        if (_preview != null)
                          Card(
                            child: ExpansionTile(
                              key: ValueKey(_preview!.recipientRevision),
                              title: Text(
                                s.announcementRecipients(
                                  _preview!.items.length,
                                ),
                              ),
                              children: [
                                for (final person in _preview!.items)
                                  ListTile(
                                    dense: true,
                                    title: Text(person.fullName),
                                    subtitle: Text(
                                      [
                                        person.login,
                                        person.workplaceName,
                                      ].whereType<String>().join(' · '),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        FilledButton.icon(
                          key: const ValueKey('announcement-send'),
                          onPressed:
                              _busy ||
                                  _requestId == null ||
                                  (_preview?.items.isEmpty ?? true)
                              ? null
                              : _send,
                          icon: _busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_outlined),
                          label: Text(
                            s.announcementSend(_preview?.items.length ?? 0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
