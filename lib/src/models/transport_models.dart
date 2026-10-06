import '../localization/app_localizations.dart';
import 'models.dart' show ShiftType, dateOnly, parseClockMinutes;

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

/// Handover requests are read ten at a time.
const handoverPageSize = 10;

/// One driver asking another to take a scheduled trip of his.
class DriverHandoverRequest {
  const DriverHandoverRequest({
    required this.id,
    required this.assignmentId,
    required this.routeName,
    required this.serviceDate,
    required this.direction,
    required this.fromDriverId,
    required this.fromDriverName,
    required this.toDriverId,
    this.toDriverName = '',
    required this.status,
    this.departureAt,
    this.createdAt,
    this.respondedAt,
  });
  final String id,
      assignmentId,
      // The name of the trip that is handed over.
      routeName,
      serviceDate,
      direction,
      fromDriverId,
      fromDriverName,
      toDriverId,
      toDriverName,
      // `pending`, `accepted`, `rejected`, or `expired` for a request
      // nobody answered before its trip left.
      status;
  final String? departureAt, createdAt, respondedAt;

  factory DriverHandoverRequest.fromJson(Map<String, dynamic> json) =>
      DriverHandoverRequest(
        id: json['id'] as String,
        assignmentId: json['assignmentId']?.toString() ?? '',
        routeName: json['routeName']?.toString() ?? '',
        serviceDate: json['serviceDate'] as String,
        direction: json['direction'] as String,
        fromDriverId: json['fromDriverId'] as String,
        fromDriverName: json['fromDriverName'] as String,
        toDriverId: json['toDriverId'] as String,
        toDriverName: json['toDriverName']?.toString() ?? '',
        status: json['status'] as String,
        departureAt: json['departureAt']?.toString(),
        createdAt: json['createdAt']?.toString(),
        respondedAt: json['respondedAt']?.toString(),
      );

  /// The same request with another status, answered at [respondedAt].
  DriverHandoverRequest withStatus(String status, {String? respondedAt}) =>
      DriverHandoverRequest(
        id: id,
        assignmentId: assignmentId,
        routeName: routeName,
        serviceDate: serviceDate,
        direction: direction,
        fromDriverId: fromDriverId,
        fromDriverName: fromDriverName,
        toDriverId: toDriverId,
        toDriverName: toDriverName,
        status: status,
        departureAt: departureAt,
        createdAt: createdAt,
        respondedAt: respondedAt ?? this.respondedAt,
      );
}

/// Which handover requests a page is taken from. The server applies it, so a
/// filter or a search reaches requests that are on no page read so far.
class HandoverQuery {
  const HandoverQuery({this.status, this.box, this.search = ''});

  /// `pending`, `accepted`, `rejected` or `expired`; null for every status.
  final String? status;

  /// `incoming` for the requests the driver received, `outgoing` for those
  /// he sent; null for both.
  final String? box;

  /// Words typed into the search; every one has to occur in the name of the
  /// trip or of a driver.
  final String search;

  /// The words of [search] in lower case, as the server matches them.
  List<String> get terms => search
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((term) => term.isNotEmpty)
      .take(5)
      .toList(growable: false);

  Map<String, String> toParameters() => {
    'status': ?status,
    'box': ?box,
    if (search.trim().isNotEmpty) 'search': search.trim(),
  };

  HandoverQuery copyWith({
    String? Function()? status,
    String? Function()? box,
    String? search,
  }) => HandoverQuery(
    status: status == null ? this.status : status(),
    box: box == null ? this.box : box(),
    search: search ?? this.search,
  );

  /// Whether [request] belongs to this query as [driverId] reads it, for a
  /// backend that keeps every request in memory.
  bool matches(DriverHandoverRequest request, String driverId) {
    if (status != null && request.status != status) return false;
    if (box == 'incoming' && request.toDriverId != driverId) return false;
    if (box == 'outgoing' && request.fromDriverId != driverId) return false;
    final fields = [
      request.routeName,
      request.fromDriverName,
      request.toDriverName,
    ].map((field) => field.toLowerCase()).toList(growable: false);
    return terms.every((term) => fields.any((field) => field.contains(term)));
  }

  @override
  bool operator ==(Object other) =>
      other is HandoverQuery &&
      other.status == status &&
      other.box == box &&
      other.search.trim() == search.trim();

  @override
  int get hashCode => Object.hash(status, box, search.trim());
}

/// One page of handover requests, newest first, with its place among all
/// pages.
class DriverHandoverPage {
  const DriverHandoverPage({
    required this.items,
    this.page = 1,
    this.pages = 1,
    this.total = 0,
  });

  final List<DriverHandoverRequest> items;

  /// The page these items are, from 1. The server answers with the last
  /// page when a later one is asked for.
  final int page;
  final int pages;

  /// How many requests the query matches on all pages together.
  final int total;

  factory DriverHandoverPage.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) =>
              DriverHandoverRequest.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
    return DriverHandoverPage(
      items: items,
      page: (json['page'] as num?)?.toInt() ?? 1,
      pages: (json['pages'] as num?)?.toInt() ?? 1,
      total: (json['total'] as num?)?.toInt() ?? items.length,
    );
  }
}

/// The trips to hand over are offered ten at a time.
const handoverTripPageSize = 10;

/// A scheduled trip of the driver that he can offer to a colleague, as the
/// list of such trips shows it.
class HandoverTrip {
  const HandoverTrip({
    required this.id,
    required this.name,
    required this.serviceDate,
    required this.direction,
    this.departureAt,
    this.handoverPending = false,
  });

  final String id;

  /// What the trip is called: its own name or that of its workplace.
  final String name;
  final String serviceDate;
  final String direction;
  final String? departureAt;

  /// A request for this trip already waits for its answer.
  final bool handoverPending;

  bool get inbound => direction != 'outbound';
  DateTime? get departureDateTime =>
      DateTime.tryParse(departureAt ?? '')?.toLocal();

  factory HandoverTrip.fromJson(Map<String, dynamic> json) => HandoverTrip(
    id: json['id'] as String,
    name: json['name']?.toString() ?? '',
    serviceDate: json['serviceDate'] as String,
    direction: json['direction']?.toString() ?? 'inbound',
    departureAt: json['departureAt']?.toString(),
    handoverPending: json['handoverPending'] == true,
  );
}

/// One page of the trips that can be handed over, the earliest first, with
/// its place among all pages.
class HandoverTripPage {
  const HandoverTripPage({
    required this.items,
    this.page = 1,
    this.pages = 1,
    this.total = 0,
  });

  final List<HandoverTrip> items;

  /// The page these items are, from 1. The server answers with the last
  /// page when a later one is asked for.
  final int page;
  final int pages;

  /// How many trips the search finds on all pages together.
  final int total;

  factory HandoverTripPage.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => HandoverTrip.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
    return HandoverTripPage(
      items: items,
      page: (json['page'] as num?)?.toInt() ?? 1,
      pages: (json['pages'] as num?)?.toInt() ?? 1,
      total: (json['total'] as num?)?.toInt() ?? items.length,
    );
  }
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

/// A stop of the shared list. It belongs to no route: any number of trips
/// may pass it, each at its own time. Two stops with the same name are two
/// stops; only their ids tell them apart.
class TransportStop {
  const TransportStop({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    this.latitude,
    this.longitude,
    this.isActive = true,
    this.userCount = 0,
    this.templateCount = 0,
  });

  final String id;
  final String name;
  final String address;
  final String city;
  final double? latitude;
  final double? longitude;
  final bool isActive;

  /// How many people board here now, and how many trip templates pass it.
  final int userCount;
  final int templateCount;

  String get addressLabel =>
      [address, city].where((value) => value.trim().isNotEmpty).join(', ');
  String get placeLabel => [
    name,
    address,
    city,
  ].where((value) => value.trim().isNotEmpty).join(' · ');

  factory TransportStop.fromJson(Map<String, dynamic> json) => TransportStop(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    address: json['address']?.toString() ?? '',
    city: json['city']?.toString() ?? '',
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    isActive: json['isActive'] as bool? ?? true,
    userCount: (json['userCount'] as num?)?.toInt() ?? 0,
    templateCount: (json['templateCount'] as num?)?.toInt() ?? 0,
  );
}

class TransportStopInput {
  const TransportStopInput({
    required this.name,
    required this.address,
    required this.city,
    this.isActive = true,
  });

  final String name;
  final String address;
  final String city;
  final bool isActive;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'address': address.trim(),
    'city': city.trim(),
    'isActive': isActive,
  };
}

/// One page of the shared stops, as the server pages and searches them.
class TransportStopPage {
  const TransportStopPage({
    required this.items,
    this.page = 1,
    this.pages = 1,
    this.total = 0,
  });

  final List<TransportStop> items;
  final int page;
  final int pages;
  final int total;

  factory TransportStopPage.fromJson(Map<String, dynamic> json) =>
      TransportStopPage(
        items: _transportObjectList(
          json['items'],
        ).map(TransportStop.fromJson).toList(growable: false),
        page: (json['page'] as num?)?.toInt() ?? 1,
        pages: (json['pages'] as num?)?.toInt() ?? 1,
        total: (json['total'] as num?)?.toInt() ?? 0,
      );
}

/// The stop of a worker for a period. A move adds a period; the earlier
/// ones stay as they were.
class UserStopAssignment {
  const UserStopAssignment({
    required this.id,
    required this.userId,
    required this.stopId,
    required this.validFrom,
    this.validUntil,
    this.stopName = '',
    this.stopAddress = '',
    this.stopCity = '',
    this.stopActive = true,
    this.isCurrent = false,
  });

  final String id;
  final String userId;
  final String stopId;
  final String validFrom;
  final String? validUntil;
  final String stopName;
  final String stopAddress;
  final String stopCity;
  final bool stopActive;

  /// Whether the period covers today.
  final bool isCurrent;

  String get addressLabel => [
    stopAddress,
    stopCity,
  ].where((value) => value.trim().isNotEmpty).join(', ');
  String get stopLabel => [
    stopName,
    stopAddress,
    stopCity,
  ].where((value) => value.trim().isNotEmpty).join(' · ');

  factory UserStopAssignment.fromJson(Map<String, dynamic> json) =>
      UserStopAssignment(
        id: json['id']?.toString() ?? '',
        userId: json['userId']?.toString() ?? '',
        stopId: json['stopId']?.toString() ?? '',
        validFrom: json['validFrom']?.toString() ?? '',
        validUntil: _transportString(json['validUntil']),
        stopName: json['stopName']?.toString() ?? '',
        stopAddress: json['stopAddress']?.toString() ?? '',
        stopCity: json['stopCity']?.toString() ?? '',
        stopActive: json['stopActive'] as bool? ?? true,
        isCurrent: json['isCurrent'] as bool? ?? false,
      );
}

/// A stop of one trip or one template: when the bus is there, counted in
/// minutes after the departure.
class TripStop {
  const TripStop({
    required this.stopId,
    required this.name,
    required this.offsetMinutes,
    this.address = '',
    this.city = '',
    this.passengerCount = 0,
    this.isActive = true,
  });

  final String stopId;
  final String name;
  final String address;
  final String city;
  final int offsetMinutes;

  /// How many passengers of the trip use this stop.
  final int passengerCount;

  /// False for a stop that was since taken out of the shared list.
  final bool isActive;

  String get addressLabel =>
      [address, city].where((value) => value.trim().isNotEmpty).join(', ');

  TripStop withOffset(int minutes) => TripStop(
    stopId: stopId,
    name: name,
    address: address,
    city: city,
    offsetMinutes: minutes,
    passengerCount: passengerCount,
    isActive: isActive,
  );

  factory TripStop.of(TransportStop stop, int offsetMinutes) => TripStop(
    stopId: stop.id,
    name: stop.name,
    address: stop.address,
    city: stop.city,
    offsetMinutes: offsetMinutes,
    isActive: stop.isActive,
  );

  factory TripStop.fromJson(Map<String, dynamic> json) => TripStop(
    stopId: json['stopId']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    address: json['address']?.toString() ?? '',
    city: json['city']?.toString() ?? '',
    offsetMinutes: (json['offsetMinutes'] as num?)?.toInt() ?? 0,
    passengerCount: (json['passengerCount'] as num?)?.toInt() ?? 0,
    isActive: json['isActive'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {
    'stopId': stopId,
    'offsetMinutes': offsetMinutes,
  };
}

List<TripStop> _tripStops(Object? value) =>
    _transportObjectList(value).map(TripStop.fromJson).toList(growable: false);

/// `HH:MM` of a clock reading [minutes] after [time] (also `HH:MM`).
String clockAfter(String time, int minutes) {
  final total = ((parseClockMinutes(time) ?? 0) + minutes) % 1440;
  return '${(total ~/ 60).toString().padLeft(2, '0')}:${(total % 60).toString().padLeft(2, '0')}';
}

/// A dated trip. It carries its own stops and knows its workplace, which is
/// always the last point on the way to work and the first on the way back.
class DriverAssignment {
  const DriverAssignment({
    required this.id,
    this.name,
    this.stops = const [],
    this.workplaceOffsetMinutes = 0,
    this.delayMinutes = 0,
    this.seriesId,
    this.planId,
    this.seriesDetached = false,
    this.shiftTypeId,
    this.shiftWorkDate,
    this.transportDirection = 'inbound',
    required this.workplaceId,
    required this.workplaceName,
    this.workplaceAddress = '',
    this.workplaceCity = '',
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
    this.passengerCount = 0,
    this.isPassenger = false,
    this.myStopId,
    this.shiftTypeName,
    this.driverPhone,
    this.driverAvatarUrl,
    this.startedAt,
    this.endedAt,
    this.frozenAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;

  /// What the administrator called the trip; the workplace names it otherwise.
  final String? name;
  final List<TripStop> stops;

  /// Minutes after the departure at which the workplace is reached on the
  /// way to work, or left on the way back.
  final int workplaceOffsetMinutes;
  final int delayMinutes;

  /// The template this day was made from, if any.
  final String? seriesId;

  /// The commute by schedule the template is a leg of, if any.
  final String? planId;

  /// A day of a template that was changed by hand; edits of the template
  /// leave it alone.
  final bool seriesDetached;
  final String? shiftTypeId;
  final String? shiftWorkDate;
  final String transportDirection;
  final String workplaceId;
  final String workplaceName;
  final String workplaceAddress;
  final String workplaceCity;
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
  final int passengerCount;

  /// Whether the reader rides this trip, and the stop of it he uses.
  final bool isPassenger;
  final String? myStopId;
  final String? startedAt;
  final String? endedAt;

  /// Set once the trip has started: its passengers and stops are final.
  final String? frozenAt;
  final String? createdAt;
  final String? updatedAt;

  bool get inbound => transportDirection != 'outbound';
  String get routeLabel =>
      name?.trim().isNotEmpty == true ? name!.trim() : workplaceName;
  String get routeName => routeLabel;
  String get vehicleLabel => vehicleDisplayName;
  DateTime? get departureDateTime => DateTime.tryParse(departureAt)?.toLocal();
  String get workplaceAddressLabel => [
    workplaceAddress,
    workplaceCity,
  ].where((value) => value.trim().isNotEmpty).join(', ');

  /// The stop the reader boards at (or gets off at on the way back).
  TripStop? get myStop =>
      stops.where((stop) => stop.stopId == myStopId).firstOrNull;

  Map<String, int> get stopArrivalOffsets => {
    for (final stop in stops) stop.stopId: stop.offsetMinutes,
  };

  DriverAssignment _copy({
    DriverAssignmentStatus? status,
    int? delayMinutes,
    String? startedAt,
    String? endedAt,
    String? frozenAt,
  }) => DriverAssignment(
    id: id,
    name: name,
    stops: stops,
    workplaceOffsetMinutes: workplaceOffsetMinutes,
    delayMinutes: delayMinutes ?? this.delayMinutes,
    seriesId: seriesId,
    planId: planId,
    seriesDetached: seriesDetached,
    shiftTypeId: shiftTypeId,
    shiftWorkDate: shiftWorkDate,
    transportDirection: transportDirection,
    workplaceId: workplaceId,
    workplaceName: workplaceName,
    workplaceAddress: workplaceAddress,
    workplaceCity: workplaceCity,
    driverUserId: driverUserId,
    driverName: driverName,
    vehicleId: vehicleId,
    vehicleRegistrationPlate: vehicleRegistrationPlate,
    vehicleDisplayName: vehicleDisplayName,
    vehicleKind: vehicleKind,
    vehicleCapacity: vehicleCapacity,
    serviceDate: serviceDate,
    departureAt: departureAt,
    status: status ?? this.status,
    passengerCount: passengerCount,
    isPassenger: isPassenger,
    myStopId: myStopId,
    shiftTypeName: shiftTypeName,
    driverPhone: driverPhone,
    driverAvatarUrl: driverAvatarUrl,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt ?? this.endedAt,
    frozenAt: frozenAt ?? this.frozenAt,
    createdAt: createdAt,
    updatedAt: DateTime.now().toUtc().toIso8601String(),
  );

  DriverAssignment withProgress(DriverAssignmentStatus nextStatus) {
    final now = DateTime.now().toUtc().toIso8601String();
    return _copy(
      status: nextStatus,
      startedAt: nextStatus == DriverAssignmentStatus.inProgress ? now : null,
      endedAt: nextStatus == DriverAssignmentStatus.completed ? now : null,
      frozenAt: nextStatus == DriverAssignmentStatus.inProgress ? now : null,
    );
  }

  DriverAssignment withDelay(int minutes) => _copy(delayMinutes: minutes);

  DriverAssignment withStatus(DriverAssignmentStatus next) =>
      _copy(status: next);

  /// The same trip as one reader sees it: who boards where, and whether the
  /// reader is a passenger.
  DriverAssignment withRiders({
    required List<TripStop> stops,
    required int passengerCount,
    bool isPassenger = false,
    String? myStopId,
  }) => DriverAssignment(
    id: id,
    name: name,
    stops: stops,
    workplaceOffsetMinutes: workplaceOffsetMinutes,
    delayMinutes: delayMinutes,
    seriesId: seriesId,
    planId: planId,
    seriesDetached: seriesDetached,
    shiftTypeId: shiftTypeId,
    shiftWorkDate: shiftWorkDate,
    transportDirection: transportDirection,
    workplaceId: workplaceId,
    workplaceName: workplaceName,
    workplaceAddress: workplaceAddress,
    workplaceCity: workplaceCity,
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
    passengerCount: passengerCount,
    isPassenger: isPassenger,
    myStopId: myStopId,
    shiftTypeName: shiftTypeName,
    driverPhone: driverPhone,
    driverAvatarUrl: driverAvatarUrl,
    startedAt: startedAt,
    endedAt: endedAt,
    frozenAt: frozenAt,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  /// When the bus reaches the stop [stopId] of this trip; null when the
  /// trip does not pass it.
  DateTime? arrivalAtStop(String? stopId) {
    final stop = stops.where((item) => item.stopId == stopId).firstOrNull;
    return stop == null
        ? null
        : departureDateTime?.add(Duration(minutes: stop.offsetMinutes));
  }

  /// When the bus reaches the workplace on the way to work, or leaves it.
  DateTime? get workplaceTime =>
      departureDateTime?.add(Duration(minutes: workplaceOffsetMinutes));

  /// `HH:MM` of [moment], with `(+1)` when it falls on a later day than the
  /// departure.
  String clockLabel(DateTime? moment) {
    final departure = departureDateTime;
    if (moment == null || departure == null) return '—';
    final time =
        '${moment.hour.toString().padLeft(2, '0')}:${moment.minute.toString().padLeft(2, '0')}';
    final days = DateTime.utc(moment.year, moment.month, moment.day)
        .difference(
          DateTime.utc(departure.year, departure.month, departure.day),
        )
        .inDays;
    return days > 0 ? '$time (+$days)' : time;
  }

  String arrivalLabelAtStop(String? stopId) =>
      clockLabel(arrivalAtStop(stopId));

  factory DriverAssignment.fromJson(Map<String, dynamic> json) =>
      DriverAssignment(
        id: json['id']?.toString() ?? '',
        name: _transportString(json['name']),
        stops: _tripStops(json['stops']),
        workplaceOffsetMinutes:
            (json['workplaceOffsetMinutes'] as num?)?.toInt() ?? 0,
        delayMinutes: (json['delayMinutes'] as num?)?.toInt() ?? 0,
        seriesId: _transportString(json['seriesId']),
        planId: _transportString(json['planId']),
        seriesDetached: json['seriesDetached'] as bool? ?? false,
        shiftTypeId: json['shiftTypeId']?.toString(),
        shiftTypeName: json['shiftTypeName']?.toString(),
        shiftWorkDate: json['shiftWorkDate']?.toString(),
        transportDirection: json['transportDirection']?.toString() ?? 'inbound',
        workplaceId: json['workplaceId']?.toString() ?? '',
        workplaceName: json['workplaceName']?.toString() ?? '',
        workplaceAddress: json['workplaceAddress']?.toString() ?? '',
        workplaceCity: json['workplaceCity']?.toString() ?? '',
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
        passengerCount: (json['passengerCount'] as num?)?.toInt() ?? 0,
        isPassenger: json['isPassenger'] as bool? ?? false,
        myStopId: _transportString(json['myStopId']),
        startedAt: _transportString(json['startedAt']),
        endedAt: _transportString(json['endedAt']),
        frozenAt: _transportString(json['frozenAt']),
        createdAt: _transportString(json['createdAt']),
        updatedAt: _transportString(json['updatedAt']),
      );
}

class DriverAssignmentInput {
  const DriverAssignmentInput({
    required this.workplaceId,
    this.name,
    this.shiftTypeId,
    this.shiftWorkDate,
    this.transportDirection = 'inbound',
    required this.driverUserId,
    required this.vehicleId,
    required this.serviceDate,
    required this.departureAt,
    this.status = DriverAssignmentStatus.scheduled,
    this.stops = const [],
    this.workplaceOffsetMinutes = 0,
  });

  final String workplaceId;
  final String? name;
  final String? shiftTypeId;
  final String? shiftWorkDate;
  final String transportDirection;
  final String driverUserId;
  final String vehicleId;
  final String serviceDate;
  final DateTime departureAt;
  final List<TripStop> stops;
  final int workplaceOffsetMinutes;
  final DriverAssignmentStatus status;

  Map<String, dynamic> toJson({bool includeStatus = true}) => {
    'name': name?.trim().isNotEmpty == true ? name!.trim() : null,
    'workplaceId': workplaceId,
    'stops': [for (final stop in stops) stop.toJson()],
    'workplaceOffsetMinutes': workplaceOffsetMinutes,
    'shiftTypeId': shiftTypeId,
    'shiftWorkDate': shiftWorkDate,
    'transportDirection': transportDirection,
    'driverUserId': driverUserId,
    'vehicleId': vehicleId,
    'serviceDate': serviceDate,
    'departureAt': departureAt.toUtc().toIso8601String(),
    if (includeStatus) 'status': status.wireName,
  };
}

/// A trip template: one record for all the days it runs on, instead of a
/// separate trip for every date. The server makes its daily trips and keeps
/// them in step with it. A template runs on days of the week, or - as a leg
/// of a commute by schedule ([TripPlan]) - on the days its people work.
class TripSeries {
  const TripSeries({
    required this.id,
    required this.name,
    required this.workplaceId,
    required this.workplaceName,
    required this.weekdays,
    required this.departureTime,
    required this.validFrom,
    this.workplaceAddress = '',
    this.workplaceCity = '',
    this.mode = 'weekdays',
    this.planId,
    this.isActive = true,
    this.driverUserId,
    this.driverName,
    this.vehicleId,
    this.vehicleDisplayName,
    this.vehicleKind = 'bus',
    this.vehicleCapacity = 0,
    this.shiftTypeId,
    this.shiftTypeName,
    this.transportDirection = 'inbound',
    this.weekdayTimes = const {},
    this.dateTimes = const {},
    this.serviceDayOffset = 0,
    this.workplaceOffsetMinutes = 0,
    this.stops = const [],
    this.validUntil,
    this.changedDays = 0,
    this.cancelledDays = 0,
  });

  final String id;
  final String name;
  final String workplaceId;
  final String workplaceName;
  final String workplaceAddress;
  final String workplaceCity;

  /// `weekdays`, or `schedule` for a leg of a commute by schedule.
  final String mode;
  final String? planId;

  /// False for a template made from an old route that had no standing trip:
  /// it waits for a driver and a vehicle.
  final bool isActive;
  final String? driverUserId;
  final String? driverName;
  final String? vehicleId;
  final String? vehicleDisplayName;
  final String vehicleKind;
  final int vehicleCapacity;
  final String? shiftTypeId;
  final String? shiftTypeName;
  final String transportDirection;

  /// The days of the week it runs on, 1 = Monday, in order.
  final List<int> weekdays;

  /// The usual departure, `HH:MM`.
  final String departureTime;

  /// Weekdays that leave at another time.
  final Map<int, String> weekdayTimes;

  /// Single days of the trip: another time, or null for a day without it.
  final Map<String, String?> dateTimes;

  /// How many days after the shift day the trip leaves; see
  /// [tripServiceDayOffset].
  final int serviceDayOffset;
  final int workplaceOffsetMinutes;
  final List<TripStop> stops;
  final String validFrom;
  final String? validUntil;

  /// Coming days that were changed, and coming days that were cancelled, by
  /// hand. Counted by the server: the days themselves are read one date at
  /// a time.
  final int changedDays;
  final int cancelledDays;

  bool get inbound => transportDirection != 'outbound';
  String get routeName => name;

  /// When the trip leaves on [weekday].
  String timeOn(int weekday) => weekdayTimes[weekday] ?? departureTime;

  /// The same template with other single dates.
  TripSeries withDateTimes(Map<String, String?> dateTimes) =>
      _copy(dateTimes: dateTimes);

  /// The same template with other counts of its days changed and cancelled
  /// by hand.
  TripSeries withDayCounts({required int changed, required int cancelled}) =>
      _copy(changedDays: changed, cancelledDays: cancelled);

  TripSeries _copy({
    Map<String, String?>? dateTimes,
    int? changedDays,
    int? cancelledDays,
  }) => TripSeries(
    id: id,
    name: name,
    workplaceId: workplaceId,
    workplaceName: workplaceName,
    workplaceAddress: workplaceAddress,
    workplaceCity: workplaceCity,
    mode: mode,
    planId: planId,
    isActive: isActive,
    driverUserId: driverUserId,
    driverName: driverName,
    vehicleId: vehicleId,
    vehicleDisplayName: vehicleDisplayName,
    vehicleKind: vehicleKind,
    vehicleCapacity: vehicleCapacity,
    shiftTypeId: shiftTypeId,
    shiftTypeName: shiftTypeName,
    transportDirection: transportDirection,
    weekdays: weekdays,
    departureTime: departureTime,
    weekdayTimes: weekdayTimes,
    dateTimes: dateTimes ?? this.dateTimes,
    serviceDayOffset: serviceDayOffset,
    workplaceOffsetMinutes: workplaceOffsetMinutes,
    stops: stops,
    validFrom: validFrom,
    validUntil: validUntil,
    changedDays: changedDays ?? this.changedDays,
    cancelledDays: cancelledDays ?? this.cancelledDays,
  );

  /// Whether every day of the trip leaves at the same time.
  bool get sameTimeEveryDay =>
      weekdays.every((weekday) => timeOn(weekday) == departureTime);

  /// The departure for the shift day [day], or null when the trip does not
  /// run on it.
  DateTime? departureOn(DateTime day) {
    final date = dateOnly(day);
    if (date.compareTo(validFrom) < 0 ||
        (validUntil != null && date.compareTo(validUntil!) > 0) ||
        !weekdays.contains(day.weekday)) {
      return null;
    }
    if (dateTimes.containsKey(date) && dateTimes[date] == null) return null;
    final minutes =
        parseClockMinutes(dateTimes[date] ?? timeOn(day.weekday)) ?? 0;
    return DateTime(
      day.year,
      day.month,
      day.day + serviceDayOffset,
      minutes ~/ 60,
      minutes % 60,
    );
  }

  factory TripSeries.fromJson(Map<String, dynamic> json) => TripSeries(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    workplaceId: json['workplaceId']?.toString() ?? '',
    workplaceName: json['workplaceName']?.toString() ?? '',
    workplaceAddress: json['workplaceAddress']?.toString() ?? '',
    workplaceCity: json['workplaceCity']?.toString() ?? '',
    mode: json['mode']?.toString() ?? 'weekdays',
    planId: _transportString(json['planId']),
    isActive: json['isActive'] as bool? ?? true,
    driverUserId: _transportString(json['driverUserId']),
    driverName: _transportString(json['driverName']),
    vehicleId: _transportString(json['vehicleId']),
    vehicleDisplayName: _transportString(json['vehicleDisplayName']),
    vehicleKind: json['vehicleKind']?.toString() ?? 'bus',
    vehicleCapacity: (json['vehicleCapacity'] as num?)?.toInt() ?? 0,
    shiftTypeId: _transportString(json['shiftTypeId']),
    shiftTypeName: _transportString(json['shiftTypeName']),
    transportDirection: json['transportDirection']?.toString() ?? 'inbound',
    weekdays: [
      for (final day in json['weekdays'] as List? ?? const [])
        if (day is num) day.toInt(),
    ]..sort(),
    departureTime: json['departureTime']?.toString() ?? '00:00',
    weekdayTimes: {
      for (final entry in (json['weekdayTimes'] as Map? ?? const {}).entries)
        ?int.tryParse('${entry.key}'): '${entry.value}',
    },
    dateTimes: {
      for (final entry in (json['dateTimes'] as Map? ?? const {}).entries)
        '${entry.key}': entry.value?.toString(),
    },
    serviceDayOffset: (json['serviceDayOffset'] as num?)?.toInt() ?? 0,
    workplaceOffsetMinutes:
        (json['workplaceOffsetMinutes'] as num?)?.toInt() ?? 0,
    stops: _tripStops(json['stops']),
    validFrom: json['validFrom']?.toString() ?? '',
    validUntil: _transportString(json['validUntil']),
    changedDays: (json['changedDays'] as num?)?.toInt() ?? 0,
    cancelledDays: (json['cancelledDays'] as num?)?.toInt() ?? 0,
  );
}

/// How many days after the shift day a trip leaves when it departs at
/// [departureMinutes] past midnight. The departure nearest to the start of
/// the shift is meant on the way to work and the one nearest to its end on
/// the way home: one day later after a shift that ends past midnight, the
/// day before for a shift that starts right after it. Zero without a shift.
int tripServiceDayOffset({
  required ShiftType? shift,
  required String direction,
  required int departureMinutes,
}) {
  if (shift == null) return 0;
  final start = parseClockMinutes(shift.startTime) ?? 0;
  final boundary = direction == 'outbound'
      ? start + shift.durationMinutes
      : start;
  return ((boundary - departureMinutes) / 1440).round().clamp(-1, 2);
}

/// What an administrator enters for a template by days of the week.
class TripSeriesInput {
  const TripSeriesInput({
    required this.name,
    required this.workplaceId,
    required this.driverUserId,
    required this.vehicleId,
    required this.weekdays,
    required this.departureTime,
    this.shiftTypeId,
    this.transportDirection = 'inbound',
    this.weekdayTimes = const {},
    this.dateTimes = const {},
    this.serviceDayOffset = 0,
    this.workplaceOffsetMinutes = 0,
    this.stops = const [],
    this.validFrom,
    this.validUntil,
  });

  final String name;
  final String workplaceId;
  final String driverUserId;
  final String vehicleId;
  final String? shiftTypeId;
  final String transportDirection;
  final List<int> weekdays;
  final String departureTime;
  final Map<int, String> weekdayTimes;
  final Map<String, String?> dateTimes;
  final int serviceDayOffset;
  final int workplaceOffsetMinutes;
  final List<TripStop> stops;
  final String? validFrom;
  final String? validUntil;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'workplaceId': workplaceId,
    'driverUserId': driverUserId,
    'vehicleId': vehicleId,
    'shiftTypeId': shiftTypeId,
    'transportDirection': transportDirection,
    'weekdays': weekdays,
    'departureTime': departureTime,
    'weekdayTimes': {
      for (final entry in weekdayTimes.entries) '${entry.key}': entry.value,
    },
    'dateTimes': dateTimes,
    'serviceDayOffset': serviceDayOffset,
    'workplaceOffsetMinutes': workplaceOffsetMinutes,
    'stops': [for (final stop in stops) stop.toJson()],
    'validFrom': ?validFrom,
    // Sent even when empty: clearing the end date makes the trip open-ended.
    'validUntil': validUntil,
  };
}

/// Somebody a commute by schedule is for.
class TripPlanMember {
  const TripPlanMember({
    required this.id,
    required this.fullName,
    this.login = '',
    this.isActive = true,
  });

  final String id;
  final String fullName;
  final String login;
  final bool isActive;

  factory TripPlanMember.fromJson(Map<String, dynamic> json) => TripPlanMember(
    id: json['id']?.toString() ?? '',
    fullName: json['fullName']?.toString() ?? '',
    login: json['login']?.toString() ?? '',
    isActive: json['isActive'] as bool? ?? true,
  );
}

/// A commute "by the employees' schedule": chosen people and, for every
/// shift of their cycle, a trip to work and a trip back ([legs]). Its dated
/// trips are made for the days these people really work each shift.
class TripPlan {
  const TripPlan({
    required this.id,
    required this.name,
    required this.workplaceId,
    required this.workplaceName,
    required this.validFrom,
    this.validUntil,
    this.members = const [],
    this.legs = const [],
  });

  final String id;
  final String name;
  final String workplaceId;
  final String workplaceName;
  final String validFrom;
  final String? validUntil;
  final List<TripPlanMember> members;
  final List<TripSeries> legs;

  /// Coming days of its trips changed, and cancelled, by hand.
  int get changedDays => legs.fold(0, (sum, leg) => sum + leg.changedDays);
  int get cancelledDays => legs.fold(0, (sum, leg) => sum + leg.cancelledDays);

  /// The same commute with other trips.
  TripPlan withLegs(List<TripSeries> legs) => TripPlan(
    id: id,
    name: name,
    workplaceId: workplaceId,
    workplaceName: workplaceName,
    validFrom: validFrom,
    validUntil: validUntil,
    members: members,
    legs: legs,
  );

  factory TripPlan.fromJson(Map<String, dynamic> json) => TripPlan(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    workplaceId: json['workplaceId']?.toString() ?? '',
    workplaceName: json['workplaceName']?.toString() ?? '',
    validFrom: json['validFrom']?.toString() ?? '',
    validUntil: _transportString(json['validUntil']),
    members: _transportObjectList(
      json['members'],
    ).map(TripPlanMember.fromJson).toList(growable: false),
    legs: _transportObjectList(
      json['legs'],
    ).map(TripSeries.fromJson).toList(growable: false),
  );
}

/// Standing trips are listed ten at a time.
const standingTripPageSize = 10;

/// A standing trip of either kind, as the list of them holds it: a commute
/// by the employees' schedule, or a standing trip by days of the week.
class StandingTrip {
  const StandingTrip.plan(TripPlan this.plan) : series = null;
  const StandingTrip.series(TripSeries this.series) : plan = null;

  final TripPlan? plan;
  final TripSeries? series;

  String get id => plan?.id ?? series!.id;

  /// From an item of the list; null for a kind this version does not know.
  static StandingTrip? fromJson(Map<String, dynamic> json) {
    final plan = json['plan'];
    final series = json['series'];
    return switch (json['kind']) {
      'plan' when plan is Map => StandingTrip.plan(
        TripPlan.fromJson(Map<String, dynamic>.from(plan)),
      ),
      'series' when series is Map => StandingTrip.series(
        TripSeries.fromJson(Map<String, dynamic>.from(series)),
      ),
      _ => null,
    };
  }
}

/// One page of standing trips with its place among all pages.
class StandingTripPage {
  const StandingTripPage({
    required this.items,
    this.page = 1,
    this.pages = 1,
    this.total = 0,
  });

  final List<StandingTrip> items;

  /// The page these items are, from 1. The server answers with the last
  /// page when a later one is asked for.
  final int page;
  final int pages;

  /// How many standing trips the search finds on all pages together.
  final int total;

  factory StandingTripPage.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => StandingTrip.fromJson(Map<String, dynamic>.from(item)))
        .whereType<StandingTrip>()
        .toList(growable: false);
    return StandingTripPage(
      items: items,
      page: (json['page'] as num?)?.toInt() ?? 1,
      pages: (json['pages'] as num?)?.toInt() ?? 1,
      total: (json['total'] as num?)?.toInt() ?? items.length,
    );
  }

  /// Cuts page [page] out of every standing trip the way the server does:
  /// the commutes first, by name, then the standing trips by name and
  /// departure - those every word of [search] occurs in.
  factory StandingTripPage.of({
    required Iterable<TripPlan> plans,
    required Iterable<TripSeries> series,
    String search = '',
    int page = 1,
    int limit = standingTripPageSize,
  }) {
    final terms = search
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .take(5)
        .toList(growable: false);
    bool found(Iterable<String?> fields) {
      final texts = [for (final field in fields) ?field?.toLowerCase()];
      return terms.every((term) => texts.any((text) => text.contains(term)));
    }

    final commutes =
        plans
            .where(
              (plan) => found([
                plan.name,
                plan.workplaceName,
                for (final leg in plan.legs) ...[
                  leg.shiftTypeName,
                  leg.driverName,
                  leg.vehicleDisplayName,
                ],
              ]),
            )
            .toList()
          ..sort((left, right) {
            final byName = left.name.compareTo(right.name);
            return byName != 0 ? byName : left.id.compareTo(right.id);
          });
    final weekly =
        series
            .where(
              (item) => found([
                item.name,
                item.workplaceName,
                item.shiftTypeName,
                item.driverName,
                item.vehicleDisplayName,
              ]),
            )
            .toList()
          ..sort((left, right) {
            final byName = left.name.compareTo(right.name);
            if (byName != 0) return byName;
            final byTime = left.departureTime.compareTo(right.departureTime);
            return byTime != 0 ? byTime : left.id.compareTo(right.id);
          });
    final matching = [
      ...commutes.map(StandingTrip.plan),
      ...weekly.map(StandingTrip.series),
    ];
    final pages = matching.isEmpty ? 1 : (matching.length + limit - 1) ~/ limit;
    final shown = page.clamp(1, pages);
    return StandingTripPage(
      items: matching.skip((shown - 1) * limit).take(limit).toList(),
      page: shown,
      pages: pages,
      total: matching.length,
    );
  }
}

/// The trip to work or the trip back for one shift of a commute by schedule.
class TripPlanLegInput {
  const TripPlanLegInput({
    required this.shiftTypeId,
    required this.transportDirection,
    required this.driverUserId,
    required this.vehicleId,
    required this.departureTime,
    this.serviceDayOffset = 0,
    this.workplaceOffsetMinutes = 0,
    this.stops = const [],
  });

  final String shiftTypeId;
  final String transportDirection;
  final String driverUserId;
  final String vehicleId;
  final String departureTime;

  /// The day of the departure, counted from the day the shift starts.
  final int serviceDayOffset;
  final int workplaceOffsetMinutes;
  final List<TripStop> stops;

  Map<String, dynamic> toJson() => {
    'shiftTypeId': shiftTypeId,
    'transportDirection': transportDirection,
    'driverUserId': driverUserId,
    'vehicleId': vehicleId,
    'departureTime': departureTime,
    'serviceDayOffset': serviceDayOffset,
    'workplaceOffsetMinutes': workplaceOffsetMinutes,
    'stops': [for (final stop in stops) stop.toJson()],
  };
}

class TripPlanInput {
  const TripPlanInput({
    required this.name,
    required this.workplaceId,
    required this.memberIds,
    required this.legs,
    this.validFrom,
    this.validUntil,
  });

  final String name;
  final String workplaceId;
  final List<String> memberIds;
  final List<TripPlanLegInput> legs;
  final String? validFrom;
  final String? validUntil;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'workplaceId': workplaceId,
    'memberIds': memberIds,
    'legs': [for (final leg in legs) leg.toJson()],
    'validFrom': ?validFrom,
    'validUntil': validUntil,
  };
}

/// A shift of the cycle a group of employees follows.
class ScheduleGroupShift {
  const ScheduleGroupShift({
    required this.shiftTypeId,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.durationMinutes = 0,
  });

  final String shiftTypeId;
  final String name;
  final String startTime;
  final String endTime;
  final int durationMinutes;

  factory ScheduleGroupShift.fromJson(Map<String, dynamic> json) =>
      ScheduleGroupShift(
        shiftTypeId: json['shiftTypeId']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        startTime: json['startTime']?.toString() ?? '',
        endTime: json['endTime']?.toString() ?? '',
        durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      );
}

class ScheduleGroupMember {
  const ScheduleGroupMember({
    required this.id,
    required this.fullName,
    this.login = '',
    this.stopId,
    this.stopName,
    this.exceptionKind,
    this.exceptionUntil,
  });

  final String id;
  final String fullName;
  final String login;
  final String? stopId;
  final String? stopName;

  /// What sets the person apart on the chosen date without making a group
  /// of their own: `vacation`, `sick_leave`, `dismissal`, `no_show`,
  /// `day_changed`, `extra_shift` or `overtime`.
  final String? exceptionKind;
  final String? exceptionUntil;

  factory ScheduleGroupMember.fromJson(Map<String, dynamic> json) {
    final exception = json['exception'];
    return ScheduleGroupMember(
      id: json['id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      login: json['login']?.toString() ?? '',
      stopId: _transportString(json['stopId']),
      stopName: _transportString(json['stopName']),
      exceptionKind: exception is Map
          ? _transportString(exception['kind'])
          : null,
      exceptionUntil: exception is Map
          ? _transportString(exception['until'])
          : null,
    );
  }
}

/// Employees with a common schedule: the same workplace and the same shifts
/// on the same days. Groups only help to choose people; none is stored.
class ScheduleGroup {
  const ScheduleGroup({
    required this.key,
    required this.members,
    this.workplaceId,
    this.workplaceName,
    this.hasCycle = true,
    this.cycleDays = 0,
    this.sequence = const [],
    this.currentShiftTypeId,
    this.currentShiftName,
  });

  final String key;
  final String? workplaceId;
  final String? workplaceName;

  /// False for people who have no cycle yet.
  final bool hasCycle;
  final int cycleDays;

  /// The cycle from the stage the group is in now.
  final List<ScheduleGroupShift> sequence;
  final String? currentShiftTypeId;
  final String? currentShiftName;
  final List<ScheduleGroupMember> members;

  int get count => members.length;

  factory ScheduleGroup.fromJson(Map<String, dynamic> json) => ScheduleGroup(
    key: json['key']?.toString() ?? '',
    workplaceId: _transportString(json['workplaceId']),
    workplaceName: _transportString(json['workplaceName']),
    hasCycle: json['hasCycle'] as bool? ?? true,
    cycleDays: (json['cycleDays'] as num?)?.toInt() ?? 0,
    sequence: _transportObjectList(
      json['sequence'],
    ).map(ScheduleGroupShift.fromJson).toList(growable: false),
    currentShiftTypeId: _transportString(json['currentShiftTypeId']),
    currentShiftName: _transportString(json['currentShiftName']),
    members: _transportObjectList(
      json['members'],
    ).map(ScheduleGroupMember.fromJson).toList(growable: false),
  );
}

/// Something in transport an administrator has to look at.
class TransportIssue {
  const TransportIssue({
    required this.id,
    required this.kind,
    this.serviceDate,
    this.tripId,
    this.tripName,
    this.departureAt,
    this.seriesId,
    this.seriesName,
    this.planId,
    this.planName,
    this.userId,
    this.userName,
    this.userLogin,
    this.ownStopName,
    this.suggestedTripName,
    this.suggestedDepartureAt,
    this.otherTripName,
    this.workplaceName,
    this.details = const {},
  });

  final String id;

  /// `no_stop`, `stop_not_in_trip`, `over_capacity`, `crew_conflict`,
  /// `trip_not_created`, `time_mismatch`, `needs_other_commute`,
  /// `template_not_running` or `workplace_address_missing`.
  final String kind;
  final String? serviceDate;
  final String? tripId;
  final String? tripName;
  final String? departureAt;
  final String? seriesId;
  final String? seriesName;
  final String? planId;
  final String? planName;
  final String? userId;
  final String? userName;
  final String? userLogin;
  final String? ownStopName;
  final String? suggestedTripName;
  final String? suggestedDepartureAt;
  final String? otherTripName;
  final String? workplaceName;
  final Map<String, dynamic> details;

  String? get suggestedTripId => _transportString(details['suggestedTripId']);

  /// What the issue is about, for grouping the days it happens on.
  String get subjectKey =>
      '$kind|${planId ?? seriesId ?? tripId ?? ''}|${userId ?? ''}';

  factory TransportIssue.fromJson(Map<String, dynamic> json) => TransportIssue(
    id: json['id']?.toString() ?? '',
    kind: json['kind']?.toString() ?? '',
    serviceDate: _transportString(json['serviceDate']),
    tripId: _transportString(json['tripId']),
    tripName: _transportString(json['tripName']),
    departureAt: _transportString(json['departureAt']),
    seriesId: _transportString(json['seriesId']),
    seriesName: _transportString(json['seriesName']),
    planId: _transportString(json['planId']),
    planName: _transportString(json['planName']),
    userId: _transportString(json['userId']),
    userName: _transportString(json['userName']),
    userLogin: _transportString(json['userLogin']),
    ownStopName: _transportString(json['ownStopName']),
    suggestedTripName: _transportString(json['suggestedTripName']),
    suggestedDepartureAt: _transportString(json['suggestedDepartureAt']),
    otherTripName: _transportString(json['otherTripName']),
    workplaceName: _transportString(json['workplaceName']),
    details: json['details'] is Map
        ? Map<String, dynamic>.from(json['details'] as Map)
        : const {},
  );
}

class DriverAssignmentSchedule {
  const DriverAssignmentSchedule({
    required this.from,
    required this.to,
    required this.items,
    this.page,
    this.pages,
    this.total,
  });

  final String from;
  final String to;
  final List<DriverAssignment> items;

  /// The page these trips are, from 1, of [pages] holding [total] trips
  /// together; null when the whole range was asked for.
  final int? page;
  final int? pages;
  final int? total;

  factory DriverAssignmentSchedule.fromJson(Map<String, dynamic> json) =>
      DriverAssignmentSchedule(
        from: json['from']?.toString() ?? '',
        to: json['to']?.toString() ?? '',
        items: _transportObjectList(
          json['items'],
        ).map(DriverAssignment.fromJson).toList(growable: false),
        page: (json['page'] as num?)?.toInt(),
        pages: (json['pages'] as num?)?.toInt(),
        total: (json['total'] as num?)?.toInt(),
      );
}

/// Trips that are not an ordinary day of a standing trip are read ten at a
/// time.
const tripPageSize = 10;

/// The standing trip, or the commute by schedule, whose days are asked for.
class TripScope {
  const TripScope.series(String id) : seriesId = id, planId = null;
  const TripScope.plan(String id) : planId = id, seriesId = null;

  final String? seriesId;
  final String? planId;

  /// Whether [trip] is one of its days.
  bool holds(DriverAssignment trip) =>
      seriesId != null ? trip.seriesId == seriesId : trip.planId == planId;

  @override
  bool operator ==(Object other) =>
      other is TripScope &&
      other.seriesId == seriesId &&
      other.planId == planId;

  @override
  int get hashCode => Object.hash(seriesId, planId);
}

/// A day in the calendar of a standing trip: what leaves on it, without the
/// trips themselves.
class TripCalendarDay {
  const TripCalendarDay({
    required this.date,
    this.trips = 0,
    this.editable = 0,
    this.planned = 0,
    this.changed = false,
    this.cancelled = false,
    this.time,
  });

  final String date;

  /// When the first trip of the day leaves, `HH:MM`; null when none is left
  /// on the day, or when an older server does not say.
  final String? time;

  /// Trips that leave on the day, cancelled ones among them.
  final int trips;

  /// Those of them that are scheduled and have not left: they can be changed.
  final int editable;

  /// Those of them the server has not made yet: the day lies beyond the
  /// days it keeps ready, and its trips are made when it is opened.
  final int planned;

  /// One of them was changed by hand.
  final bool changed;

  /// One of them was cancelled, or the day was taken off by hand.
  final bool cancelled;

  factory TripCalendarDay.fromJson(Map<String, dynamic> json) =>
      TripCalendarDay(
        date: json['date']?.toString() ?? '',
        trips: (json['trips'] as num?)?.toInt() ?? 0,
        editable: (json['editable'] as num?)?.toInt() ?? 0,
        planned: (json['planned'] as num?)?.toInt() ?? 0,
        changed: json['changed'] == true,
        cancelled: json['cancelled'] == true,
        time: switch (json['time']) {
          final String time when time.isNotEmpty => time,
          _ => null,
        },
      );
}

/// The days of a standing trip between two dates, as a calendar shows them.
class TripCalendar {
  const TripCalendar({
    required this.from,
    required this.to,
    this.horizonUntil = '',
    this.calendarUntil = '',
    this.days = const {},
  });

  final String from;
  final String to;

  /// The last day whose trips the server keeps ready.
  final String horizonUntil;

  /// The last day that can be opened.
  final String calendarUntil;

  /// The days something leaves on, or was taken off, by their date.
  final Map<String, TripCalendarDay> days;

  factory TripCalendar.fromJson(Map<String, dynamic> json) => TripCalendar(
    from: json['from']?.toString() ?? '',
    to: json['to']?.toString() ?? '',
    horizonUntil: json['horizonUntil']?.toString() ?? '',
    calendarUntil: json['calendarUntil']?.toString() ?? '',
    days: {
      for (final day in _transportObjectList(
        json['days'],
      ).map(TripCalendarDay.fromJson))
        day.date: day,
    },
  );
}

/// The figures of the transport page, counted by the server: nobody reads
/// every trip to know how many there are.
class TransportSummary {
  const TransportSummary({
    this.date = '',
    this.horizonUntil = '',
    this.calendarUntil = '',
    this.standingTrips = 0,
    this.plans = 0,
    this.specialTrips = 0,
    this.issues = 0,
  });

  /// The server's today.
  final String date;

  /// The last day whose trips the server keeps ready; empty when unknown.
  final String horizonUntil;

  /// The last day of a standing trip that can be opened.
  final String calendarUntil;
  final int standingTrips;
  final int plans;

  /// Scheduled trips of their own and days changed by hand, still to leave.
  final int specialTrips;
  final int issues;

  factory TransportSummary.fromJson(Map<String, dynamic> json) =>
      TransportSummary(
        date: json['date']?.toString() ?? '',
        horizonUntil: json['horizonUntil']?.toString() ?? '',
        calendarUntil: json['calendarUntil']?.toString() ?? '',
        standingTrips: (json['standingTrips'] as num?)?.toInt() ?? 0,
        plans: (json['plans'] as num?)?.toInt() ?? 0,
        specialTrips: (json['specialTrips'] as num?)?.toInt() ?? 0,
        issues: (json['issues'] as num?)?.toInt() ?? 0,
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
    this.login,
    this.phone,
    this.address,
    this.city,
    this.stopName,
    this.stopId,
    this.ownStopId,
    this.ownStopName,
    this.source = 'auto',
    this.problem,
    required this.workplaceName,
    this.workplaceAddress,
    this.workplaceCity,
    required this.requiredAt,
    required this.transportDate,
  });
  final String userId, fullName, workplaceName, requiredAt, transportDate;
  final String? login,
      phone,
      address,
      city,
      stopId,
      stopName,
      ownStopId,
      ownStopName,
      workplaceAddress,
      workplaceCity;

  /// `manual` for somebody an administrator put on the trip by hand.
  final String source;

  /// `no_stop` when the person has no stop at all, `stop_not_in_trip` when
  /// theirs is not on this trip.
  final String? problem;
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
        login: _transportString(json['login']),
        phone: json['phone'] as String?,
        address: json['address'] as String?,
        city: json['city'] as String?,
        stopName: _transportString(json['stopName']),
        stopId: _transportString(json['stopId']),
        ownStopId: _transportString(json['ownStopId']),
        ownStopName: _transportString(json['ownStopName']),
        source: json['source']?.toString() ?? 'auto',
        problem: _transportString(json['problem']),
        workplaceName: '${json['workplaceName']}',
        workplaceAddress: json['workplaceAddress'] as String?,
        workplaceCity: json['workplaceCity'] as String?,
        requiredAt: '${json['requiredAt'] ?? ''}',
        transportDate: '${json['transportDate'] ?? ''}',
      );
}
