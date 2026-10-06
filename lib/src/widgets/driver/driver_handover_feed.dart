import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import '../admin/admin_components.dart';
import '../admin/transport_editor_widgets.dart';
import '../app_dialog.dart';
import '../debounce.dart';
import '../filters_dialog.dart';
import '../pager.dart';
import '../theme/surface_theme.dart';

/// The server reads no more of a search than this.
const _searchLength = 100;

/// One page of the trip handover requests a driver sent or received, as the
/// server answered it, with the search, the filters and the pager that ask
/// the server for another one.
class DriverHandoverFeed extends StatefulWidget {
  const DriverHandoverFeed({super.key, required this.controller});

  final AppController controller;

  @override
  State<DriverHandoverFeed> createState() => _DriverHandoverFeedState();
}

class _DriverHandoverFeedState extends State<DriverHandoverFeed> {
  late final _search = TextEditingController(text: _query.search);
  late final _debounce = Debounce(widget.controller.searchDelay);
  final _top = GlobalKey();

  // The request being answered; the buttons wait for the server.
  String? _deciding;

  AppController get _controller => widget.controller;
  HandoverQuery get _query => _controller.handoverQuery;

  @override
  void initState() {
    super.initState();
    // Read when the page is first opened; the controller keeps it up to
    // date from then on.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          !_controller.handoverLoaded &&
          !_controller.handoverLoading) {
        unawaited(_controller.loadHandoverRequests());
      }
    });
  }

  @override
  void dispose() {
    _debounce.cancel();
    _search.dispose();
    super.dispose();
  }

  /// The server looks for the words; the page starts again from the first.
  void _setSearch(String text) {
    setState(() {});
    _debounce.run(
      () => _controller.loadHandoverRequests(
        query: _query.copyWith(search: text),
      ),
    );
  }

  Future<void> _openPage(int page) async {
    await _controller.loadHandoverRequests(page: page);
    // The new page is read from its top, not from where the pager stood.
    final top = _top.currentContext;
    if (mounted && top != null && top.mounted) {
      await Scrollable.ensureVisible(
        top,
        duration: const Duration(milliseconds: 200),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    }
  }

  Future<void> _showFilters() async {
    var box = _query.box;
    var status = _query.status;
    final result = await showDialog<(String?, String?)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final s = S.of(context);
          return FiltersDialog(
            id: 'handover',
            onReset: () => update(() {
              box = null;
              status = null;
            }),
            onApply: () => Navigator.pop(context, (box, status)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.requestTypeFilter,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                for (final entry in <(String?, String)>[
                  (null, s.m599),
                  ('incoming', s.handoverReceived),
                  ('outgoing', s.handoverSent),
                ])
                  FilterChoiceTile(
                    key: ValueKey('handover-box-${entry.$1 ?? 'all'}'),
                    label: Text(entry.$2),
                    selected: box == entry.$1,
                    onTap: () => update(() => box = entry.$1),
                  ),
                const SizedBox(height: 12),
                Text(
                  s.requestStatusFilter,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                for (final entry in <(String?, String)>[
                  (null, s.m599),
                  ('pending', s.handoverStatusPending),
                  ('accepted', s.handoverStatusAccepted),
                  ('rejected', s.handoverStatusRejected),
                  ('expired', s.handoverStatusExpired),
                ])
                  FilterChoiceTile(
                    key: ValueKey('handover-status-${entry.$1 ?? 'all'}'),
                    label: Text(entry.$2),
                    selected: status == entry.$1,
                    onTap: () => update(() => status = entry.$1),
                  ),
              ],
            ),
          );
        },
      ),
    );
    if (result == null || !mounted) return;
    await _controller.loadHandoverRequests(
      query: _query.copyWith(box: () => result.$1, status: () => result.$2),
    );
  }

  Future<void> _decide(DriverHandoverRequest request, bool accept) async {
    if (_deciding != null) return;
    setState(() => _deciding = request.id);
    final problem = await _controller.decideHandover(request, accept: accept);
    if (!mounted) return;
    setState(() => _deciding = null);
    if (problem != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final s = S.of(context);
      final theme = Theme.of(context);
      final controller = _controller;
      final requests = controller.handoverRequests;
      final loading = controller.handoverLoading;
      final error = controller.handoverError;
      final me = controller.currentUser?.id;
      final narrowed =
          _query.box != null ||
          _query.status != null ||
          _query.search.trim().isNotEmpty;
      // Also before the first answer: nothing is known yet.
      final waiting =
          requests.isEmpty &&
          (loading || (!controller.handoverLoaded && error == null));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            key: _top,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('handover-search'),
                  controller: _search,
                  onChanged: _setSearch,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(_searchLength),
                  ],
                  decoration: InputDecoration(
                    hintText: s.handoverSearch,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            key: const ValueKey('handover-search-clear'),
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).deleteButtonTooltip,
                            onPressed: () {
                              _search.clear();
                              _setSearch('');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FiltersButton(
                id: 'handover',
                activeCount:
                    (_query.box == null ? 0 : 1) +
                    (_query.status == null ? 0 : 1),
                onPressed: _showFilters,
              ),
            ],
          ),
          // A thin bar while the server answers; the page on screen stays
          // in place until then.
          SizedBox(
            height: 12,
            child: loading
                ? const Center(
                    child: LinearProgressIndicator(
                      key: ValueKey('handover-loading'),
                      minHeight: 2,
                    ),
                  )
                : null,
          ),
          if (error != null && !loading)
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_off_outlined),
                title: Text(error),
                trailing: IconButton(
                  key: const ValueKey('handover-retry'),
                  tooltip: s.m606,
                  onPressed: controller.loadHandoverRequests,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ),
            ),
          if (waiting)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (requests.isEmpty && error == null)
            Padding(
              key: const ValueKey('handover-empty'),
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 36,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    narrowed ? s.requestsEmpty : s.requestsNone,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          // The page being replaced is dimmed and cannot be acted on.
          IgnorePointer(
            ignoring: loading,
            child: AnimatedOpacity(
              opacity: loading ? .55 : 1,
              duration: const Duration(milliseconds: 150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final request in requests) ...[
                    _HandoverCard(
                      request: request,
                      incoming: request.toDriverId == me,
                      busy: _deciding != null,
                      // Only the driver who was asked answers, and only
                      // while the request waits.
                      onDecide:
                          request.toDriverId == me &&
                              request.status == 'pending'
                          ? (accept) => _decide(request, accept)
                          : null,
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
          if (controller.handoverTotal > 0) ...[
            const SizedBox(height: 6),
            Pager(
              id: 'handover',
              page: controller.handoverPage,
              pages: controller.handoverPages,
              total: controller.handoverTotal,
              loading: loading,
              onPage: _openPage,
            ),
          ],
        ],
      );
    },
  );
}

class _HandoverCard extends StatelessWidget {
  const _HandoverCard({
    required this.request,
    required this.incoming,
    required this.busy,
    this.onDecide,
  });

  final DriverHandoverRequest request;

  /// The reader is the driver who is asked to take the trip.
  final bool incoming;

  /// An answer is on its way: the buttons wait for it.
  final bool busy;

  /// Takes or refuses the trip; null when there is nothing to answer.
  final void Function(bool accept)? onDecide;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final (label, color, icon) = switch (request.status) {
      'accepted' => (
        s.handoverStatusAccepted,
        const Color(0xFF0F766E),
        Icons.check_circle_outline,
      ),
      'rejected' => (
        s.handoverStatusRejected,
        scheme.error,
        Icons.cancel_outlined,
      ),
      'expired' => (
        s.handoverStatusExpired,
        scheme.onSurfaceVariant,
        Icons.timer_off_outlined,
      ),
      _ => (
        s.handoverStatusPending,
        const Color(0xFFD97706),
        Icons.schedule_rounded,
      ),
    };
    String dateLabel(String value) {
      final date = DateTime.tryParse(value)?.toLocal();
      return date == null ? value : localizations.formatMediumDate(date);
    }

    final direction = request.direction == 'outbound'
        ? s.transportOutbound
        : s.transportInbound;
    final departure = DateTime.tryParse(request.departureAt ?? '')?.toLocal();
    final when = [
      direction,
      dateLabel(request.serviceDate),
      if (departure != null) TimeOfDay.fromDateTime(departure).format(context),
    ].join(' · ');
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return Card(
      key: ValueKey('handover-card-${request.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: const Icon(Icons.swap_horiz_rounded, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.routeName.trim().isEmpty
                            ? s.handoverTrip
                            : request.routeName,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        incoming
                            ? s.handoverFrom(request.fromDriverName)
                            : s.handoverTo(request.toDriverName),
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(icon, color: color, size: 16),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: color,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(when, style: theme.textTheme.bodySmall),
            if (request.createdAt != null)
              Text(
                s.requestCreatedOn(dateLabel(request.createdAt!)),
                style: muted,
              ),
            if (request.respondedAt != null)
              Text(
                s.handoverAnsweredOn(dateLabel(request.respondedAt!)),
                style: muted,
              ),
            if (onDecide != null) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    key: ValueKey('handover-accept-${request.id}'),
                    onPressed: busy ? null : () => onDecide!(true),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(s.driverHandoverAccept),
                  ),
                  OutlinedButton(
                    key: ValueKey('handover-reject-${request.id}'),
                    onPressed: busy ? null : () => onDecide!(false),
                    child: Text(s.driverHandoverReject),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Asks which of the driver's scheduled trips to hand over and to whom, and
/// sends the request. The list of requests is read again afterwards.
Future<void> showDriverHandoverRequest(
  BuildContext context,
  AppController controller,
) async {
  final sent = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _HandoverRequestDialog(controller: controller),
  );
  if (sent != true || !context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(S.of(context).driverHandoverDone)));
  // The new request is the first of the list.
  await controller.loadHandoverRequests(page: 1);
}

class _HandoverRequestDialog extends StatefulWidget {
  const _HandoverRequestDialog({required this.controller});

  final AppController controller;

  @override
  State<_HandoverRequestDialog> createState() => _HandoverRequestDialogState();
}

class _HandoverRequestDialogState extends State<_HandoverRequestDialog> {
  // The first page of the trips that can be offered. The list of trips
  // starts with it and reads the other pages when they are opened.
  HandoverTripPage? _trips;
  HandoverTrip? _trip;
  List<ReplacementDriver> _drivers = const [];
  String? _driverId, _error;
  bool _loading = true, _saving = false;
  late final _token = widget.controller.token;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final token = _token;
    if (token == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = widget.controller.repository;
      final trips = await repository.getHandoverTripPage(token);
      // The same drivers can take any of the trips.
      final drivers = trips.items.isEmpty
          ? const <ReplacementDriver>[]
          : await repository.getReplacementDrivers(token, trips.items.first.id);
      if (!mounted) return;
      setState(() {
        _trips = trips;
        _drivers = drivers;
        if (!drivers.any((driver) => driver.id == _driverId)) _driverId = null;
      });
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

  Future<void> _pickTrip() async {
    final first = _trips;
    if (first == null) return;
    FocusScope.of(context).unfocus();
    final trip = await showDialog<HandoverTrip>(
      context: context,
      builder: (_) => _HandoverTripPicker(
        controller: widget.controller,
        first: first,
        selectedId: _trip?.id,
      ),
    );
    if (trip == null || !mounted) return;
    setState(() {
      _trip = trip;
      _error = null;
    });
  }

  Future<void> _send() async {
    final token = _token;
    final trip = _trip;
    final driverId = _driverId;
    if (_saving ||
        token == null ||
        trip == null ||
        driverId == null ||
        widget.controller.token != token) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.repository.handoverRoute(
        token,
        trip.id,
        driverId,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is RepositoryException
              ? error.message
              : S.of(context).m626,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final trips = _trips;
    final trip = _trip;
    return PopScope(
      canPop: !_saving,
      child: AppDialog(
        key: const ValueKey('handover-request-dialog'),
        title: Text(s.driverHandoverAction),
        icon: Icons.swap_horiz_rounded,
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_loading)
                const LinearProgressIndicator()
              else if (trips != null && trips.total == 0)
                Text(
                  s.handoverNoTrips,
                  key: const ValueKey('handover-no-trips'),
                )
              else if (trips != null) ...[
                _TripField(
                  key: const ValueKey('handover-trip'),
                  title: trip == null ? null : _tripWhen(context, trip),
                  subtitle: trip == null ? '' : _tripWhat(s, trip),
                  onTap: _saving ? null : _pickTrip,
                ),
                const SizedBox(height: 12),
                if (_drivers.isEmpty)
                  Text(s.driverNoReplacement)
                else
                  TransportSearchField(
                    key: const ValueKey('handover-driver'),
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
                        : (value) => setState(() {
                            _driverId = value;
                            _error = null;
                          }),
                  ),
                // Under the fields, so that they are in view on a small
                // screen without scrolling.
                const SizedBox(height: 12),
                Text(
                  s.driverHandoverHint,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  key: const ValueKey('handover-request-error'),
                  style: TextStyle(color: scheme.error),
                ),
                if (trips == null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: _loading ? null : _load,
                      child: Text(s.m464),
                    ),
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
            key: const ValueKey('handover-request-send'),
            onPressed: _saving || _loading || trip == null || _driverId == null
                ? null
                : _send,
            child: _saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(s.driverHandoverSendRequest),
          ),
        ],
      ),
    );
  }
}

/// A trip's day and time, such as `чт, 08.10.2026 · 06:00`.
String _tripWhen(BuildContext context, HandoverTrip trip) {
  final locale = Localizations.localeOf(context).languageCode;
  final day = DateTime.tryParse(trip.serviceDate);
  final date = day == null
      ? trip.serviceDate
      : '${DateFormat.E(locale).format(day)}, ${DateFormat('dd.MM.yyyy').format(day)}';
  final departure = trip.departureDateTime;
  return departure == null
      ? date
      : '$date · ${TimeOfDay.fromDateTime(departure).format(context)}';
}

/// What a trip is called and which way it goes, and that it is offered
/// already.
String _tripWhat(S s, HandoverTrip trip) => [
  trip.name,
  trip.inbound ? s.transportInbound : s.transportOutbound,
  if (trip.handoverPending) s.handoverAlreadyAsked,
].join(' · ');

/// The chosen trip, in the look of the pickers of the transport editors; a
/// tap opens the list of trips.
class _TripField extends StatelessWidget {
  const _TripField({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  /// Null while no trip is chosen.
  final String? title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 70),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: s.handoverTrip,
              enabled: onTap != null,
              prefixIcon: const Icon(Icons.directions_bus_outlined, size: 20),
              suffixIcon: const Icon(Icons.unfold_more_rounded, size: 20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title ?? s.handoverTripSearch,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: title == null ? muted : null,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle.isEmpty ? '\u00A0' : subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The driver's trips that can be offered, ten at a time: the server keeps
/// the others until their page is opened or a search asks for them.
class _HandoverTripPicker extends StatefulWidget {
  const _HandoverTripPicker({
    required this.controller,
    required this.first,
    this.selectedId,
  });

  final AppController controller;

  /// The first page, read when the handover dialog was opened.
  final HandoverTripPage first;
  final String? selectedId;

  @override
  State<_HandoverTripPicker> createState() => _HandoverTripPickerState();
}

class _HandoverTripPickerState extends State<_HandoverTripPicker> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  late final _debounce = Debounce(widget.controller.searchDelay);
  late HandoverTripPage _page = widget.first;
  bool _loading = false;
  String? _error;
  int _generation = 0;

  @override
  void dispose() {
    _debounce.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Asks the server for page [page] of the trips the search finds. The page
  /// on screen stays in place until the answer arrives.
  Future<void> _read(int page) async {
    final token = widget.controller.token;
    if (token == null) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final answer = await widget.controller.repository.getHandoverTripPage(
        token,
        search: _search.text,
        page: page,
      );
      if (!mounted || generation != _generation) return;
      setState(() => _page = answer);
      // The new page is read from its top.
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(
        () => _error = error is RepositoryException
            ? error.message
            : S.of(context).m462,
      );
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  /// The server looks for the words; the list starts again from its first
  /// page.
  void _setSearch(String _) {
    setState(() {});
    _debounce.run(() => _read(1));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = compactSurfaceTheme(Theme.of(context));
    final trips = _page.items;
    final Widget list;
    if (_error != null && !_loading) {
      list = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              TextButton(
                key: const ValueKey('handover-trips-retry'),
                onPressed: () => _read(_page.page),
                child: Text(s.m606),
              ),
            ],
          ),
        ),
      );
    } else if (trips.isEmpty) {
      list = Center(
        child: _loading
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  s.handoverTripsNotFound,
                  key: const ValueKey('handover-trips-empty'),
                  textAlign: TextAlign.center,
                ),
              ),
      );
    } else {
      // The page being replaced is dimmed and cannot be chosen from.
      list = IgnorePointer(
        ignoring: _loading,
        child: AnimatedOpacity(
          opacity: _loading ? .55 : 1,
          duration: const Duration(milliseconds: 150),
          child: ListView.separated(
            controller: _scroll,
            padding: const EdgeInsets.all(8),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            itemCount: trips.length,
            separatorBuilder: (_, index) => const SizedBox(height: 4),
            itemBuilder: (context, index) {
              final trip = trips[index];
              final selected = trip.id == widget.selectedId;
              return ListTile(
                key: ValueKey('handover-trip-${trip.id}'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                // A trip that is offered already waits for its answer.
                enabled: !trip.handoverPending,
                selected: selected,
                selectedTileColor: theme.colorScheme.primaryContainer
                    .withValues(alpha: .5),
                leading: const AdminIconBadge(
                  icon: Icons.directions_bus_outlined,
                  size: 36,
                ),
                title: Text(_tripWhen(context, trip)),
                subtitle: Text(_tripWhat(s, trip)),
                trailing: selected
                    ? const Icon(Icons.check_circle_rounded)
                    : null,
                onTap: () => Navigator.pop(context, trip),
              );
            },
          ),
        ),
      );
    }
    return Theme(
      data: theme,
      child: Dialog(
        key: const ValueKey('handover-trip-picker'),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 520,
          height: 620,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.handoverTrip,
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
                  key: const ValueKey('handover-trip-search'),
                  controller: _search,
                  autofocus: MediaQuery.sizeOf(context).width >= 720,
                  onChanged: _setSearch,
                  textInputAction: TextInputAction.search,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(_searchLength),
                  ],
                  decoration: InputDecoration(
                    hintText: s.handoverTripSearch,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            key: const ValueKey('handover-trip-search-clear'),
                            tooltip: s.adminClearSearch,
                            onPressed: () {
                              _search.clear();
                              _setSearch('');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              // A thin bar while the server answers.
              SizedBox(
                height: 2,
                child: _loading
                    ? const LinearProgressIndicator(
                        key: ValueKey('handover-trips-loading'),
                        minHeight: 2,
                      )
                    : const Divider(height: 2, thickness: 1),
              ),
              Expanded(child: list),
              if (_page.total > 0) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Pager(
                    id: 'handover-trips',
                    page: _page.page,
                    pages: _page.pages,
                    total: _page.total,
                    loading: _loading,
                    onPage: _read,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
