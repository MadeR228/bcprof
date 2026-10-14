import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/transport_models.dart';
import '../debounce.dart';
import '../page_widgets.dart';
import '../pager.dart';
import '../theme/surface_theme.dart';
import 'admin_components.dart';
import 'list_table.dart';

/// Lets an administrator choose one stop of the shared list. The list is
/// searched on the server as the text is typed; stops in [taken] are shown
/// but cannot be chosen again. A missing stop can be added on the spot.
Future<TransportStop?> showStopPicker(
  BuildContext context,
  AppController controller, {
  Set<String> taken = const {},
  String? selectedId,
}) => showDialog<TransportStop>(
  context: context,
  builder: (_) => _StopPickerDialog(
    controller: controller,
    taken: taken,
    selectedId: selectedId,
  ),
);

/// Creates a stop, or edits [stop]. Returns the saved stop.
Future<TransportStop?> showStopEditor(
  BuildContext context,
  AppController controller, {
  TransportStop? stop,
  String initialName = '',
}) => showDialog<TransportStop>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _StopEditorDialog(
    controller: controller,
    stop: stop,
    initialName: initialName,
  ),
);

class _StopPickerDialog extends StatefulWidget {
  const _StopPickerDialog({
    required this.controller,
    required this.taken,
    this.selectedId,
  });

  final AppController controller;
  final Set<String> taken;
  final String? selectedId;

  @override
  State<_StopPickerDialog> createState() => _StopPickerDialogState();
}

class _StopPickerDialogState extends State<_StopPickerDialog> {
  final _search = TextEditingController();
  final _debounce = Debounce(const Duration(milliseconds: 300));
  List<TransportStop> _stops = const [];
  bool _loading = true;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _debounce.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stops = await widget.controller.searchStops(_search.text);
      if (!mounted || generation != _generation) return;
      setState(() {
        _stops = stops;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _error = S.of(context).stopsLoadFailed;
      });
    }
  }

  Future<void> _create() async {
    final stop = await showStopEditor(
      context,
      widget.controller,
      initialName: _search.text.trim(),
    );
    if (stop != null && mounted) Navigator.pop(context, stop);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = compactSurfaceTheme(Theme.of(context));
    return Theme(
      data: theme,
      child: Dialog(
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
                        s.stopPickerTitle,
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
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  key: const ValueKey('stop-picker-search'),
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => _debounce.run(_load),
                  decoration: InputDecoration(
                    hintText: s.stopSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: s.adminClearSearch,
                            onPressed: () {
                              _search.clear();
                              _load();
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              // The stops shown stay until the new answer has come.
              SizedBox(
                height: 3,
                child: _loading
                    ? const LinearProgressIndicator(minHeight: 3)
                    : null,
              ),
              Expanded(
                child: _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!),
                            TextButton.icon(
                              onPressed: _load,
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text(s.retryAction),
                            ),
                          ],
                        ),
                      )
                    : _stops.isEmpty && !_loading
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            s.stopsNothingFound,
                            key: const ValueKey('stop-picker-empty'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(8),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: _stops.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: 4),
                        itemBuilder: (context, index) {
                          final stop = _stops[index];
                          final taken = widget.taken.contains(stop.id);
                          final selected = stop.id == widget.selectedId;
                          // A row's colour is painted on its own surface:
                          // on the dialog's it would show past the list,
                          // under the bar below it.
                          return Material(
                            type: MaterialType.transparency,
                            child: ListTile(
                              key: ValueKey('stop-choice-${stop.id}'),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              enabled: !taken,
                              selected: selected,
                              selectedTileColor: theme
                                  .colorScheme
                                  .primaryContainer
                                  .withValues(alpha: .5),
                              leading: const AdminIconBadge(
                                icon: Icons.place_outlined,
                                size: 36,
                              ),
                              title: Text(stop.name),
                              subtitle: Text(
                                taken
                                    ? '${stop.addressLabel} · ${s.stopAlreadyOnTrip}'
                                    : stop.addressLabel,
                              ),
                              trailing: selected
                                  ? const Icon(Icons.check_circle_rounded)
                                  : null,
                              onTap: () => Navigator.pop(context, stop),
                            ),
                          );
                        },
                      ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('stop-picker-create'),
                    onPressed: _create,
                    icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                    label: Text(s.stopAdd),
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

class _StopEditorDialog extends StatefulWidget {
  const _StopEditorDialog({
    required this.controller,
    required this.initialName,
    this.stop,
  });

  final AppController controller;
  final TransportStop? stop;
  final String initialName;

  @override
  State<_StopEditorDialog> createState() => _StopEditorDialogState();
}

class _StopEditorDialogState extends State<_StopEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.stop?.name ?? widget.initialName,
  );
  late final _address = TextEditingController(text: widget.stop?.address);
  late final _city = TextEditingController(text: widget.stop?.city);
  late bool _active = widget.stop?.isActive ?? true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final saved = await widget.controller.saveStop(
      TransportStopInput(
        name: _name.text,
        address: _address.text,
        city: _city.text,
        isActive: _active,
      ),
      stop: widget.stop,
    );
    if (!mounted) return;
    if (saved != null) {
      Navigator.pop(context, saved);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).stopSaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    String? required(String? value) =>
        (value?.trim().length ?? 0) < 2 ? s.stopFieldsRequired : null;
    return AdminDialog(
      title: Text(widget.stop == null ? s.stopAdd : s.stopEdit),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const ValueKey('stop-name'),
                controller: _name,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                validator: required,
                decoration: InputDecoration(
                  labelText: s.stopName,
                  prefixIcon: const Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('stop-address'),
                controller: _address,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                validator: required,
                decoration: InputDecoration(
                  labelText: s.stopAddress,
                  prefixIcon: const Icon(Icons.signpost_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('stop-city'),
                controller: _city,
                enabled: !_saving,
                textInputAction: TextInputAction.done,
                validator: required,
                onFieldSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: s.stopCity,
                  prefixIcon: const Icon(Icons.location_city_outlined),
                ),
              ),
              if (widget.stop != null)
                SwitchListTile.adaptive(
                  key: const ValueKey('stop-active'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.stopInUseSwitch),
                  subtitle: Text(s.stopInUseSwitchHint),
                  value: _active,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _active = value),
                ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(s.m62),
        ),
        FilledButton(
          key: const ValueKey('stop-save'),
          onPressed: _saving ? null : _save,
          child: Text(s.m105),
        ),
      ],
    );
  }
}

/// The shared list of stops: a page at a time, searched on the server.
class StopsSection extends StatefulWidget {
  const StopsSection({
    super.key,
    required this.controller,
    required this.query,
  });

  final AppController controller;

  /// What the page's search field holds.
  final String query;

  @override
  State<StopsSection> createState() => _StopsSectionState();
}

class _StopsSectionState extends State<StopsSection> {
  final _debounce = Debounce(const Duration(milliseconds: 300));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = widget.controller;
      if (!controller.stopsLoaded || controller.stopsQuery != widget.query) {
        controller.loadStops(query: widget.query);
      }
    });
  }

  @override
  void didUpdateWidget(StopsSection old) {
    super.didUpdateWidget(old);
    // A new search starts from its first page, once typing has paused.
    if (old.query != widget.query) {
      _debounce.run(() {
        if (mounted) widget.controller.loadStops(query: widget.query);
      });
    }
  }

  @override
  void dispose() {
    _debounce.cancel();
    super.dispose();
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _edit(TransportStop stop) async {
    final saved = await showStopEditor(context, widget.controller, stop: stop);
    if (saved == null || !mounted) return;
    _say(S.of(context).stopSaved);
  }

  Future<void> _delete(TransportStop stop) async {
    final s = S.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(s.stopDeleteTitle),
        content: Text(s.stopDeleteConfirm(stop.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(s.m303),
          ),
          FilledButton.tonal(
            key: const ValueKey('stop-delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(s.m59),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final success = await widget.controller.deleteStop(stop);
    _say(
      success ? s.stopDeleted : widget.controller.error ?? s.stopDeleteFailed,
    );
  }

  /// Two entries of one place become one stop.
  Future<void> _merge(TransportStop stop) async {
    final s = S.of(context);
    final into = await showStopPicker(
      context,
      widget.controller,
      taken: {stop.id},
    );
    if (into == null || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(s.stopMergeTitle),
        content: Text(s.stopMergeConfirm(stop.placeLabel, into.placeLabel)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(s.m303),
          ),
          FilledButton.tonal(
            key: const ValueKey('stop-merge-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(s.stopMerge),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final success = await widget.controller.mergeStop(stop, into);
    _say(success ? s.stopMerged : widget.controller.error ?? s.stopSaveFailed);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final s = S.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.stopsHint, style: TextStyle(color: muted)),
        const SizedBox(height: 8),
        SizedBox(
          height: 3,
          child: controller.stopsLoading
              ? const LinearProgressIndicator(
                  key: ValueKey('stops-loading'),
                  minHeight: 3,
                )
              : null,
        ),
        const SizedBox(height: 8),
        if (controller.stopsError != null)
          Card(
            child: ListTile(
              leading: Icon(
                Icons.error_outline_rounded,
                color: theme.colorScheme.error,
              ),
              title: Text(controller.stopsError!),
              trailing: TextButton(
                key: const ValueKey('stops-retry'),
                onPressed: () => controller.loadStops(),
                child: Text(s.retryAction),
              ),
            ),
          )
        else if (controller.stops.isEmpty && !controller.stopsLoading)
          Card(
            key: const ValueKey('stops-empty'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                widget.query.isEmpty ? s.stopsEmpty : s.stopsNothingFound,
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          // The page shown stays, dimmed, until the next one has come.
          IgnorePointer(
            ignoring: controller.stopsLoading,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: controller.stopsLoading ? .55 : 1,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  Widget menu(TransportStop stop) => PopupMenuButton<String>(
                    key: ValueKey('stop-menu-${stop.id}'),
                    enabled: !controller.actionLoading,
                    onSelected: (action) => switch (action) {
                      'edit' => _edit(stop),
                      'merge' => _merge(stop),
                      _ => _delete(stop),
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'edit', child: Text(s.m58)),
                      PopupMenuItem(value: 'merge', child: Text(s.stopMerge)),
                      PopupMenuItem(value: 'delete', child: Text(s.m59)),
                    ],
                  );
                  Widget badge(TransportStop stop) => AdminIconBadge(
                    icon: stop.isActive
                        ? Icons.place_outlined
                        : Icons.location_off_outlined,
                    size: 40,
                  );
                  Widget state(TransportStop stop) => StatePill(
                    label: stop.isActive ? s.stopInUseSwitch : s.stopOutOfUse,
                    color: stop.isActive
                        ? const Color(0xFF0F766E)
                        : const Color(0xFF64748B),
                  );
                  if (constraints.maxWidth >= 820) {
                    const widths = <double>[-14, -13, -13, 156, 48];
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListTable(
                        widths: widths,
                        labels: [
                          s.stopEdit,
                          s.stopAddress,
                          s.stopColumnUsage,
                          s.m51,
                          '',
                        ],
                        rows: [
                          for (final stop in controller.stops)
                            Padding(
                              key: ValueKey('stop-tile-${stop.id}'),
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                10,
                                12,
                                10,
                              ),
                              child: ListColumns(
                                widths: widths,
                                cells: [
                                  Row(
                                    children: [
                                      badge(stop),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          stop.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(fontSize: 15),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    stop.addressLabel,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  Text(
                                    s.stopUsage(
                                      stop.userCount,
                                      stop.templateCount,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: muted,
                                    ),
                                  ),
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: state(stop),
                                  ),
                                  menu(stop),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  }
                  return ResponsiveGrid(
                    minItemWidth: 390,
                    spacing: 12,
                    children: [
                      for (final stop in controller.stops)
                        Card(
                          key: ValueKey('stop-tile-${stop.id}'),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                badge(stop),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        stop.name,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        stop.addressLabel,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: muted),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        s.stopUsage(
                                          stop.userCount,
                                          stop.templateCount,
                                        ),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: muted),
                                      ),
                                      if (!stop.isActive) ...[
                                        const SizedBox(height: 6),
                                        state(stop),
                                      ],
                                    ],
                                  ),
                                ),
                                menu(stop),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        if (controller.stopsPages > 1 || controller.stopsTotal > 0) ...[
          const SizedBox(height: 12),
          Pager(
            id: 'stops',
            page: controller.stopsPage,
            pages: controller.stopsPages,
            total: controller.stopsTotal,
            loading: controller.stopsLoading,
            onPage: (page) => controller.loadStops(page: page),
          ),
        ],
      ],
    );
  }
}
