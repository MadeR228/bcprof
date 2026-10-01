class DirectoryRole {
  const DirectoryRole({
    required this.id,
    required this.code,
    required this.name,
  });

  final String id;
  final String code;
  final String name;

  factory DirectoryRole.fromJson(Map<String, dynamic> json) => DirectoryRole(
    id: json['id']?.toString() ?? '',
    code: json['code']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
  );
}

class DirectoryShift {
  const DirectoryShift({
    required this.id,
    required this.code,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    this.breakMinutes = 0,
    int? paidDurationMinutes,
    this.workingWeekdays = const [1, 2, 3, 4, 5, 6, 7],
    required this.isExtra,
  }) : _paidDurationMinutes = paidDurationMinutes;

  final String id;
  final String code;
  final String name;
  final String startTime;
  final String endTime;
  final int durationMinutes;
  final int breakMinutes;
  final int? _paidDurationMinutes;
  final List<int> workingWeekdays;
  final bool isExtra;

  int get paidDurationMinutes =>
      _paidDurationMinutes ??
      (durationMinutes - breakMinutes).clamp(0, durationMinutes).toInt();

  factory DirectoryShift.fromJson(Map<String, dynamic> json) => DirectoryShift(
    id: json['id']?.toString() ?? '',
    code: json['code']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    startTime: json['startTime']?.toString() ?? '',
    endTime: json['endTime']?.toString() ?? '',
    durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
    breakMinutes: (json['breakMinutes'] as num?)?.toInt() ?? 0,
    paidDurationMinutes: (json['paidDurationMinutes'] as num?)?.toInt(),
    workingWeekdays: json['workingWeekdays'] is List
        ? (json['workingWeekdays'] as List)
              .whereType<num>()
              .map((value) => value.toInt())
              .toList(growable: false)
        : const [1, 2, 3, 4, 5, 6, 7],
    isExtra: json['isExtra'] as bool? ?? false,
  );
}

class DirectoryPerson {
  const DirectoryPerson({
    required this.id,
    required this.fullName,
    required this.roles,
    required this.shiftsToday,
    required this.isSelf,
    required this.sameWorkplace,
    required this.sameShift,
    required this.passengerOnMyRoute,
    this.phone,
    this.email,
    this.avatarUrl,
    this.workplaceId,
    this.workplaceCode,
    this.workplaceName,
    this.routeId,
    this.routeCode,
    this.routeName,
    this.address,
    this.city,
    this.boardingStop,
  });

  final String id;
  final String fullName;
  final String? phone;
  final String? email;
  final String? avatarUrl;
  final List<DirectoryRole> roles;
  final String? workplaceId;
  final String? workplaceCode;
  final String? workplaceName;
  final String? routeId;
  final String? routeCode;
  final String? routeName;
  final String? address;
  final String? city;
  final DirectoryBoardingStop? boardingStop;
  final List<DirectoryShift> shiftsToday;
  final bool isSelf;
  final bool sameWorkplace;
  final bool sameShift;
  final bool passengerOnMyRoute;

  Set<String> get roleCodes => roles.map((role) => role.code).toSet();

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2);
    final value = parts.map((part) => part[0].toUpperCase()).join();
    return value.isEmpty ? '?' : value;
  }

  factory DirectoryPerson.fromJson(Map<String, dynamic> json) =>
      DirectoryPerson(
        id: json['id']?.toString() ?? '',
        fullName: json['fullName']?.toString() ?? '',
        phone: _optionalString(json['phone']),
        email: _optionalString(json['email']),
        avatarUrl: _optionalString(json['avatarUrl']),
        roles: _objectList(
          json['roles'],
        ).map(DirectoryRole.fromJson).toList(growable: false),
        workplaceId: _optionalString(json['workplaceId']),
        workplaceCode: _optionalString(json['workplaceCode']),
        workplaceName: _optionalString(json['workplaceName']),
        routeId: _optionalString(json['routeId']),
        routeCode: _optionalString(json['routeCode']),
        routeName: _optionalString(json['routeName']),
        address: _optionalString(json['address']),
        city: _optionalString(json['city']),
        boardingStop: json['boardingStop'] is Map
            ? DirectoryBoardingStop.fromJson(
                Map<String, dynamic>.from(json['boardingStop'] as Map),
              )
            : null,
        shiftsToday: _objectList(
          json['shiftsToday'],
        ).map(DirectoryShift.fromJson).toList(growable: false),
        isSelf: json['isSelf'] as bool? ?? false,
        sameWorkplace: json['sameWorkplace'] as bool? ?? false,
        sameShift: json['sameShift'] as bool? ?? false,
        passengerOnMyRoute: json['passengerOnMyRoute'] as bool? ?? false,
      );
}

class DirectoryBoardingStop {
  const DirectoryBoardingStop({
    required this.name,
    required this.address,
    this.city,
  });

  final String name;
  final String address;
  final String? city;

  factory DirectoryBoardingStop.fromJson(Map<String, dynamic> json) =>
      DirectoryBoardingStop(
        name: json['name']?.toString() ?? '',
        address: json['address']?.toString() ?? '',
        city: _optionalString(json['city']),
      );
}

class DirectoryFeed {
  const DirectoryFeed({
    required this.generatedAt,
    required this.date,
    required this.items,
  });

  final String generatedAt;
  final String date;
  final List<DirectoryPerson> items;

  factory DirectoryFeed.fromJson(Map<String, dynamic> json) => DirectoryFeed(
    generatedAt: json['generatedAt']?.toString() ?? '',
    date: json['date']?.toString() ?? '',
    items: _objectList(
      json['items'],
    ).map(DirectoryPerson.fromJson).toList(growable: false),
  );
}

List<Map<String, dynamic>> _objectList(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false)
    : const [];

String? _optionalString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}
