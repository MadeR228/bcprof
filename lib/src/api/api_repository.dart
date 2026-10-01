import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../localization/api_error_localizations.dart';
import '../localization/app_localizations.dart';
import '../models/announcement_models.dart';
import '../models/directory_models.dart';
import '../models/models.dart';
import '../models/shift_rotation.dart';
import '../models/transport_models.dart';
import '../notifications/notification_models.dart';

abstract interface class BcRepository implements NotificationsRepository {
  Future<AnnouncementPreview> previewAnnouncement(
    String token,
    AnnouncementAudience audience,
  );
  Future<int> sendAnnouncement(
    String token, {
    required AnnouncementAudience audience,
    required String message,
    required String requestId,
    required String recipientRevision,
  });
  Future<List<AdminAnnouncement>> getAnnouncements(String token);
  Future<List<SickLeaveRequest>> getSickLeaveRequests(String token);
  Future<void> createSickLeaveRequest(
    String token, {
    required String from,
    required String through,
    String? note,
    Uint8List? photo,
  });
  Future<void> reviewSickLeaveRequest(
    String token,
    String id, {
    required bool approved,
    String? note,
  });
  Future<Uint8List> getSickLeavePhoto(String token, String id);
  Future<void> setWorkerNoShow(
    String token,
    String userId,
    String date, {
    required bool absent,
  });
  Future<List<ShiftRotationPlan>> cancelShiftInterruption(
    String token,
    ShiftRotationPlan plan,
  );
  Future<void> updateRequestDecision(
    String token, {
    required String type,
    required String id,
    required String expectedStatus,
    required String? expectedReviewedAt,
    required String decision,
    String? reviewNote,
  });
  Future<List<ShiftRotationPlan>> updateShiftInterruption(
    String token,
    ShiftRotationPlan plan, {
    required DateTime from,
    DateTime? through,
  });
  Future<List<ShiftRotationPlan>> interruptShiftRotation(
    String token,
    String userId, {
    required DateTime from,
    DateTime? through,
    required String reason,
  });
  Future<Session> login(String login, String password);
  Future<AppUser> getCurrentUser(String token);
  Stream<void> watchOperationalUpdates(String token);
  Future<void> logout(String token);
  Future<AppUser> updateMyPreferences(
    String token, {
    required String locale,
    required String theme,
  });
  Future<DirectoryFeed> getDirectory(
    String token, {
    String? query,
    String? role,
    String? workplaceId,
    String? routeId,
    bool sameWorkplace = false,
    bool sameShift = false,
    bool passengerOnMyRoute = false,
  });
  Future<List<AppUser>> getUsers(String token);
  Future<AppUser> createUser(String token, CreateUserInput input);
  Future<AppUser> updateUser(String token, String id, UpdateUserInput input);
  Future<void> deleteUser(String token, String id);
  Future<Uint8List> exportUsersXlsx(String token);
  Future<UserImportSummary> importUsersXlsx(String token, Uint8List bytes);
  Future<List<RoleDefinition>> getRoles(String token);
  Future<RoleDefinition> createRole(String token, String name);
  Future<void> deleteRole(String token, String id);
  Future<List<Workplace>> getWorkplaces(String token);
  Future<Workplace> createWorkplace(
    String token, {
    required String name,
    String? city,
    String? address,
  });
  Future<Workplace> updateWorkplace(
    String token,
    String id, {
    required String name,
    required String city,
    required String address,
  });
  Future<void> deleteWorkplace(String token, String id);
  Future<List<TransportRoute>> getRoutes(String token);
  Future<TransportRoute> createRoute(String token, TransportRouteInput input);
  Future<TransportRoute> updateRoute(
    String token,
    String id,
    TransportRouteInput input,
  );
  Future<void> deleteRoute(String token, String id);
  Future<List<UserRouteStopAssignment>> getUserRouteStops(
    String token,
    String userId,
  );
  Future<UserRouteStopAssignment> setUserRouteStop(
    String token,
    String userId, {
    required String routeStopId,
    String? validFrom,
    String? validUntil,
  });
  Future<void> deleteUserRouteStop(
    String token,
    String userId,
    String assignmentId,
  );
  Future<UserRouteStopAssignment?> getMyRouteStop(String token);
  Future<List<ReplacementDriver>> getReplacementDrivers(
    String token,
    String assignmentId,
  );
  Future<void> sendRouteDelay(
    String token,
    String assignmentId, {
    int? minutes,
    String? message,
  });
  Future<int> handoverRoute(
    String token,
    String assignmentId,
    String driverUserId,
  );
  Future<List<DriverHandoverRequest>> getDriverHandoverRequests(String token);
  Future<void> decideDriverHandover(
    String token,
    String requestId, {
    required bool accept,
  });
  Future<List<TransportPassenger>> getTransportPassengers(
    String token,
    String assignmentId,
  );
  Future<List<TransportPassenger>> previewTransportPassengers(
    String token, {
    required String routeId,
    required String shiftTypeId,
    required String shiftWorkDate,
    required String transportDirection,
  });
  Future<List<Vehicle>> getVehicles(String token);
  Future<Vehicle> createVehicle(String token, VehicleInput input);
  Future<Vehicle> updateVehicle(String token, String id, VehicleInput input);
  Future<Vehicle> deactivateVehicle(String token, String id);

  /// Removes a vehicle. Returns true when it was archived because trip
  /// history still references it; it is purged together with that history.
  Future<bool> deleteVehicle(String token, String id);
  Future<DriverAssignmentSchedule> getDriverAssignments(
    String token, {
    required DateTime from,
    required DateTime to,
    String? driverUserId,
    String? routeId,
    String? vehicleId,
    DriverAssignmentStatus? status,
  });
  Future<DriverAssignment> createDriverAssignment(
    String token,
    DriverAssignmentInput input,
  );
  Future<DriverAssignment> updateDriverAssignment(
    String token,
    String id,
    DriverAssignmentInput input,
  );
  Future<DriverAssignment> cancelDriverAssignment(String token, String id);
  Future<DriverAssignment> archiveDriverAssignment(String token, String id);
  Future<DriverAssignment> startDriverTrip(String token, String id);
  Future<DriverAssignment> completeDriverTrip(String token, String id);
  Future<List<ShiftType>> getShiftTypes(String token);
  Future<ShiftType> createShiftType(String token, ShiftTypeInput input);
  Future<ShiftType> updateShiftType(
    String token,
    String id,
    ShiftTypeInput input,
  );
  Future<void> deleteShiftType(String token, String id);
  Future<List<ShiftRotationPlan>> getShiftRotations(
    String token,
    String userId,
  );
  Future<ShiftRotationPlan> saveShiftRotation(
    String token,
    String userId, {
    required DateTime effectiveFrom,
    required List<String> shiftTypeIds,
    required List<int> workingWeekdays,
    bool typeDaysOnly = false,
  });
  Future<ShiftSchedule> getShiftSchedule(
    String token, {
    required DateTime from,
    required int days,
    String? userId,
  });
  Future<ShiftScheduleOverride> setShiftOverride(
    String token, {
    required String userId,
    required DateTime workDate,
    String? shiftTypeId,
    String? startTime,
    String? endTime,
  });
  Future<void> deleteShiftOverride(String token, String id);
  Future<List<ShiftRequest>> getShiftRequests(String token);
  Future<ShiftRequest> requestExtraShift(
    String token, {
    required String shiftTypeId,
    required DateTime workDate,
    String? requestNote,
  });
  Future<ShiftRequest> reviewShiftRequest(
    String token,
    String id, {
    required bool approved,
    String? reviewNote,
  });
  Future<void> deleteShiftRequest(String token, String id);
  Future<List<OvertimeRequest>> getOvertimeRequests(String token);
  Future<OvertimeRequest> createOvertimeRequest(
    String token, {
    required String workDate,
    required String actualEndTime,
    String? requestNote,
  });
  Future<OvertimeRequest> reviewOvertimeRequest(
    String token,
    String id, {
    required bool approved,
    String? reviewNote,
  });
  Future<List<AdvanceRequest>> getAdvanceRequests(String token);
  Future<AdvanceRequest> createAdvanceRequest(
    String token, {
    required int amountMinor,
    String? requestNote,
  });
  Future<AdvanceRequest> reviewAdvanceRequest(
    String token,
    String id, {
    required bool approved,
    String? reviewNote,
  });
  Future<WorkdaySnapshot> getWorkday(String token);
  Future<WorkLog> startWorkday(String token);
  Future<WorkLog> finishWorkday(String token);
  Future<DriverTrackingFeed> getDriverLocations(
    String token, {
    String? driverId,
  });
  Future<DriverTrackingState> getMyDriverTracking(String token);
  Future<bool> setDriverLocationSharing(String token, bool enabled);
  Future<DriverLocation> publishDriverLocation(
    String token,
    DriverLocationInput input,
  );
  Future<List<OvertimeAssignment>> getOvertimeAssignments(
    String token, {
    required DateTime from,
    required DateTime to,
    String? userId,
    bool includeCancelled = false,
  });
  Future<OvertimeAssignment> createOvertimeAssignment(
    String token,
    OvertimeAssignmentInput input,
  );
  Future<OvertimeAssignment> updateOvertimeAssignment(
    String token,
    String id,
    OvertimeAssignmentUpdate input,
  );
  Future<OvertimeAssignment> cancelOvertimeAssignment(String token, String id);
  Future<void> setSalaryPaymentDate(
    String token,
    String salaryMonth,
    String? paymentOn, {
    String? workplaceId,
  });

  Future<PayrollReport> getPayrollReport(
    String token, {
    required DateTime from,
    required DateTime to,
    String? userId,
  });
  Future<PayrollReport> getMyPayrollReport(
    String token, {
    required DateTime from,
    required DateTime to,
  });
  Future<Uint8List> downloadPayroll(
    String token, {
    required PayrollFileFormat format,
    required DateTime from,
    required DateTime to,
    String? userId,
  });
  Future<Uint8List> downloadShiftSchedulePdf(
    String token, {
    required String userId,
    required DateTime month,
  });
  Future<AppUser> uploadAvatar(String token, Uint8List bytes, String mimeType);
  Future<AppUser> deleteAvatar(String token);
  Future<Uint8List> getAvatarBytes(String token, String avatarUrl);
}

class _RouteStopInterval {
  const _RouteStopInterval({required this.validFrom, required this.validUntil});

  final String validFrom;
  final String? validUntil;
}

const xlsxContentType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const pdfContentType = 'application/pdf';
const maxFileBytes = 5 * 1024 * 1024;

String? _normalizedNote(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

class ApiRepository implements BcRepository {
  @override
  Future<List<SickLeaveRequest>> getSickLeaveRequests(String token) async {
    final json = _decode(
      await _request('GET', 'sick-leave-requests', token: token),
    );
    return (json['items'] as List)
        .map(
          (r) => SickLeaveRequest.fromJson(Map<String, dynamic>.from(r as Map)),
        )
        .toList();
  }

  @override
  Future<void> createSickLeaveRequest(
    String token, {
    required String from,
    required String through,
    String? note,
    Uint8List? photo,
  }) async {
    _decode(
      await _request(
        'POST',
        'sick-leave-requests',
        token: token,
        body: {
          'from': from,
          'through': through,
          'requestNote': note,
          if (photo != null) 'photoBase64': base64Encode(photo),
        },
      ),
    );
  }

  @override
  Future<void> reviewSickLeaveRequest(
    String token,
    String id, {
    required bool approved,
    String? note,
  }) async {
    _decode(
      await _request(
        'PATCH',
        'sick-leave-requests/$id',
        token: token,
        body: {
          'decision': approved ? 'approved' : 'rejected',
          'reviewNote': note,
        },
      ),
    );
  }

  @override
  Future<Uint8List> getSickLeavePhoto(String token, String id) async => _binary(
    await _request('GET', 'sick-leave-requests/$id/photo', token: token),
    'image/jpeg',
  );
  @override
  Future<void> setWorkerNoShow(
    String token,
    String userId,
    String date, {
    required bool absent,
  }) async {
    _decode(
      await _request(
        absent ? 'PUT' : 'DELETE',
        'users/$userId/no-show/$date',
        token: token,
      ),
    );
  }

  @override
  Future<List<ShiftRotationPlan>> cancelShiftInterruption(
    String token,
    ShiftRotationPlan plan,
  ) async {
    final json =
        _decode(
              await _request(
                'DELETE',
                'users/${plan.userId}/shift-interruption/${plan.id}',
                token: token,
                body: {
                  'expectedFrom': plan.effectiveUntil,
                  'expectedResumeOn': plan.resumeOn,
                },
              ),
            )
            as Map<String, dynamic>;
    return (json['items'] as List)
        .map(
          (raw) =>
              ShiftRotationPlan.fromJson(Map<String, dynamic>.from(raw as Map)),
        )
        .toList();
  }

  @override
  Future<void> updateRequestDecision(
    String token, {
    required String type,
    required String id,
    required String expectedStatus,
    required String? expectedReviewedAt,
    required String decision,
    String? reviewNote,
  }) async {
    final path = switch (type) {
      'advance' => 'advance-requests',
      'overtime' => 'overtime-requests',
      'shift' => 'shifts/requests',
      _ => throw ArgumentError.value(type, 'type'),
    };
    _decode(
      await _request(
        'PATCH',
        '$path/$id',
        token: token,
        body: {
          'expectedStatus': expectedStatus,
          'expectedReviewedAt': expectedReviewedAt,
          'decision': decision,
          'reviewNote': reviewNote,
        },
      ),
    );
  }

  @override
  Future<List<ShiftRotationPlan>> updateShiftInterruption(
    String token,
    ShiftRotationPlan plan, {
    required DateTime from,
    DateTime? through,
  }) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'users/${plan.userId}/shift-interruption/${plan.id}',
                token: token,
                body: {
                  'from': dateOnly(from),
                  if (through != null) 'through': dateOnly(through),
                  'expectedFrom': plan.effectiveUntil,
                  'expectedResumeOn': plan.resumeOn,
                },
              ),
            )
            as Map<String, dynamic>;
    return (json['items'] as List)
        .map(
          (raw) =>
              ShiftRotationPlan.fromJson(Map<String, dynamic>.from(raw as Map)),
        )
        .toList();
  }

  @override
  Future<List<ShiftRotationPlan>> interruptShiftRotation(
    String token,
    String userId, {
    required DateTime from,
    DateTime? through,
    required String reason,
  }) async {
    final json =
        _decode(
              await _request(
                'POST',
                'users/$userId/shift-interruption',
                token: token,
                body: {
                  'from': dateOnly(from),
                  'reason': reason,
                  if (through != null) 'through': dateOnly(through),
                },
              ),
            )
            as Map<String, dynamic>;
    return (json['items'] as List)
        .map(
          (raw) =>
              ShiftRotationPlan.fromJson(Map<String, dynamic>.from(raw as Map)),
        )
        .toList();
  }

  @override
  Future<NotificationFeed> getNotifications(
    String token, {
    String? before,
  }) async {
    final query = before == null
        ? ''
        : '?before=${Uri.encodeQueryComponent(before)}';
    return NotificationFeed.fromJson(
      _decode(await _request('GET', 'notifications$query', token: token))
          as Map<String, dynamic>,
    );
  }

  @override
  Future<AnnouncementPreview> previewAnnouncement(
    String token,
    AnnouncementAudience audience,
  ) async => AnnouncementPreview.fromJson(
    Map<String, dynamic>.from(
      _decode(
            await _request(
              'POST',
              'announcements/preview',
              token: token,
              body: {'audience': audience.toJson()},
            ),
          )
          as Map,
    ),
  );

  @override
  Future<int> sendAnnouncement(
    String token, {
    required AnnouncementAudience audience,
    required String message,
    required String requestId,
    required String recipientRevision,
  }) async {
    final data =
        _decode(
              await _request(
                'POST',
                'announcements',
                token: token,
                body: {
                  'audience': audience.toJson(),
                  'message': message,
                  'requestId': requestId,
                  'recipientRevision': recipientRevision,
                },
              ),
            )
            as Map;
    return data['recipientCount'] as int;
  }

  @override
  Future<List<AdminAnnouncement>> getAnnouncements(String token) async {
    final data =
        _decode(await _request('GET', 'announcements', token: token)) as Map;
    return (data['items'] as List)
        .map(
          (item) => AdminAnnouncement.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  @override
  Future<void> readNotification(String token, String id) async {
    _decode(
      await _request(
        'POST',
        'notifications/${Uri.encodeComponent(id)}/read',
        token: token,
      ),
    );
  }

  @override
  Future<void> readAllNotifications(String token, String throughId) async {
    _decode(
      await _request(
        'POST',
        'notifications/read-all',
        token: token,
        body: {'throughId': throughId},
      ),
    );
  }

  @override
  Future<void> clearNotifications(String token, String throughId) async {
    _decode(
      await _request(
        'DELETE',
        'notifications',
        token: token,
        body: {'throughId': throughId},
      ),
    );
  }

  ApiRepository({required String baseUrl, http.Client? client})
    : _baseUri = Uri.parse(baseUrl.endsWith('/') ? baseUrl : '$baseUrl/'),
      _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;

  Uri _url(String path) => _baseUri.resolve(path);

  Map<String, String> _headers(
    String? token, {
    String accept = 'application/json',
    String? contentType = 'application/json; charset=utf-8',
  }) => {
    'Accept': accept,
    'Content-Type': ?contentType,
    if (token != null) 'Authorization': 'Bearer $token',
  };

  dynamic _decode(http.Response response) {
    dynamic body;
    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        body = null;
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final rawError = body is Map<String, dynamic> ? body['error'] : null;
      final code = rawError is Map<String, dynamic>
          ? rawError['code']?.toString()
          : null;
      var message = localizedApiError(code, response.statusCode);
      if (code == 'formula_result_missing' || code == 'formula_result_error') {
        // Only the validated cell address is displayed, never formula contents.
        final address = RegExp(
          r'^Cell ([A-Z]{1,3}[1-9][0-9]{0,6}):',
        ).firstMatch('${rawError['message'] ?? ''}')?.group(1);
        if (address != null) message = '$address: $message';
      }
      throw RepositoryException(
        message,
        statusCode: response.statusCode,
        code: code,
      );
    }
    return body;
  }

  Future<http.Response> _request(
    String method,
    String path, {
    String? token,
    Object? body,
    String accept = 'application/json',
    String? contentType = 'application/json; charset=utf-8',
  }) async {
    final headers = _headers(token, accept: accept, contentType: contentType);
    try {
      return switch (method) {
        'GET' => await _client.get(_url(path), headers: headers),
        'POST' => await _client.post(
          _url(path),
          headers: headers,
          body: body == null
              ? null
              : body is Uint8List
              ? body
              : jsonEncode(body),
        ),
        'PATCH' => await _client.patch(
          _url(path),
          headers: headers,
          body: body == null
              ? null
              : body is Uint8List
              ? body
              : jsonEncode(body),
        ),
        'PUT' => await _client.put(
          _url(path),
          headers: headers,
          body: body == null
              ? null
              : body is Uint8List
              ? body
              : jsonEncode(body),
        ),
        'DELETE' => await _client.delete(
          _url(path),
          headers: headers,
          body: body == null
              ? null
              : body is Uint8List
              ? body
              : jsonEncode(body),
        ),
        _ => throw ArgumentError.value(method, 'method'),
      };
    } on http.ClientException {
      throw RepositoryException(S.current.e0);
    }
  }

  Uint8List _binary(http.Response response, String expectedContentType) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _decode(response);
    }
    final actual = response.headers['content-type']
        ?.split(';')
        .first
        .trim()
        .toLowerCase();
    if (actual != expectedContentType || response.bodyBytes.isEmpty) {
      throw RepositoryException(S.current.e1);
    }
    return response.bodyBytes;
  }

  @override
  Future<Session> login(String login, String password) async {
    final response = await _request(
      'POST',
      'auth/login',
      body: {'login': login.trim().toLowerCase(), 'password': password},
    );
    final json = _decode(response) as Map<String, dynamic>;
    return Session(
      token: json['token'] as String,
      user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  @override
  Future<AppUser> getCurrentUser(String token) async {
    final json =
        _decode(await _request('GET', 'me', token: token))
            as Map<String, dynamic>;
    return AppUser.fromJson(json['user'] as Map<String, dynamic>);
  }

  @override
  Stream<void> watchOperationalUpdates(String token) async* {
    final request = http.Request('GET', _url('events'))
      ..headers.addAll(
        _headers(token, accept: 'text/event-stream', contentType: null),
      );
    late final http.StreamedResponse response;
    try {
      response = await _client.send(request);
    } on http.ClientException {
      throw RepositoryException(S.current.e0);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _decode(await http.Response.fromStream(response));
      return;
    }

    String? event;
    await for (final line
        in response.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
      if (line.startsWith('event:')) {
        event = line.substring('event:'.length).trim();
      } else if (line.isEmpty) {
        if (event == 'operational-update') yield null;
        event = null;
      }
    }
  }

  @override
  Future<void> logout(String token) async {
    _decode(await _request('POST', 'auth/logout', token: token));
  }

  @override
  Future<AppUser> updateMyPreferences(
    String token, {
    required String locale,
    required String theme,
  }) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'me',
                token: token,
                body: {'locale': locale, 'theme': theme},
              ),
            )
            as Map<String, dynamic>;
    return AppUser.fromJson(json['user'] as Map<String, dynamic>);
  }

  @override
  Future<DirectoryFeed> getDirectory(
    String token, {
    String? query,
    String? role,
    String? workplaceId,
    String? routeId,
    bool sameWorkplace = false,
    bool sameShift = false,
    bool passengerOnMyRoute = false,
  }) async {
    final parameters = <String, String>{
      if (query?.trim().isNotEmpty == true) 'q': query!.trim(),
      if (role?.trim().isNotEmpty == true) 'role': role!.trim().toLowerCase(),
      if (workplaceId?.trim().isNotEmpty == true)
        'workplaceId': workplaceId!.trim(),
      if (routeId?.trim().isNotEmpty == true) 'routeId': routeId!.trim(),
      if (sameWorkplace) 'sameWorkplace': 'true',
      if (sameShift) 'sameShift': 'true',
      if (passengerOnMyRoute) 'passengerOnMyRoute': 'true',
    };
    final path = Uri(
      path: 'directory',
      queryParameters: parameters.isEmpty ? null : parameters,
    ).toString();
    final json = _decode(await _request('GET', path, token: token));
    return DirectoryFeed.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<List<AppUser>> getUsers(String token) async {
    final json = _decode(await _request('GET', 'users', token: token));
    return (json['items'] as List)
        .cast<Map<String, dynamic>>()
        .map(AppUser.fromJson)
        .toList(growable: false);
  }

  @override
  Future<AppUser> createUser(String token, CreateUserInput input) async {
    final json = _decode(
      await _request('POST', 'users', token: token, body: input.toJson()),
    );
    return AppUser.fromJson(json['user'] as Map<String, dynamic>);
  }

  @override
  Future<AppUser> updateUser(
    String token,
    String id,
    UpdateUserInput input,
  ) async {
    final json = _decode(
      await _request('PATCH', 'users/$id', token: token, body: input.toJson()),
    );
    return AppUser.fromJson(json['user'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteUser(String token, String id) async {
    _decode(await _request('DELETE', 'users/$id', token: token));
  }

  @override
  Future<Uint8List> exportUsersXlsx(String token) async => _binary(
    await _request(
      'GET',
      'users/export',
      token: token,
      accept: xlsxContentType,
      contentType: null,
    ),
    xlsxContentType,
  );

  @override
  Future<UserImportSummary> importUsersXlsx(
    String token,
    Uint8List bytes,
  ) async {
    if (bytes.isEmpty || bytes.length > maxFileBytes) {
      throw RepositoryException(S.current.e2);
    }
    final json =
        _decode(
              await _request(
                'POST',
                'users/import',
                token: token,
                body: bytes,
                contentType: xlsxContentType,
              ),
            )
            as Map<String, dynamic>;
    return UserImportSummary.fromJson(json['summary'] as Map<String, dynamic>);
  }

  @override
  Future<List<RoleDefinition>> getRoles(String token) async {
    final json = _decode(await _request('GET', 'roles', token: token));
    return (json['items'] as List)
        .cast<Map<String, dynamic>>()
        .map(RoleDefinition.fromJson)
        .toList(growable: false);
  }

  @override
  Future<RoleDefinition> createRole(String token, String name) async {
    final json = _decode(
      await _request(
        'POST',
        'roles',
        token: token,
        body: {'code': _codeFor(name, 'role'), 'name': name},
      ),
    );
    return RoleDefinition.fromJson(json['role'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteRole(String token, String id) async {
    await _request('DELETE', 'roles/$id', token: token);
  }

  @override
  Future<List<Workplace>> getWorkplaces(String token) async {
    final json = _decode(await _request('GET', 'workplaces', token: token));
    return (json['items'] as List)
        .cast<Map<String, dynamic>>()
        .map(Workplace.fromJson)
        .toList(growable: false);
  }

  @override
  Future<Workplace> createWorkplace(
    String token, {
    required String name,
    String? city,
    String? address,
  }) async {
    final json = _decode(
      await _request(
        'POST',
        'workplaces',
        token: token,
        body: {
          'code': _codeFor(name, 'workplace'),
          'name': name,
          'city': city,
          'address': address,
        },
      ),
    );
    return Workplace.fromJson(json['workplace'] as Map<String, dynamic>);
  }

  @override
  Future<Workplace> updateWorkplace(
    String token,
    String id, {
    required String name,
    required String city,
    required String address,
  }) async {
    final json = _decode(
      await _request(
        'PATCH',
        'workplaces/$id',
        token: token,
        body: {'name': name, 'city': city, 'address': address},
      ),
    );
    return Workplace.fromJson(json['workplace'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteWorkplace(String token, String id) async {
    await _request('DELETE', 'workplaces/$id', token: token);
  }

  @override
  Future<List<TransportRoute>> getRoutes(String token) async {
    try {
      final json = _decode(await _request('GET', 'routes', token: token));
      return (json['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(TransportRoute.fromJson)
          .toList(growable: false);
    } on RepositoryException catch (exception) {
      // Mixed-version rollout: authentication must keep working while the
      // route API container is being rebuilt and migrated.
      if (exception.statusCode == 404) return const [];
      rethrow;
    }
  }

  @override
  Future<TransportRoute> createRoute(
    String token,
    TransportRouteInput input,
  ) async {
    final json = _decode(
      await _request('POST', 'routes', token: token, body: input.toJson()),
    );
    return TransportRoute.fromJson(json['route'] as Map<String, dynamic>);
  }

  @override
  Future<TransportRoute> updateRoute(
    String token,
    String id,
    TransportRouteInput input,
  ) async {
    final json = _decode(
      await _request('PATCH', 'routes/$id', token: token, body: input.toJson()),
    );
    return TransportRoute.fromJson(json['route'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteRoute(String token, String id) async {
    await _request('DELETE', 'routes/$id', token: token);
  }

  @override
  Future<List<UserRouteStopAssignment>> getUserRouteStops(
    String token,
    String userId,
  ) async {
    final json =
        _decode(
              await _request(
                'GET',
                'users/${userId.trim()}/route-stops',
                token: token,
              ),
            )
            as Map<String, dynamic>;
    final rawItems = json['items'];
    if (rawItems is! List) return const [];
    return rawItems
        .whereType<Map>()
        .map(
          (item) =>
              UserRouteStopAssignment.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  @override
  Future<UserRouteStopAssignment> setUserRouteStop(
    String token,
    String userId, {
    required String routeStopId,
    String? validFrom,
    String? validUntil,
  }) async {
    final json =
        _decode(
              await _request(
                'PUT',
                'users/${userId.trim()}/route-stops',
                token: token,
                body: {
                  'routeStopId': routeStopId.trim(),
                  if (validFrom?.trim().isNotEmpty == true)
                    'validFrom': validFrom!.trim(),
                  if (validUntil?.trim().isNotEmpty == true)
                    'validUntil': validUntil!.trim(),
                },
              ),
            )
            as Map<String, dynamic>;
    return UserRouteStopAssignment.fromJson(
      Map<String, dynamic>.from(json['assignment'] as Map),
    );
  }

  @override
  Future<void> deleteUserRouteStop(
    String token,
    String userId,
    String assignmentId,
  ) async {
    _decode(
      await _request(
        'DELETE',
        'users/${userId.trim()}/route-stops/${assignmentId.trim()}',
        token: token,
      ),
    );
  }

  @override
  Future<UserRouteStopAssignment?> getMyRouteStop(String token) async {
    final json =
        _decode(await _request('GET', 'me/route-stop', token: token))
            as Map<String, dynamic>;
    final rawAssignment = json['assignment'];
    if (rawAssignment is! Map) return null;
    return UserRouteStopAssignment.fromJson(
      Map<String, dynamic>.from(rawAssignment),
    );
  }

  @override
  Future<List<ReplacementDriver>> getReplacementDrivers(
    String token,
    String assignmentId,
  ) async {
    final json = _decode(
      await _request(
        'GET',
        'driver-assignments/$assignmentId/replacement-drivers',
        token: token,
      ),
    );
    return (json['items'] as List)
        .map((item) => ReplacementDriver.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> sendRouteDelay(
    String token,
    String assignmentId, {
    int? minutes,
    String? message,
  }) async {
    _decode(
      await _request(
        'POST',
        'driver-assignments/$assignmentId/delay',
        token: token,
        body: {'minutes': minutes, 'message': message},
      ),
    );
  }

  @override
  Future<int> handoverRoute(
    String token,
    String assignmentId,
    String driverUserId,
  ) async {
    final json = _decode(
      await _request(
        'POST',
        'driver-assignments/$assignmentId/handover',
        token: token,
        body: {'driverUserId': driverUserId},
      ),
    );
    return json['requested'] == true ? 1 : 0;
  }

  @override
  Future<List<DriverHandoverRequest>> getDriverHandoverRequests(
    String token,
  ) async {
    final json = _decode(
      await _request('GET', 'driver-handover-requests', token: token),
    );
    return (json['items'] as List)
        .map(
          (item) => DriverHandoverRequest.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  @override
  Future<void> decideDriverHandover(
    String token,
    String requestId, {
    required bool accept,
  }) async {
    _decode(
      await _request(
        'POST',
        'driver-handover-requests/$requestId/decision',
        token: token,
        body: {'accept': accept},
      ),
    );
  }

  @override
  Future<List<TransportPassenger>> getTransportPassengers(
    String token,
    String assignmentId,
  ) async {
    final json = _decode(
      await _request(
        'GET',
        'driver-assignments/$assignmentId/passengers',
        token: token,
      ),
    );
    return (json['items'] as List)
        .map(
          (item) => TransportPassenger.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<List<TransportPassenger>> previewTransportPassengers(
    String token, {
    required String routeId,
    required String shiftTypeId,
    required String shiftWorkDate,
    required String transportDirection,
  }) async {
    final query = Uri(
      queryParameters: {
        'routeId': routeId,
        'shiftTypeId': shiftTypeId,
        'shiftWorkDate': shiftWorkDate,
        'transportDirection': transportDirection,
      },
    ).query;
    final json = _decode(
      await _request(
        'GET',
        'driver-assignments/passenger-preview?$query',
        token: token,
      ),
    );
    return (json['items'] as List)
        .map(
          (item) => TransportPassenger.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<List<Vehicle>> getVehicles(String token) async {
    try {
      final json = _decode(await _request('GET', 'vehicles', token: token));
      return (json['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(Vehicle.fromJson)
          .toList(growable: false);
    } on RepositoryException catch (exception) {
      // API deployment can lag behind a newly published Flutter client.
      if (exception.statusCode == 404) return const [];
      rethrow;
    }
  }

  @override
  Future<Vehicle> createVehicle(String token, VehicleInput input) async {
    final json =
        _decode(
              await _request(
                'POST',
                'vehicles',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return Vehicle.fromJson(json['vehicle'] as Map<String, dynamic>);
  }

  @override
  Future<Vehicle> updateVehicle(
    String token,
    String id,
    VehicleInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'vehicles/$id',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return Vehicle.fromJson(json['vehicle'] as Map<String, dynamic>);
  }

  @override
  Future<Vehicle> deactivateVehicle(String token, String id) async {
    final json =
        _decode(await _request('DELETE', 'vehicles/$id', token: token))
            as Map<String, dynamic>;
    return Vehicle.fromJson(json['vehicle'] as Map<String, dynamic>);
  }

  @override
  Future<bool> deleteVehicle(String token, String id) async {
    final json =
        _decode(
              await _request(
                'POST',
                'vehicles/$id/archive',
                token: token,
                body: const <String, Object?>{},
              ),
            )
            as Map<String, dynamic>;
    return json['status'] == 'archived';
  }

  @override
  Future<DriverAssignmentSchedule> getDriverAssignments(
    String token, {
    required DateTime from,
    required DateTime to,
    String? driverUserId,
    String? routeId,
    String? vehicleId,
    DriverAssignmentStatus? status,
  }) async {
    final parameters = <String, String>{
      'from': dateOnly(from),
      'to': dateOnly(to),
      if (driverUserId?.trim().isNotEmpty == true)
        'driverUserId': driverUserId!.trim(),
      if (routeId?.trim().isNotEmpty == true) 'routeId': routeId!.trim(),
      if (vehicleId?.trim().isNotEmpty == true) 'vehicleId': vehicleId!.trim(),
      if (status != null) 'status': status.wireName,
    };
    final path = Uri(
      path: 'driver-assignments',
      queryParameters: parameters,
    ).toString();
    try {
      final json = _decode(await _request('GET', path, token: token));
      return DriverAssignmentSchedule.fromJson(json as Map<String, dynamic>);
    } on RepositoryException catch (exception) {
      if (exception.statusCode == 404) {
        return DriverAssignmentSchedule(
          from: dateOnly(from),
          to: dateOnly(to),
          items: const [],
        );
      }
      rethrow;
    }
  }

  @override
  Future<DriverAssignment> createDriverAssignment(
    String token,
    DriverAssignmentInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'driver-assignments',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return DriverAssignment.fromJson(
      json['assignment'] as Map<String, dynamic>,
    );
  }

  @override
  Future<DriverAssignment> updateDriverAssignment(
    String token,
    String id,
    DriverAssignmentInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'driver-assignments/$id',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return DriverAssignment.fromJson(
      json['assignment'] as Map<String, dynamic>,
    );
  }

  @override
  Future<DriverAssignment> cancelDriverAssignment(
    String token,
    String id,
  ) async {
    final json =
        _decode(
              await _request('DELETE', 'driver-assignments/$id', token: token),
            )
            as Map<String, dynamic>;
    return DriverAssignment.fromJson(
      json['assignment'] as Map<String, dynamic>,
    );
  }

  @override
  Future<DriverAssignment> archiveDriverAssignment(
    String token,
    String id,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'driver-assignments/$id/archive',
                token: token,
                body: const <String, Object?>{},
              ),
            )
            as Map<String, dynamic>;
    return DriverAssignment.fromJson(
      json['assignment'] as Map<String, dynamic>,
    );
  }

  Future<DriverAssignment> _progressDriverTrip(
    String token,
    String id,
    String action,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'driver-assignments/$id/$action',
                token: token,
                body: {},
              ),
            )
            as Map<String, dynamic>;
    return DriverAssignment.fromJson(
      json['assignment'] as Map<String, dynamic>,
    );
  }

  @override
  Future<DriverAssignment> startDriverTrip(String token, String id) =>
      _progressDriverTrip(token, id, 'start');

  @override
  Future<DriverAssignment> completeDriverTrip(String token, String id) =>
      _progressDriverTrip(token, id, 'complete');

  @override
  Future<List<ShiftType>> getShiftTypes(String token) async {
    final json = _decode(await _request('GET', 'shift-types', token: token));
    return (json['items'] as List)
        .cast<Map<String, dynamic>>()
        .map(ShiftType.fromJson)
        .toList(growable: false);
  }

  @override
  Future<ShiftType> createShiftType(String token, ShiftTypeInput input) async {
    final json = _decode(
      await _request('POST', 'shift-types', token: token, body: input.toJson()),
    );
    return ShiftType.fromJson(json['shiftType'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteShiftType(String token, String id) async {
    await _request('DELETE', 'shift-types/$id', token: token);
  }

  @override
  Future<ShiftType> updateShiftType(
    String token,
    String id,
    ShiftTypeInput input,
  ) async {
    final json = _decode(
      await _request(
        'PATCH',
        'shift-types/$id',
        token: token,
        body: input.toJson(),
      ),
    );
    return ShiftType.fromJson(json['shiftType'] as Map<String, dynamic>);
  }

  @override
  Future<List<ShiftRotationPlan>> getShiftRotations(
    String token,
    String userId,
  ) async {
    final json = _decode(
      await _request('GET', 'users/$userId/shift-rotations', token: token),
    );
    return (json['items'] as List)
        .cast<Map<String, dynamic>>()
        .map(ShiftRotationPlan.fromJson)
        .toList(growable: false);
  }

  @override
  Future<ShiftRotationPlan> saveShiftRotation(
    String token,
    String userId, {
    required DateTime effectiveFrom,
    required List<String> shiftTypeIds,
    required List<int> workingWeekdays,
    bool typeDaysOnly = false,
  }) async {
    final json = _decode(
      await _request(
        'PUT',
        'users/$userId/shift-rotation',
        token: token,
        body: {
          'effectiveFrom': dateOnly(effectiveFrom),
          'shiftTypeIds': shiftTypeIds,
          'workingWeekdays': workingWeekdays,
          if (typeDaysOnly) 'typeDaysOnly': true,
        },
      ),
    );
    return ShiftRotationPlan.fromJson(json['rotation'] as Map<String, dynamic>);
  }

  @override
  Future<ShiftSchedule> getShiftSchedule(
    String token, {
    required DateTime from,
    required int days,
    String? userId,
  }) async {
    final queryParameters = <String, String>{
      'from': dateOnly(from),
      'days': '$days',
    };
    if (userId case final value?) queryParameters['userId'] = value;
    final query = Uri(queryParameters: queryParameters).query;
    final json = _decode(
      await _request('GET', 'shifts/schedule?$query', token: token),
    );
    return ShiftSchedule.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<ShiftScheduleOverride> setShiftOverride(
    String token, {
    required String userId,
    required DateTime workDate,
    String? shiftTypeId,
    String? startTime,
    String? endTime,
  }) async {
    final json = _decode(
      await _request(
        'PUT',
        'shifts/overrides',
        token: token,
        body: {
          'userId': userId,
          'workDate': dateOnly(workDate),
          'shiftTypeId': shiftTypeId,
          if (shiftTypeId != null && startTime != null) 'startTime': startTime,
          if (shiftTypeId != null && endTime != null) 'endTime': endTime,
        },
      ),
    );
    return ShiftScheduleOverride.fromJson(
      json['override'] as Map<String, dynamic>,
    );
  }

  @override
  Future<void> deleteShiftOverride(String token, String id) async {
    await _request('DELETE', 'shifts/overrides/$id', token: token);
  }

  @override
  Future<List<ShiftRequest>> getShiftRequests(String token) async {
    final json = _decode(
      await _request('GET', 'shifts/requests', token: token),
    );
    return (json['items'] as List)
        .cast<Map<String, dynamic>>()
        .map(ShiftRequest.fromJson)
        .toList(growable: false);
  }

  @override
  Future<ShiftRequest> requestExtraShift(
    String token, {
    required String shiftTypeId,
    required DateTime workDate,
    String? requestNote,
  }) async {
    final json = _decode(
      await _request(
        'POST',
        'shifts/requests',
        token: token,
        body: {
          'shiftTypeId': shiftTypeId,
          'workDate': _dateOnly(workDate),
          'requestNote': requestNote?.trim().isEmpty == true
              ? null
              : requestNote?.trim(),
        },
      ),
    );
    return ShiftRequest.fromJson(json['assignment'] as Map<String, dynamic>);
  }

  @override
  Future<ShiftRequest> reviewShiftRequest(
    String token,
    String id, {
    required bool approved,
    String? reviewNote,
  }) async {
    final json = _decode(
      await _request(
        'PATCH',
        'shifts/requests/$id',
        token: token,
        body: {
          'decision': approved ? 'approved' : 'rejected',
          'reviewNote': ?_normalizedNote(reviewNote),
        },
      ),
    );
    return ShiftRequest.fromJson(json['assignment'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteShiftRequest(String token, String id) async {
    await _request('DELETE', 'shifts/requests/$id', token: token);
  }

  @override
  Future<List<AdvanceRequest>> getAdvanceRequests(String token) async {
    final json =
        _decode(await _request('GET', 'advance-requests', token: token))
            as Map<String, dynamic>;
    return (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => AdvanceRequest.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  @override
  Future<List<OvertimeRequest>> getOvertimeRequests(String token) async {
    final json = _decode(
      await _request('GET', 'overtime-requests', token: token),
    );
    return (json['items'] as List)
        .map(
          (item) =>
              OvertimeRequest.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  @override
  Future<OvertimeRequest> createOvertimeRequest(
    String token, {
    required String workDate,
    required String actualEndTime,
    String? requestNote,
  }) async {
    final json = _decode(
      await _request(
        'POST',
        'overtime-requests',
        token: token,
        body: {
          'workDate': workDate,
          'actualEndTime': actualEndTime,
          'requestNote': ?_normalizedNote(requestNote),
        },
      ),
    );
    return OvertimeRequest.fromJson(
      Map<String, dynamic>.from(json['request'] as Map),
    );
  }

  @override
  Future<OvertimeRequest> reviewOvertimeRequest(
    String token,
    String id, {
    required bool approved,
    String? reviewNote,
  }) async {
    final json = _decode(
      await _request(
        'PATCH',
        'overtime-requests/$id',
        token: token,
        body: {
          'decision': approved ? 'approved' : 'rejected',
          'reviewNote': ?_normalizedNote(reviewNote),
        },
      ),
    );
    return OvertimeRequest.fromJson(
      Map<String, dynamic>.from(json['request'] as Map),
    );
  }

  @override
  Future<AdvanceRequest> createAdvanceRequest(
    String token, {
    required int amountMinor,
    String? requestNote,
  }) async {
    final json =
        _decode(
              await _request(
                'POST',
                'advance-requests',
                token: token,
                body: {
                  'amountMinor': amountMinor,
                  'requestNote': ?_normalizedNote(requestNote),
                },
              ),
            )
            as Map<String, dynamic>;
    return AdvanceRequest.fromJson(
      Map<String, dynamic>.from(json['advance'] as Map),
    );
  }

  @override
  Future<AdvanceRequest> reviewAdvanceRequest(
    String token,
    String id, {
    required bool approved,
    String? reviewNote,
  }) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'advance-requests/$id',
                token: token,
                body: {
                  'decision': approved ? 'approved' : 'rejected',
                  'reviewNote': ?_normalizedNote(reviewNote),
                },
              ),
            )
            as Map<String, dynamic>;
    return AdvanceRequest.fromJson(
      Map<String, dynamic>.from(json['advance'] as Map),
    );
  }

  @override
  Future<WorkdaySnapshot> getWorkday(String token) async {
    final json = _decode(await _request('GET', 'workday', token: token));
    final rawCurrent = json['current'];
    return WorkdaySnapshot(
      current: rawCurrent is Map<String, dynamic>
          ? WorkLog.fromJson(rawCurrent)
          : null,
      items: (json['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(WorkLog.fromJson)
          .toList(growable: false),
    );
  }

  @override
  Future<WorkLog> startWorkday(String token) async {
    final json = _decode(await _request('POST', 'workday/start', token: token));
    return WorkLog.fromJson(json['workLog'] as Map<String, dynamic>);
  }

  @override
  Future<WorkLog> finishWorkday(String token) async {
    final json = _decode(
      await _request('POST', 'workday/finish', token: token),
    );
    return WorkLog.fromJson(json['workLog'] as Map<String, dynamic>);
  }

  @override
  Future<DriverTrackingFeed> getDriverLocations(
    String token, {
    String? driverId,
  }) async {
    final query = driverId == null
        ? ''
        : '?${Uri(queryParameters: {'driverId': driverId}).query}';
    final json =
        _decode(await _request('GET', 'driver-tracking$query', token: token))
            as Map<String, dynamic>;
    return DriverTrackingFeed.fromJson(json);
  }

  @override
  Future<DriverTrackingState> getMyDriverTracking(String token) async {
    final json =
        _decode(await _request('GET', 'driver-tracking/me', token: token))
            as Map<String, dynamic>;
    return DriverTrackingState.fromJson(json);
  }

  @override
  Future<bool> setDriverLocationSharing(String token, bool enabled) async {
    final json =
        _decode(
              await _request(
                'PUT',
                'driver-tracking/sharing',
                token: token,
                body: {'enabled': enabled},
              ),
            )
            as Map<String, dynamic>;
    return json['sharingEnabled'] as bool? ?? false;
  }

  @override
  Future<DriverLocation> publishDriverLocation(
    String token,
    DriverLocationInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'driver-tracking/location',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return DriverLocation.fromJson(
      Map<String, dynamic>.from(json['location'] as Map),
    );
  }

  @override
  Future<List<OvertimeAssignment>> getOvertimeAssignments(
    String token, {
    required DateTime from,
    required DateTime to,
    String? userId,
    bool includeCancelled = false,
  }) async {
    final queryParameters = <String, String>{
      'from': dateOnly(from),
      'to': dateOnly(to),
      if (userId?.trim().isNotEmpty == true) 'userId': userId!.trim(),
      if (includeCancelled) 'includeCancelled': 'true',
    };
    final path = Uri(
      path: 'overtime-assignments',
      queryParameters: queryParameters,
    ).toString();
    final json = _decode(await _request('GET', path, token: token));
    final map = json as Map<String, dynamic>;
    final rawItems = map['items'] ?? map['assignments'] ?? const [];
    return (rawItems as List)
        .whereType<Map>()
        .map(
          (raw) => OvertimeAssignment.fromJson(Map<String, dynamic>.from(raw)),
        )
        .toList(growable: false);
  }

  @override
  Future<OvertimeAssignment> createOvertimeAssignment(
    String token,
    OvertimeAssignmentInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'overtime-assignments',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return OvertimeAssignment.fromJson(
      Map<String, dynamic>.from(json['assignment'] as Map),
    );
  }

  @override
  Future<void> setSalaryPaymentDate(
    String token,
    String salaryMonth,
    String? paymentOn, {
    String? workplaceId,
  }) async {
    _decode(
      await _request(
        paymentOn == null ? 'DELETE' : 'PUT',
        workplaceId == null
            ? 'payroll-payment-dates/$salaryMonth'
            : 'payroll-payment-dates/$salaryMonth/workplaces/${Uri.encodeComponent(workplaceId)}',
        token: token,
        body: paymentOn == null ? null : {'paymentOn': paymentOn},
      ),
    );
  }

  @override
  Future<OvertimeAssignment> updateOvertimeAssignment(
    String token,
    String id,
    OvertimeAssignmentUpdate input,
  ) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'overtime-assignments/$id',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return OvertimeAssignment.fromJson(
      Map<String, dynamic>.from(json['assignment'] as Map),
    );
  }

  @override
  Future<OvertimeAssignment> cancelOvertimeAssignment(
    String token,
    String id,
  ) async {
    final json =
        _decode(
              await _request(
                'DELETE',
                'overtime-assignments/$id',
                token: token,
              ),
            )
            as Map<String, dynamic>;
    return OvertimeAssignment.fromJson(
      Map<String, dynamic>.from(json['assignment'] as Map),
    );
  }

  @override
  Future<PayrollReport> getPayrollReport(
    String token, {
    required DateTime from,
    required DateTime to,
    String? userId,
  }) async {
    final queryParameters = <String, String>{
      'from': dateOnly(from),
      'to': dateOnly(to),
    };
    if (userId case final value?) queryParameters['userId'] = value;
    final query = Uri(queryParameters: queryParameters).query;
    final json = _decode(
      await _request('GET', 'reports/payroll?$query', token: token),
    );
    return PayrollReport.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<PayrollReport> getMyPayrollReport(
    String token, {
    required DateTime from,
    required DateTime to,
  }) async {
    final query = Uri(
      queryParameters: {'from': dateOnly(from), 'to': dateOnly(to)},
    ).query;
    final json = _decode(
      await _request('GET', 'reports/payroll/me?$query', token: token),
    );
    return PayrollReport.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<Uint8List> downloadPayroll(
    String token, {
    required PayrollFileFormat format,
    required DateTime from,
    required DateTime to,
    String? userId,
  }) async {
    final queryParameters = <String, String>{
      'from': dateOnly(from),
      'to': dateOnly(to),
    };
    if (userId case final value?) queryParameters['userId'] = value;
    final extension = format.name;
    final contentType = format == PayrollFileFormat.xlsx
        ? xlsxContentType
        : pdfContentType;
    return _binary(
      await _request(
        'GET',
        'reports/payroll.$extension?${Uri(queryParameters: queryParameters).query}',
        token: token,
        accept: contentType,
        contentType: null,
      ),
      contentType,
    );
  }

  @override
  Future<Uint8List> downloadShiftSchedulePdf(
    String token, {
    required String userId,
    required DateTime month,
  }) async => _binary(
    await _request(
      'GET',
      'reports/shifts.pdf?${Uri(queryParameters: {'userId': userId, 'month': '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}'}).query}',
      token: token,
      accept: pdfContentType,
      contentType: null,
    ),
    pdfContentType,
  );

  @override
  Future<AppUser> uploadAvatar(
    String token,
    Uint8List bytes,
    String mimeType,
  ) async {
    const accepted = {'image/jpeg', 'image/png', 'image/webp'};
    if (bytes.isEmpty ||
        bytes.length > maxFileBytes ||
        !accepted.contains(mimeType)) {
      throw RepositoryException(S.current.e3);
    }
    final json =
        _decode(
              await _request(
                'PUT',
                'me/avatar',
                token: token,
                body: bytes,
                contentType: mimeType,
              ),
            )
            as Map<String, dynamic>;
    return AppUser.fromJson(json['user'] as Map<String, dynamic>);
  }

  @override
  Future<AppUser> deleteAvatar(String token) async {
    final json =
        _decode(await _request('DELETE', 'me/avatar', token: token))
            as Map<String, dynamic>;
    return AppUser.fromJson(json['user'] as Map<String, dynamic>);
  }

  @override
  Future<Uint8List> getAvatarBytes(String token, String avatarUrl) async {
    final uri = Uri.tryParse(avatarUrl);
    if (uri == null ||
        uri.hasAuthority ||
        !uri.path.startsWith('/api/avatars/')) {
      throw RepositoryException(S.current.e4);
    }
    return _binary(
      await _request(
        'GET',
        avatarUrl,
        token: token,
        accept: 'image/webp',
        contentType: null,
      ),
      'image/webp',
    );
  }

  String _codeFor(String value, String fallback) {
    final code = value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (code.isEmpty) {
      return '$fallback-${DateTime.now().millisecondsSinceEpoch}';
    }
    return code.substring(0, code.length.clamp(0, 64));
  }

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}

/// Opt-in local preview. Production uses [ApiRepository].
class DemoRepository implements BcRepository {
  DriverAssignment _ownTripToday(String token, String id) {
    _checkToken(token);
    final trip = _driverAssignments
        .where(
          (item) =>
              item.id == id &&
              item.driverUserId == _activeUser().id &&
              item.serviceDate == dateOnly(DateTime.now()) &&
              (item.status == DriverAssignmentStatus.scheduled ||
                  item.status == DriverAssignmentStatus.inProgress),
        )
        .firstOrNull;
    if (trip == null) throw RepositoryException(S.current.driverTodayOnly);
    return trip;
  }

  @override
  Future<List<ReplacementDriver>> getReplacementDrivers(
    String token,
    String assignmentId,
  ) async {
    _ownTripToday(token, assignmentId);
    return _users
        .where(
          (u) =>
              u.active &&
              u.roles.contains('driver') &&
              !u.isAdmin &&
              u.id != _activeUser().id,
        )
        .map((u) => ReplacementDriver(id: u.id, fullName: u.displayName))
        .toList();
  }

  @override
  Future<void> sendRouteDelay(
    String token,
    String assignmentId, {
    int? minutes,
    String? message,
  }) async {
    final trip = _ownTripToday(token, assignmentId);
    if (minutes != null) {
      final index = _driverAssignments.indexWhere(
        (item) => item.id == assignmentId,
      );
      if (index >= 0) _driverAssignments[index] = trip.withDelay(minutes);
    }
    final persons = await getTransportPassengers(token, assignmentId);
    for (final person in persons) {
      (_announcementNotifications[person.userId] ??= []).insert(
        0,
        AppNotification(
          id: '${++_announcementNotificationId}',
          kind: 'transport_delay',
          entityId: trip.id,
          createdAt: DateTime.now(),
          subject:
              '${trip.routeName} · ${trip.departureDateTime?.hour.toString().padLeft(2, '0') ?? '--'}:${trip.departureDateTime?.minute.toString().padLeft(2, '0') ?? '--'}',
          message: message,
          payload: {'delayMinutes': ?minutes},
        ),
      );
    }
  }

  final List<DriverHandoverRequest> _handoverRequests = [];

  @override
  Future<int> handoverRoute(
    String token,
    String assignmentId,
    String driverUserId,
  ) async {
    final selected = _ownTripToday(token, assignmentId);
    if (selected.status != DriverAssignmentStatus.scheduled) {
      throw RepositoryException(S.current.driverTodayOnly);
    }
    final replacements = await getReplacementDrivers(token, assignmentId);
    if (!replacements.any((item) => item.id == driverUserId)) {
      throw RepositoryException(S.current.e60);
    }
    if (_handoverRequests.any(
      (item) => item.assignmentId == selected.id && item.status == 'pending',
    )) {
      throw RepositoryException(S.current.driverHandoverRequested);
    }
    final request = DriverHandoverRequest(
      id: 'demo-handover-${_handoverRequests.length + 1}',
      assignmentId: selected.id,
      routeId: selected.routeId,
      routeName: selected.routeName,
      serviceDate: selected.serviceDate,
      direction: selected.transportDirection,
      fromDriverId: selected.driverUserId,
      fromDriverName:
          _users
              .where((u) => u.id == selected.driverUserId)
              .firstOrNull
              ?.displayName ??
          '',
      toDriverId: driverUserId,
      status: 'pending',
      departureAt: selected.departureAt,
    );
    _handoverRequests.insert(0, request);
    (_announcementNotifications[driverUserId] ??= []).insert(
      0,
      AppNotification(
        id: '${++_announcementNotificationId}',
        kind: 'driver_handover_requested',
        entityId: request.id,
        createdAt: DateTime.now(),
        subject: request.routeName,
      ),
    );
    return 1;
  }

  @override
  Future<List<DriverHandoverRequest>> getDriverHandoverRequests(
    String token,
  ) async {
    _checkToken(token);
    final user = _activeUser();
    return _handoverRequests
        .where((r) => r.toDriverId == user.id || r.fromDriverId == user.id)
        .toList();
  }

  @override
  Future<void> decideDriverHandover(
    String token,
    String requestId, {
    required bool accept,
  }) async {
    _checkToken(token);
    final index = _handoverRequests.indexWhere(
      (r) => r.id == requestId && r.toDriverId == _activeUser().id,
    );
    if (index < 0) throw RepositoryException(S.current.e60);
    final request = _handoverRequests[index];
    if (request.status != 'pending' ||
        request.serviceDate != dateOnly(DateTime.now())) {
      throw RepositoryException(S.current.driverTodayOnly);
    }
    final changed = <int, DriverAssignment>{};
    if (accept) {
      for (
        var tripIndex = 0;
        tripIndex < _driverAssignments.length;
        tripIndex++
      ) {
        final trip = _driverAssignments[tripIndex];
        if (trip.id != request.assignmentId ||
            trip.driverUserId != request.fromDriverId ||
            trip.routeId != request.routeId ||
            trip.serviceDate != request.serviceDate ||
            trip.transportDirection != request.direction ||
            trip.status != DriverAssignmentStatus.scheduled) {
          continue;
        }
        final input = DriverAssignmentInput(
          routeId: trip.routeId,
          driverUserId: request.toDriverId,
          vehicleId: trip.vehicleId,
          serviceDate: trip.serviceDate,
          departureAt: DateTime.parse(trip.departureAt),
          shiftTypeId: trip.shiftTypeId,
          shiftWorkDate: trip.shiftWorkDate,
          transportDirection: trip.transportDirection,
          stopArrivalOffsets: trip.stopArrivalOffsets,
        );
        _validateDemoAssignment(input, exceptId: trip.id);
        changed[tripIndex] = _assignmentFromInput(trip.id, input);
      }
    }
    if (accept && changed.isEmpty) {
      throw RepositoryException(S.current.driverTodayOnly);
    }
    changed.forEach((index, trip) => _driverAssignments[index] = trip);
    _handoverRequests[index] = DriverHandoverRequest(
      id: request.id,
      assignmentId: request.assignmentId,
      routeId: request.routeId,
      routeName: request.routeName,
      serviceDate: request.serviceDate,
      direction: request.direction,
      fromDriverId: request.fromDriverId,
      fromDriverName: request.fromDriverName,
      toDriverId: request.toDriverId,
      status: accept ? 'accepted' : 'rejected',
      departureAt: request.departureAt,
    );
    (_announcementNotifications[request.fromDriverId] ??= []).insert(
      0,
      AppNotification(
        id: '${++_announcementNotificationId}',
        kind: accept ? 'driver_handover_accepted' : 'driver_handover_rejected',
        entityId: request.id,
        createdAt: DateTime.now(),
        subject: request.routeName,
      ),
    );
  }

  final List<SickLeaveRequest> _sickLeaves = [];
  final Map<String, Uint8List> _sickPhotos = {};
  final Set<String> _noShows = {};
  @override
  Future<List<SickLeaveRequest>> getSickLeaveRequests(String token) async {
    _checkToken(token);
    final user = _activeUser();
    return _sickLeaves
        .where((r) => user.isAdmin || r.userId == user.id)
        .toList();
  }

  @override
  Future<void> createSickLeaveRequest(
    String token, {
    required String from,
    required String through,
    String? note,
    Uint8List? photo,
  }) async {
    _checkToken(token);
    final user = _activeUser();
    if (!user.roles.contains('worker') || through.compareTo(from) < 0) {
      throw RepositoryException(S.current.sickLeaveInvalid);
    }
    if (_sickLeaves.any(
      (r) =>
          r.userId == user.id &&
          r.status != 'rejected' &&
          r.from.compareTo(through) <= 0 &&
          r.through.compareTo(from) >= 0,
    )) {
      throw RepositoryException(S.current.sickLeaveOverlap);
    }
    final id = 'demo-sick-${_sickLeaves.length + 1}';
    _sickLeaves.insert(
      0,
      SickLeaveRequest(
        id: id,
        userId: user.id,
        userName: user.displayName,
        from: from,
        through: through,
        status: 'pending',
        requestedAt: DateTime.now().toIso8601String(),
        requestNote: note,
        hasPhoto: photo != null,
      ),
    );
    if (photo != null) _sickPhotos[id] = photo;
  }

  @override
  Future<void> reviewSickLeaveRequest(
    String token,
    String id, {
    required bool approved,
    String? note,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final i = _sickLeaves.indexWhere((r) => r.id == id);
    if (i < 0 || _sickLeaves[i].status != 'pending') {
      throw RepositoryException(S.current.sickLeaveReviewed);
    }
    final r = _sickLeaves[i];
    if (approved) {
      await interruptShiftRotation(
        token,
        r.userId,
        from: DateTime.parse(r.from),
        through: DateTime.parse(r.through),
        reason: 'sick_leave',
      );
    }
    _sickLeaves[i] = SickLeaveRequest(
      id: r.id,
      userId: r.userId,
      userName: r.userName,
      from: r.from,
      through: r.through,
      status: approved ? 'approved' : 'rejected',
      requestedAt: r.requestedAt,
      requestNote: r.requestNote,
      reviewNote: note,
      reviewedAt: DateTime.now().toIso8601String(),
      hasPhoto: r.hasPhoto,
    );
  }

  @override
  Future<Uint8List> getSickLeavePhoto(String token, String id) async {
    final visible = await getSickLeaveRequests(token);
    if (!visible.any((r) => r.id == id) || !_sickPhotos.containsKey(id)) {
      throw RepositoryException(S.current.sickLeavePhotoFailed);
    }
    return _sickPhotos[id]!;
  }

  @override
  Future<void> setWorkerNoShow(
    String token,
    String userId,
    String date, {
    required bool absent,
  }) async {
    _checkToken(token);
    _requireAdmin();
    if (absent) {
      _noShows.add('$userId:$date');
    } else {
      _noShows.remove('$userId:$date');
    }
  }

  @override
  Future<List<ShiftRotationPlan>> cancelShiftInterruption(
    String token,
    ShiftRotationPlan plan,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final user = _requireRotationUser(plan.userId);
    final plans = [...?_shiftRotations[plan.userId]]
      ..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    final index = plans.indexWhere((p) => p.id == plan.id);
    if (index < 0 ||
        ![
          'vacation',
          'dismissal',
          'sick_leave',
        ].contains(plans[index].stopReason)) {
      throw RepositoryException(S.current.rotationInterruptionNotFound);
    }
    final current = plans[index];
    if (current.effectiveUntil != plan.effectiveUntil ||
        current.resumeOn != plan.resumeOn) {
      throw RepositoryException(S.current.rotationInterruptionChanged);
    }
    if (user.workplaceId != current.workplaceId ||
        user.employmentStartedOn != current.employmentStartedOn ||
        plans
            .skip(index + 1)
            .any(
              (p) =>
                  p.workplaceId != current.workplaceId ||
                  p.employmentStartedOn != current.employmentStartedOn,
            )) {
      throw RepositoryException(S.current.rotationInterruptionNewJob);
    }
    final following = plans.skip(index + 1).firstOrNull;
    var until = following?.effectiveFrom;
    String? reason = following == null ? null : 'replacement';
    String? resume;
    if (['vacation', 'sick_leave'].contains(current.stopReason) &&
        following != null &&
        following.effectiveFrom == current.resumeOn) {
      final matches =
          current.steps.isNotEmpty &&
          current.steps.length == following.steps.length &&
          List.generate(current.steps.length, (i) => i).any(
            (offset) => List.generate(current.steps.length, (i) => i).every(
              (i) =>
                  following.steps[i].id ==
                  current.steps[(i + offset) % current.steps.length].id,
            ),
          );
      if (!matches) {
        throw RepositoryException(S.current.rotationInterruptionOverlap);
      }
      until = following.effectiveUntil;
      reason = following.stopReason;
      resume = following.resumeOn;
      plans.removeAt(index + 1);
    }
    plans[index] = current.closeOn(until, reason, resumes: resume);
    _shiftRotations[plan.userId] = plans.reversed.toList();
    return List.unmodifiable(_shiftRotations[plan.userId]!);
  }

  @override
  Future<void> updateRequestDecision(
    String token, {
    required String type,
    required String id,
    required String expectedStatus,
    required String? expectedReviewedAt,
    required String decision,
    String? reviewNote,
  }) async {
    _checkToken(token);
    _requireAdmin();
    void check(String status, String? at) {
      if (!['approved', 'rejected'].contains(expectedStatus) ||
          expectedReviewedAt == null ||
          status != expectedStatus ||
          at != expectedReviewedAt ||
          !['pending', 'approved', 'rejected'].contains(decision)) {
        throw RepositoryException(
          S.current.requestDecisionChanged,
          statusCode: 409,
        );
      }
    }

    String? time(String? old) => decision == 'pending'
        ? null
        : decision == expectedStatus
        ? old
        : DateTime.now().toUtc().toIso8601String();
    final note = decision == 'pending' ? null : _normalizedNote(reviewNote);
    if (type == 'advance') {
      final i = _advanceRequests.indexWhere((r) => r.id == id);
      if (i < 0) throw RepositoryException(S.current.e54);
      final r = _advanceRequests[i];
      check(r.status.name, r.reviewedAt);
      _advanceRequests[i] = AdvanceRequest(
        id: r.id,
        userId: r.userId,
        userName: r.userName,
        userLogin: r.userLogin,
        amountMinor: r.amountMinor,
        status: AdvanceRequestStatus.values.byName(decision),
        requestedAt: r.requestedAt,
        requestNote: r.requestNote,
        reviewedAt: time(r.reviewedAt),
        reviewNote: note,
        reviewedBy: decision == 'pending' ? null : _activeUser().id,
        reviewerName: decision == 'pending' ? null : _activeUser().displayName,
      );
    } else if (type == 'shift') {
      final i = _shiftRequests.indexWhere((r) => r.id == id);
      if (i < 0) throw RepositoryException(S.current.e43);
      final r = _shiftRequests[i];
      check(r.status, r.reviewedAt);
      _shiftRequests[i] = ShiftRequest(
        id: r.id,
        userId: r.userId,
        userName: r.userName,
        userInitials: r.userInitials,
        shiftTypeName: r.shiftTypeName,
        workDate: r.workDate,
        status: decision,
        requestNote: r.requestNote,
        createdAt: r.createdAt,
        reviewedAt: time(r.reviewedAt),
        reviewNote: note,
      );
    } else if (type == 'overtime') {
      final i = _overtimeRequests.indexWhere((r) => r.id == id);
      if (i < 0) throw RepositoryException(S.current.overtimeRequestReviewed);
      final r = _overtimeRequests[i];
      check(r.status, r.reviewedAt);
      if (decision != 'rejected' &&
          _overtimeRequests.any(
            (other) =>
                other.id != id &&
                other.userId == r.userId &&
                other.workDate == r.workDate &&
                other.status != 'rejected',
          )) {
        throw RepositoryException(
          S.current.overtimeRequestExists,
          statusCode: 409,
        );
      }
      var assignmentId = r.overtimeAssignmentId;
      if (decision == 'approved' && r.status != 'approved') {
        if (_overtimeAssignments.any(
          (a) =>
              a.userId == r.userId &&
              a.workDate == r.workDate &&
              a.cancelledAt == null,
        )) {
          throw RepositoryException(
            S.current.overtimeAlreadyAssigned,
            statusCode: 409,
          );
        }
        assignmentId = (await createOvertimeAssignment(
          token,
          OvertimeAssignmentInput(
            userId: r.userId,
            workDate: DateTime.parse(r.workDate),
            minutes: r.minutes,
            note: 'Overtime request $id',
          ),
        )).id;
      } else if (decision != 'approved' &&
          r.status == 'approved' &&
          assignmentId != null &&
          _overtimeAssignments.any(
            (a) => a.id == assignmentId && a.cancelledAt == null,
          )) {
        await cancelOvertimeAssignment(token, assignmentId);
      }
      _overtimeRequests[i] = OvertimeRequest(
        id: r.id,
        userId: r.userId,
        userName: r.userName,
        workDate: r.workDate,
        shiftName: r.shiftName,
        plannedStartTime: r.plannedStartTime,
        plannedEndTime: r.plannedEndTime,
        actualEndTime: r.actualEndTime,
        minutes: r.minutes,
        status: decision,
        requestedAt: r.requestedAt,
        requestNote: r.requestNote,
        reviewedAt: time(r.reviewedAt),
        reviewNote: note,
        overtimeAssignmentId: assignmentId,
      );
    } else {
      throw ArgumentError.value(type, 'type');
    }
  }

  @override
  Future<List<ShiftRotationPlan>> updateShiftInterruption(
    String token,
    ShiftRotationPlan plan, {
    required DateTime from,
    DateTime? through,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final plans = [...?_shiftRotations[plan.userId]]
      ..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    final index = plans.indexWhere((p) => p.id == plan.id);
    if (index < 0 ||
        ![
          'vacation',
          'dismissal',
          'sick_leave',
        ].contains(plans[index].stopReason)) {
      throw RepositoryException(S.current.rotationInterruptionNotFound);
    }
    final current = plans[index];
    if (current.effectiveUntil != plan.effectiveUntil ||
        current.resumeOn != plan.resumeOn) {
      throw RepositoryException(S.current.rotationInterruptionChanged);
    }
    final start = dateOnly(from);
    if (start.compareTo(current.effectiveFrom) < 0 ||
        (['vacation', 'sick_leave'].contains(current.stopReason) &&
            (through == null || dateOnly(through).compareTo(start) < 0)) ||
        (current.stopReason == 'dismissal' && through != null)) {
      throw RepositoryException(S.current.rotationPauseInvalid);
    }
    final resumeOn = through == null
        ? null
        : dateOnly(DateTime(through.year, through.month, through.day + 1));
    if (start == current.effectiveUntil && resumeOn == current.resumeOn) {
      return List.unmodifiable(plans.reversed);
    }
    final following = index + 1 < plans.length ? plans[index + 1] : null;
    Never conflict() =>
        throw RepositoryException(S.current.rotationInterruptionOverlap);
    if (resumeOn != null) {
      if (following == null ||
          following.effectiveFrom != current.resumeOn ||
          following.workplaceId != current.workplaceId) {
        conflict();
      }
      final resume = following;
      final afterResume = index + 2 < plans.length ? plans[index + 2] : null;
      if ((resume.effectiveUntil != null &&
              resumeOn.compareTo(resume.effectiveUntil!) > 0) ||
          (afterResume != null &&
              resumeOn.compareTo(afterResume.effectiveFrom) >= 0)) {
        conflict();
      }
      final source = current.steps;
      if (source.isEmpty || source.length != resume.steps.length) conflict();
      final preferred = rotationVacationNextStep(
        current,
        DateTime.parse(current.effectiveUntil!),
      );
      final candidates = [
        preferred,
        for (var i = 0; i < source.length; i++)
          if (i != preferred) i,
      ];
      final oldNext = candidates
          .where(
            (start) => List.generate(source.length, (i) => i).every(
              (i) =>
                  resume.steps[i].id == source[(start + i) % source.length].id,
            ),
          )
          .firstOrNull;
      if (oldNext == null) {
        conflict();
      }
      final next = start == current.effectiveUntil
          ? oldNext
          : rotationVacationNextStep(current, from);
      final offset = (next - oldNext + source.length) % source.length;
      plans[index + 1] = resume.withEffectiveFrom(resumeOn).withSteps([
        ...resume.steps.skip(offset),
        ...resume.steps.take(offset),
      ]);
    } else if (following != null &&
        start.compareTo(following.effectiveFrom) > 0) {
      conflict();
    }
    plans[index] = current.closeOn(
      start,
      current.stopReason!,
      resumes: resumeOn,
    );
    _shiftRotations[plan.userId] = plans.reversed.toList();
    return List.unmodifiable(_shiftRotations[plan.userId]!);
  }

  @override
  Future<List<ShiftRotationPlan>> interruptShiftRotation(
    String token,
    String userId, {
    required DateTime from,
    DateTime? through,
    required String reason,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final plans = _shiftRotations[userId] ?? <ShiftRotationPlan>[];
    final start = dateOnly(from);
    final source = plans.where((p) => p.appliesOn(start)).firstOrNull;
    if (source == null || source.steps.isEmpty) {
      throw RepositoryException(S.current.rotationNotFound);
    }
    if (reason != 'dismissal' && (through == null || through.isBefore(from))) {
      throw RepositoryException(S.current.rotationPauseInvalid);
    }
    final next = rotationVacationNextStep(source, from);
    plans.removeWhere((p) => p.effectiveFrom.compareTo(start) > 0);
    final resume = through == null
        ? null
        : dateOnly(DateTime(through.year, through.month, through.day + 1));
    for (var i = 0; i < plans.length; i++) {
      if (plans[i].appliesOn(start)) {
        plans[i] = plans[i].closeOn(start, reason, resumes: resume);
      }
    }
    if (resume != null) {
      plans.insert(
        0,
        ShiftRotationPlan(
          id: 'demo-resume-$userId-$resume',
          userId: userId,
          effectiveFrom: resume,
          typeDaysOnly: true,
          workingWeekdays: const [1, 2, 3, 4, 5, 6, 7],
          steps: [...source.steps.skip(next), ...source.steps.take(next)],
          workplaceId: source.workplaceId,
          workplaceName: source.workplaceName,
          employmentStartedOn: source.employmentStartedOn,
        ),
      );
    }
    return List.unmodifiable(plans);
  }

  @override
  Future<NotificationFeed> getNotifications(
    String token, {
    String? before,
  }) async {
    _checkToken(token);
    final all =
        _announcementNotifications[_activeUser().id] ??
        const <AppNotification>[];
    final page = all
        .where(
          (item) =>
              before == null || BigInt.parse(item.id) < BigInt.parse(before),
        )
        .take(51)
        .toList();
    return NotificationFeed(
      items: page.take(50).toList(),
      unreadCount: all.where((item) => item.unread).length,
      watermark: all.firstOrNull?.id,
      nextBefore: page.length > 50 ? page[49].id : null,
    );
  }

  @override
  Future<void> readNotification(String token, String id) async {
    _checkToken(token);
    final userId = _activeUser().id;
    _announcementNotifications[userId] = [
      for (final item
          in _announcementNotifications[userId] ?? const <AppNotification>[])
        item.id == id ? item.asRead() : item,
    ];
  }

  @override
  Future<void> readAllNotifications(String token, String throughId) async {
    _checkToken(token);
    final userId = _activeUser().id;
    _announcementNotifications[userId] = [
      for (final item
          in _announcementNotifications[userId] ?? const <AppNotification>[])
        BigInt.parse(item.id) <= BigInt.parse(throughId) ? item.asRead() : item,
    ];
  }

  @override
  Future<void> clearNotifications(String token, String throughId) async {
    _checkToken(token);
    final userId = _activeUser().id;
    _announcementNotifications[userId] = [
      for (final item
          in _announcementNotifications[userId] ?? const <AppNotification>[])
        if (BigInt.parse(item.id) > BigInt.parse(throughId)) item,
    ];
  }

  final List<AdminAnnouncement> _announcements = [];
  final Map<String, List<AppNotification>> _announcementNotifications = {};
  final Map<String, ({String payload, int count})> _announcementRequests = {};
  int _announcementNotificationId = 0;

  @override
  Future<AnnouncementPreview> previewAnnouncement(
    String token,
    AnnouncementAudience audience,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final items = <AnnouncementRecipient>[];
    for (final user in _users.where((user) => user.active)) {
      if (audience.mode == 'users' && !audience.userIds.contains(user.id)) {
        continue;
      }
      if (audience.mode == 'group') {
        if (audience.workplaceId != null &&
            user.workplaceId != audience.workplaceId) {
          continue;
        }
        if (audience.shiftTypeId != null) {
          if (!user.roles.contains('worker')) continue;
          if (!_announcementMatchesShift(
            user,
            DateTime.parse(audience.date!),
            audience.shiftTypeId!,
          )) {
            continue;
          }
        }
      }
      items.add(
        AnnouncementRecipient(
          id: user.id,
          fullName: user.displayName,
          login: user.login,
          workplaceName: user.workplaceName,
        ),
      );
    }
    items.sort((a, b) => a.fullName.compareTo(b.fullName));
    return AnnouncementPreview(
      items: items,
      recipientRevision: (items.map((item) => item.id).toList()..sort()).join(
        '|',
      ),
    );
  }

  bool _announcementMatchesShift(AppUser user, DateTime date, String shiftId) {
    final day = _buildSchedule(user, date, 1).items.single;
    if (day.absenceReason != null) return false;
    if (_directoryShiftsFor(user, date).any((shift) => shift.id == shiftId)) {
      return true;
    }
    // Explicit replacement shifts still win; an explicit day off retains the stage.
    if (day.baseShift != null || day.override?.shiftType != null) return false;
    final key = dateOnly(date);
    final plans = [...?_shiftRotations[user.id]]
      ..sort((a, b) => b.effectiveFrom.compareTo(a.effectiveFrom));
    final plan = plans
        .where((item) => item.effectiveFrom.compareTo(key) <= 0)
        .firstOrNull;
    if (plan == null || !plan.appliesOn(key)) return false;
    final start = plan.effectiveUntil != null
        ? plan.employmentStartedOn
        : user.employmentStartedOn;
    if (start == null || key.compareTo(start) < 0) return false;
    final index = rotationDayStepIndex(
      DateTime.parse(plan.effectiveFrom),
      date,
      plan.steps,
      plan.workingWeekdays,
      typeDaysOnly: plan.typeDaysOnly,
      includeDaysOff: true,
    );
    if (index == null) return false;
    final step = plan.steps[index];
    return step.id == shiftId &&
        step.active &&
        !step.isExtra &&
        (step.workplaceId == null ||
            step.workplaceId == (plan.workplaceId ?? user.workplaceId));
  }

  @override
  Future<int> sendAnnouncement(
    String token, {
    required AnnouncementAudience audience,
    required String message,
    required String requestId,
    required String recipientRevision,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final actor = _activeUser();
    final key = '${actor.id}:$requestId';
    final payload = jsonEncode({
      'audience': audience.toJson(),
      'message': message.trim(),
      'revision': recipientRevision,
    });
    final existing = _announcementRequests[key];
    if (existing != null) {
      if (existing.payload != payload) {
        throw RepositoryException(
          S.current.announcementRetryConflict,
          statusCode: 409,
        );
      }
      return existing.count;
    }
    final preview = await previewAnnouncement(token, audience);
    if (preview.items.isEmpty) {
      throw RepositoryException(S.current.announcementNoRecipients);
    }
    if (preview.recipientRevision != recipientRevision) {
      throw RepositoryException(
        S.current.announcementRecipientsChanged,
        statusCode: 409,
      );
    }
    if (message.trim().isEmpty || message.length > 2000) {
      throw RepositoryException(S.current.announcementMessageRequired);
    }
    final announcement = AdminAnnouncement(
      id: 'demo-announcement-${_announcements.length + 1}',
      message: message.trim(),
      recipientCount: preview.items.length,
      createdAt: DateTime.now(),
      senderName: actor.displayName,
    );
    _announcements.insert(0, announcement);
    for (final recipient in preview.items) {
      (_announcementNotifications[recipient.id] ??= []).insert(
        0,
        AppNotification(
          id: '${++_announcementNotificationId}',
          kind: 'admin_announcement',
          entityId: announcement.id,
          createdAt: announcement.createdAt,
          subject: actor.displayName,
          message: announcement.message,
        ),
      );
    }
    _announcementRequests[key] = (
      payload: payload,
      count: preview.items.length,
    );
    return preview.items.length;
  }

  @override
  Future<List<AdminAnnouncement>> getAnnouncements(String token) async {
    _checkToken(token);
    _requireAdmin();
    return List.unmodifiable(_announcements.take(50));
  }

  DemoRepository()
    : _users = [
        const AppUser(
          id: 'demo-admin',
          login: 'admin',
          email: 'admin@bcprofession.cz',
          firstName: 'Anna',
          lastName: 'Nováková',
          roles: ['super_admin'],
          phone: '+420 777 123 456',
          city: 'Praha',
        ),
      ];

  final List<AppUser> _users;
  final Map<String, String> _passwords = {'admin': 'Admin123!'};
  final List<RoleDefinition> _roles = const [
    RoleDefinition(
      id: 'super_admin',
      slug: 'super_admin',
      name: 'Главный администратор',
      isSystem: true,
    ),
    RoleDefinition(
      id: 'admin',
      slug: 'admin',
      name: 'Администратор',
      isSystem: true,
    ),
    RoleDefinition(
      id: 'driver',
      slug: 'driver',
      name: 'Водитель',
      isSystem: true,
    ),
    RoleDefinition(
      id: 'worker',
      slug: 'worker',
      name: 'Рабочий',
      isSystem: true,
    ),
  ].toList();
  final List<Workplace> _workplaces = const [
    Workplace(
      id: 'skoda',
      name: 'Škoda Auto',
      city: 'Mladá Boleslav',
      address: 'tř. Václava Klementa 869',
    ),
  ].toList();
  final List<TransportRoute> _routes = const [
    TransportRoute(
      id: 'r1',
      code: 'R1',
      name: 'Praha → Mladá Boleslav',
      workplaceId: 'skoda',
      workplaceName: 'Škoda Auto',
      direction: 'inbound',
      plannedDepartureTime: '05:05',
      stops: [
        RouteStop(
          id: 'r1-stop-1',
          order: 1,
          name: 'Praha · Florenc',
          address: 'Křižíkova 6',
          plannedOffsetMinutes: 0,
          arrivalTime: '05:05',
        ),
        RouteStop(
          id: 'r1-stop-2',
          order: 2,
          name: 'Černý Most · sektor 4',
          address: 'Chlumecká',
          plannedOffsetMinutes: 13,
          arrivalTime: '05:18',
        ),
        RouteStop(
          id: 'r1-stop-3',
          order: 3,
          name: 'Škoda Auto · brána 6',
          address: 'tř. Václava Klementa 869',
          city: 'Mladá Boleslav',
          plannedOffsetMinutes: 55,
          arrivalTime: '06:00',
        ),
      ],
    ),
  ].toList();
  final List<ShiftType> _shiftTypes = const [
    ShiftType(
      id: 'morning',
      code: 'morning',
      name: 'Утренняя смена',
      startTime: '06:00',
      durationMinutes: 480,
    ),
    ShiftType(
      id: 'day',
      code: 'day',
      name: 'Дневная смена',
      startTime: '14:00',
      durationMinutes: 480,
    ),
    ShiftType(
      id: 'night',
      code: 'night',
      name: 'Ночная смена',
      startTime: '22:00',
      durationMinutes: 480,
    ),
    ShiftType(
      id: 'extra',
      code: 'extra',
      name: 'Дополнительная смена',
      startTime: '06:00',
      durationMinutes: 480,
      isExtra: true,
    ),
  ].toList();
  final List<ShiftRequest> _shiftRequests = [];
  final List<AdvanceRequest> _advanceRequests = [];
  final Map<String, List<ShiftRotationPlan>> _shiftRotations = {};
  final Map<String, ShiftScheduleOverride> _shiftOverrides = {};
  final Map<String, List<WorkLog>> _workLogs = {};
  final Map<String, Uint8List> _avatars = {};
  final Map<String, bool> _locationSharing = {};
  final Map<String, DriverLocation> _driverLocations = {};
  final List<Vehicle> _vehicles = [
    const Vehicle(
      id: 'demo-bus-1',
      registrationPlate: '1AB 2345',
      displayName: 'Autobus R1',
      kind: 'bus',
      capacity: 50,
      isActive: true,
    ),
  ];
  final List<DriverAssignment> _driverAssignments = [];
  final List<UserRouteStopAssignment> _userRouteStops = [];
  final List<OvertimeAssignment> _overtimeAssignments = [];
  final List<OvertimeRequest> _overtimeRequests = [];
  String? _activeLogin;

  void _checkToken(String token) {
    if (token != 'demo-token') {
      throw RepositoryException(S.current.e5, statusCode: 401);
    }
  }

  @override
  Future<Session> login(String login, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final normalized = login.trim().toLowerCase();
    final user = _users.where((item) => item.login == normalized).firstOrNull;
    if (user == null || !user.active || _passwords[normalized] != password) {
      throw RepositoryException(S.current.e6, statusCode: 401);
    }
    _activeLogin = normalized;
    return Session(token: 'demo-token', user: _sessionUser(user));
  }

  @override
  Future<AppUser> getCurrentUser(String token) async {
    _checkToken(token);
    return _sessionUser(_activeUser());
  }

  @override
  Stream<void> watchOperationalUpdates(String token) {
    _checkToken(token);
    // The demo has no remote connection to lose. Completing immediately would
    // cause the controller to reconnect every three seconds while idle.
    return Stream<void>.multi((_) {});
  }

  @override
  Future<void> logout(String token) async {
    _activeLogin = null;
  }

  @override
  Future<AppUser> updateMyPreferences(
    String token, {
    required String locale,
    required String theme,
  }) async {
    _checkToken(token);
    final user = _activeUser();
    final normalizedLocale = locale.trim().toLowerCase();
    if (!const {'ru', 'cs', 'uk', 'en'}.contains(normalizedLocale)) {
      throw RepositoryException(S.current.e7);
    }
    if (!const {'system', 'light', 'dark'}.contains(theme)) {
      throw RepositoryException(S.current.e8);
    }
    final updated = AppUser(
      id: user.id,
      login: user.login,
      email: user.email,
      firstName: user.firstName,
      lastName: user.lastName,
      roles: user.roles,
      phone: user.phone,
      city: user.city,
      address: user.address,
      isHome: user.isHome,
      homeMonthlyFeeMinor: user.homeMonthlyFeeMinor,
      avatarUrl: user.avatarUrl,
      workplaceId: user.workplaceId,
      workplaceName: user.workplaceName,
      routeId: user.routeId,
      routeName: user.routeName,
      employmentStartedOn: user.employmentStartedOn,
      locale: normalizedLocale,
      theme: theme,
      fixedMonthlySalaryMinor: user.fixedMonthlySalaryMinor,
      hourlyRateMinor: user.hourlyRateMinor,
      agencyHourlyRateMinor: user.agencyHourlyRateMinor,
      temporaryPassword: user.temporaryPassword,
      active: user.active,
    );
    final index = _users.indexWhere((item) => item.id == user.id);
    _users[index] = updated;
    return _sessionUser(updated);
  }

  @override
  Future<DirectoryFeed> getDirectory(
    String token, {
    String? query,
    String? role,
    String? workplaceId,
    String? routeId,
    bool sameWorkplace = false,
    bool sameShift = false,
    bool passengerOnMyRoute = false,
  }) async {
    _checkToken(token);
    final viewer = _activeUser();
    if (!viewer.roles.any(
      const {'super_admin', 'admin', 'driver', 'worker'}.contains,
    )) {
      throw RepositoryException(S.current.e9);
    }
    final now = DateTime.now();
    final date = dateOnly(now);
    final shiftsByUser = <String, List<DirectoryShift>>{
      for (final user in _users.where((item) => item.active))
        user.id: _directoryShiftsFor(user, now),
    };
    final viewerShifts = shiftsByUser[viewer.id] ?? const [];
    final viewerShiftIds = viewerShifts.map((shift) => shift.id).toSet();
    final viewerRouteIds = _driverAssignments
        .where(
          (trip) =>
              trip.driverUserId == viewer.id &&
              trip.serviceDate == date &&
              trip.status != DriverAssignmentStatus.cancelled,
        )
        .map((trip) => trip.routeId)
        .toSet();
    final passengerIds = {
      for (final assignment in _userRouteStops)
        if (assignment.isActive &&
            viewerRouteIds.contains(assignment.routeId) &&
            _routeStopAssignmentContains(assignment, date))
          assignment.userId,
    };
    final normalizedRole = role?.trim().toLowerCase();
    final normalizedQuery = query?.trim().toLowerCase() ?? '';
    final items = <DirectoryPerson>[];
    for (final user in _users.where((item) => item.active)) {
      if (!_visibleDemoAccount(user)) continue;
      final roles = [
        for (final slug in user.roles)
          _roles
                  .where((item) => item.slug == slug)
                  .map(
                    (item) => DirectoryRole(
                      id: item.id,
                      code: item.slug,
                      name: item.name,
                    ),
                  )
                  .firstOrNull ??
              DirectoryRole(id: slug, code: slug, name: slug),
      ];
      final shifts = shiftsByUser[user.id] ?? const [];
      final sharesShift = shifts.any(
        (shift) => viewerShiftIds.contains(shift.id),
      );
      final sharesWorkplace =
          viewer.workplaceId != null && user.workplaceId == viewer.workplaceId;
      final passenger =
          viewer.roles.contains('driver') &&
          user.id != viewer.id &&
          passengerIds.contains(user.id);
      final stopAssignment = passenger
          ? _userRouteStops
                .where(
                  (assignment) =>
                      assignment.userId == user.id &&
                      viewerRouteIds.contains(assignment.routeId) &&
                      assignment.isActive &&
                      _routeStopAssignmentContains(assignment, date),
                )
                .firstOrNull
          : null;
      final stop = stopAssignment == null
          ? null
          : _routes
                .where((route) => route.id == stopAssignment.routeId)
                .expand((route) => route.directions)
                .expand((direction) => direction.stops)
                .where((item) => item.id == stopAssignment.routeStopId)
                .firstOrNull;
      final person = DirectoryPerson(
        id: user.id,
        fullName: user.displayName,
        phone: user.phone,
        email: user.email,
        avatarUrl: user.avatarUrl,
        roles: roles,
        workplaceId: user.workplaceId,
        workplaceCode: _workplaces
            .where((item) => item.id == user.workplaceId)
            .firstOrNull
            ?.id,
        workplaceName: user.workplaceName,
        routeId: null,
        routeCode: null,
        routeName: null,
        address: viewer.roles.contains('driver') ? user.address : null,
        city: viewer.roles.contains('driver') ? user.city : null,
        boardingStop: stop == null
            ? null
            : DirectoryBoardingStop(
                name: stop.name,
                address: stop.address,
                city: stop.city,
              ),
        shiftsToday: shifts,
        isSelf: user.id == viewer.id,
        sameWorkplace: sharesWorkplace,
        sameShift: sharesShift,
        passengerOnMyRoute: passenger,
      );
      if (normalizedRole?.isNotEmpty == true &&
          !person.roleCodes.contains(normalizedRole)) {
        continue;
      }
      if (workplaceId?.isNotEmpty == true && user.workplaceId != workplaceId) {
        continue;
      }
      if (routeId?.isNotEmpty == true &&
          !_driverAssignments.any(
            (trip) =>
                trip.driverUserId == user.id &&
                trip.serviceDate == date &&
                trip.status != DriverAssignmentStatus.cancelled &&
                trip.routeId == routeId,
          )) {
        continue;
      }
      if (sameWorkplace && !sharesWorkplace) continue;
      if (sameShift && !sharesShift) continue;
      if (passengerOnMyRoute && !passenger) continue;
      if (normalizedQuery.isNotEmpty &&
          !_directoryPersonMatches(person, normalizedQuery)) {
        continue;
      }
      items.add(person);
    }
    items.sort((first, second) => first.fullName.compareTo(second.fullName));
    return DirectoryFeed(
      generatedAt: now.toUtc().toIso8601String(),
      date: date,
      items: List.unmodifiable(items),
    );
  }

  @override
  Future<List<AppUser>> getUsers(String token) async {
    _checkToken(token);
    _requireAdmin();
    return List.unmodifiable(_users.where(_visibleDemoAccount));
  }

  @override
  Future<AppUser> createUser(String token, CreateUserInput input) async {
    _checkToken(token);
    _authorizeDemoAccount(null, input.resolvedRoleSlugs);
    final login = input.login.trim().toLowerCase();
    if (_users.any((user) => user.login == login)) {
      throw RepositoryException(S.current.e10);
    }
    final workplaceId = input.hasDriverRole ? null : input.workplaceId;
    final workplace = _workplaces
        .where((item) => item.id == workplaceId)
        .firstOrNull;
    final user = AppUser(
      id: 'demo-${_users.length + 1}',
      login: login,
      email: input.email?.trim().isEmpty == true
          ? null
          : input.email?.trim().toLowerCase(),
      firstName: input.firstName,
      lastName: input.lastName,
      roles: input.resolvedRoleSlugs,
      phone: input.phone,
      city: input.city,
      address: input.address,
      isHome: input.isHome,
      homeMonthlyFeeMinor: input.isHome ? input.homeMonthlyFeeMinor : 0,
      workplaceId: workplaceId,
      workplaceName: workplace?.name,
      routeId: null,
      routeName: null,
      employmentStartedOn: input.employmentStartedOn,
      hourlyRateMinor: input.hasDriverRole ? 0 : input.hourlyRateMinor,
      agencyHourlyRateMinor: input.hasDriverRole
          ? 0
          : input.agencyHourlyRateMinor,
      fixedMonthlySalaryMinor: input.hasDriverRole
          ? input.fixedMonthlySalaryMinor
          : 0,
      temporaryPassword: input.password,
    );
    _users.add(user);
    _passwords[login] = input.password;
    return user;
  }

  @override
  Future<AppUser> updateUser(
    String token,
    String id,
    UpdateUserInput input,
  ) async {
    _checkToken(token);
    final index = _users.indexWhere((user) => user.id == id);
    if (index == -1) {
      throw RepositoryException(S.current.e11);
    }
    final workplaceId = input.hasDriverRole ? null : input.workplaceId;
    final workplace = _workplaces
        .where((item) => item.id == workplaceId)
        .firstOrNull;
    final previous = _users[index];
    _authorizeDemoAccount(previous, input.resolvedRoleSlugs);
    if (previous.active &&
        previous.isSuperAdmin &&
        (!input.active || !input.resolvedRoleSlugs.contains('super_admin'))) {
      _ensureAnotherDemoChief(previous.id);
    }
    final login = input.login.trim().toLowerCase();
    if (_users.any((user) => user.id != id && user.login == login)) {
      throw RepositoryException(S.current.e10);
    }
    final updated = AppUser(
      id: previous.id,
      login: login,
      email: input.email?.trim().isEmpty == true
          ? null
          : input.email?.trim().toLowerCase(),
      firstName: input.firstName,
      lastName: input.lastName,
      roles: input.resolvedRoleSlugs,
      phone: input.phone,
      city: input.city,
      address: input.address,
      isHome: input.isHome,
      homeMonthlyFeeMinor: input.isHome ? input.homeMonthlyFeeMinor : 0,
      avatarUrl: previous.avatarUrl,
      workplaceId: workplaceId,
      workplaceName: workplace?.name,
      routeId: null,
      routeName: null,
      employmentStartedOn: input.employmentStartedOn,
      locale: previous.locale,
      theme: previous.theme,
      hourlyRateMinor: input.hasDriverRole ? 0 : input.hourlyRateMinor,
      agencyHourlyRateMinor: input.hasDriverRole
          ? 0
          : input.agencyHourlyRateMinor,
      fixedMonthlySalaryMinor: input.hasDriverRole
          ? input.fixedMonthlySalaryMinor
          : 0,
      temporaryPassword: input.password ?? previous.temporaryPassword,
      active: input.active,
    );
    final previousPassword = _passwords.remove(previous.login);
    _passwords[login] = input.password ?? previousPassword ?? '';
    if (previous.workplaceId != updated.workplaceId) {
      final boundary =
          previous.employmentStartedOn != updated.employmentStartedOn &&
              updated.employmentStartedOn != null
          ? updated.employmentStartedOn!
          : dateOnly(DateTime.now());
      final plans = _shiftRotations[previous.id] ?? <ShiftRotationPlan>[];
      for (var i = 0; i < plans.length; i++) {
        if (plans[i].effectiveUntil == null ||
            plans[i].effectiveUntil!.compareTo(boundary) > 0) {
          final end = plans[i].effectiveFrom.compareTo(boundary) > 0
              ? plans[i].effectiveFrom
              : boundary;
          plans[i] = plans[i].closeOn(end, 'workplace_change');
        }
      }
    }
    _users[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteUser(String token, String id) async {
    _checkToken(token);
    final user = _users.where((item) => item.id == id).firstOrNull;
    _authorizeDemoAccount(user, const []);
    if (user?.active == true && user!.isSuperAdmin) _ensureAnotherDemoChief(id);
    if (user != null) _passwords.remove(user.login);
    final sickIds = _sickLeaves
        .where((r) => r.userId == id)
        .map((r) => r.id)
        .toSet();
    _sickLeaves.removeWhere((r) => r.userId == id);
    _sickPhotos.removeWhere((key, _) => sickIds.contains(key));
    _noShows.removeWhere((key) => key.startsWith('$id:'));
    _announcementNotifications.remove(id);
    _users.removeWhere((user) => user.id == id);
  }

  @override
  Future<Uint8List> exportUsersXlsx(String token) async {
    _checkToken(token);
    _requireAdmin();
    return Uint8List.fromList(const [0x50, 0x4B, 0x03, 0x04]);
  }

  @override
  Future<UserImportSummary> importUsersXlsx(
    String token,
    Uint8List bytes,
  ) async {
    _checkToken(token);
    _requireAdmin();
    if (bytes.isEmpty || bytes.length > maxFileBytes) {
      throw RepositoryException(S.current.e2);
    }
    return const UserImportSummary(total: 0, created: 0, updated: 0);
  }

  @override
  Future<List<RoleDefinition>> getRoles(String token) async {
    _checkToken(token);
    return List.unmodifiable(_roles);
  }

  @override
  Future<RoleDefinition> createRole(String token, String name) async {
    _checkToken(token);
    final slug = name.trim().toLowerCase().replaceAll(
      RegExp(r'[^a-zа-яё0-9]+', unicode: true),
      '-',
    );
    final role = RoleDefinition(
      id: 'demo-role-${_roles.length}',
      slug: slug,
      name: name,
    );
    _roles.add(role);
    return role;
  }

  @override
  Future<void> deleteRole(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    final role = _roles.where((item) => item.id == id).firstOrNull;
    if (role == null) throw RepositoryException(S.current.e13);
    if (role.isSystem) {
      throw RepositoryException(S.current.e14);
    }
    if (_users.any((user) => user.roles.contains(role.slug))) {
      throw RepositoryException(S.current.e15);
    }
    _roles.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<Workplace>> getWorkplaces(String token) async {
    _checkToken(token);
    return List.unmodifiable(_workplaces);
  }

  @override
  Future<Workplace> createWorkplace(
    String token, {
    required String name,
    String? city,
    String? address,
  }) async {
    _checkToken(token);
    final workplace = Workplace(
      id: 'demo-work-${_workplaces.length}',
      name: name,
      city: city,
      address: address,
    );
    _workplaces.add(workplace);
    return workplace;
  }

  @override
  Future<Workplace> updateWorkplace(
    String token,
    String id, {
    required String name,
    required String city,
    required String address,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final index = _workplaces.indexWhere((item) => item.id == id);
    if (index < 0) throw RepositoryException(S.current.e17);
    final updated = Workplace(id: id, name: name, city: city, address: address);
    _workplaces[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteWorkplace(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    if (_users.any((user) => user.workplaceId == id) ||
        _routes.any((route) => route.workplaceId == id) ||
        _shiftTypes.any((type) => type.workplaceId == id)) {
      throw RepositoryException(S.current.e16);
    }
    final removed = _workplaces.where((item) => item.id == id).isNotEmpty;
    _workplaces.removeWhere((item) => item.id == id);
    if (!removed) throw RepositoryException(S.current.e17);
  }

  @override
  Future<List<TransportRoute>> getRoutes(String token) async {
    _checkToken(token);
    final user = _activeUser();
    if (user.isAdmin) {
      return List.unmodifiable(
        _routes.where((route) => !_archivedRouteIds.contains(route.id)),
      );
    }
    if (user.roles.contains('driver')) {
      final today = dateOnly(DateTime.now());
      final assignedRouteIds = _driverAssignments
          .where(
            (trip) =>
                trip.driverUserId == user.id &&
                trip.serviceDate == today &&
                trip.status != DriverAssignmentStatus.cancelled,
          )
          .map((trip) => trip.routeId)
          .toSet();
      return _routes
          .where(
            (route) =>
                assignedRouteIds.contains(route.id) &&
                route.active &&
                !_archivedRouteIds.contains(route.id),
          )
          .toList(growable: false);
    }
    return _routes
        .where(
          (route) =>
              route.active &&
              !_archivedRouteIds.contains(route.id) &&
              user.workplaceId != null &&
              route.workplaceId == user.workplaceId,
        )
        .toList(growable: false);
  }

  @override
  Future<TransportRoute> createRoute(
    String token,
    TransportRouteInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    if (_routes.any((route) => route.code == input.code.trim().toLowerCase())) {
      throw RepositoryException(S.current.e18);
    }
    final route = _routeFromInput('demo-route-${_routes.length + 1}', input);
    _routes.add(route);
    return route;
  }

  @override
  Future<TransportRoute> updateRoute(
    String token,
    String id,
    TransportRouteInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final index = _routes.indexWhere(
      (route) => route.id == id && !_archivedRouteIds.contains(id),
    );
    if (index < 0) throw RepositoryException(S.current.e19);
    if (_routes.any(
      (route) =>
          route.id != id && route.code == input.code.trim().toLowerCase(),
    )) {
      throw RepositoryException(S.current.e18);
    }
    final route = _routeFromInput(id, input);
    _routes[index] = route;
    return route;
  }

  final Set<String> _archivedRouteIds = {};

  @override
  Future<void> deleteRoute(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    if (!_routes.any(
      (route) => route.id == id && !_archivedRouteIds.contains(id),
    )) {
      throw RepositoryException(S.current.e19);
    }
    final today = dateOnly(DateTime.now());
    if (_driverAssignments.any(
      (trip) =>
          trip.routeId == id &&
          trip.serviceDate.compareTo(today) >= 0 &&
          (trip.status == DriverAssignmentStatus.scheduled ||
              trip.status == DriverAssignmentStatus.inProgress),
    )) {
      throw RepositoryException(S.current.adminRouteDeleteBlocked);
    }
    _archivedRouteIds.add(id);
    final archivedStopIds = _routes
        .firstWhere((route) => route.id == id)
        .allStops
        .map((stop) => stop.id)
        .toSet();
    for (var index = 0; index < _userRouteStops.length; index++) {
      final assignment = _userRouteStops[index];
      if (assignment.isActive &&
          archivedStopIds.contains(assignment.routeStopId)) {
        _userRouteStops[index] = _copyRouteStopAssignment(
          assignment,
          isActive: false,
        );
      }
    }
  }

  @override
  Future<List<UserRouteStopAssignment>> getUserRouteStops(
    String token,
    String userId,
  ) async {
    _checkToken(token);
    _requireAdmin();
    return List.unmodifiable(
      _userRouteStops
          .where((assignment) => assignment.userId == userId)
          .toList()
        ..sort((left, right) => right.validFrom.compareTo(left.validFrom)),
    );
  }

  @override
  Future<UserRouteStopAssignment> setUserRouteStop(
    String token,
    String userId, {
    required String routeStopId,
    String? validFrom,
    String? validUntil,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final user = _users
        .where((item) => item.id == userId && item.active)
        .firstOrNull;
    if (user == null) {
      throw RepositoryException(S.current.e20);
    }
    if (!user.roles.contains('worker') || user.workplaceId == null) {
      throw RepositoryException(S.current.e21);
    }
    final route = _routes
        .where((item) => item.stops.any((stop) => stop.id == routeStopId))
        .firstOrNull;
    final stop = route?.stops
        .where((item) => item.id == routeStopId)
        .firstOrNull;
    if (route == null ||
        stop == null ||
        !route.active ||
        route.workplaceId != user.workplaceId) {
      throw RepositoryException(S.current.e22);
    }
    final normalizedFrom = validFrom?.trim().isNotEmpty == true
        ? validFrom!.trim()
        : _dateOnly(DateTime.now());
    final normalizedUntil = validUntil?.trim().isNotEmpty == true
        ? validUntil!.trim()
        : null;
    if (normalizedUntil != null &&
        normalizedUntil.compareTo(normalizedFrom) < 0) {
      throw RepositoryException(S.current.e23);
    }
    if (!_isDemoDate(normalizedFrom) ||
        (normalizedUntil != null && !_isDemoDate(normalizedUntil))) {
      throw RepositoryException(S.current.e24);
    }
    final existingIndex = _userRouteStops.indexWhere(
      (assignment) =>
          assignment.userId == user.id &&
          assignment.routeStopId == stop.id &&
          assignment.validFrom == normalizedFrom,
    );
    final next = _RouteStopInterval(
      validFrom: normalizedFrom,
      validUntil: normalizedUntil,
    );
    for (var index = 0; index < _userRouteStops.length; index++) {
      final previous = _userRouteStops[index];
      if (previous.userId != user.id ||
          !previous.isActive ||
          index == existingIndex ||
          !_routeStopIntervalsOverlap(previous, next)) {
        continue;
      }
      _userRouteStops[index] = previous.validFrom.compareTo(normalizedFrom) < 0
          ? _copyRouteStopAssignment(
              previous,
              validUntil: _dateOnly(
                DateTime.parse(
                  normalizedFrom,
                ).subtract(const Duration(days: 1)),
              ),
            )
          : _copyRouteStopAssignment(previous, isActive: false);
    }

    final assignment = UserRouteStopAssignment(
      id: existingIndex < 0
          ? 'demo-route-stop-${_userRouteStops.length + 1}'
          : _userRouteStops[existingIndex].id,
      userId: user.id,
      routeStopId: stop.id,
      routeId: route.id,
      validFrom: normalizedFrom,
      validUntil: normalizedUntil,
      routeCode: route.code,
      routeName: route.name,
      stopName: stop.name,
      stopAddress: stop.address,
      stopCity: stop.city,
      stopOrder: stop.order,
      plannedOffsetMinutes: stop.plannedOffsetMinutes,
      arrivalTime: stop.arrivalTime,
    );
    if (existingIndex < 0) {
      _userRouteStops.add(assignment);
    } else {
      _userRouteStops[existingIndex] = assignment;
    }
    return assignment;
  }

  @override
  Future<void> deleteUserRouteStop(
    String token,
    String userId,
    String assignmentId,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final index = _userRouteStops.indexWhere(
      (assignment) =>
          assignment.id == assignmentId && assignment.userId == userId,
    );
    if (index < 0) {
      throw RepositoryException(S.current.e25);
    }
    _userRouteStops[index] = _copyRouteStopAssignment(
      _userRouteStops[index],
      isActive: false,
    );
  }

  @override
  Future<UserRouteStopAssignment?> getMyRouteStop(String token) async {
    _checkToken(token);
    final user = _activeUser();
    if (!user.roles.contains('worker')) return null;
    final today = _dateOnly(DateTime.now());
    final items =
        _userRouteStops
            .where(
              (assignment) =>
                  assignment.userId == user.id &&
                  assignment.isActive &&
                  assignment.validFrom.compareTo(today) <= 0 &&
                  (assignment.validUntil == null ||
                      assignment.validUntil!.compareTo(today) >= 0),
            )
            .toList()
          ..sort((left, right) => right.validFrom.compareTo(left.validFrom));
    return items.firstOrNull;
  }

  @override
  Future<List<TransportPassenger>> getTransportPassengers(
    String token,
    String assignmentId,
  ) async {
    _checkToken(token);
    final user = _activeUser();
    final assignment = _driverAssignments
        .where((a) => a.id == assignmentId)
        .firstOrNull;
    if (assignment == null ||
        (!user.isAdmin && assignment.driverUserId != user.id)) {
      throw RepositoryException(S.current.e26);
    }
    if (assignment.shiftTypeId == null ||
        assignment.shiftWorkDate == null ||
        assignment.status == DriverAssignmentStatus.cancelled) {
      return [];
    }
    return _previewTransportPassengers(
      routeId: assignment.routeId,
      workplaceId: assignment.workplaceId,
      workplaceName: assignment.workplaceName,
      shiftTypeId: assignment.shiftTypeId!,
      shiftWorkDate: assignment.shiftWorkDate!,
      transportDirection: assignment.transportDirection,
    );
  }

  @override
  Future<List<TransportPassenger>> previewTransportPassengers(
    String token, {
    required String routeId,
    required String shiftTypeId,
    required String shiftWorkDate,
    required String transportDirection,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final route = _routes.where((r) => r.id == routeId).firstOrNull;
    if (route == null) throw RepositoryException(S.current.e26);
    return _previewTransportPassengers(
      routeId: routeId,
      workplaceId: route.workplaceId,
      workplaceName: route.workplaceName ?? '',
      shiftTypeId: shiftTypeId,
      shiftWorkDate: shiftWorkDate,
      transportDirection: transportDirection,
    );
  }

  List<TransportPassenger> _previewTransportPassengers({
    required String routeId,
    required String? workplaceId,
    required String workplaceName,
    required String shiftTypeId,
    required String shiftWorkDate,
    required String transportDirection,
  }) {
    final date = DateTime.parse(shiftWorkDate);
    final result = <TransportPassenger>[];
    for (final worker in _users.where(
      (u) =>
          u.active &&
          u.roles.contains('worker') &&
          u.workplaceId == workplaceId,
    )) {
      final day = _buildSchedule(worker, date, 1).items.single;
      ShiftType? shift = day.baseShift?.id == shiftTypeId
          ? day.baseShift
          : null;
      for (final extra in day.approvedExtras) {
        final type = _shiftTypes
            .where((t) => t.id == shiftTypeId && t.name == extra.shiftTypeName)
            .firstOrNull;
        shift ??= type;
      }
      if (shift == null) continue;
      final minutes = parseClockMinutes(shift.startTime) ?? 0;
      final start = DateTime(
        date.year,
        date.month,
        date.day,
        minutes ~/ 60,
        minutes % 60,
      );
      final required = transportDirection == 'outbound'
          ? start.add(Duration(minutes: shift.durationMinutes))
          : start;
      final stopAssignment = _userRouteStops
          .where(
            (assignment) =>
                assignment.userId == worker.id &&
                assignment.routeId == routeId &&
                assignment.isActive &&
                _routeStopAssignmentContains(assignment, shiftWorkDate),
          )
          .firstOrNull;
      result.add(
        TransportPassenger(
          userId: worker.id,
          fullName: worker.displayName,
          phone: worker.phone,
          address: worker.address,
          city: worker.city,
          stopName: stopAssignment?.stopName,
          stopId: stopAssignment?.routeStopId,
          workplaceName: workplaceName,
          transportDate: dateOnly(required),
          requiredAt:
              '${required.hour.toString().padLeft(2, '0')}:${required.minute.toString().padLeft(2, '0')}',
        ),
      );
    }
    return result;
  }

  @override
  Future<List<Vehicle>> getVehicles(String token) async {
    _checkToken(token);
    final user = _activeUser();
    return List.unmodifiable(
      user.isAdmin
          ? _vehicles
          : _vehicles.where((vehicle) => vehicle.isActive).toList(),
    );
  }

  @override
  Future<Vehicle> createVehicle(String token, VehicleInput input) async {
    _checkToken(token);
    _requireAdmin();
    final plate = input.registrationPlate?.trim().toUpperCase() ?? '';
    if (plate.isNotEmpty &&
        _vehicles.any((vehicle) => vehicle.registrationPlate == plate)) {
      throw RepositoryException(S.current.e27);
    }
    final vehicle = Vehicle(
      id: 'demo-vehicle-${_vehicles.length + 1}',
      registrationPlate: plate,
      displayName: input.displayName.trim(),
      kind: input.kind.trim(),
      capacity: input.capacity,
      isActive: input.isActive,
    );
    _vehicles.add(vehicle);
    return vehicle;
  }

  @override
  Future<Vehicle> updateVehicle(
    String token,
    String id,
    VehicleInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final index = _vehicles.indexWhere((vehicle) => vehicle.id == id);
    if (index < 0) throw RepositoryException(S.current.e28);
    final plate =
        input.registrationPlate?.trim().toUpperCase() ??
        _vehicles[index].registrationPlate;
    if (plate.isNotEmpty &&
        _vehicles.any(
          (vehicle) => vehicle.id != id && vehicle.registrationPlate == plate,
        )) {
      throw RepositoryException(S.current.e27);
    }
    if (!input.isActive &&
        _driverAssignments.any(
          (assignment) =>
              assignment.vehicleId == id &&
              (assignment.status == DriverAssignmentStatus.scheduled ||
                  assignment.status == DriverAssignmentStatus.inProgress),
        )) {
      throw RepositoryException(S.current.e29);
    }
    final vehicle = Vehicle(
      id: id,
      registrationPlate: plate,
      displayName: input.displayName.trim(),
      kind: input.kind.trim(),
      capacity: input.capacity,
      isActive: input.isActive,
    );
    _vehicles[index] = vehicle;
    return vehicle;
  }

  @override
  Future<Vehicle> deactivateVehicle(String token, String id) async {
    final current = _vehicles.where((vehicle) => vehicle.id == id).firstOrNull;
    if (current == null) throw RepositoryException(S.current.e28);
    return updateVehicle(
      token,
      id,
      VehicleInput(
        registrationPlate: current.registrationPlate,
        displayName: current.displayName,
        kind: current.kind,
        capacity: current.capacity,
        isActive: false,
      ),
    );
  }

  @override
  Future<bool> deleteVehicle(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    if (!_vehicles.any((vehicle) => vehicle.id == id)) {
      throw RepositoryException(S.current.e28);
    }
    final today = dateOnly(DateTime.now());
    final trips = _driverAssignments.where((trip) => trip.vehicleId == id);
    if (trips.any(
      (trip) =>
          trip.status == DriverAssignmentStatus.inProgress ||
          (trip.status == DriverAssignmentStatus.scheduled &&
              trip.serviceDate.compareTo(today) >= 0),
    )) {
      throw RepositoryException(S.current.errorVehicleHasTrips, statusCode: 409);
    }
    // Trips keep their own vehicle label, so the demo only hides the vehicle.
    _vehicles.removeWhere((vehicle) => vehicle.id == id);
    return trips.isNotEmpty;
  }

  @override
  Future<DriverAssignmentSchedule> getDriverAssignments(
    String token, {
    required DateTime from,
    required DateTime to,
    String? driverUserId,
    String? routeId,
    String? vehicleId,
    DriverAssignmentStatus? status,
  }) async {
    _checkToken(token);
    final user = _activeUser();
    final first = _dateOnly(from);
    final last = _dateOnly(to);
    final items =
        _driverAssignments.where((assignment) {
          if (assignment.serviceDate.compareTo(first) < 0 ||
              assignment.serviceDate.compareTo(last) > 0) {
            return false;
          }
          if (driverUserId != null && assignment.driverUserId != driverUserId) {
            return false;
          }
          if (routeId != null && assignment.routeId != routeId) {
            return false;
          }
          if (vehicleId != null && assignment.vehicleId != vehicleId) {
            return false;
          }
          if (status != null && assignment.status != status) {
            return false;
          }
          if (user.isAdmin) return true;
          if (user.roles.contains('driver')) {
            return assignment.driverUserId == user.id;
          }
          return assignment.workplaceId == user.workplaceId;
        }).toList()..sort(
          (left, right) => left.departureAt.compareTo(right.departureAt),
        );
    return DriverAssignmentSchedule(from: first, to: last, items: items);
  }

  @override
  Future<DriverAssignment> createDriverAssignment(
    String token,
    DriverAssignmentInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    if (input.status != DriverAssignmentStatus.scheduled) {
      throw RepositoryException(S.current.e30);
    }
    final start = DateTime.parse(input.serviceDate);
    final end =
        DateTime.tryParse(input.repeatUntil ?? input.serviceDate) ?? start;
    final days = input.repeatWeekdays ?? [start.weekday];
    final shiftOffset = input.shiftWorkDate == null
        ? 0
        : DateTime.parse(input.shiftWorkDate!).difference(start).inDays;
    final pending = <DriverAssignment>[];
    for (
      var day = start;
      !day.isAfter(end);
      day = day.add(const Duration(days: 1))
    ) {
      if (!days.contains(day.weekday)) continue;
      final dated = DriverAssignmentInput(
        routeId: input.routeId,
        shiftTypeId: input.shiftTypeId,
        shiftWorkDate: input.shiftWorkDate == null
            ? null
            : dateOnly(day.add(Duration(days: shiftOffset))),
        transportDirection: input.transportDirection,
        driverUserId: input.driverUserId,
        vehicleId: input.vehicleId,
        serviceDate: dateOnly(day),
        departureAt: DateTime(
          day.year,
          day.month,
          day.day,
          input.departureAt.hour,
          input.departureAt.minute,
        ),
        stopArrivalOffsets: input.stopArrivalOffsets,
      );
      _validateDemoAssignment(dated);
      final assignment = _assignmentFromInput(
        'demo-assignment-${_driverAssignments.length + pending.length + 1}',
        dated,
      );
      pending.add(assignment);
    }
    if (pending.isEmpty) throw RepositoryException(S.current.e30);
    _driverAssignments.addAll(pending);
    return pending.first;
  }

  @override
  Future<DriverAssignment> updateDriverAssignment(
    String token,
    String id,
    DriverAssignmentInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final index = _driverAssignments.indexWhere((item) => item.id == id);
    if (index < 0) throw RepositoryException(S.current.e31);
    final current = _driverAssignments[index];
    if (current.status == DriverAssignmentStatus.completed) {
      throw RepositoryException(S.current.e32);
    }
    _validateDemoAssignment(input, exceptId: id);
    final assignment = _assignmentFromInput(id, input);
    _driverAssignments[index] = assignment;
    return assignment;
  }

  @override
  Future<DriverAssignment> cancelDriverAssignment(
    String token,
    String id,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final index = _driverAssignments.indexWhere((item) => item.id == id);
    if (index < 0) throw RepositoryException(S.current.e31);
    final current = _driverAssignments[index];
    if (current.status == DriverAssignmentStatus.completed) {
      _driverAssignments.removeAt(index);
      return current;
    }
    final cancelled = DriverAssignment(
      id: current.id,
      routeId: current.routeId,
      shiftTypeId: current.shiftTypeId,
      shiftWorkDate: current.shiftWorkDate,
      shiftTypeName: current.shiftTypeName,
      transportDirection: current.transportDirection,
      routeCode: current.routeCode,
      routeName: current.routeName,
      workplaceId: current.workplaceId,
      workplaceName: current.workplaceName,
      driverUserId: current.driverUserId,
      driverName: current.driverName,
      driverPhone: current.driverPhone,
      driverAvatarUrl: current.driverAvatarUrl,
      vehicleId: current.vehicleId,
      vehicleRegistrationPlate: current.vehicleRegistrationPlate,
      vehicleDisplayName: current.vehicleDisplayName,
      vehicleKind: current.vehicleKind,
      vehicleCapacity: current.vehicleCapacity,
      serviceDate: current.serviceDate,
      departureAt: current.departureAt,
      status: DriverAssignmentStatus.cancelled,
      stopArrivalOffsets: current.stopArrivalOffsets,
      startedAt: current.startedAt,
      endedAt: current.endedAt,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _driverAssignments[index] = cancelled;
    return cancelled;
  }

  @override
  Future<DriverAssignment> archiveDriverAssignment(
    String token,
    String id,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final index = _driverAssignments.indexWhere((item) => item.id == id);
    if (index < 0) throw RepositoryException(S.current.e31);
    final assignment = _driverAssignments[index];
    if (assignment.status == DriverAssignmentStatus.inProgress) {
      // throw RepositoryException(S.current.activeTripCannotBeArchived);
      throw RepositoryException('');
    }
    _driverAssignments.removeAt(index);
    return assignment;
  }

  Future<DriverAssignment> _demoProgressDriverTrip(
    String token,
    String id,
    DriverAssignmentStatus next,
  ) async {
    _checkToken(token);
    final index = _driverAssignments.indexWhere((item) => item.id == id);
    if (index < 0 ||
        _driverAssignments[index].driverUserId != _activeUser().id) {
      throw RepositoryException(S.current.e31);
    }
    final trip = _driverAssignments[index];
    if (trip.status == next) return trip;
    if (next == DriverAssignmentStatus.inProgress) {
      final workdayOpen = (_workLogs[_activeUser().login] ?? const <WorkLog>[])
          .any((log) => log.isOpen);
      if (!workdayOpen) throw RepositoryException(S.current.e49);
      if (trip.status != DriverAssignmentStatus.scheduled ||
          trip.serviceDate != dateOnly(DateTime.now())) {
        throw RepositoryException(S.current.driverTripNotReady);
      }
      if (trip.departureDateTime?.isAfter(DateTime.now()) == true) {
        throw RepositoryException(S.current.driverTripTooEarly);
      }
      final previous = _driverAssignments.any(
        (other) =>
            other.id != trip.id &&
            other.driverUserId == trip.driverUserId &&
            other.serviceDate == trip.serviceDate &&
            other.status != DriverAssignmentStatus.completed &&
            other.status != DriverAssignmentStatus.cancelled &&
            (other.departureAt.compareTo(trip.departureAt) < 0 ||
                other.status == DriverAssignmentStatus.inProgress),
      );
      if (previous) throw RepositoryException(S.current.driverPreviousTrip);
    } else if (trip.status != DriverAssignmentStatus.inProgress) {
      throw RepositoryException(S.current.driverTripNotStarted);
    }
    final updated = trip.withProgress(next);
    _driverAssignments[index] = updated;
    return updated;
  }

  @override
  Future<DriverAssignment> startDriverTrip(String token, String id) =>
      _demoProgressDriverTrip(token, id, DriverAssignmentStatus.inProgress);

  @override
  Future<DriverAssignment> completeDriverTrip(String token, String id) =>
      _demoProgressDriverTrip(token, id, DriverAssignmentStatus.completed);

  @override
  Future<List<ShiftType>> getShiftTypes(String token) async {
    _checkToken(token);
    final user = _users.where((item) => item.login == _activeLogin).firstOrNull;
    if (user?.isAdmin == true) {
      return List.unmodifiable(_shiftTypes);
    }
    if (user?.workplaceId == null) return const [];
    return _shiftTypes
        .where(
          (type) =>
              type.active &&
              (type.workplaceId == null ||
                  type.workplaceId == user?.workplaceId),
        )
        .toList(growable: false);
  }

  @override
  Future<ShiftType> createShiftType(String token, ShiftTypeInput input) async {
    _checkToken(token);
    _requireAdmin();
    final code = input.code.trim().toLowerCase();
    if (_shiftTypes.any((type) => type.code == code)) {
      throw RepositoryException(S.current.e34);
    }
    final type = _shiftTypeFromInput(
      'demo-shift-${_shiftTypes.length + 1}',
      input,
    );
    _shiftTypes.add(type);
    return type;
  }

  @override
  Future<ShiftType> updateShiftType(
    String token,
    String id,
    ShiftTypeInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final index = _shiftTypes.indexWhere((type) => type.id == id);
    if (index < 0) throw RepositoryException(S.current.e35);
    final code = input.code.trim().toLowerCase();
    if (_shiftTypes.any((type) => type.id != id && type.code == code)) {
      throw RepositoryException(S.current.e34);
    }
    final updated = _shiftTypeFromInput(id, input);
    _shiftTypes[index] = updated;
    for (final plans in _shiftRotations.values) {
      for (var planIndex = 0; planIndex < plans.length; planIndex++) {
        final plan = plans[planIndex];
        if (plan.effectiveUntil != null &&
            plan.effectiveUntil!.compareTo(dateOnly(DateTime.now())) <= 0) {
          continue;
        }
        plans[planIndex] = plan.withSteps([
          for (final step in plan.steps)
            if (step.id == id) updated else step,
        ]);
      }
    }
    for (final entry in _shiftOverrides.entries.toList()) {
      final override = entry.value;
      if (override.shiftType?.id == id) {
        _shiftOverrides[entry.key] = ShiftScheduleOverride(
          id: override.id,
          isDayOff: false,
          shiftType: updated,
        );
      }
    }
    return updated;
  }

  @override
  Future<void> deleteShiftType(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    final previousLength = _shiftTypes.length;
    _shiftTypes.removeWhere((type) => type.id == id);
    if (_shiftTypes.length == previousLength) {
      throw RepositoryException(S.current.e35);
    }
    for (final plans in _shiftRotations.values) {
      for (var index = plans.length - 1; index >= 0; index--) {
        final plan = plans[index];
        if (plan.effectiveUntil != null) continue;
        final remaining = plan.steps
            .where((type) => type.id != id)
            .toList(growable: false);
        if (remaining.isEmpty) {
          plans.removeAt(index);
        } else if (remaining.length != plan.steps.length) {
          plans[index] = plan.withSteps(remaining);
        }
      }
    }
    _shiftOverrides.removeWhere((_, override) => override.shiftType?.id == id);
  }

  @override
  Future<List<ShiftRotationPlan>> getShiftRotations(
    String token,
    String userId,
  ) async {
    _checkToken(token);
    _requireAdmin();
    _requireRotationUser(userId);
    return List.unmodifiable(_shiftRotations[userId] ?? const []);
  }

  @override
  Future<ShiftRotationPlan> saveShiftRotation(
    String token,
    String userId, {
    required DateTime effectiveFrom,
    required List<String> shiftTypeIds,
    required List<int> workingWeekdays,
    bool typeDaysOnly = false,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final user = _requireRotationUser(userId);
    final startDate = DateTime(
      effectiveFrom.year,
      effectiveFrom.month,
      effectiveFrom.day,
    );
    if (shiftTypeIds.isEmpty ||
        workingWeekdays.isEmpty ||
        workingWeekdays.any((day) => day < 1 || day > 7)) {
      throw RepositoryException(S.current.e36);
    }
    final steps = <ShiftType>[];
    for (final id in shiftTypeIds) {
      final type = _shiftTypes.where((item) => item.id == id).firstOrNull;
      if (type == null ||
          !type.active ||
          type.isExtra ||
          (type.workplaceId != null && type.workplaceId != user.workplaceId)) {
        throw RepositoryException(S.current.e37);
      }
      steps.add(type);
    }
    final plans = _shiftRotations.putIfAbsent(userId, () => []);
    final key = dateOnly(startDate);
    plans.removeWhere((plan) => plan.effectiveFrom.compareTo(key) > 0);
    for (var i = 0; i < plans.length; i++) {
      if (plans[i].effectiveFrom.compareTo(key) < 0 &&
          plans[i].appliesOn(key)) {
        plans[i] = plans[i].closeOn(key, 'replacement');
      }
    }
    final existing = plans.indexWhere((plan) => plan.effectiveFrom == key);
    final plan = ShiftRotationPlan(
      id: existing < 0
          ? 'demo-rotation-${plans.length + 1}'
          : plans[existing].id,
      userId: userId,
      effectiveFrom: key,
      typeDaysOnly: typeDaysOnly,
      workplaceId: user.workplaceId,
      workplaceName: user.workplaceName,
      employmentStartedOn: user.employmentStartedOn,
      workingWeekdays: typeDaysOnly
          ? const [1, 2, 3, 4, 5, 6, 7]
          : List.unmodifiable({...workingWeekdays}.toList()..sort()),
      steps: List.unmodifiable(steps),
    );
    if (existing < 0) {
      plans.add(plan);
    } else {
      plans[existing] = plan;
    }
    plans.sort(
      (first, second) => second.effectiveFrom.compareTo(first.effectiveFrom),
    );
    return plan;
  }

  @override
  Future<ShiftSchedule> getShiftSchedule(
    String token, {
    required DateTime from,
    required int days,
    String? userId,
  }) async {
    _checkToken(token);
    final active = _activeUser();
    final targetId = userId ?? active.id;
    if (targetId != active.id && !active.isAdmin) {
      throw RepositoryException(S.current.e38);
    }
    final user = _users.where((item) => item.id == targetId).firstOrNull;
    if (user == null) throw RepositoryException(S.current.e11);
    return _buildSchedule(user, from, days.clamp(1, 62));
  }

  @override
  Future<ShiftScheduleOverride> setShiftOverride(
    String token, {
    required String userId,
    required DateTime workDate,
    String? shiftTypeId,
    String? startTime,
    String? endTime,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final user = _requireRotationUser(userId);
    ShiftType? shiftType;
    if (shiftTypeId != null) {
      shiftType = _shiftTypes
          .where((type) => type.id == shiftTypeId)
          .firstOrNull;
      if (shiftType == null ||
          !shiftType.active ||
          shiftType.isExtra ||
          !shiftType.workingWeekdays.contains(workDate.weekday) ||
          (shiftType.workplaceId != null &&
              shiftType.workplaceId != user.workplaceId)) {
        throw RepositoryException(S.current.e37);
      }
      if ((startTime == null) != (endTime == null)) {
        throw RepositoryException(S.current.e39);
      }
      if (startTime != null && endTime != null) {
        final rawStartMinutes = parseClockMinutes(startTime);
        final rawEndMinutes = parseClockMinutes(endTime);
        if (rawStartMinutes == null || rawEndMinutes == null) {
          throw RepositoryException(S.current.e40);
        }
        final normalizedStart = normalizeClockText(startTime);
        final normalizedEnd = normalizeClockText(endTime);
        final difference = rawEndMinutes - rawStartMinutes;
        final duration = difference > 0 ? difference : difference + 24 * 60;
        shiftType = ShiftType(
          id: shiftType.id,
          code: shiftType.code,
          name: shiftType.name,
          startTime: normalizedStart,
          endTime: normalizedEnd,
          durationMinutes: duration,
          breakMinutes: shiftType.breakMinutes,
          agencyHourlyRateMinor: shiftType.agencyHourlyRateMinor,
          agencyHourlyBonusMinor: shiftType.agencyHourlyBonusMinor,
          workingWeekdays: shiftType.workingWeekdays,
          useWeekdayPriority: shiftType.useWeekdayPriority,
          workplaceId: shiftType.workplaceId,
          workplaceName: shiftType.workplaceName,
          isExtra: shiftType.isExtra,
          active: shiftType.active,
        );
      }
    }
    final key = '$userId:${dateOnly(workDate)}';
    final current = _shiftOverrides[key];
    final override = ShiftScheduleOverride(
      id: current?.id ?? 'demo-shift-override-${_shiftOverrides.length + 1}',
      isDayOff: shiftType == null,
      shiftType: shiftType,
    );
    _shiftOverrides[key] = override;
    return override;
  }

  @override
  Future<void> deleteShiftOverride(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    final key = _shiftOverrides.entries
        .where((entry) => entry.value.id == id)
        .firstOrNull
        ?.key;
    if (key == null) {
      throw RepositoryException(S.current.e41);
    }
    _shiftOverrides.remove(key);
  }

  @override
  Future<List<ShiftRequest>> getShiftRequests(String token) async {
    _checkToken(token);
    final user = _users.where((item) => item.login == _activeLogin).firstOrNull;
    if (user?.isAdmin == true) {
      return List.unmodifiable(_shiftRequests);
    }
    return _shiftRequests
        .where(
          (item) => item.userId != null
              ? item.userId == user?.id
              : item.userName == user?.displayName,
        )
        .toList(growable: false);
  }

  @override
  Future<ShiftRequest> requestExtraShift(
    String token, {
    required String shiftTypeId,
    required DateTime workDate,
    String? requestNote,
  }) async {
    _checkToken(token);
    final user = _users.where((item) => item.login == _activeLogin).firstOrNull;
    final type = _shiftTypes
        .where((item) => item.id == shiftTypeId)
        .firstOrNull;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final requestedDate = DateTime(workDate.year, workDate.month, workDate.day);
    if (user == null ||
        !user.roles.contains('worker') ||
        user.workplaceId == null ||
        type == null ||
        !type.isExtra ||
        !type.workingWeekdays.contains(requestedDate.weekday) ||
        requestedDate.isBefore(today)) {
      throw RepositoryException(S.current.e42);
    }
    final request = ShiftRequest(
      id: 'demo-request-${_shiftRequests.length + 1}',
      userId: user.id,
      createdAt: DateTime.now().toUtc().toIso8601String(),
      userName: user.displayName,
      userInitials: user.initials,
      shiftTypeName: type.name,
      workDate: _dateOnly(workDate),
      status: 'pending',
      requestNote: requestNote?.trim().isEmpty == true
          ? null
          : requestNote?.trim(),
    );
    _shiftRequests.add(request);
    return request;
  }

  @override
  Future<ShiftRequest> reviewShiftRequest(
    String token,
    String id, {
    required bool approved,
    String? reviewNote,
  }) async {
    _checkToken(token);
    final reviewer = _users
        .where((item) => item.login == _activeLogin)
        .firstOrNull;
    if (reviewer?.isAdmin != true) {
      throw RepositoryException(S.current.e38);
    }
    final index = _shiftRequests.indexWhere((item) => item.id == id);
    if (index < 0) throw RepositoryException(S.current.e43);
    final current = _shiftRequests[index];
    if (current.status != 'pending') {
      throw RepositoryException(S.current.e43);
    }
    final updated = ShiftRequest(
      id: current.id,
      userId: current.userId,
      createdAt: current.createdAt,
      reviewedAt: DateTime.now().toUtc().toIso8601String(),
      reviewNote: _normalizedNote(reviewNote),
      userName: current.userName,
      userInitials: current.userInitials,
      shiftTypeName: current.shiftTypeName,
      workDate: current.workDate,
      status: approved ? 'approved' : 'rejected',
      requestNote: current.requestNote,
    );
    _shiftRequests[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteShiftRequest(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    final index = _shiftRequests.indexWhere((item) => item.id == id);
    if (index < 0) {
      throw RepositoryException(S.current.e44);
    }
    _shiftRequests.removeAt(index);
  }

  @override
  Future<List<AdvanceRequest>> getAdvanceRequests(String token) async {
    _checkToken(token);
    final user = _activeUser();
    final items = user.isAdmin
        ? _advanceRequests
        : _advanceRequests.where((item) => item.userId == user.id).toList();
    return List.unmodifiable(items);
  }

  @override
  Future<AdvanceRequest> createAdvanceRequest(
    String token, {
    required int amountMinor,
    String? requestNote,
  }) async {
    _checkToken(token);
    final user = _activeUser();
    if (user.isAdmin ||
        !user.roles.any(const {'worker', 'driver'}.contains) ||
        amountMinor < 1 ||
        amountMinor > 100000000) {
      throw RepositoryException(S.current.e38);
    }
    final request = AdvanceRequest(
      id: 'demo-advance-${_advanceRequests.length + 1}',
      userId: user.id,
      userName: user.displayName,
      userLogin: user.login,
      amountMinor: amountMinor,
      status: AdvanceRequestStatus.pending,
      requestedAt: DateTime.now().toUtc().toIso8601String(),
      requestNote: _normalizedNote(requestNote),
    );
    _advanceRequests.insert(0, request);
    return request;
  }

  @override
  Future<AdvanceRequest> reviewAdvanceRequest(
    String token,
    String id, {
    required bool approved,
    String? reviewNote,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final index = _advanceRequests.indexWhere((item) => item.id == id);
    if (index < 0) throw RepositoryException(S.current.e54);
    final current = _advanceRequests[index];
    if (current.status != AdvanceRequestStatus.pending) {
      throw RepositoryException(S.current.e54);
    }
    final reviewer = _activeUser();
    final updated = AdvanceRequest(
      id: current.id,
      userId: current.userId,
      userName: current.userName,
      userLogin: current.userLogin,
      amountMinor: current.amountMinor,
      status: approved
          ? AdvanceRequestStatus.approved
          : AdvanceRequestStatus.rejected,
      requestedAt: current.requestedAt,
      requestNote: current.requestNote,
      reviewedAt: DateTime.now().toUtc().toIso8601String(),
      reviewedBy: reviewer.id,
      reviewerName: reviewer.displayName,
      reviewNote: _normalizedNote(reviewNote),
    );
    _advanceRequests[index] = updated;
    return updated;
  }

  AppUser _activeDriver() {
    final user = _activeUserOrNull();
    if (user?.roles.contains('driver') != true) {
      throw RepositoryException(S.current.e45);
    }
    return user!;
  }

  DriverAssignment? _currentDriverTrip(String driverId) {
    final trips =
        _driverAssignments
            .where(
              (trip) =>
                  trip.driverUserId == driverId &&
                  trip.serviceDate == dateOnly(DateTime.now()) &&
                  (trip.status == DriverAssignmentStatus.scheduled ||
                      trip.status == DriverAssignmentStatus.inProgress),
            )
            .toList()
          ..sort((a, b) => a.departureAt.compareTo(b.departureAt));
    return trips
            .where((trip) => trip.status == DriverAssignmentStatus.inProgress)
            .firstOrNull ??
        trips
            .where((trip) => trip.status == DriverAssignmentStatus.scheduled)
            .firstOrNull;
  }

  @override
  Future<List<OvertimeRequest>> getOvertimeRequests(String token) async {
    _checkToken(token);
    final user = _activeUser();
    return _overtimeRequests
        .where((r) => user.isAdmin || r.userId == user.id)
        .toList();
  }

  @override
  Future<OvertimeRequest> createOvertimeRequest(
    String token, {
    required String workDate,
    required String actualEndTime,
    String? requestNote,
  }) async {
    _checkToken(token);
    final user = _activeUser();
    if (!user.roles.contains('worker') || user.isAdmin) {
      throw RepositoryException(S.current.overtimeWorkerOnly);
    }
    if (_overtimeRequests.any(
      (r) =>
          r.userId == user.id &&
          r.workDate == workDate &&
          r.status != 'rejected',
    )) {
      throw RepositoryException(
        S.current.overtimeRequestExists,
        statusCode: 409,
      );
    }
    final date = DateTime.parse(workDate);
    final schedule = await getShiftSchedule(token, from: date, days: 1);
    final shift = schedule.items.firstOrNull?.baseShift;
    if (shift == null) throw RepositoryException(S.current.overtimeNoShift);
    final normalizedTime = normalizeClockText(actualEndTime);
    final parts = normalizedTime.split(':').map(int.parse).toList();
    final endParts = shift.plannedEndClock.split(':').map(int.parse).toList();
    final extra =
        (parts[0] * 60 + parts[1] - endParts[0] * 60 - endParts[1] + 1440) %
        1440;
    final startParts = shift.startTime.split(':').map(int.parse).toList();
    final actualEnd = date.add(
      Duration(
        minutes:
            startParts[0] * 60 + startParts[1] + shift.durationMinutes + extra,
      ),
    );
    if (extra < 1 || extra > 720 || actualEnd.isAfter(DateTime.now())) {
      throw RepositoryException(S.current.overtimeInvalidTime);
    }
    final request = OvertimeRequest(
      id: 'demo-overtime-request-${_overtimeRequests.length + 1}',
      userId: user.id,
      userName: user.displayName,
      workDate: workDate,
      shiftName: shift.name,
      plannedStartTime: shift.startTime,
      plannedEndTime: shift.plannedEndClock,
      actualEndTime: normalizedTime,
      minutes: extra,
      status: 'pending',
      requestedAt: DateTime.now().toUtc().toIso8601String(),
      requestNote: _normalizedNote(requestNote),
    );
    _overtimeRequests.add(request);
    return request;
  }

  @override
  Future<OvertimeRequest> reviewOvertimeRequest(
    String token,
    String id, {
    required bool approved,
    String? reviewNote,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final index = _overtimeRequests.indexWhere((r) => r.id == id);
    if (index < 0 || _overtimeRequests[index].status != 'pending') {
      throw RepositoryException(
        S.current.overtimeRequestReviewed,
        statusCode: 409,
      );
    }
    final r = _overtimeRequests[index];
    if (approved &&
        _overtimeAssignments.any(
          (a) =>
              a.userId == r.userId &&
              a.workDate == r.workDate &&
              a.cancelledAt == null,
        )) {
      throw RepositoryException(
        S.current.overtimeAlreadyAssigned,
        statusCode: 409,
      );
    }
    final assignment = approved
        ? await createOvertimeAssignment(
            token,
            OvertimeAssignmentInput(
              userId: r.userId,
              workDate: DateTime.parse(r.workDate),
              minutes: r.minutes,
              note: 'Overtime request ${r.id}',
            ),
          )
        : null;
    final updated = OvertimeRequest(
      id: r.id,
      userId: r.userId,
      userName: r.userName,
      workDate: r.workDate,
      shiftName: r.shiftName,
      plannedStartTime: r.plannedStartTime,
      plannedEndTime: r.plannedEndTime,
      actualEndTime: r.actualEndTime,
      minutes: r.minutes,
      status: approved ? 'approved' : 'rejected',
      requestedAt: r.requestedAt,
      requestNote: r.requestNote,
      reviewedAt: DateTime.now().toUtc().toIso8601String(),
      reviewNote: _normalizedNote(reviewNote),
      overtimeAssignmentId: assignment?.id,
    );
    _overtimeRequests[index] = updated;
    return updated;
  }

  @override
  Future<WorkdaySnapshot> getWorkday(String token) async {
    _checkToken(token);
    final user = _activeDriver();
    final items = List<WorkLog>.unmodifiable(_workLogs[user.login] ?? const []);
    return WorkdaySnapshot(
      current: items.where((item) => item.isOpen).firstOrNull,
      items: items,
    );
  }

  @override
  Future<WorkLog> startWorkday(String token) async {
    _checkToken(token);
    final user = _activeDriver();
    final items = _workLogs.putIfAbsent(user.login, () => []);
    final open = items.where((item) => item.isOpen).firstOrNull;
    _locationSharing[user.id] = true;
    if (open != null) return open;
    final log = WorkLog(
      id: 'demo-workday-${items.length + 1}',
      clockedInAt: DateTime.now().toUtc().toIso8601String(),
      status: 'open',
      hourlyRateMinor: 0,
    );
    items.insert(0, log);
    return log;
  }

  @override
  Future<WorkLog> finishWorkday(String token) async {
    _checkToken(token);
    final user = _activeDriver();
    final items = _workLogs[user.login] ?? [];
    final index = items.indexWhere((item) => item.isOpen);
    if (index < 0) throw RepositoryException(S.current.e47);
    final open = items[index];
    final finishedAt = DateTime.now().toUtc();
    final completed = WorkLog(
      id: open.id,
      clockedInAt: open.clockedInAt,
      clockedOutAt: finishedAt.toIso8601String(),
      workedMinutes: 0,
      hourlyRateMinor: 0,
      grossIncomeMinor: 0,
      status: 'submitted',
    );
    items[index] = completed;
    _locationSharing[user.id] = false;
    return completed;
  }

  @override
  Future<DriverTrackingFeed> getDriverLocations(
    String token, {
    String? driverId,
  }) async {
    _checkToken(token);
    final viewer = _activeUser();
    if (!viewer.isAdmin && !viewer.roles.contains('worker')) {
      throw RepositoryException(S.current.e48);
    }
    final now = DateTime.now().toUtc();
    final items = _driverLocations.values
        .where(
          (location) =>
              _locationSharing[location.driverId] == true &&
              _users.any(
                (user) =>
                    user.id == location.driverId &&
                    user.active &&
                    user.roles.contains('driver') &&
                    (_workLogs[user.login] ?? const <WorkLog>[]).any(
                      (log) =>
                          log.isOpen &&
                          !DateTime.parse(
                            location.capturedAt,
                          ).isBefore(DateTime.parse(log.clockedInAt)),
                    ),
              ) &&
              (driverId == null || location.driverId == driverId) &&
              now.difference(DateTime.parse(location.capturedAt)).inSeconds <=
                  300,
        )
        .toList(growable: false);
    return DriverTrackingFeed(
      generatedAt: now.toIso8601String(),
      freshnessSeconds: 300,
      items: items,
    );
  }

  @override
  Future<DriverTrackingState> getMyDriverTracking(String token) async {
    _checkToken(token);
    final user = _activeDriver();
    final workdayOpen = (_workLogs[user.login] ?? const <WorkLog>[]).any(
      (item) => item.isOpen,
    );
    return DriverTrackingState(
      sharingEnabled: workdayOpen && _locationSharing[user.id] == true,
      workdayOpen: workdayOpen,
      location: _driverLocations[user.id],
    );
  }

  @override
  Future<bool> setDriverLocationSharing(String token, bool enabled) async {
    _checkToken(token);
    final user = _activeDriver();
    final workdayOpen = (_workLogs[user.login] ?? const <WorkLog>[]).any(
      (item) => item.isOpen,
    );
    if (enabled && !workdayOpen) {
      throw RepositoryException(S.current.e49);
    }
    _locationSharing[user.id] = enabled;
    return enabled;
  }

  @override
  Future<DriverLocation> publishDriverLocation(
    String token,
    DriverLocationInput input,
  ) async {
    _checkToken(token);
    final user = _activeDriver();
    final trip = _currentDriverTrip(user.id);
    final workdayOpen = (_workLogs[user.login] ?? const <WorkLog>[]).any(
      (item) => item.isOpen,
    );
    if (!workdayOpen) throw RepositoryException(S.current.e49);
    if (_locationSharing[user.id] != true) {
      throw RepositoryException(S.current.e50);
    }
    final route = _routes.where((item) => item.id == trip?.routeId).firstOrNull;
    final receivedAt = DateTime.now().toUtc().toIso8601String();
    final location = DriverLocation(
      driverId: user.id,
      driverName: user.displayName,
      avatarUrl: user.avatarUrl,
      routeId: route?.id,
      routeCode: route?.code,
      routeName: route?.name,
      latitude: input.latitude,
      longitude: input.longitude,
      accuracyMeters: input.accuracyMeters,
      headingDegrees: input.headingDegrees,
      speedKph: input.speedKph,
      capturedAt: input.capturedAt.toUtc().toIso8601String(),
      receivedAt: receivedAt,
    );
    _driverLocations[user.id] = location;
    return location;
  }

  @override
  Future<List<OvertimeAssignment>> getOvertimeAssignments(
    String token, {
    required DateTime from,
    required DateTime to,
    String? userId,
    bool includeCancelled = false,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final start = _dateOnly(from);
    final end = _dateOnly(to);
    if (start.compareTo(end) > 0) {
      throw RepositoryException(S.current.e51);
    }
    final items =
        _overtimeAssignments
            .where(
              (item) =>
                  item.workDate.compareTo(start) >= 0 &&
                  item.workDate.compareTo(end) <= 0 &&
                  (userId == null || item.userId == userId) &&
                  (includeCancelled || !item.isCancelled),
            )
            .toList(growable: false)
          ..sort((left, right) {
            final byDate = right.workDate.compareTo(left.workDate);
            return byDate != 0
                ? byDate
                : right.createdAt.compareTo(left.createdAt);
          });
    return List.unmodifiable(items);
  }

  @override
  Future<OvertimeAssignment> createOvertimeAssignment(
    String token,
    OvertimeAssignmentInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final worker = _users.where((item) => item.id == input.userId).firstOrNull;
    if (worker == null ||
        !worker.active ||
        !worker.roles.any(const {'worker', 'driver'}.contains)) {
      throw RepositoryException(S.current.e52);
    }
    if (input.minutes < 1 || input.minutes > 720) {
      throw RepositoryException(S.current.e53);
    }
    final now = DateTime.now().toUtc().toIso8601String();
    final workerIncome = input.minutes * worker.hourlyRateMinor ~/ 60;
    final agencyRate = worker.agencyHourlyRateMinor ?? 0;
    final assignment = OvertimeAssignment(
      id: 'demo-overtime-${_overtimeAssignments.length + 1}',
      userId: worker.id,
      userName: worker.displayName,
      workDate: _dateOnly(input.workDate),
      paymentMonth: input.paymentMonth,
      minutes: input.minutes,
      workerHourlyRateMinor: worker.hourlyRateMinor,
      workerIncomeMinor: workerIncome,
      agencyHourlyRateMinor: agencyRate,
      agencyIncomeMinor: input.minutes * agencyRate ~/ 60,
      note: _normalizedNote(input.note),
      createdAt: now,
      updatedAt: now,
    );
    _overtimeAssignments.add(assignment);
    return assignment;
  }

  @override
  Future<void> setSalaryPaymentDate(
    String token,
    String salaryMonth,
    String? paymentOn, {
    String? workplaceId,
  }) async {
    _checkToken(token);
    _requireAdmin();
    if (workplaceId != null &&
        !_workplaces.any((workplace) => workplace.id == workplaceId)) {
      throw RepositoryException(S.current.m95);
    }
    final dates = workplaceId == null
        ? _salaryPaymentDates
        : _workplaceSalaryPaymentDates.putIfAbsent(workplaceId, () => {});
    if (paymentOn == null) {
      dates.remove(salaryMonth);
    } else {
      dates[salaryMonth] = paymentOn;
    }
  }

  final Map<String, String> _salaryPaymentDates = {};
  final Map<String, Map<String, String>> _workplaceSalaryPaymentDates = {};

  List<SalaryPaymentDate> _paymentDatesFor(
    String from,
    String to,
    String? userId,
  ) {
    final dates = [
      for (final entry in _salaryPaymentDates.entries)
        SalaryPaymentDate(salaryMonth: entry.key, paymentOn: entry.value),
      for (final workplace in _workplaces)
        for (final entry
            in (_workplaceSalaryPaymentDates[workplace.id] ??
                    <String, String>{})
                .entries)
          SalaryPaymentDate(
            salaryMonth: entry.key,
            paymentOn: entry.value,
            workplaceId: workplace.id,
            workplaceName: workplace.name,
          ),
    ];
    bool inRange(SalaryPaymentDate date) =>
        (date.salaryMonth.compareTo(from.substring(0, 7)) >= 0 &&
            date.salaryMonth.compareTo(to.substring(0, 7)) <= 0) ||
        (date.paymentOn.compareTo(from) >= 0 &&
            date.paymentOn.compareTo(to) <= 0);
    if (userId == null) return dates.where(inRange).toList();
    final user = _users.where((user) => user.id == userId).firstOrNull;
    if (user == null) return [];
    final resolved = <SalaryPaymentDate>[];
    final plans = _shiftRotations[userId] ?? const <ShiftRotationPlan>[];
    for (final month in dates.map((date) => date.salaryMonth).toSet()) {
      final start = '$month-01';
      final parsed = DateTime.parse(start);
      final end = dateOnly(DateTime(parsed.year, parsed.month + 1));
      final jobs = plans
          .where(
            (plan) =>
                plan.effectiveFrom.compareTo(end) < 0 &&
                (plan.effectiveUntil == null ||
                    (plan.effectiveUntil!.compareTo(start) > 0 &&
                        plan.effectiveUntil!.compareTo(plan.effectiveFrom) >
                            0)),
          )
          .map((plan) => plan.workplaceId)
          .whereType<String>()
          .toSet();
      final employmentStart = user.employmentStartedOn;
      if (employmentStart != null &&
          employmentStart.compareTo(end) < 0 &&
          !plans.any(
            (plan) =>
                plan.effectiveFrom.compareTo(end) < 0 &&
                (plan.effectiveUntil == null ||
                    plan.effectiveUntil!.compareTo(employmentStart) > 0),
          )) {
        if (user.workplaceId != null) jobs.add(user.workplaceId!);
      }
      final schedule = _buildSchedule(
        user,
        parsed,
        calendarDayDifference(parsed, DateTime.parse(end)),
      );
      for (final day in schedule.items) {
        if (day.baseShift?.workplaceId case final String job) {
          jobs.add(job);
        }
        for (final extra in day.approvedExtras) {
          final type = _shiftTypes
              .where((type) => type.name == extra.shiftTypeName)
              .firstOrNull;
          if (type?.workplaceId case final String job) {
            jobs.add(job);
          }
        }
      }
      final defaults = dates
          .where(
            (date) => date.salaryMonth == month && date.workplaceId == null,
          )
          .firstOrNull;
      if (jobs.isEmpty && defaults != null) {
        resolved.add(defaults);
      }
      for (final id in jobs) {
        final date =
            dates
                .where(
                  (date) => date.salaryMonth == month && date.workplaceId == id,
                )
                .firstOrNull ??
            defaults;
        if (date != null) {
          resolved.add(
            SalaryPaymentDate(
              salaryMonth: month,
              paymentOn: date.paymentOn,
              workplaceId: id,
              workplaceName: _workplaces
                  .where((job) => job.id == id)
                  .firstOrNull
                  ?.name,
            ),
          );
        }
      }
    }
    return resolved.where(inRange).toList();
  }

  @override
  Future<OvertimeAssignment> updateOvertimeAssignment(
    String token,
    String id,
    OvertimeAssignmentUpdate input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final index = _overtimeAssignments.indexWhere((item) => item.id == id);
    if (index < 0) throw RepositoryException(S.current.e54);
    final current = _overtimeAssignments[index];
    if (current.isCancelled) {
      throw RepositoryException(S.current.e55);
    }
    final minutes = input.minutes ?? current.minutes;
    if (minutes < 1 || minutes > 720) {
      throw RepositoryException(S.current.e53);
    }
    final updated = OvertimeAssignment(
      id: current.id,
      userId: current.userId,
      userName: current.userName,
      paymentMonth:
          input.paymentMonth ??
          (current.effectivePaymentMonth == current.workDate.substring(0, 7)
              ? null
              : current.paymentMonth),
      workDate: input.workDate == null
          ? current.workDate
          : _dateOnly(input.workDate!),
      minutes: minutes,
      workerHourlyRateMinor: current.workerHourlyRateMinor,
      workerIncomeMinor: minutes * current.workerHourlyRateMinor ~/ 60,
      agencyHourlyRateMinor: current.agencyHourlyRateMinor,
      agencyIncomeMinor: minutes * current.agencyHourlyRateMinor ~/ 60,
      note: input.clearNote
          ? null
          : (_normalizedNote(input.note) ?? current.note),
      cancelledAt: current.cancelledAt,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _overtimeAssignments[index] = updated;
    return updated;
  }

  @override
  Future<OvertimeAssignment> cancelOvertimeAssignment(
    String token,
    String id,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final index = _overtimeAssignments.indexWhere((item) => item.id == id);
    if (index < 0) throw RepositoryException(S.current.e54);
    final current = _overtimeAssignments[index];
    if (current.isCancelled) return current;
    final updated = OvertimeAssignment(
      id: current.id,
      userId: current.userId,
      userName: current.userName,
      workDate: current.workDate,
      minutes: current.minutes,
      paymentMonth: current.paymentMonth,
      workerHourlyRateMinor: current.workerHourlyRateMinor,
      workerIncomeMinor: current.workerIncomeMinor,
      agencyHourlyRateMinor: current.agencyHourlyRateMinor,
      agencyIncomeMinor: current.agencyIncomeMinor,
      note: current.note,
      cancelledAt: DateTime.now().toUtc().toIso8601String(),
      createdAt: current.createdAt,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _overtimeAssignments[index] = updated;
    return updated;
  }

  @override
  Future<PayrollReport> getPayrollReport(
    String token, {
    required DateTime from,
    required DateTime to,
    String? userId,
  }) async {
    _checkToken(token);
    _requireAdmin();
    return _buildPayrollReport(
      from: from,
      to: to,
      userId: userId,
      includeAgency: true,
    );
  }

  @override
  Future<PayrollReport> getMyPayrollReport(
    String token, {
    required DateTime from,
    required DateTime to,
  }) async {
    _checkToken(token);
    final user = _activeUser();
    if (!user.roles.contains('worker')) {
      throw RepositoryException(S.current.e56);
    }
    return _buildPayrollReport(
      from: from,
      to: to,
      userId: user.id,
      includeAgency: false,
    );
  }

  PayrollReport _buildPayrollReport({
    required DateTime from,
    required DateTime to,
    required bool includeAgency,
    String? userId,
  }) {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    final periodDays = calendarDayDifference(start, end);
    if (periodDays < 0 || periodDays > 366) {
      throw RepositoryException(S.current.e57);
    }
    final days = periodDays + 1;
    final startDate = dateOnly(start);
    final endDate = dateOnly(end);
    final rows = <PayrollRow>[];
    for (final user in _users.where(
      (item) =>
          (item.roles.contains('worker') || item.roles.contains('driver')) &&
          (userId == null || item.id == userId),
    )) {
      final schedule = _buildSchedule(user, start, days);
      final isDriver = user.roles.contains('driver');
      final regularEntries = <({String date, ShiftType shift})>[
        if (!isDriver)
          for (final day in schedule.items)
            if (day.baseShift case final shift?) (date: day.date, shift: shift),
      ];
      final extraEntries = <({String date, ShiftType shift})>[
        if (!isDriver)
          for (final day in schedule.items)
            for (final request in day.approvedExtras)
              if (_shiftTypes
                      .where((type) => type.name == request.shiftTypeName)
                      .firstOrNull
                  case final shift?)
                (date: day.date, shift: shift),
      ];
      final regularShifts = regularEntries
          .map((entry) => entry.shift)
          .toList(growable: false);
      final extraShifts = extraEntries
          .map((entry) => entry.shift)
          .toList(growable: false);
      final shifts = [...regularShifts, ...extraShifts];
      final plannedMinutes = shifts.fold<int>(
        0,
        (total, shift) => total + shift.paidDurationMinutes,
      );
      final now = DateTime.now();
      final accruedRegularEntries = regularEntries
          .where((entry) => _demoShiftHasEnded(entry.date, entry.shift, now))
          .toList(growable: false);
      final accruedExtraEntries = extraEntries
          .where((entry) => _demoShiftHasEnded(entry.date, entry.shift, now))
          .toList(growable: false);
      final accruedMinutes = [
        ...accruedRegularEntries,
        ...accruedExtraEntries,
      ].fold<int>(0, (total, entry) => total + entry.shift.paidDurationMinutes);
      final afterPeriod = DateTime(end.year, end.month, end.day + 1);
      final logs = (_workLogs[user.login] ?? const <WorkLog>[])
          .where((log) {
            final date = DateTime.tryParse(log.clockedInAt)?.toLocal();
            return date != null &&
                !date.isBefore(start) &&
                date.isBefore(afterPeriod) &&
                !_noShows.contains('${user.id}:${dateOnly(date)}') &&
                !log.isOpen;
          })
          .toList(growable: false);
      final actualIncome = logs.fold<int>(
        0,
        (total, log) => total + log.grossIncomeMinor,
      );
      final earnedOvertime = _overtimeAssignments
          .where(
            (item) =>
                !isDriver &&
                item.userId == user.id &&
                !item.isCancelled &&
                !_noShows.contains('${user.id}:${item.workDate}') &&
                item.workDate.compareTo(dateOnly(DateTime.now())) <= 0,
          )
          .toList(growable: false);
      final overtimeItems = earnedOvertime
          .where(
            (item) =>
                item.payrollDate.compareTo(startDate) >= 0 &&
                item.payrollDate.compareTo(endDate) <= 0,
          )
          .toList();
      final deferredMonths = <String, List<OvertimeAssignment>>{};
      for (final item in earnedOvertime) {
        if (item.workDate.compareTo(endDate) <= 0 &&
            item.payrollDate.compareTo(endDate) > 0 &&
            item.effectivePaymentMonth.compareTo(
                  item.workDate.substring(0, 7),
                ) >
                0) {
          (deferredMonths[item.effectivePaymentMonth] ??= []).add(item);
        }
      }
      final deferred = [
        for (final month in (deferredMonths.keys.toList()..sort()))
          DeferredOvertime(
            paymentMonth: month,
            summary: PayrollOvertimeSummary(
              assignmentCount: deferredMonths[month]!.length,
              minutes: deferredMonths[month]!.fold(
                0,
                (total, item) => total + item.minutes,
              ),
              workerGrossIncomeMinor: deferredMonths[month]!.fold(
                0,
                (total, item) => total + item.workerIncomeMinor,
              ),
              agencyGrossIncomeMinor: includeAgency
                  ? deferredMonths[month]!.fold<int>(
                      0,
                      (total, item) => total + item.agencyIncomeMinor,
                    )
                  : null,
            ),
          ),
      ];
      final overtime = PayrollOvertimeSummary(
        assignmentCount: overtimeItems.length,
        minutes: overtimeItems.fold<int>(
          0,
          (total, item) => total + item.minutes,
        ),
        workerGrossIncomeMinor: overtimeItems.fold<int>(
          0,
          (total, item) => total + item.workerIncomeMinor,
        ),
        agencyGrossIncomeMinor: includeAgency
            ? overtimeItems.fold<int>(
                0,
                (total, item) => total + item.agencyIncomeMinor,
              )
            : null,
      );
      final actualWorkedMinutes = logs.fold<int>(
        0,
        (total, log) => total + log.workedMinutes,
      );
      final hourlyRate = isDriver ? 0 : user.hourlyRateMinor;
      final agencyRate = isDriver ? 0 : (user.agencyHourlyRateMinor ?? 0);
      final accruedIncome = accruedMinutes * hourlyRate ~/ 60;
      final agencyAccruedIncome =
          [...accruedRegularEntries, ...accruedExtraEntries].fold<int>(
            0,
            (total, entry) =>
                total +
                entry.shift.paidDurationMinutes *
                    ((entry.shift.agencyHourlyRateMinor ?? agencyRate) +
                        entry.shift.agencyHourlyBonusMinor),
          ) ~/
          60;
      final fixedMonthlySalaryMinor = isDriver
          ? (user.fixedMonthlySalaryMinor ?? 0)
          : 0;
      final fixedSalaryIncomeMinor = isDriver
          ? _monthlyAmountForPeriod(user, start, end, fixedMonthlySalaryMinor)
          : 0;
      final housingDeductionMinor = _housingDeductionForPeriod(
        user,
        start,
        end,
      );
      final advanceDeductionMinor = _advanceRequests
          .where((item) {
            final reviewed = DateTime.tryParse(
              item.reviewedAt ?? '',
            )?.toLocal();
            return item.userId == user.id &&
                item.status == AdvanceRequestStatus.approved &&
                reviewed != null &&
                !reviewed.isBefore(start) &&
                reviewed.isBefore(afterPeriod);
          })
          .fold<int>(0, (total, item) => total + item.amountMinor);
      rows.add(
        PayrollRow(
          userId: user.id,
          userName: user.displayName,
          isDriver: isDriver,
          hourlyRateMinor: hourlyRate,
          fixedMonthlySalaryMinor: fixedMonthlySalaryMinor,
          fixedSalaryIncomeMinor: fixedSalaryIncomeMinor,
          plannedShiftCount: shifts.length,
          plannedRegularShiftCount: regularShifts.length,
          plannedExtraShiftCount: extraShifts.length,
          plannedMinutes: plannedMinutes,
          plannedIncomeMinor: plannedMinutes * hourlyRate ~/ 60,
          actualWorkdayCount: isDriver ? 0 : logs.length,
          actualWorkedMinutes: isDriver ? 0 : actualWorkedMinutes,
          actualIncomeMinor: isDriver ? 0 : actualIncome,
          accrued: PayrollAccruedSummary(
            regularShiftCount: accruedRegularEntries.length,
            extraShiftCount: accruedExtraEntries.length,
            totalShiftCount:
                accruedRegularEntries.length + accruedExtraEntries.length,
            regularMinutes: accruedRegularEntries.fold<int>(
              0,
              (total, entry) => total + entry.shift.paidDurationMinutes,
            ),
            extraMinutes: accruedExtraEntries.fold<int>(
              0,
              (total, entry) => total + entry.shift.paidDurationMinutes,
            ),
            totalMinutes: accruedMinutes,
            grossIncomeMinor: accruedIncome,
            agencyGrossIncomeMinor: includeAgency ? agencyAccruedIncome : null,
          ),
          overtime: overtime,
          deferredOvertime: deferred,
          housingDeductionMinor: housingDeductionMinor,
          advanceDeductionMinor: advanceDeductionMinor,
          workerTotalIncomeMinor:
              (isDriver
                  ? fixedSalaryIncomeMinor
                  : accruedIncome + overtime.workerGrossIncomeMinor) -
              housingDeductionMinor -
              advanceDeductionMinor,
          agencyHourlyRateMinor: includeAgency ? agencyRate : null,
          agencyActualIncomeMinor: includeAgency ? agencyAccruedIncome : null,
          agencyTotalIncomeMinor: includeAgency
              ? agencyAccruedIncome + (overtime.agencyGrossIncomeMinor ?? 0)
              : null,
        ),
      );
    }
    return PayrollReport(
      from: startDate,
      to: endDate,
      items: rows,
      paymentDates: _paymentDatesFor(startDate, endDate, userId),
    );
  }

  @override
  Future<Uint8List> downloadPayroll(
    String token, {
    required PayrollFileFormat format,
    required DateTime from,
    required DateTime to,
    String? userId,
  }) async {
    await getPayrollReport(token, from: from, to: to, userId: userId);
    return Uint8List.fromList(
      format == PayrollFileFormat.xlsx
          ? const [0x50, 0x4B, 0x03, 0x04]
          : utf8.encode('%PDF-1.4\n%%EOF\n'),
    );
  }

  @override
  Future<Uint8List> downloadShiftSchedulePdf(
    String token, {
    required String userId,
    required DateTime month,
  }) async {
    _checkToken(token);
    if (userId != _activeUser().id) _requireAdmin();
    _requireRotationUser(userId);
    return Uint8List.fromList(utf8.encode('%PDF-1.4\n%%EOF\n'));
  }

  @override
  Future<AppUser> uploadAvatar(
    String token,
    Uint8List bytes,
    String mimeType,
  ) async {
    _checkToken(token);
    const accepted = {'image/jpeg', 'image/png', 'image/webp'};
    if (bytes.isEmpty ||
        bytes.length > maxFileBytes ||
        !accepted.contains(mimeType)) {
      throw RepositoryException(S.current.e3);
    }
    final user = _activeUser();
    _avatars[user.id] = Uint8List.fromList(bytes);
    return _sessionUser(
      _replaceAvatar(
        user,
        '/api/avatars/${user.id}?v=${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
  }

  @override
  Future<AppUser> deleteAvatar(String token) async {
    _checkToken(token);
    final user = _activeUser();
    _avatars.remove(user.id);
    return _sessionUser(_replaceAvatar(user, null));
  }

  @override
  Future<Uint8List> getAvatarBytes(String token, String avatarUrl) async {
    _checkToken(token);
    final uri = Uri.tryParse(avatarUrl);
    final id =
        uri != null &&
            !uri.hasAuthority &&
            uri.pathSegments.length == 3 &&
            uri.pathSegments[0] == 'api' &&
            uri.pathSegments[1] == 'avatars'
        ? uri.pathSegments[2]
        : null;
    final bytes = id == null ? null : _avatars[id];
    if (bytes == null) {
      throw RepositoryException(S.current.e58, statusCode: 404);
    }
    return Uint8List.fromList(bytes);
  }

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  AppUser _replaceAvatar(AppUser user, String? avatarUrl) {
    final updated = AppUser(
      id: user.id,
      login: user.login,
      email: user.email,
      firstName: user.firstName,
      lastName: user.lastName,
      roles: user.roles,
      phone: user.phone,
      city: user.city,
      address: user.address,
      isHome: user.isHome,
      homeMonthlyFeeMinor: user.homeMonthlyFeeMinor,
      avatarUrl: avatarUrl,
      workplaceId: user.workplaceId,
      workplaceName: user.workplaceName,
      routeId: user.routeId,
      routeName: user.routeName,
      employmentStartedOn: user.employmentStartedOn,
      locale: user.locale,
      theme: user.theme,
      hourlyRateMinor: user.hourlyRateMinor,
      agencyHourlyRateMinor: user.agencyHourlyRateMinor,
      temporaryPassword: user.temporaryPassword,
      active: user.active,
    );
    final index = _users.indexWhere((item) => item.id == user.id);
    if (index != -1) _users[index] = updated;
    return updated;
  }

  AppUser _activeUser() {
    final user = _activeUserOrNull();
    if (user == null || !user.active) {
      throw RepositoryException(S.current.e5, statusCode: 401);
    }
    return user;
  }

  AppUser? _activeUserOrNull() =>
      _users.where((item) => item.login == _activeLogin).firstOrNull;

  /// Mirrors the production authorization boundary: employees can retain
  /// their working rate but never receive the agency rate in a session payload.
  AppUser _sessionUser(AppUser user) {
    if (user.isAdmin) return user;
    return AppUser(
      id: user.id,
      login: user.login,
      email: user.email,
      firstName: user.firstName,
      lastName: user.lastName,
      roles: user.roles,
      phone: user.phone,
      city: user.city,
      address: user.address,
      isHome: user.isHome,
      homeMonthlyFeeMinor: user.homeMonthlyFeeMinor,
      avatarUrl: user.avatarUrl,
      workplaceId: user.workplaceId,
      workplaceName: user.workplaceName,
      routeId: user.routeId,
      routeName: user.routeName,
      employmentStartedOn: user.employmentStartedOn,
      locale: user.locale,
      theme: user.theme,
      hourlyRateMinor: user.hourlyRateMinor,
      active: user.active,
    );
  }

  bool _visibleDemoAccount(AppUser user) {
    final viewer = _activeUser();
    return !viewer.isAdmin ||
        viewer.isSuperAdmin ||
        !user.isAdmin ||
        user.id == viewer.id;
  }

  void _authorizeDemoAccount(AppUser? target, List<String> roles) {
    _requireAdmin();
    if (!_activeUser().isSuperAdmin &&
        (target?.isAdmin == true || roles.any(isAdministratorRole))) {
      throw RepositoryException(
        S.current.adminManagementForbidden,
        statusCode: 403,
      );
    }
  }

  void _ensureAnotherDemoChief(String id) {
    if (!_users.any(
      (user) => user.id != id && user.active && user.isSuperAdmin,
    )) {
      throw RepositoryException(
        S.current.lastChiefAdministrator,
        statusCode: 409,
      );
    }
  }

  void _requireAdmin() {
    if (_activeUserOrNull()?.isAdmin != true) {
      throw RepositoryException(S.current.e38);
    }
  }

  void _validateDemoAssignment(
    DriverAssignmentInput input, {
    String? exceptId,
  }) {
    final route = _routes
        .where((item) => item.id == input.routeId && item.active)
        .firstOrNull;
    if (route == null) {
      throw RepositoryException(S.current.e59);
    }
    final driver = _users
        .where(
          (item) =>
              item.id == input.driverUserId &&
              item.active &&
              item.roles.contains('driver'),
        )
        .firstOrNull;
    if (driver == null) {
      throw RepositoryException(S.current.e60);
    }
    // A route may use different drivers for each direction and date.
    final vehicle = _vehicles
        .where((item) => item.id == input.vehicleId && item.isActive)
        .firstOrNull;
    if (vehicle == null) {
      throw RepositoryException(S.current.e62);
    }
    int duration(
      TransportRoute route,
      String direction,
      Map<String, int> offsets,
    ) {
      final stops =
          route.effectiveDirections
              .where((item) => item.direction == direction)
              .firstOrNull
              ?.stops ??
          const <RouteStop>[];
      return stops.fold<int>(
        1,
        (last, stop) => (offsets[stop.id] ?? stop.plannedOffsetMinutes) > last
            ? (offsets[stop.id] ?? stop.plannedOffsetMinutes)
            : last,
      );
    }

    final nextStart = input.departureAt;
    final nextEnd = nextStart.add(
      Duration(
        minutes: duration(
          route,
          input.transportDirection,
          input.stopArrivalOffsets ?? const {},
        ),
      ),
    );
    if (input.status != DriverAssignmentStatus.cancelled &&
        _driverAssignments.any(
          (item) =>
              item.id != exceptId &&
              item.status != DriverAssignmentStatus.cancelled &&
              DateTime.parse(item.departureAt).isBefore(nextEnd) &&
              nextStart.isBefore(
                DateTime.parse(item.departureAt).add(
                  Duration(
                    minutes: duration(
                      _routes.firstWhere((r) => r.id == item.routeId),
                      item.transportDirection,
                      item.stopArrivalOffsets,
                    ),
                  ),
                ),
              ) &&
              (item.driverUserId == input.driverUserId ||
                  item.vehicleId == input.vehicleId),
        )) {
      throw RepositoryException(S.current.e63);
    }
  }

  DriverAssignment _assignmentFromInput(
    String id,
    DriverAssignmentInput input,
  ) {
    final route = _routes.firstWhere((item) => item.id == input.routeId);
    final driver = _users.firstWhere((item) => item.id == input.driverUserId);
    final vehicle = _vehicles.firstWhere((item) => item.id == input.vehicleId);
    final now = DateTime.now().toUtc().toIso8601String();
    return DriverAssignment(
      id: id,
      stopArrivalOffsets:
          input.stopArrivalOffsets ??
          _driverAssignments
              .where((item) => item.id == id && item.routeId == input.routeId)
              .firstOrNull
              ?.stopArrivalOffsets ??
          const {},
      routeId: route.id,
      shiftTypeId: input.shiftTypeId,
      shiftWorkDate: input.shiftWorkDate,
      transportDirection: input.transportDirection,
      shiftTypeName: _shiftTypes
          .where((t) => t.id == input.shiftTypeId)
          .firstOrNull
          ?.name,
      routeCode: route.code,
      routeName: route.name,
      workplaceId: route.workplaceId ?? '',
      workplaceName: route.workplaceName ?? '',
      driverUserId: driver.id,
      driverName: driver.displayName,
      driverPhone: driver.phone,
      driverAvatarUrl: driver.avatarUrl,
      vehicleId: vehicle.id,
      vehicleRegistrationPlate: vehicle.registrationPlate,
      vehicleDisplayName: vehicle.displayName,
      vehicleKind: vehicle.kind,
      vehicleCapacity: vehicle.capacity,
      serviceDate: input.serviceDate,
      departureAt: input.departureAt.toUtc().toIso8601String(),
      status: input.status,
      createdAt: now,
      updatedAt: now,
    );
  }

  UserRouteStopAssignment _copyRouteStopAssignment(
    UserRouteStopAssignment current, {
    String? validUntil,
    bool? isActive,
  }) => UserRouteStopAssignment(
    id: current.id,
    userId: current.userId,
    routeStopId: current.routeStopId,
    routeId: current.routeId,
    validFrom: current.validFrom,
    validUntil: validUntil ?? current.validUntil,
    routeCode: current.routeCode,
    routeName: current.routeName,
    stopName: current.stopName,
    stopAddress: current.stopAddress,
    stopCity: current.stopCity,
    stopOrder: current.stopOrder,
    plannedOffsetMinutes: current.plannedOffsetMinutes,
    arrivalTime: current.arrivalTime,
    isActive: isActive ?? current.isActive,
  );

  bool _routeStopAssignmentContains(
    UserRouteStopAssignment assignment,
    String date,
  ) =>
      assignment.validFrom.compareTo(date) <= 0 &&
      (assignment.validUntil == null ||
          assignment.validUntil!.compareTo(date) >= 0);

  bool _routeStopIntervalsOverlap(
    UserRouteStopAssignment previous,
    _RouteStopInterval next,
  ) =>
      (previous.validUntil == null ||
          previous.validUntil!.compareTo(next.validFrom) >= 0) &&
      (next.validUntil == null ||
          next.validUntil!.compareTo(previous.validFrom) >= 0);

  bool _isDemoDate(String value) {
    final parsed = DateTime.tryParse(value);
    return parsed != null && _dateOnly(parsed) == value;
  }

  TransportRoute _routeFromInput(String id, TransportRouteInput input) {
    final workplace = _workplaces
        .where((item) => item.id == input.workplaceId)
        .firstOrNull;
    final inputs = input.directions.isEmpty
        ? [
            RouteDirectionInput(
              direction: input.direction ?? 'inbound',
              plannedDepartureTime: input.plannedDepartureTime,
              stops: input.stops,
            ),
          ]
        : input.directions;
    final directions = [
      for (final direction in inputs)
        RouteDirection(
          direction: direction.direction,
          plannedDepartureTime: direction.plannedDepartureTime,
          stops: [
            for (var i = 0; i < direction.stops.length; i++)
              RouteStop(
                id:
                    direction.stops[i].id ??
                    '$id-${direction.direction}-${i + 1}',
                order: i + 1,
                direction: direction.direction,
                name: direction.stops[i].name.trim(),
                address: direction.stops[i].address.trim(),
                city: direction.stops[i].city,
                plannedOffsetMinutes: direction.stops[i].plannedOffsetMinutes,
                arrivalTime: _arrivalTime(
                  direction.plannedDepartureTime,
                  direction.stops[i].plannedOffsetMinutes,
                ),
              ),
          ],
        ),
    ];
    return TransportRoute(
      id: id,
      code: input.code.trim().isEmpty ? id : input.code.trim().toLowerCase(),
      name: input.name.trim(),
      workplaceId: input.workplaceId,
      workplaceName: workplace?.name,
      direction: directions.first.direction,
      plannedDepartureTime: directions.first.plannedDepartureTime,
      directions: directions,
      shiftTypeId: input.shiftTypeId,
      shiftTypeName: _shiftTypes
          .where((item) => item.id == input.shiftTypeId)
          .firstOrNull
          ?.name,
      active: input.active,
      stops: directions.first.stops,
    );
  }

  AppUser _requireRotationUser(String userId) {
    final user = _users.where((item) => item.id == userId).firstOrNull;
    if (user == null ||
        !user.roles.contains('worker') ||
        user.workplaceId == null ||
        !user.active) {
      throw RepositoryException(S.current.e64);
    }
    return user;
  }

  ShiftType _shiftTypeFromInput(String id, ShiftTypeInput input) {
    final startTime = normalizeClockText(input.startTime);
    final endTime = normalizeClockText(input.endTime);
    final start = parseClockMinutes(startTime) ?? 0;
    final end = parseClockMinutes(endTime) ?? 0;
    final rawDuration = (end - start) % (24 * 60);
    final durationMinutes = rawDuration == 0 ? 24 * 60 : rawDuration;
    if (input.breakMinutes < 0 ||
        input.breakMinutes >= durationMinutes ||
        input.workingWeekdays.isEmpty ||
        input.workingWeekdays.toSet().length != input.workingWeekdays.length ||
        input.workingWeekdays.any((day) => day < 1 || day > 7)) {
      throw RepositoryException(S.current.e65);
    }
    final workplace = _workplaces
        .where((item) => item.id == input.workplaceId)
        .firstOrNull;
    return ShiftType(
      id: id,
      code: input.code.trim().toLowerCase(),
      name: input.name.trim(),
      startTime: startTime,
      endTime: endTime,
      durationMinutes: durationMinutes,
      breakMinutes: input.breakMinutes,
      agencyHourlyRateMinor: input.agencyHourlyRateMinor,
      agencyHourlyBonusMinor: input.agencyHourlyBonusMinor,
      workingWeekdays: List.unmodifiable(input.workingWeekdays),
      useWeekdayPriority: input.useWeekdayPriority,
      workplaceId: input.workplaceId,
      workplaceName: workplace?.name,
      isExtra: input.isExtra,
      active: input.active,
    );
  }

  ShiftSchedule _buildSchedule(AppUser user, DateTime from, int days) {
    final start = DateTime(from.year, from.month, from.day);
    final plans = [...?_shiftRotations[user.id]]
      ..sort(
        (first, second) => second.effectiveFrom.compareTo(first.effectiveFrom),
      );
    final items = <ShiftScheduleDay>[];
    for (var offset = 0; offset < days; offset++) {
      final date = DateTime(start.year, start.month, start.day + offset);
      final key = dateOnly(date);
      ShiftType? baseShift;
      final override = _shiftOverrides['${user.id}:$key'];
      final plan = plans
          .where((item) => item.effectiveFrom.compareTo(key) <= 0)
          .firstOrNull;
      final noShow = _noShows.contains('${user.id}:$key');
      final blocked = noShow || (plan != null && !plan.appliesOn(key));
      final employmentDate = DateTime.tryParse(
        (plan?.effectiveUntil != null
                ? plan?.employmentStartedOn
                : user.employmentStartedOn) ??
            '',
      );
      if (user.roles.contains('worker') &&
          !blocked &&
          employmentDate != null &&
          !date.isBefore(employmentDate) &&
          override == null &&
          plan != null &&
          plan.steps.isNotEmpty) {
        final index = rotationDayStepIndex(
          DateTime.parse(plan.effectiveFrom),
          date,
          plan.steps,
          plan.workingWeekdays,
          typeDaysOnly: plan.typeDaysOnly,
        );
        if (index != null) {
          final candidate = plan.steps[index];
          if ((candidate.useWeekdayPriority ||
                  plan.workingWeekdays.contains(date.weekday)) &&
              candidate.workingWeekdays.contains(date.weekday)) {
            baseShift = candidate;
          }
        }
      }
      if (!blocked && override?.shiftType != null) {
        final shiftType = override!.shiftType!;
        if (shiftType.workingWeekdays.contains(date.weekday)) {
          baseShift = shiftType;
        }
      }
      items.add(
        ShiftScheduleDay(
          date: key,
          workplaceName: plan?.workplaceName ?? user.workplaceName,
          absenceReason: noShow
              ? 'no_show'
              : blocked
              ? plan?.stopReason
              : null,
          resumesOn: blocked ? plan?.resumeOn : null,
          overtimeMinutes: blocked
              ? 0
              : _overtimeAssignments
                    .where(
                      (a) =>
                          a.userId == user.id &&
                          a.workDate == key &&
                          !a.isCancelled,
                    )
                    .fold<int>(0, (sum, a) => sum + a.minutes),
          baseShift: baseShift,
          approvedExtras: blocked
              ? const []
              : _shiftRequests
                    .where(
                      (request) =>
                          request.userName == user.displayName &&
                          request.status == 'approved' &&
                          request.workDate == key,
                    )
                    .toList(growable: false),
          override: blocked ? null : override,
        ),
      );
    }
    final starts = <String>[
      if (user.employmentStartedOn != null) user.employmentStartedOn!,
      for (final plan in plans) plan.employmentStartedOn ?? plan.effectiveFrom,
    ]..sort();
    return ShiftSchedule(
      userId: user.id,
      from: dateOnly(start),
      days: days,
      historyStartedOn: starts.firstOrNull,
      items: items,
    );
  }

  String _arrivalTime(String departure, int offset) {
    final parts = departure.split(':');
    final hour = int.tryParse(parts.first) ?? 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final total = (hour * 60 + minute + offset) % (24 * 60);
    return '${(total ~/ 60).toString().padLeft(2, '0')}:${(total % 60).toString().padLeft(2, '0')}';
  }

  List<DirectoryShift> _directoryShiftsFor(AppUser user, DateTime date) {
    if (!user.roles.contains('worker')) {
      return const [];
    }
    final day = _buildSchedule(user, date, 1).items.firstOrNull;
    if (day == null) {
      return const [];
    }
    final shifts = <DirectoryShift>[];
    final base = day.baseShift;
    if (base != null) {
      shifts.add(_directoryShiftFromType(base));
    }
    for (final assignment in day.approvedExtras) {
      final type = _shiftTypes
          .where((item) => item.name == assignment.shiftTypeName)
          .firstOrNull;
      if (type != null) {
        shifts.add(_directoryShiftFromType(type, isExtra: true));
      }
    }
    return List.unmodifiable(shifts);
  }

  DirectoryShift _directoryShiftFromType(
    ShiftType type, {
    bool isExtra = false,
  }) => DirectoryShift(
    id: type.id,
    code: type.code,
    name: type.name,
    startTime: type.startTime,
    endTime: type.endTime ?? _arrivalTime(type.startTime, type.durationMinutes),
    durationMinutes: type.durationMinutes,
    breakMinutes: type.breakMinutes,
    paidDurationMinutes: type.paidDurationMinutes,
    workingWeekdays: type.workingWeekdays,
    isExtra: isExtra || type.isExtra,
  );

  bool _directoryPersonMatches(DirectoryPerson person, String query) => [
    person.fullName,
    person.phone,
    person.email,
    person.workplaceCode,
    person.workplaceName,
    person.routeCode,
    person.routeName,
    ...person.roles.expand((role) => [role.code, role.name]),
    ...person.shiftsToday.expand((shift) => [shift.code, shift.name]),
  ].whereType<String>().any((value) => value.toLowerCase().contains(query));
}

int _housingDeductionForPeriod(AppUser user, DateTime from, DateTime to) {
  if (!user.isHome || user.homeMonthlyFeeMinor <= 0) return 0;
  return _monthlyAmountForPeriod(user, from, to, user.homeMonthlyFeeMinor);
}

int _monthlyAmountForPeriod(
  AppUser user,
  DateTime from,
  DateTime to,
  int monthlyAmountMinor,
) {
  if (monthlyAmountMinor <= 0) return 0;
  final employmentDate = user.employmentStartedOn == null
      ? null
      : DateTime.tryParse(user.employmentStartedOn!);
  final chargeFrom = employmentDate != null && employmentDate.isAfter(from)
      ? employmentDate
      : from;
  if (chargeFrom.isAfter(to)) return 0;
  final monthCount =
      (to.year - chargeFrom.year) * 12 + to.month - chargeFrom.month + 1;
  return monthCount * monthlyAmountMinor;
}

bool _demoShiftHasEnded(String workDate, ShiftType shift, DateTime now) {
  final date = DateTime.tryParse(workDate);
  final clock = shift.startTime.split(':');
  if (date == null || clock.length != 2) return false;
  final hour = int.tryParse(clock[0]);
  final minute = int.tryParse(clock[1]);
  if (hour == null || minute == null) return false;
  final end = DateTime(
    date.year,
    date.month,
    date.day,
    hour,
    minute,
  ).add(Duration(minutes: shift.durationMinutes));
  return !end.isAfter(now);
}
