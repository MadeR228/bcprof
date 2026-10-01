import '../localization/app_localizations.dart';

enum DriverAssignmentStatus { scheduled, inProgress, completed, cancelled }

class ReplacementDriver {
  const ReplacementDriver({required this.id, required this.fullName});
  final String id, fullName;
  factory ReplacementDriver.fromJson(Map<String, dynamic> json) =>
      ReplacementDriver(
        id: json['id'] as String,
        fullName: json['fullName'] as String,
      );
}

class DriverHandoverRequest {
  const DriverHandoverRequest({
    required this.id,
    required this.assignmentId,
    required this.routeId,
    required this.routeName,
    required this.serviceDate,
    required this.direction,
    required this.fromDriverId,
    required this.fromDriverName,
    required this.toDriverId,
    required this.status,
    this.departureAt,
  });
  final String id,
      assignmentId,
      routeId,
      routeName,
      serviceDate,
      direction,
      fromDriverId,
      fromDriverName,
      toDriverId,
      status;
  final String? departureAt;
  factory DriverHandoverRequest.fromJson(Map<String, dynamic> json) =>
      DriverHandoverRequest(
        id: json['id'] as String,
        assignmentId: json['assignmentId']?.toString() ?? '',
        routeId: json['routeId'] as String,
        routeName: json['routeName'] as String,
        serviceDate: json['serviceDate'] as String,
        direction: json['direction'] as String,
        fromDriverId: json['fromDriverId'] as String,
        fromDriverName: json['fromDriverName'] as String,
        toDriverId: json['toDriverId'] as String,
        status: json['status'] as String,
        departureAt: json['departureAt']?.toString(),
      );
}

extension DriverAssignmentStatusWire on DriverAssignmentStatus {
  String get wireName => switch (this) {
    DriverAssignmentStatus.scheduled => 'scheduled',
    DriverAssignmentStatus.inProgress => 'in_progress',
    DriverAssignmentStatus.completed => 'completed',
    DriverAssignmentStatus.cancelled => 'cancelled',
  };

  String get label => switch (this) {
    DriverAssignmentStatus.scheduled => S.current.m613,
    DriverAssignmentStatus.inProgress => S.current.m614,
    DriverAssignmentStatus.completed => S.current.m615,
    DriverAssignmentStatus.cancelled => S.current.m616,
  };

  static DriverAssignmentStatus fromWire(Object? value) =>
      switch (value?.toString()) {
        'in_progress' => DriverAssignmentStatus.inProgress,
        'completed' => DriverAssignmentStatus.completed,
        'cancelled' => DriverAssignmentStatus.cancelled,
        _ => DriverAssignmentStatus.scheduled,
      };
}

class Vehicle {
  const Vehicle({
    required this.id,
    required this.registrationPlate,
    required this.displayName,
    required this.kind,
    required this.capacity,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String registrationPlate;
  final String displayName;
  final String kind;
  final int capacity;
  final bool isActive;
  final String? createdAt;
  final String? updatedAt;

  String get label => displayName;

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
    id: json['id']?.toString() ?? '',
    registrationPlate: json['registrationPlate']?.toString() ?? '',
    displayName: json['displayName']?.toString() ?? '',
    kind: json['kind']?.toString() ?? 'bus',
    capacity: (json['capacity'] as num?)?.toInt() ?? 0,
    isActive: json['isActive'] as bool? ?? true,
    createdAt: _transportString(json['createdAt']),
    updatedAt: _transportString(json['updatedAt']),
  );
}

class VehicleInput {
  const VehicleInput({
    this.registrationPlate,
    required this.displayName,
    required this.kind,
    required this.capacity,
    this.isActive = true,
  });

  final String? registrationPlate;
  final String displayName;
  final String kind;
  final int capacity;
  final bool isActive;

  Map<String, dynamic> toJson() => {
    if (registrationPlate != null)
      'registrationPlate': registrationPlate!.trim().toUpperCase(),
    'displayName': displayName.trim(),
    'kind': kind.trim(),
    'capacity': capacity,
    'isActive': isActive,
  };
}

class DriverAssignment {
  const DriverAssignment({
    required this.id,
    this.stopArrivalOffsets = const {},
    this.delayMinutes = 0,
    required this.routeId,
    this.shiftTypeId,
    this.shiftWorkDate,
    this.transportDirection = 'inbound',
    required this.routeCode,
    required this.routeName,
    required this.workplaceId,
    required this.workplaceName,
    required this.driverUserId,
    required this.driverName,
    required this.vehicleId,
    required this.vehicleRegistrationPlate,
    required this.vehicleDisplayName,
    required this.vehicleKind,
    required this.vehicleCapacity,
    required this.serviceDate,
    required this.departureAt,
    required this.status,
    this.shiftTypeName,
    this.driverPhone,
    this.driverAvatarUrl,
    this.startedAt,
    this.endedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final Map<String, int> stopArrivalOffsets;
  final int delayMinutes;
  final String routeId;
  final String? shiftTypeId;
  final String? shiftWorkDate;
  final String transportDirection;
  final String routeCode;
  final String routeName;
  final String workplaceId;
  final String workplaceName;
  final String driverUserId;
  final String driverName;
  final String? shiftTypeName;
  final String? driverPhone;
  final String? driverAvatarUrl;
  final String vehicleId;
  final String vehicleRegistrationPlate;
  final String vehicleDisplayName;
  final String vehicleKind;
  final int vehicleCapacity;
  final String serviceDate;
  final String departureAt;
  final DriverAssignmentStatus status;
  final String? startedAt;
  final String? endedAt;
  final String? createdAt;
  final String? updatedAt;

  String get routeLabel => routeName;
  String get vehicleLabel => vehicleDisplayName;
  DateTime? get departureDateTime => DateTime.tryParse(departureAt)?.toLocal();

  DriverAssignment withProgress(DriverAssignmentStatus nextStatus) =>
      DriverAssignment(
        id: id,
        stopArrivalOffsets: stopArrivalOffsets,
        delayMinutes: delayMinutes,
        routeId: routeId,
        shiftTypeId: shiftTypeId,
        shiftWorkDate: shiftWorkDate,
        transportDirection: transportDirection,
        routeCode: routeCode,
        routeName: routeName,
        workplaceId: workplaceId,
        workplaceName: workplaceName,
        driverUserId: driverUserId,
        driverName: driverName,
        vehicleId: vehicleId,
        vehicleRegistrationPlate: vehicleRegistrationPlate,
        vehicleDisplayName: vehicleDisplayName,
        vehicleKind: vehicleKind,
        vehicleCapacity: vehicleCapacity,
        serviceDate: serviceDate,
        departureAt: departureAt,
        status: nextStatus,
        shiftTypeName: shiftTypeName,
        driverPhone: driverPhone,
        driverAvatarUrl: driverAvatarUrl,
        startedAt: nextStatus == DriverAssignmentStatus.inProgress
            ? DateTime.now().toUtc().toIso8601String()
            : startedAt,
        endedAt: nextStatus == DriverAssignmentStatus.completed
            ? DateTime.now().toUtc().toIso8601String()
            : endedAt,
        createdAt: createdAt,
        updatedAt: DateTime.now().toUtc().toIso8601String(),
      );

  DriverAssignment withDelay(int minutes) => DriverAssignment(
    id: id,
    stopArrivalOffsets: stopArrivalOffsets,
    delayMinutes: minutes,
    routeId: routeId,
    shiftTypeId: shiftTypeId,
    shiftWorkDate: shiftWorkDate,
    transportDirection: transportDirection,
    routeCode: routeCode,
    routeName: routeName,
    workplaceId: workplaceId,
    workplaceName: workplaceName,
    driverUserId: driverUserId,
    driverName: driverName,
    vehicleId: vehicleId,
    vehicleRegistrationPlate: vehicleRegistrationPlate,
    vehicleDisplayName: vehicleDisplayName,
    vehicleKind: vehicleKind,
    vehicleCapacity: vehicleCapacity,
    serviceDate: serviceDate,
    departureAt: departureAt,
    status: status,
    shiftTypeName: shiftTypeName,
    driverPhone: driverPhone,
    driverAvatarUrl: driverAvatarUrl,
    startedAt: startedAt,
    endedAt: endedAt,
    createdAt: createdAt,
    updatedAt: DateTime.now().toUtc().toIso8601String(),
  );

  DateTime? arrivalForStop(String stopId, int defaultOffset) =>
      departureDateTime?.add(
        Duration(minutes: stopArrivalOffsets[stopId] ?? defaultOffset),
      );

  String arrivalLabelForStop(String stopId, int defaultOffset) {
    final arrival = arrivalForStop(stopId, defaultOffset);
    if (arrival == null) return '—';
    final time =
        '${arrival.hour.toString().padLeft(2, '0')}:${arrival.minute.toString().padLeft(2, '0')}';
    final departure = departureDateTime!;
    final days = DateTime.utc(arrival.year, arrival.month, arrival.day)
        .difference(
          DateTime.utc(departure.year, departure.month, departure.day),
        )
        .inDays;
    return days > 0 ? '$time (+$days)' : time;
  }

  factory DriverAssignment.fromJson(Map<String, dynamic> json) =>
      DriverAssignment(
        id: json['id']?.toString() ?? '',
        stopArrivalOffsets: {
          for (final entry
              in (json['stopArrivalOffsets'] as Map? ?? const {}).entries)
            if (entry.value is num)
              entry.key.toString(): (entry.value as num).toInt(),
        },
        delayMinutes: (json['delayMinutes'] as num?)?.toInt() ?? 0,
        routeId: json['routeId']?.toString() ?? '',
        shiftTypeId: json['shiftTypeId']?.toString(),
        shiftTypeName: json['shiftTypeName']?.toString(),
        shiftWorkDate: json['shiftWorkDate']?.toString(),
        transportDirection: json['transportDirection']?.toString() ?? 'inbound',
        routeCode: json['routeCode']?.toString() ?? '',
        routeName: json['routeName']?.toString() ?? '',
        workplaceId: json['workplaceId']?.toString() ?? '',
        workplaceName: json['workplaceName']?.toString() ?? '',
        driverUserId: json['driverUserId']?.toString() ?? '',
        driverName: json['driverName']?.toString() ?? '',
        driverPhone: _transportString(json['driverPhone']),
        driverAvatarUrl: _transportString(json['driverAvatarUrl']),
        vehicleId: json['vehicleId']?.toString() ?? '',
        vehicleRegistrationPlate:
            json['vehicleRegistrationPlate']?.toString() ?? '',
        vehicleDisplayName: json['vehicleDisplayName']?.toString() ?? '',
        vehicleKind: json['vehicleKind']?.toString() ?? 'bus',
        vehicleCapacity: (json['vehicleCapacity'] as num?)?.toInt() ?? 0,
        serviceDate: json['serviceDate']?.toString() ?? '',
        departureAt: json['departureAt']?.toString() ?? '',
        status: DriverAssignmentStatusWire.fromWire(json['status']),
        startedAt: _transportString(json['startedAt']),
        endedAt: _transportString(json['endedAt']),
        createdAt: _transportString(json['createdAt']),
        updatedAt: _transportString(json['updatedAt']),
      );
}

class DriverAssignmentInput {
  const DriverAssignmentInput({
    required this.routeId,
    this.shiftTypeId,
    this.shiftWorkDate,
    this.transportDirection = 'inbound',
    required this.driverUserId,
    required this.vehicleId,
    required this.serviceDate,
    required this.departureAt,
    this.status = DriverAssignmentStatus.scheduled,
    this.stopArrivalOffsets,
    this.repeatUntil,
    this.repeatWeekdays,
  });

  final String routeId;
  final String? shiftTypeId;
  final String? shiftWorkDate;
  final String transportDirection;
  final String driverUserId;
  final String vehicleId;
  final String serviceDate;
  final DateTime departureAt;
  final Map<String, int>? stopArrivalOffsets;
  final String? repeatUntil;
  final List<int>? repeatWeekdays;
  final DriverAssignmentStatus status;

  Map<String, dynamic> toJson({bool includeStatus = true}) => {
    'routeId': routeId,
    if (stopArrivalOffsets != null) 'stopArrivalOffsets': stopArrivalOffsets,
    'shiftTypeId': shiftTypeId,
    'shiftWorkDate': shiftWorkDate,
    'transportDirection': transportDirection,
    'driverUserId': driverUserId,
    'vehicleId': vehicleId,
    'serviceDate': serviceDate,
    'departureAt': departureAt.toUtc().toIso8601String(),
    if (repeatUntil != null) 'repeatUntil': repeatUntil,
    if (repeatWeekdays != null) 'repeatWeekdays': repeatWeekdays,
    if (includeStatus) 'status': status.wireName,
  };
}

class DriverAssignmentSchedule {
  const DriverAssignmentSchedule({
    required this.from,
    required this.to,
    required this.items,
  });

  final String from;
  final String to;
  final List<DriverAssignment> items;

  factory DriverAssignmentSchedule.fromJson(Map<String, dynamic> json) =>
      DriverAssignmentSchedule(
        from: json['from']?.toString() ?? '',
        to: json['to']?.toString() ?? '',
        items: _transportObjectList(
          json['items'],
        ).map(DriverAssignment.fromJson).toList(growable: false),
      );
}

List<Map<String, dynamic>> _transportObjectList(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false)
    : const [];

String? _transportString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

class TransportPassenger {
  const TransportPassenger({
    required this.userId,
    required this.fullName,
    this.phone,
    this.address,
    this.city,
    this.stopName,
    this.stopId,
    required this.workplaceName,
    this.workplaceAddress,
    this.workplaceCity,
    required this.requiredAt,
    required this.transportDate,
  });
  final String userId, fullName, workplaceName, requiredAt, transportDate;
  final String? phone, address, city, stopId, stopName, workplaceAddress, workplaceCity;
  String get homeLabel => [
    address,
    city,
  ].whereType<String>().where((v) => v.trim().isNotEmpty).join(', ');
  String get workplaceLabel => [
    workplaceName,
    workplaceAddress,
    workplaceCity,
  ].whereType<String>().where((v) => v.trim().isNotEmpty).join(', ');
  factory TransportPassenger.fromJson(Map<String, dynamic> json) =>
      TransportPassenger(
        userId: '${json['userId']}',
        fullName: '${json['fullName']}',
        phone: json['phone'] as String?,
        address: json['address'] as String?,
        city: json['city'] as String?,
        stopName: _transportString(json['stopName']),
        stopId: _transportString(json['stopId']),
        workplaceName: '${json['workplaceName']}',
        workplaceAddress: json['workplaceAddress'] as String?,
        workplaceCity: json['workplaceCity'] as String?,
        requiredAt: '${json['requiredAt']}',
        transportDate: '${json['transportDate']}',
      );
}
