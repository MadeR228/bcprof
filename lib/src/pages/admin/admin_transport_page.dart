import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import '../../widgets/admin/admin_components.dart';
import '../../widgets/admin/transport_editor_widgets.dart';
import '../../widgets/equal_height_grid.dart';
import '../../widgets/filters_dialog.dart';
import '../../widgets/page_widgets.dart';
import 'admin_pages.dart' show showRouteDialog;

class AdminTransportPage extends StatefulWidget {
  const AdminTransportPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<AdminTransportPage> createState() => _AdminTransportPageState();
}

class _AdminTransportPageState extends State<AdminTransportPage> {
  int _section = 0;
  String _query = '';
  final _search = TextEditingController();
  DriverAssignmentStatus? _statusFilter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await widget.controller.refreshAdminData();
  }

  Future<void> _showFilters() async {
    FocusScope.of(context).unfocus();
    var status = _statusFilter;
    // Record wrapper distinguishes "all trips" (null) from a dismissed dialog.
    final result = await showDialog<(DriverAssignmentStatus?,)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => FiltersDialog(
          id: 'admin-transport',
          child: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  S.of(context).m418,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 10),
                for (final entry in <(DriverAssignmentStatus?, String, IconData)>[
                  (null, S.of(context).transportAllTrips, Icons.route_outlined),
                  for (final value in DriverAssignmentStatus.values)
                    (value, value.label, _iconForStatus(value)),
                ])
                  FilterChoiceTile(
                    key: ValueKey(
                      'admin-transport-status-${entry.$1?.name ?? 'all'}',
                    ),
                    icon: Icon(entry.$3),
                    label: Text(entry.$2),
                    selected: status == entry.$1,
                    onTap: () => update(() => status = entry.$1),
                  ),
              ],
            ),
          ),
          onReset: () => update(() => status = null),
          onApply: () => Navigator.pop(dialogContext, (status,)),
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() => _statusFilter = result.$1);
    }
  }

  Future<void> _editVehicle([Vehicle? vehicle]) async {
    final success = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _VehicleEditorDialog(controller: widget.controller, vehicle: vehicle),
    );
    if (!mounted || success != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          vehicle == null ? S.of(context).m360 : S.of(context).m361,
        ),
      ),
    );
  }

  Future<void> _deactivateVehicle(Vehicle vehicle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(S.of(context).m362),
        content: Text(S.of(context).m363(vehicle.label)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).m62),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.of(context).m364),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final success = await widget.controller.deactivateVehicle(vehicle);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? S.of(context).m365
              : widget.controller.error ?? S.of(context).m366,
        ),
      ),
    );
  }

  Future<void> _deleteVehicle(Vehicle vehicle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(S.of(context).vehicleDeleteTitle),
        content: Text(S.of(context).vehicleDeleteConfirm(vehicle.label)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).m303),
          ),
          FilledButton.tonal(
            key: const ValueKey('admin-vehicle-delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.of(context).m59),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final archived = await widget.controller.deleteVehicle(vehicle);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          archived == null
              ? widget.controller.error ?? S.of(context).vehicleDeleteFailed
              : archived
              ? S.of(context).vehicleArchived
              : S.of(context).vehicleDeleted,
        ),
      ),
    );
  }

  Future<void> _editAssignment([DriverAssignment? assignment]) async {
    final success = await showDialog<bool>(
      context: context,
      builder: (_) => _DriverAssignmentEditorDialog(
        controller: widget.controller,
        assignment: assignment,
      ),
    );
    if (!mounted || success != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          assignment == null ? S.of(context).m367 : S.of(context).m368,
        ),
      ),
    );
  }

  Future<void> _cancelAssignment(DriverAssignment assignment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(S.of(context).m369),
        content: Text(
          S.of(context).m370(assignment.routeLabel, assignment.driverName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).m303),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.of(context).m371),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final success = await widget.controller.cancelDriverAssignment(assignment);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? S.of(context).m372
              : widget.controller.error ?? S.of(context).m373,
        ),
      ),
    );
  }

  Future<void> _archiveAssignment(DriverAssignment assignment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(S.of(context).m59),
        content: Text(S.of(context).tripArchiveConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).m303),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.of(context).m59),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final success = await widget.controller.archiveDriverAssignment(assignment);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? S.of(context).tripArchived
              : widget.controller.error ?? S.of(context).m373,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final compact = MediaQuery.sizeOf(context).width < 720;
    final vehicles = controller.vehicles
        .where(
          (vehicle) => '${vehicle.displayName} ${vehicle.kind}'
              .toLowerCase()
              .contains(_query),
        )
        .toList();
    final assignments =
        controller.driverAssignments
            .where(
              (trip) =>
                  '${trip.routeLabel} ${trip.workplaceName} ${trip.shiftTypeName ?? ''} ${trip.driverName} ${trip.vehicleLabel} ${trip.serviceDate} ${trip.departureDateTime == null ? '' : _displayDate(trip.departureDateTime!)}'
                      .toLowerCase()
                      .contains(_query) &&
                  (_statusFilter == null || trip.status == _statusFilter),
            )
            .toList()
          ..sort((a, b) => a.departureAt.compareTo(b.departureAt));
    final activeVehicles = controller.vehicles
        .where((item) => item.isActive)
        .length;
    final scheduledTrips = controller.driverAssignments
        .where((item) => item.status == DriverAssignmentStatus.scheduled)
        .length;
    return PageLayout(
      title: s.m374,
      subtitle: s.m375,
      actions: [
        IconButton(
          tooltip: s.m376,
          onPressed: controller.actionLoading ? null : _refresh,
          icon: controller.actionLoading
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
      ],
      children: [
        EqualHeightGrid(
          columns: 3,
          spacing: 10,
          children: [
            _TransportMetric(
              icon: Icons.directions_bus_outlined,
              value: activeVehicles,
              label: compact ? s.m379 : s.m377,
            ),
            _TransportMetric(
              icon: Icons.event_available_outlined,
              value: scheduledTrips,
              label: compact ? s.adminTrips : s.m378,
            ),
            _TransportMetric(
              icon: Icons.person_outline_rounded,
              value: controller.users
                  .where((item) => item.active && item.roles.contains('driver'))
                  .length,
              label: s.m7,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: AdminSectionTabs(
                keyPrefix: 'admin-transport-section',
                labels: [s.adminTrips, s.m379],
                selected: _section,
                onSelected: (value) => setState(() => _section = value),
              ),
            ),
            const SizedBox(width: 12),
            AdminHeaderAction(
              label: _section == 0 ? s.m386 : s.m381,
              icon: _section == 0 ? Icons.add_road_rounded : Icons.add_rounded,
              onPressed: controller.actionLoading
                  ? null
                  : _section == 1
                  ? () => _editVehicle()
                  : activeVehicles == 0
                  ? null
                  : () => _editAssignment(),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('admin-transport-search'),
                controller: _search,
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: _section == 0
                      ? s.adminTransportSearch
                      : s.transportVehicleSearch,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          key: const ValueKey('admin-transport-search-clear'),
                          tooltip: s.adminClearSearch,
                          onPressed: () => setState(() {
                            _search.clear();
                            _query = '';
                          }),
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            // Status filters apply to trips; vehicles have none.
            if (_section == 0) ...[
              const SizedBox(width: 10),
              FiltersButton(
                id: 'admin-transport',
                activeCount: _statusFilter == null ? 0 : 1,
                onPressed: _showFilters,
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (_section == 0) ...[
          if (activeVehicles == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                s.m383,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ),
          if (assignments.isEmpty)
            _EmptyTransportCard(
              icon: Icons.route_outlined,
              title: _query.isEmpty && _statusFilter == null ? s.m387 : s.m39,
              subtitle: s.m388,
            )
          else
            ResponsiveGrid(
              minItemWidth: 420,
              spacing: 12,
              children: [
                for (final trip in assignments)
                  _AssignmentTile(
                    assignment: trip,
                    onEdit:
                        controller.actionLoading ||
                            trip.status == DriverAssignmentStatus.completed
                        ? null
                        : () => _editAssignment(trip),
                    onCancel:
                        !controller.actionLoading &&
                            (trip.status == DriverAssignmentStatus.scheduled ||
                                trip.status ==
                                    DriverAssignmentStatus.inProgress)
                        ? () => _cancelAssignment(trip)
                        : null,
                    onArchive:
                        !controller.actionLoading &&
                            trip.status != DriverAssignmentStatus.inProgress
                        ? () => _archiveAssignment(trip)
                        : null,
                  ),
              ],
            ),
        ] else ...[
          if (vehicles.isEmpty)
            _EmptyTransportCard(
              icon: Icons.directions_bus_outlined,
              title: _query.isEmpty ? s.m382 : s.m39,
              subtitle: s.m383,
            )
          else
            ResponsiveGrid(
              minItemWidth: 390,
              spacing: 12,
              children: [
                for (final vehicle in vehicles)
                  _VehicleTile(
                    vehicle: vehicle,
                    onEdit: controller.actionLoading
                        ? null
                        : () => _editVehicle(vehicle),
                    onDeactivate: vehicle.isActive && !controller.actionLoading
                        ? () => _deactivateVehicle(vehicle)
                        : null,
                    onDelete: controller.actionLoading
                        ? null
                        : () => _deleteVehicle(vehicle),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}

class _TransportMetric extends StatelessWidget {
  const _TransportMetric({
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final int value;
  final String label;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$value',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyTransportCard extends StatelessWidget {
  const _EmptyTransportCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Card(
    child: AdminEmptyState(icon: icon, title: title, subtitle: subtitle),
  );
}

class _VehicleTile extends StatelessWidget {
  const _VehicleTile({
    required this.vehicle,
    required this.onEdit,
    required this.onDeactivate,
    required this.onDelete,
  });
  final Vehicle vehicle;
  final VoidCallback? onEdit, onDeactivate, onDelete;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const AdminIconBadge(icon: Icons.directions_bus_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    vehicle.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: s.m391,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _TransportDetail(
              icon: Icons.airline_seat_recline_normal_rounded,
              text: s.vehicleDetails(
                _vehicleKindLabel(context, vehicle.kind),
                vehicle.capacity,
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _AssignmentStatusPill(
                      label: vehicle.isActive ? s.m55 : s.m390,
                      color: vehicle.isActive
                          ? const Color(0xFF0F766E)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: s.m392,
                  onPressed: onDeactivate,
                  icon: const Icon(Icons.power_settings_new_rounded, size: 20),
                ),
                IconButton(
                  key: ValueKey('admin-vehicle-delete-${vehicle.id}'),
                  tooltip: s.m59,
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: onDelete == null ? null : Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignmentTile extends StatelessWidget {
  const _AssignmentTile({
    required this.assignment,
    required this.onEdit,
    required this.onCancel,
    required this.onArchive,
  });
  final DriverAssignment assignment;
  final VoidCallback? onEdit, onCancel, onArchive;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final departure = assignment.departureDateTime;
    final outbound = assignment.transportDirection == 'outbound';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 68,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withValues(
                      alpha: .55,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        outbound
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        departure == null ? '—' : _displayTime(departure),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assignment.routeLabel,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        departure == null
                            ? assignment.serviceDate
                            : _displayDate(departure),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        outbound ? s.transportOutbound : s.transportInbound,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _TransportDetail(
              icon: Icons.business_outlined,
              text: assignment.workplaceName,
            ),
            const SizedBox(height: 8),
            _TransportDetail(
              icon: Icons.schedule_outlined,
              text: assignment.shiftTypeName ?? s.m412,
            ),
            const SizedBox(height: 8),
            _TransportDetail(
              icon: Icons.person_outline_rounded,
              text: assignment.driverName,
            ),
            const SizedBox(height: 8),
            _TransportDetail(
              icon: Icons.directions_bus_outlined,
              text: assignment.vehicleLabel,
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _AssignmentStatusPill(
                      label: assignment.status.label,
                      color: _colorForStatus(assignment.status),
                    ),
                  ),
                ),
                if (onEdit != null)
                  IconButton(
                    tooltip: s.m393,
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                if (onCancel != null)
                  IconButton(
                    tooltip: s.m371,
                    onPressed: onCancel,
                    icon: const Icon(Icons.cancel_outlined, size: 20),
                  ),
                if (onArchive != null)
                  IconButton(
                    tooltip: s.m59,
                    onPressed: onArchive,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: theme.colorScheme.error,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TransportDetail extends StatelessWidget {
  const _TransportDetail({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
        size: 17,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  );
}

String _vehicleKindLabel(BuildContext context, String kind) => switch (kind) {
  'bus' => S.of(context).m409,
  'minibus' => S.of(context).transportMinibus,
  'car' => S.of(context).transportCar,
  _ => kind,
};

class _AssignmentStatusPill extends StatelessWidget {
  const _AssignmentStatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: Theme.of(context).brightness == Brightness.dark
            ? Color.lerp(color, Colors.white, .4)
            : color,
      ),
    ),
  );
}

class _VehicleEditorDialog extends StatefulWidget {
  const _VehicleEditorDialog({required this.controller, this.vehicle});

  final AppController controller;
  final Vehicle? vehicle;

  @override
  State<_VehicleEditorDialog> createState() => _VehicleEditorDialogState();
}

class _VehicleEditorDialogState extends State<_VehicleEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.vehicle?.displayName ?? '',
  );
  late final _kind = TextEditingController(text: widget.vehicle?.kind ?? '');
  late final _capacity = TextEditingController(
    text: '${widget.vehicle?.capacity ?? 50}',
  );
  late bool _active = widget.vehicle?.isActive ?? true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _kind.dispose();
    _capacity.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = VehicleInput(
      displayName: _name.text.trim(),
      kind: _kind.text.trim(),
      capacity: int.parse(_capacity.text.trim()),
      isActive: _active,
    );
    final success = widget.vehicle == null
        ? await widget.controller.createVehicle(input)
        : await widget.controller.updateVehicle(widget.vehicle!, input);
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).m394;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return TransportEditorDialog(
      title: widget.vehicle == null ? s.m395 : s.m391,
      subtitle: s.transportVehicleHint,
      icon: Icons.directions_bus_rounded,
      width: 500,
      saving: _saving,
      onSave: _save,
      error: _error,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const ValueKey('vehicle-name'),
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: s.m396,
                prefixIcon: const Icon(Icons.directions_bus_outlined),
                counterText: '',
              ),
              validator: (value) =>
                  (value?.trim().length ?? 0) < 2 ? s.m397 : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _kind,
              textInputAction: TextInputAction.next,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: s.m400,
                counterText: '',
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              validator: (value) =>
                  (value?.trim().length ?? 0) < 2 ? s.m401 : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('vehicle-capacity'),
              controller: _capacity,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: s.m402,
                prefixIcon: const Icon(
                  Icons.airline_seat_recline_normal_rounded,
                ),
              ),
              validator: (value) {
                final parsed = int.tryParse(value?.trim() ?? '');
                return parsed == null || parsed < 1 || parsed > 500
                    ? s.m403
                    : null;
              },
              onFieldSubmitted: (_) {
                if (!_saving) _save();
              },
            ),
            const SizedBox(height: 16),
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              child: SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                value: _active,
                onChanged: (value) => setState(() => _active = value),
                title: Text(
                  s.m404,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                subtitle: Text(
                  s.transportVehicleAvailability,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DriverAssignmentEditorDialog extends StatefulWidget {
  const _DriverAssignmentEditorDialog({
    required this.controller,
    this.assignment,
  });

  final AppController controller;
  final DriverAssignment? assignment;

  @override
  State<_DriverAssignmentEditorDialog> createState() =>
      _DriverAssignmentEditorDialogState();
}

class _DriverAssignmentEditorDialogState
    extends State<_DriverAssignmentEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passengerSearch = TextEditingController();
  List<TransportPassenger> _passengers = const [];
  int _passengerGeneration = 0;
  bool _loadingPassengers = false;
  String? _passengerError;
  String? _error;

  @override
  void dispose() {
    _passengerGeneration++;
    _passengerSearch.dispose();
    super.dispose();
  }

  Future<void> _reloadPassengers() async {
    final generation = ++_passengerGeneration;
    final routeId = _routeId;
    final shiftTypeId = _shiftTypeId;
    final token = widget.controller.token;
    setState(() {
      _passengers = const [];
      _passengerError = null;
      _loadingPassengers =
          routeId != null && shiftTypeId != null && token != null;
    });
    if (!_loadingPassengers) return;
    try {
      final passengers = await widget.controller.repository
          .previewTransportPassengers(
            token!,
            routeId: routeId!,
            shiftTypeId: shiftTypeId!,
            shiftWorkDate: _isoDate(_shiftDate),
            transportDirection: _direction,
          );
      if (!mounted || generation != _passengerGeneration) return;
      setState(() {
        _passengers = passengers;
        _loadingPassengers = false;
      });
    } catch (error) {
      if (!mounted || generation != _passengerGeneration) return;
      setState(() {
        _loadingPassengers = false;
        _passengerError = error is RepositoryException
            ? error.message
            : S.of(context).transportPassengersError;
      });
    }
  }

  late final Map<String, int> _stopOffsets = {
    ...?widget.assignment?.stopArrivalOffsets,
  };

  DateTime get _departure =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  String _stopTimeLabel(RouteStop stop) {
    final arrival = _departure.add(
      Duration(minutes: _stopOffsets[stop.id] ?? stop.plannedOffsetMinutes),
    );
    final days = DateTime.utc(
      arrival.year,
      arrival.month,
      arrival.day,
    ).difference(DateTime.utc(_date.year, _date.month, _date.day)).inDays;
    return '${_displayTime(arrival)}${days > 0 ? ' (+$days)' : ''}';
  }

  Future<void> _pickStopTime(RouteStop stop) async {
    final current = _departure.add(
      Duration(minutes: _stopOffsets[stop.id] ?? stop.plannedOffsetMinutes),
    );
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      initialEntryMode: TimePickerEntryMode.input,
    );
    if (time == null || !mounted) return;
    final stops =
        _selectedRoute?.forDirection(_direction).stops ?? <RouteStop>[];
    final index = stops.indexWhere((item) => item.id == stop.id);
    final previous = index > 0
        ? _departure.add(
            Duration(
              minutes:
                  _stopOffsets[stops[index - 1].id] ??
                  stops[index - 1].plannedOffsetMinutes,
            ),
          )
        : _departure;
    var arrival = DateTime(
      previous.year,
      previous.month,
      previous.day,
      time.hour,
      time.minute,
    );
    while (arrival.isBefore(previous)) {
      arrival = DateTime(
        arrival.year,
        arrival.month,
        arrival.day + 1,
        time.hour,
        time.minute,
      );
    }
    final offset = arrival.difference(_departure).inMinutes;
    if (offset < 0 || offset > 2879) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context).tripStopTimeInvalid)),
      );
      return;
    }
    setState(() => _stopOffsets[stop.id] = offset);
  }

  void _selectRoute(String? value) {
    if (_routeId == value) return;
    setState(() {
      _routeId = value;
      _stopOffsets.clear();
      _shiftTypeId = _selectedRoute?.shiftTypeId;
      _direction =
          _selectedRoute?.effectiveDirections.first.direction ?? 'inbound';
      _time = _routeTime();
      _driverId = _availableDrivers.firstOrNull?.id;
    });
    _reloadPassengers();
  }

  Future<void> _createRoute() async {
    FocusScope.of(context).unfocus();
    final route = await showRouteDialog(context, widget.controller);
    if (!mounted || route == null || !route.active) return;
    _selectRoute(route.id);
  }

  late String? _routeId =
      widget.assignment?.routeId ??
      widget.controller.routes.where((item) => item.active).firstOrNull?.id;
  TransportRoute? get _selectedRoute =>
      widget.controller.routes.where((item) => item.id == _routeId).firstOrNull;
  TimeOfDay _routeTime() {
    final minutes =
        parseClockMinutes(
          _selectedRoute?.forDirection(_direction).plannedDepartureTime ??
              '06:00',
        ) ??
        360;
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  late String? _driverId = widget.assignment?.driverUserId;
  late String? _vehicleId =
      widget.assignment?.vehicleId ??
      widget.controller.vehicles.where((item) => item.isActive).firstOrNull?.id;
  late DateTime _date =
      DateTime.tryParse(widget.assignment?.serviceDate ?? '') ?? DateTime.now();
  bool _repeat = false;
  late DateTime _repeatUntil = _date.add(const Duration(days: 28));
  late Set<int> _repeatDays = {_date.weekday};
  late TimeOfDay _time =
      _timeFrom(widget.assignment?.departureDateTime) ?? _routeTime();
  late DriverAssignmentStatus _status =
      widget.assignment?.status ?? DriverAssignmentStatus.scheduled;
  bool _saving = false;
  late String? _shiftTypeId =
      widget.assignment?.shiftTypeId ?? _selectedRoute?.shiftTypeId;
  late String _direction =
      widget.assignment?.transportDirection ??
      _selectedRoute?.effectiveDirections.first.direction ??
      'inbound';
  late DateTime _shiftDate =
      DateTime.tryParse(widget.assignment?.shiftWorkDate ?? '') ?? _date;

  void _suggestShiftTime() {
    final type = widget.controller.shiftTypes
        .where((t) => t.id == _shiftTypeId)
        .firstOrNull;
    _time = _routeTime();
    if (type == null) return;
    final start = parseClockMinutes(type.startTime) ?? 360;
    final total = start + (_direction == 'outbound' ? type.durationMinutes : 0);
    _date = DateTime(
      _shiftDate.year,
      _shiftDate.month,
      _shiftDate.day,
    ).add(Duration(days: total ~/ 1440));
  }

  List<AppUser> get _availableDrivers => widget.controller.users
      .where(
        (user) => user.active && user.roles.contains('driver') && !user.isAdmin,
      )
      .toList(growable: false);

  List<DriverAssignmentStatus> get _statusOptions {
    final current = widget.assignment?.status;
    return switch (current) {
      null => const [DriverAssignmentStatus.scheduled],
      DriverAssignmentStatus.scheduled => const [
        DriverAssignmentStatus.scheduled,
        DriverAssignmentStatus.inProgress,
        DriverAssignmentStatus.cancelled,
      ],
      DriverAssignmentStatus.inProgress => const [
        DriverAssignmentStatus.inProgress,
        DriverAssignmentStatus.completed,
        DriverAssignmentStatus.cancelled,
      ],
      DriverAssignmentStatus.cancelled => const [
        DriverAssignmentStatus.cancelled,
        DriverAssignmentStatus.scheduled,
      ],
      DriverAssignmentStatus.completed => const [
        DriverAssignmentStatus.completed,
      ],
    };
  }

  @override
  void initState() {
    super.initState();
    if (_driverId == null ||
        !_availableDrivers.any((item) => item.id == _driverId)) {
      _driverId = _availableDrivers.firstOrNull?.id;
    }
    _reloadPassengers();
  }

  Future<void> _pickDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (value != null && mounted) {
      setState(() {
        final oldDay = _date.weekday;
        _date = value;
        if (_repeatDays.length == 1 && _repeatDays.contains(oldDay)) {
          _repeatDays = {value.weekday};
        }
        if (_repeatUntil.isBefore(value)) {
          _repeatUntil = value.add(const Duration(days: 28));
        }
      });
    }
  }

  Future<void> _pickRepeatUntil() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _repeatUntil.isBefore(_date) ? _date : _repeatUntil,
      firstDate: _date,
      lastDate: _date.add(const Duration(days: 365)),
    );
    if (value != null && mounted) setState(() => _repeatUntil = value);
  }

  Future<void> _pickTime() async {
    final value = await showTimePicker(context: context, initialTime: _time);
    if (value != null && mounted) setState(() => _time = value);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_routeId == null || _driverId == null || _vehicleId == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final departure = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    final input = DriverAssignmentInput(
      routeId: _routeId!,
      shiftTypeId: _shiftTypeId,
      shiftWorkDate: _shiftTypeId == null ? null : _isoDate(_shiftDate),
      transportDirection: _direction,
      driverUserId: _driverId!,
      vehicleId: _vehicleId!,
      serviceDate: _isoDate(_date),
      departureAt: departure,
      stopArrivalOffsets: _stopOffsets,
      status: _status,
      repeatUntil: widget.assignment == null && _repeat
          ? _isoDate(_repeatUntil)
          : null,
      repeatWeekdays: widget.assignment == null && _repeat
          ? (_repeatDays.toList()..sort())
          : null,
    );
    final success = widget.assignment == null
        ? await widget.controller.createDriverAssignment(input)
        : await widget.controller.updateDriverAssignment(
            widget.assignment!,
            input,
          );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).m405;
      });
    }
  }

  Future<void> _pickShiftDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _shiftDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (value == null || !mounted) return;
    setState(() {
      _shiftDate = value;
      _suggestShiftTime();
    });
    _reloadPassengers();
  }

  Widget _passengerPreview(Vehicle? vehicle) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final users = {for (final user in widget.controller.users) user.id: user};
    final words = _passengerSearch.text.trim().toLowerCase().split(
      RegExp(r'\s+'),
    );
    final filtered = _passengers.where((person) {
      final text =
          '${person.fullName} ${users[person.userId]?.login ?? ''} ${person.stopName ?? ''} ${person.workplaceName} ${person.phone ?? ''}'
              .toLowerCase();
      return words.every(text.contains);
    }).toList();
    return Card(
      color: theme.colorScheme.surfaceContainerLow,
      child: ExpansionTile(
        key: const ValueKey('trip-passenger-preview'),
        initiallyExpanded: true,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(Icons.groups_outlined, color: theme.colorScheme.primary),
        title: Text(
          s.transportPassengersCount(_passengers.length),
          style: theme.textTheme.titleSmall,
        ),
        subtitle: Text(
          s.transportPassengersHint,
          style: theme.textTheme.bodySmall,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          if (_shiftTypeId == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                s.transportSelectShift,
                style: theme.textTheme.bodySmall,
              ),
            )
          else if (_loadingPassengers)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (_passengerError != null)
            Column(
              children: [
                Text(
                  _passengerError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                TextButton.icon(
                  onPressed: _reloadPassengers,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(s.m376),
                ),
              ],
            )
          else ...[
            TextField(
              key: const ValueKey('trip-passenger-search'),
              controller: _passengerSearch,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: s.transportPassengerSearch,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _passengerSearch.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: s.adminClearSearch,
                        onPressed: () => setState(_passengerSearch.clear),
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            if (vehicle != null && _passengers.length > vehicle.capacity)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  s.transportCapacityWarning(
                    _passengers.length,
                    vehicle.capacity,
                  ),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _passengerSearch.text.trim().isEmpty
                      ? s.transportNoPassengers
                      : s.m39,
                  style: theme.textTheme.bodySmall,
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView.separated(
                  primary: false,
                  shrinkWrap: true,
                  itemCount: filtered.length,
                  separatorBuilder: (_, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final person = filtered[index];
                    final user = users[person.userId];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 3,
                      ),
                      leading: CircleAvatar(
                        radius: 17,
                        child: Text(
                          user?.initials ??
                              person.fullName.characters.take(1).toString(),
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                      title: Text(
                        person.fullName,
                        style: theme.textTheme.bodyMedium,
                      ),
                      subtitle: Text(
                        [
                          if (user != null) '@${user.login}',
                          person.stopName?.trim().isNotEmpty == true
                              ? person.stopName!
                              : s.m493,
                        ].join(' · '),
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: Text(
                        person.requiredAt,
                        style: theme.textTheme.labelMedium,
                      ),
                    );
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final routes = widget.controller.routes
        .where((item) => item.active)
        .toList();
    final route = routes.where((item) => item.id == _routeId).firstOrNull;
    final directionRoute = route?.forDirection(_direction);
    final vehicles = widget.controller.vehicles
        .where((item) => item.isActive)
        .toList();
    final vehicle = vehicles.where((item) => item.id == _vehicleId).firstOrNull;
    final drivers = _availableDrivers;
    final dayTrips =
        widget.controller.driverAssignments
            .where(
              (trip) =>
                  trip.id != widget.assignment?.id &&
                  trip.driverUserId == _driverId &&
                  trip.serviceDate == _isoDate(_date) &&
                  trip.status != DriverAssignmentStatus.cancelled,
            )
            .toList()
          ..sort((a, b) => a.departureAt.compareTo(b.departureAt));
    final itinerary = TransportFormSection(
      title: s.transportItinerary,
      icon: Icons.route_outlined,
      children: [
        TransportSearchField(
          key: const ValueKey('trip-route'),
          label: s.m40,
          hint: s.adminRouteSearch,
          icon: Icons.route_outlined,
          value: _routeId,
          requiredMessage: s.m406,
          choices: [
            for (final item in routes)
              TransportChoice(
                id: item.id,
                title: item.label,
                subtitle: item.workplaceName ?? '',
                searchText: item.allStops
                    .map((stop) => stop.placeLabel)
                    .join(' '),
                icon: Icons.route_outlined,
              ),
          ],
          onChanged: _saving ? null : _selectRoute,
        ),
        SizedBox(
          height: 44,
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('trip-create-route'),
              onPressed: _saving ? null : _createRoute,
              icon: const Icon(Icons.add_road_outlined, size: 18),
              label: Text(s.m106),
            ),
          ),
        ),
        TransportSearchField(
          key: const ValueKey('trip-shift'),
          label: s.m411,
          hint: s.adminShiftSearch,
          icon: Icons.schedule_outlined,
          value: _shiftTypeId ?? '',
          choices: [
            if (route?.shiftTypeId == null)
              TransportChoice(
                id: '',
                title: s.m412,
                icon: Icons.remove_circle_outline,
              ),
            for (final shift in widget.controller.shiftTypes)
              if (shift.active &&
                  (route?.shiftTypeId == null ||
                      shift.id == route?.shiftTypeId) &&
                  (shift.workplaceId == null ||
                      shift.workplaceId == route?.workplaceId))
                TransportChoice(
                  id: shift.id,
                  title: shift.name,
                  subtitle:
                      '${shift.scheduleLabel} · ${shift.workplaceId == null ? s.transportAnyWorkplace : route?.workplaceName ?? ''}',
                  searchText: shift.code,
                  icon: Icons.schedule_outlined,
                ),
          ],
          onChanged: _saving || route == null
              ? null
              : (value) {
                  setState(() {
                    _shiftTypeId = value.isEmpty ? null : value;
                    _suggestShiftTime();
                  });
                  _reloadPassengers();
                },
        ),
      ],
    );
    final crew = TransportFormSection(
      title: s.transportCrew,
      icon: Icons.directions_bus_outlined,
      children: [
        TransportSearchField(
          key: const ValueKey('trip-driver'),
          label: s.m177,
          hint: s.transportDriverSearch,
          icon: Icons.person_outline_rounded,
          value: _driverId,
          requiredMessage: s.m407,
          choices: [
            for (final driver in drivers)
              TransportChoice(
                id: driver.id,
                title: driver.displayName,
                subtitle:
                    '@${driver.login}${driver.phone == null ? '' : ' · ${driver.phone}'}',
                searchText: driver.city ?? '',
                icon: Icons.person_outline_rounded,
              ),
          ],
          onChanged: _saving
              ? null
              : (value) => setState(() => _driverId = value),
        ),
        SizedBox(
          height: 44,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              drivers.isEmpty ? s.m408 : s.transportDriversHint,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: drivers.isEmpty
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        TransportSearchField(
          key: const ValueKey('trip-vehicle'),
          label: s.m409,
          hint: s.transportVehicleSearch,
          icon: Icons.directions_bus_outlined,
          value: _vehicleId,
          requiredMessage: s.m410,
          choices: [
            for (final item in vehicles)
              TransportChoice(
                id: item.id,
                title: item.displayName,
                subtitle: s.vehicleDetails(
                  _vehicleKindLabel(context, item.kind),
                  item.capacity,
                ),
                searchText: item.kind,
                icon: Icons.directions_bus_outlined,
              ),
          ],
          onChanged: _saving
              ? null
              : (value) => setState(() => _vehicleId = value),
        ),
      ],
    );
    return TransportEditorDialog(
      title: widget.assignment == null ? s.m386 : s.m393,
      subtitle: s.transportTripHint,
      icon: Icons.add_road_rounded,
      saving: _saving,
      error: _error,
      onSave: routes.isEmpty || vehicles.isEmpty || drivers.isEmpty
          ? null
          : _save,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth < 600
                  ? Column(
                      children: [itinerary, const SizedBox(height: 24), crew],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: itinerary),
                        const SizedBox(width: 24),
                        Expanded(child: crew),
                      ],
                    ),
            ),
            const SizedBox(height: 24),
            TransportFormSection(
              title: s.transportSchedule,
              icon: Icons.event_outlined,
              children: [
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: 'inbound',
                      enabled:
                          route?.effectiveDirections.any(
                            (item) => item.direction == 'inbound',
                          ) ??
                          false,
                      icon: const Icon(Icons.north_east_rounded),
                      label: Text(s.transportInbound),
                    ),
                    ButtonSegment(
                      value: 'outbound',
                      enabled:
                          route?.effectiveDirections.any(
                            (item) => item.direction == 'outbound',
                          ) ??
                          false,
                      icon: const Icon(Icons.south_west_rounded),
                      label: Text(s.transportOutbound),
                    ),
                  ],
                  selected: {_direction},
                  onSelectionChanged: _saving
                      ? null
                      : (value) {
                          setState(() {
                            _direction = value.single;
                            _stopOffsets.clear();
                            _suggestShiftTime();
                          });
                          _reloadPassengers();
                        },
                ),
                const SizedBox(height: 12),
                if (_shiftTypeId != null) ...[
                  _TransportDateField(
                    label: s.transportShiftDate,
                    value: _displayDate(_shiftDate),
                    icon: Icons.calendar_month_outlined,
                    onTap: _pickShiftDate,
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: _TransportDateField(
                        label: s.transportDepartureDate,
                        value: _displayDate(_date),
                        icon: Icons.event_outlined,
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TransportDateField(
                        label: s.transportDepartureTime,
                        value: _time.format(context),
                        icon: Icons.schedule_outlined,
                        onTap: _pickTime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  s.transportScheduleHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (widget.assignment == null) ...[
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.tripRepeat),
                    value: _repeat,
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _repeat = value),
                  ),
                  if (_repeat) ...[
                    _TransportDateField(
                      label: s.tripRepeatUntil,
                      value: _displayDate(_repeatUntil),
                      icon: Icons.event_repeat_rounded,
                      onTap: _pickRepeatUntil,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.tripRepeatWeekdays,
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (var weekday = 1; weekday <= 7; weekday++)
                          FilterChip(
                            label: Text(
                              DateFormat.E(
                                Localizations.localeOf(context).languageCode,
                              ).format(DateTime(2024, 1, weekday)),
                            ),
                            selected: _repeatDays.contains(weekday),
                            onSelected: _saving
                                ? null
                                : (selected) => setState(() {
                                    if (selected) {
                                      _repeatDays.add(weekday);
                                    } else if (_repeatDays.length > 1) {
                                      _repeatDays.remove(weekday);
                                    }
                                  }),
                          ),
                      ],
                    ),
                  ],
                ],
                if (dayTrips.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(s.driverTripsThatDay, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  for (final trip in dayTrips)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          const Icon(Icons.schedule_outlined, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${trip.departureDateTime == null ? '—' : TimeOfDay.fromDateTime(trip.departureDateTime!).format(context)} · ${trip.routeName} · ${trip.status.label}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    s.driverTripsSequentialHint,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            _passengerPreview(vehicle),
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.surfaceContainerLow,
              child: ExpansionTile(
                key: ValueKey('trip-stop-timetable-$_routeId'),
                shape: const Border(),
                collapsedShape: const Border(),
                leading: Icon(
                  Icons.alt_route_rounded,
                  color: theme.colorScheme.primary,
                ),
                title: Text(s.tripStopTimes, style: theme.textTheme.titleSmall),
                subtitle: Text(
                  s.tripStopTimesHint,
                  style: theme.textTheme.bodySmall,
                ),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: [
                  if (directionRoute == null || directionRoute.stops.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        s.transportNoStops,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  for (final (index, stop)
                      in (directionRoute?.stops ?? <RouteStop>[]).indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 13,
                            child: Text(
                              '${index + 1}',
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stop.name,
                                  style: theme.textTheme.bodyMedium,
                                ),
                                Text(
                                  [stop.address, stop.city]
                                      .whereType<String>()
                                      .where((s) => s.isNotEmpty)
                                      .join(', '),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            key: ValueKey('trip-stop-time-${stop.id}'),
                            onPressed: () => _pickStopTime(stop),
                            child: Text(_stopTimeLabel(stop)),
                          ),
                          if (_stopOffsets.containsKey(stop.id))
                            IconButton(
                              tooltip: s.tripStopReset,
                              onPressed: () =>
                                  setState(() => _stopOffsets.remove(stop.id)),
                              icon: const Icon(Icons.restart_alt, size: 20),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (widget.assignment != null) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<DriverAssignmentStatus>(
                initialValue: _status,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: s.m418,
                  prefixIcon: Icon(_iconForStatus(_status)),
                ),
                items: [
                  for (final status in _statusOptions)
                    DropdownMenuItem(value: status, child: Text(status.label)),
                ],
                onChanged: (value) =>
                    setState(() => _status = value ?? _status),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TransportDateField extends StatelessWidget {
  const _TransportDateField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });
  final String label, value;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 19),
        ),
        child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ),
    ),
  );
}

Color _colorForStatus(DriverAssignmentStatus status) => switch (status) {
  DriverAssignmentStatus.scheduled => const Color(0xFF2563EB),
  DriverAssignmentStatus.inProgress => const Color(0xFF0F766E),
  DriverAssignmentStatus.completed => const Color(0xFF64748B),
  DriverAssignmentStatus.cancelled => const Color(0xFFB91C1C),
};

IconData _iconForStatus(DriverAssignmentStatus status) => switch (status) {
  DriverAssignmentStatus.scheduled => Icons.event_available_outlined,
  DriverAssignmentStatus.inProgress => Icons.directions_bus_rounded,
  DriverAssignmentStatus.completed => Icons.task_alt_outlined,
  DriverAssignmentStatus.cancelled => Icons.cancel_outlined,
};

TimeOfDay? _timeFrom(DateTime? value) =>
    value == null ? null : TimeOfDay(hour: value.hour, minute: value.minute);

String _isoDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _displayDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';

String _displayTime(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
