import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/announcement_models.dart';
import '../../models/models.dart';
import '../../notifications/announcement_request_id.dart';
import '../../widgets/admin/option_picker.dart';
import '../../widgets/admin/trip_form_widgets.dart';
import '../../widgets/admin/workplace_picker.dart';
import '../../widgets/debounce.dart';
import '../../widgets/keyboard_action.dart';
import '../../widgets/theme/surface_theme.dart';
import '../../widgets/app_date_picker.dart';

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

  /// Active shifts of the chosen workplace plus global ones; every active
  /// shift while no workplace narrows the audience.
  List<ShiftType> get _shiftChoices => widget.controller.shiftTypes
      .where(
        (shift) =>
            shift.active &&
            (_workplaceId == null ||
                shift.workplaceId == null ||
                shift.workplaceId == _workplaceId),
      )
      .toList(growable: false);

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
      widget.controller.sameSession(
        token: _token,
        userId: _userId,
        kind: AccountKind.admin,
      );
  @override
  void dispose() {
    widget.controller.removeListener(_checkSession);
    _findGeneration += 1;
    _findDebounce.cancel();
    _message.dispose();
    _search.dispose();
    super.dispose();
  }

  // The active people a typed text refers to. The server finds them: the
  // page keeps no list of the staff to look through.
  List<AppUser> _matches = const [];
  late final _findDebounce = Debounce(widget.controller.searchDelay);
  int _findGeneration = 0;

  void _findPeople(String text) {
    final generation = ++_findGeneration;
    if (text.trim().isEmpty) {
      _findDebounce.cancel();
      setState(() => _matches = const []);
      return;
    }
    _findDebounce.run(() async {
      final found = await widget.controller.findUsers(text, limit: 50);
      // An answer to an older text must not replace a newer one.
      if (!mounted || generation != _findGeneration) return;
      setState(() => _matches = found.items);
    });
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

  Future<void> _pickDate() async {
    final date = await showAppDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (date != null && mounted) _changed(() => _date = date);
  }

  /// The people the message goes to as far as they are known: those the
  /// check found, or, before it, the people chosen by hand.
  List<_Recipient> get _recipients {
    if (_preview case final preview?) {
      return [
        for (final person in preview.items)
          _Recipient(
            id: person.id,
            name: person.fullName,
            details: [
              person.login,
              ?person.workplaceName,
            ].where((part) => part.isNotEmpty).join(' · '),
          ),
      ];
    }
    if (_mode != 'users') return const [];
    return [
      // Chosen from search answers, so each is known.
      for (final user
          in _selected.map(widget.controller.knownUser).whereType<AppUser>())
        _Recipient(
          id: user.id,
          name: user.displayName,
          details: [
            user.login,
            ?user.workplaceName,
          ].where((part) => part.isNotEmpty).join(' · '),
        ),
    ];
  }

  void _remove(String id) => _changed(() => _selected.remove(id));

  @override
  Widget build(BuildContext context) => Theme(
    data: tripFormTheme(Theme.of(context)),
    child: Builder(builder: _page),
  );

  Widget _page(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    // The recipients stand beside the message where there is room.
    final wide = width >= 900;
    final phone = width < 720;
    final muted = tripHintText(colors);
    final locale = Localizations.localeOf(context).toString();
    final number = NumberFormat.decimalPattern(locale);
    final preview = _preview;
    final recipients = _recipients;
    final removable = _mode == 'users';
    final shown = recipients.take(phone ? 3 : 4).toList();
    final count =
        preview?.items.length ??
        (_mode == 'users' && _selected.isNotEmpty ? _selected.length : null);

    Widget card(Widget child, {EdgeInsets? padding}) => Container(
      padding: padding ?? EdgeInsets.all(phone ? 16 : 24),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: tripFormHairline(colors)),
        borderRadius: BorderRadius.circular(phone ? 18 : 20),
      ),
      child: child,
    );

    final message = TripSection(
      title: s.announcementMessage,
      children: [
        TextFormField(
          key: const ValueKey('announcement-message'),
          controller: _message,
          enabled: !_busy,
          minLines: 6,
          maxLines: 10,
          keyboardType: multilineKeyboardType,
          textInputAction: multilineInputAction,
          maxLength: 2000,
          style: const TextStyle(fontSize: 15, height: 22 / 15),
          decoration: InputDecoration(
            fillColor: colors.surfaceContainerLow,
            contentPadding: const EdgeInsets.all(14),
          ),
          buildCounter:
              (
                context, {
                required currentLength,
                required isFocused,
                maxLength,
              }) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '$currentLength / $maxLength',
                  style: muted.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          onChanged: (_) => _changed(() {}),
          validator: (value) =>
              (value?.trim().isEmpty ?? true) || (value?.length ?? 0) > 2000
              ? s.announcementMessageRequired
              : null,
        ),
      ],
    );

    Widget tile(String mode, String label, IconData icon) {
      final chosen = _mode == mode;
      final tone = chosen ? colors.primary : colors.onSurfaceVariant;
      final text = Text(
        label,
        style: TextStyle(
          fontSize: 15,
          height: 19 / 15,
          fontWeight: FontWeight.w600,
          color: colors.onSurface,
        ),
      );
      return Semantics(
        button: true,
        selected: chosen,
        child: Material(
          color: chosen
              ? colors.primary.withValues(alpha: .1)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: chosen ? colors.primary : colors.outlineVariant,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('announcement-audience-$mode'),
            onTap: _busy ? null : () => _changed(() => _mode = mode),
            child: phone
                ? ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Icon(icon, size: 22, color: tone),
                          const SizedBox(width: 12),
                          Expanded(child: text),
                        ],
                      ),
                    ),
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 88),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(icon, size: 22, color: tone),
                          const SizedBox(height: 10),
                          text,
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      );
    }

    final tiles = [
      tile('all', s.announcementAll, Icons.public_rounded),
      tile('group', s.announcementGroup, Icons.groups_outlined),
      tile('users', s.announcementUsers, Icons.person_outline),
    ];

    final workplace = TripLabeled(
      label: s.announcementWorkplace,
      child: WorkplacePicker(
        key: const ValueKey('announcement-workplace'),
        workplaces: widget.controller.workplaces,
        value: _workplaceId ?? '',
        label: s.announcementWorkplace,
        allTitle: s.announcementAny,
        allSubtitle: '',
        showLabel: false,
        enabled: !_busy,
        onChanged: (value) => _changed(() {
          _workplaceId = value.isEmpty ? null : value;
          // A shift of another workplace cannot stay selected.
          if (!_shiftChoices.any((shift) => shift.id == _shiftTypeId)) {
            _shiftTypeId = null;
          }
        }),
      ),
    );
    final shift = TripLabeled(
      label: s.announcementShift,
      child: OptionPicker(
        key: const ValueKey('announcement-shift'),
        keyPrefix: 'announcement-shift',
        options: [
          for (final shift in _shiftChoices)
            PickerOption(
              id: shift.id,
              title: shift.name,
              details: shift.scheduleLabel,
              icon: Icons.schedule_outlined,
            ),
        ],
        value: _shiftTypeId,
        label: s.announcementShift,
        icon: Icons.schedule_outlined,
        noneTitle: s.announcementAny,
        showLabel: false,
        enabled: !_busy,
        onChanged: (id) => _changed(() => _shiftTypeId = id),
      ),
    );
    // The date matters only for a shift: without one it is shown, not asked.
    final date = TripLabeled(
      label: s.announcementDate,
      child: TripOpener(
        key: const ValueKey('announcement-date'),
        icon: Icons.calendar_month_outlined,
        text: DateFormat('dd.MM.yyyy').format(_date),
        muted: _shiftTypeId == null,
        onTap: _busy || _shiftTypeId == null ? null : _pickDate,
      ),
    );

    Widget checkbox(bool chosen) => Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: chosen ? colors.primary : null,
        border: chosen
            ? null
            : Border.all(color: colors.onSurfaceVariant, width: 2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: chosen
          ? Icon(Icons.check_rounded, size: 15, color: colors.onPrimary)
          : null,
    );

    final people = [
      TextField(
        key: const ValueKey('announcement-user-search'),
        controller: _search,
        enabled: !_busy,
        style: tripFieldText,
        decoration: InputDecoration(
          hintText: s.announcementSearch,
          prefixIcon: const Icon(Icons.search_rounded, size: 18),
        ),
        onChanged: _findPeople,
      ),
      if (_matches.isNotEmpty)
        TripBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, user) in _matches.indexed)
                Semantics(
                  checked: _selected.contains(user.id),
                  child: Material(
                    color: _selected.contains(user.id)
                        ? colors.primary.withValues(alpha: .1)
                        : Colors.transparent,
                    child: InkWell(
                      key: ValueKey('announcement-user-${user.id}'),
                      onTap: _busy
                          ? null
                          : () => _changed(() {
                              if (!_selected.remove(user.id)) {
                                _selected.add(user.id);
                              }
                            }),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 56),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: index == 0
                            ? null
                            : BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color: tripFormHairline(colors),
                                  ),
                                ),
                              ),
                        child: Row(
                          children: [
                            checkbox(_selected.contains(user.id)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _NameLines(
                                name: user.displayName,
                                details: [
                                  user.login,
                                  ?user.workplaceName,
                                ].where((part) => part.isNotEmpty).join(' · '),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
    ];

    final audience = TripSection(
      title: s.announcementAudience,
      children: [
        Column(
          key: const ValueKey('announcement-audience'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (phone)
              for (final (index, item) in tiles.indexed) ...[
                if (index > 0) const SizedBox(height: 10),
                item,
              ]
            else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, item) in tiles.indexed) ...[
                      if (index > 0) const SizedBox(width: 10),
                      Expanded(child: item),
                    ],
                  ],
                ),
              ),
          ],
        ),
        if (_mode == 'group') ...[
          if (phone) ...[
            workplace,
            shift,
            date,
          ] else
            TripFieldRow(gap: 10, children: [workplace, shift, date]),
          Text(s.announcementGroupHint, style: muted),
        ],
        if (_mode == 'users') ...people,
      ],
    );

    final figure = count == null ? '—' : number.format(count);
    final figureStyle = TextStyle(
      fontSize: phone ? 28 : 40,
      height: phone ? 32 / 28 : 44 / 40,
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: count == null ? colors.onSurfaceVariant : colors.onSurface,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final send = FilledButton.icon(
      key: const ValueKey('announcement-send'),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: buttonShape,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      onPressed: _busy || _requestId == null || (preview?.items.isEmpty ?? true)
          ? null
          : _send,
      icon: _busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.send_outlined, size: 18),
      label: Text(
        preview == null
            ? s.requestSend
            : s.announcementSend(number.format(preview.items.length)),
      ),
    );
    final recipientsPanel = card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (phone)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TripSectionHeading(s.announcementRecipientsTitle),
                ),
                Text(
                  figure,
                  key: const ValueKey('announcement-count'),
                  style: figureStyle,
                ),
              ],
            )
          else ...[
            TripSectionHeading(s.announcementRecipientsTitle),
            const SizedBox(height: 16),
            Text(
              figure,
              key: const ValueKey('announcement-count'),
              style: figureStyle,
            ),
          ],
          if (shown.isNotEmpty) ...[
            SizedBox(height: phone ? 14 : 16),
            TripBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, person) in shown.indexed)
                    _RecipientRow(
                      key: ValueKey('announcement-recipient-${person.id}'),
                      recipient: person,
                      first: index == 0,
                      onRemove: removable && !_busy
                          ? () => _remove(person.id)
                          : null,
                    ),
                  if (recipients.length > shown.length)
                    Container(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: tripFormHairline(colors)),
                        ),
                      ),
                      child: TextButton(
                        key: const ValueKey('announcement-show-all'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          alignment: AlignmentDirectional.centerStart,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: const RoundedRectangleBorder(),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => _RecipientsDialog(
                            recipients: recipients,
                            onRemove: removable ? _remove : null,
                          ),
                        ),
                        child: Text(s.announcementShowAll),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(
              _error!,
              key: const ValueKey('announcement-error'),
              style: TextStyle(fontSize: 14, color: colors.error),
            ),
          ],
          if (preview == null) ...[
            SizedBox(height: phone ? 14 : 16),
            OutlinedButton.icon(
              key: const ValueKey('announcement-preview'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: buttonShape,
                side: BorderSide(color: colors.outlineVariant),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: _busy ? null : _previewRecipients,
              icon: const Icon(Icons.groups_outlined, size: 18),
              label: Text(s.announcementPreview),
            ),
          ],
          if (!phone) ...[const SizedBox(height: 16), send],
          SizedBox(height: phone ? 14 : 16),
          Text(s.announcementDeliveryHint, style: muted),
        ],
      ),
    );

    final compose = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [message, const SizedBox(height: 24), audience],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(s.announcementTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: tripFormHairline(colors)),
        ),
      ),
      // On a phone the message is sent from a bar that stays in sight.
      bottomNavigationBar: phone
          ? Container(
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                border: Border(
                  top: BorderSide(color: tripFormHairline(colors)),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: SafeArea(top: false, child: send),
            )
          : null,
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: phone ? 16 : 24,
              vertical: phone ? 16 : 28,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: card(compose)),
                            const SizedBox(width: 24),
                            SizedBox(width: 360, child: recipientsPanel),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (phone) compose else card(compose),
                            const SizedBox(height: 22),
                            recipientsPanel,
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Somebody the message goes to, as the page shows them.
class _Recipient {
  const _Recipient({
    required this.id,
    required this.name,
    required this.details,
  });

  final String id, name;

  /// The login and the workplace.
  final String details;

  String get initials {
    final words = name.trim().split(RegExp(r'\s+'));
    return words
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
  }
}

/// A name with a smaller line under it.
class _NameLines extends StatelessWidget {
  const _NameLines({required this.name, required this.details});

  final String name, details;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        if (details.isNotEmpty)
          Text(
            details,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
          ),
      ],
    );
  }
}

/// One person in the list of recipients; a person chosen by hand can be
/// taken out of it.
class _RecipientRow extends StatelessWidget {
  const _RecipientRow({
    super.key,
    required this.recipient,
    required this.first,
    required this.onRemove,
  });

  final _Recipient recipient;
  final bool first;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: EdgeInsets.fromLTRB(14, 8, onRemove == null ? 14 : 6, 8),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(top: BorderSide(color: tripFormHairline(colors))),
            ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: colors.primaryContainer,
            foregroundColor: colors.onPrimaryContainer,
            child: Text(
              recipient.initials,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _NameLines(name: recipient.name, details: recipient.details),
          ),
          if (onRemove != null)
            IconButton(
              key: ValueKey('announcement-remove-${recipient.id}'),
              tooltip: S.of(context).announcementRemoveRecipient,
              onPressed: onRemove,
              iconSize: 16,
              constraints: const BoxConstraints.tightFor(width: 40, height: 40),
              color: colors.onSurfaceVariant,
              icon: const Icon(Icons.close_rounded),
            ),
        ],
      ),
    );
  }
}

/// Every recipient, with a search.
class _RecipientsDialog extends StatefulWidget {
  const _RecipientsDialog({required this.recipients, required this.onRemove});

  final List<_Recipient> recipients;

  /// Takes a person chosen by hand out of the message; null where the
  /// recipients follow from the audience.
  final ValueChanged<String>? onRemove;

  @override
  State<_RecipientsDialog> createState() => _RecipientsDialogState();
}

class _RecipientsDialogState extends State<_RecipientsDialog> {
  final _search = TextEditingController();
  late final List<_Recipient> _recipients = [...widget.recipients];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = compactSurfaceTheme(Theme.of(context));
    final words = searchTerms(_search.text);
    final found = [
      for (final person in _recipients)
        if (words.every(
          '${person.name} ${person.details}'.toLowerCase().contains,
        ))
          person,
    ];
    final onRemove = widget.onRemove;
    return Theme(
      data: theme,
      child: Dialog(
        key: const ValueKey('announcement-recipients-dialog'),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 520,
          height: 560,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.announcementRecipients(_recipients.length),
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: s.pickerSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: found.isEmpty
                    ? Center(child: Text(s.pickerSearchEmpty))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: found.length,
                        itemBuilder: (_, index) => _RecipientRow(
                          recipient: found[index],
                          first: index == 0,
                          onRemove: onRemove == null
                              ? null
                              : () {
                                  onRemove(found[index].id);
                                  setState(
                                    () => _recipients.remove(found[index]),
                                  );
                                },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
