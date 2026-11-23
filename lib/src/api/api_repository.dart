import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../localization/api_error_localizations.dart';
import '../localization/app_localizations.dart';
import '../models/admin_overview.dart';
import '../models/advance_rules.dart';
import '../models/announcement_models.dart';
import '../models/directory_models.dart';
import '../models/extra_shift.dart';
import '../models/json_values.dart';
import '../models/models.dart';
import '../models/request_feed.dart';
import '../models/shift_rotation.dart';
import '../models/transport_models.dart';
import '../models/user_list.dart';
import '../notifications/notification_models.dart';
import 'live_channel.dart';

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

  /// One page of requests of every kind, newest first: the signed-in
  /// employee's own, or everybody's for an administrator. Filters and the
  /// search of [query] are applied by the backend, and only the rows of the
  /// page travel.
  Future<RequestPage> getRequestPage(
    String token, {
    RequestQuery query = const RequestQuery(),
    int page = 1,
    int limit = requestPageSize,
  });

  /// How many requests wait for a decision, counted by the backend.
  Future<RequestCounts> getRequestCounts(String token);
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

  /// The live connection of [token]: what changes is told through it, and
  /// a driver sends positions through it.
  LiveChannel connectLive(String token);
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

  /// One page of the team directory, narrowed and ordered by [query]:
  /// numbered page [page], or the page after [cursor], the previous page's
  /// `nextCursor`.
  Future<DirectoryPage> getDirectoryPage(
    String token, {
    DirectoryListQuery query = const DirectoryListQuery(),
    String? cursor,
    int? page,
    int limit = peoplePageSize,
  });

  /// Every account with its complete profile. The app reads the list page by
  /// page with [getUserPage]; this remains for exports and older servers.
  Future<List<AppUser>> getUsers(String token);

  /// One page of the employee list. Its rows carry what the list shows; the
  /// contacts and the temporary password come with [getUser].
  Future<UserPage> getUserPage(
    String token, {
    UserListQuery query = const UserListQuery(),
    String? cursor,
    int? page,
    int limit = peoplePageSize,
  });

  /// The complete profile of one account.
  Future<AppUser> getUser(String token, String id);
  Future<UserCounts> getUserCounts(String token);
  Future<AppUser> createUser(String token, CreateUserInput input);
  Future<AppUser> updateUser(
    String token,
    String id,
    UpdateUserInput input, {
    String? expectedUpdatedAt,
  });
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
    String? expectedUpdatedAt,
  });
  Future<void> deleteWorkplace(String token, String id);

  /// One page of the shared list of stops, searched on the server.
  Future<TransportStopPage> getStopPage(
    String token, {
    String search = '',
    int page = 1,
    int limit = stopsPageSize,
    bool activeOnly = false,
  });
  Future<TransportStop> createStop(String token, TransportStopInput input);
  Future<TransportStop> updateStop(
    String token,
    String id,
    TransportStopInput input, {
    String? expectedUpdatedAt,
  });
  Future<void> deleteStop(String token, String id);

  /// Makes two entries of one place a single stop: everything that named
  /// [id] names [intoId] afterwards.
  Future<TransportStop> mergeStop(String token, String id, String intoId);

  /// Every stop a worker has had, the newest period first.
  Future<List<UserStopAssignment>> getUserStops(String token, String userId);

  /// Gives a worker a stop from [validFrom] on (today when omitted). Earlier
  /// days keep the stop they had.
  Future<UserStopAssignment> setUserStop(
    String token,
    String userId, {
    required String stopId,
    String? validFrom,
    String? validUntil,
  });
  Future<void> endUserStop(String token, String userId, String assignmentId);

  /// The stop of the signed-in person today.
  Future<UserStopAssignment?> getMyStop(String token);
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

  /// One page of the signed-in driver's scheduled trips of today and later,
  /// which he can offer to a colleague: the earliest first, searched on the
  /// server by name, day and time.
  Future<HandoverTripPage> getHandoverTripPage(
    String token, {
    String search = '',
    int page = 1,
    int limit = handoverTripPageSize,
  });

  /// The handover requests of the days still ahead, sent or received.
  Future<List<DriverHandoverRequest>> getDriverHandoverRequests(String token);

  /// One page of every handover request the driver sent or received, newest
  /// first, searched and narrowed on the server.
  Future<DriverHandoverPage> getDriverHandoverPage(
    String token, {
    HandoverQuery query = const HandoverQuery(),
    int page = 1,
    int limit = handoverPageSize,
  });
  Future<void> decideDriverHandover(
    String token,
    String requestId, {
    required bool accept,
  });
  Future<List<TransportPassenger>> getTransportPassengers(
    String token,
    String assignmentId,
  );

  /// Who would ride a trip that is still being entered.
  Future<List<TransportPassenger>> previewTransportPassengers(
    String token, {
    required String workplaceId,
    required String serviceDate,
    required String transportDirection,
    String? shiftTypeId,
    String? shiftWorkDate,
    String departureTime = '00:00',
    int workplaceOffsetMinutes = 0,
    List<String> stopIds = const [],
  });

  /// Puts a person on a trip by hand, or takes one off; a recalculation
  /// keeps either. Both return the passengers of the trip.
  Future<List<TransportPassenger>> addTripPassenger(
    String token,
    String assignmentId,
    String userId, {
    String? stopId,
  });
  Future<List<TransportPassenger>> removeTripPassenger(
    String token,
    String assignmentId,
    String userId,
  );
  Future<List<Vehicle>> getVehicles(String token);
  Future<Vehicle> createVehicle(String token, VehicleInput input);
  Future<Vehicle> updateVehicle(
    String token,
    String id,
    VehicleInput input, {
    String? expectedUpdatedAt,
  });
  Future<Vehicle> deactivateVehicle(String token, String id);

  /// Removes a vehicle. Returns true when it was archived because trip
  /// history still references it; it is purged together with that history.
  Future<bool> deleteVehicle(String token, String id);

  /// The trips that leave between two days. [scope] keeps the days of one
  /// standing trip or one commute by schedule; asked for a single day
  /// further ahead than the server keeps trips ready, it has them made
  /// first. [special] keeps what is not an ordinary day of a standing trip:
  /// trips of their own, days changed by hand, days no longer scheduled.
  /// With [page] the answer is one numbered page of [limit] trips, searched
  /// on the server for the words of [search].
  Future<DriverAssignmentSchedule> getDriverAssignments(
    String token, {
    required DateTime from,
    required DateTime to,
    String? driverUserId,
    String? vehicleId,
    DriverAssignmentStatus? status,
    TripScope? scope,
    bool special = false,
    String search = '',
    int? page,
    int limit = tripPageSize,
  });

  /// The trips [userId] rides between two days, each with that person's
  /// stop as [DriverAssignment.myStopId]. An administrator's question.
  Future<List<DriverAssignment>> getPassengerTrips(
    String token, {
    required String userId,
    required DateTime from,
    required DateTime to,
  });

  /// What a calendar shows of a standing trip or a commute by schedule
  /// between two days: which days have trips, how many, and whether one was
  /// changed or cancelled by hand. The trips themselves are not read.
  Future<TripCalendar> getTripCalendar(
    String token, {
    required TripScope scope,
    required DateTime from,
    required DateTime to,
  });

  /// The figures of the transport page, counted by the server.
  Future<TransportSummary> getTransportSummary(String token);

  /// What an administrator looks at first, counted by the server for the
  /// last [days] days - 7, 30 or 90: who works today, hours against the
  /// schedule, the money of the month and the requests. Null from an API
  /// that does not count it yet.
  Future<AdminOverview?> getAdminOverview(String token, {int days});
  Future<DriverAssignment> createDriverAssignment(
    String token,
    DriverAssignmentInput input,
  );
  Future<DriverAssignment> updateDriverAssignment(
    String token,
    String id,
    DriverAssignmentInput input, {
    String? expectedUpdatedAt,
  });
  Future<DriverAssignment> cancelDriverAssignment(String token, String id);
  Future<DriverAssignment> archiveDriverAssignment(String token, String id);

  /// Standing trips: one record for all the days a shift is worked. Their
  /// daily trips are made by the backend and come with
  /// [getDriverAssignments] like any other trip.
  Future<List<TripSeries>> getTripSeries(String token);

  /// One page of the standing trips of both kinds - commutes by schedule
  /// first, then standing trips by days of the week - searched on the
  /// server for the words of [search]. Only settings and the counters of
  /// days: no day of a standing trip is read.
  Future<StandingTripPage> getStandingTripPage(
    String token, {
    String search = '',
    int page = 1,
    int limit = standingTripPageSize,
  });

  /// The settings of one standing trip as the server holds them now; null
  /// when it no longer exists.
  Future<TripSeries?> getTripSeriesById(String token, String id);
  Future<TripSeries> createTripSeries(String token, TripSeriesInput input);
  Future<TripSeries> updateTripSeries(
    String token,
    String id,
    TripSeriesInput input, {
    String? expectedUpdatedAt,
  });
  Future<void> deleteTripSeries(String token, String id);

  /// Commutes by the employees' schedule: chosen people and, for every
  /// shift, a trip to work and a trip back.
  Future<List<TripPlan>> getTripPlans(String token);

  /// One commute as the server holds it now; null when it no longer exists.
  Future<TripPlan?> getTripPlan(String token, String id);
  Future<TripPlan> saveTripPlan(
    String token,
    TripPlanInput input, {
    String? id,
    String? expectedUpdatedAt,
  });
  Future<void> deleteTripPlan(String token, String id);

  /// Employees sorted into groups with a common schedule on [date].
  Future<List<ScheduleGroup>> getScheduleGroups(
    String token, {
    required String date,
    String search = '',
    String? workplaceId,
  });

  /// What an administrator has to look at in transport.
  Future<List<TransportIssue>> getTransportIssues(String token);
  Future<DriverAssignment> startDriverTrip(String token, String id);
  Future<DriverAssignment> completeDriverTrip(String token, String id);
  Future<List<ShiftType>> getShiftTypes(String token);
  Future<ShiftType> createShiftType(String token, ShiftTypeInput input);
  Future<ShiftType> updateShiftType(
    String token,
    String id,
    ShiftTypeInput input, {
    String? expectedUpdatedAt,
  });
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
    String? expectedUpdatedAt,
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

  /// Adds an unpaid lunch of [minutes] to the shift [userId] has on
  /// [workDate], on top of the break of the shift type; 0 takes it back.
  Future<void> setShiftExtraBreak(
    String token, {
    required String userId,
    required DateTime workDate,
    required int minutes,
  });

  /// Requests the worker's own regular shift on a day off; the server picks
  /// the shift from the schedule (see `resolveExtraShift`).
  Future<ShiftRequest> requestExtraShift(
    String token, {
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

  /// An administrator gives a worker an extra shift on a day off; it repeats
  /// the worker's regular shift and is approved at once.
  Future<ShiftRequest> assignExtraShift(
    String token, {
    required String userId,
    required DateTime workDate,
    String? note,
  });
  Future<OvertimeRequest> createOvertimeRequest(
    String token, {
    required String workDate,
    required String actualEndTime,
    String? actualStartTime,
    String? requestNote,
  });
  Future<OvertimeRequest> reviewOvertimeRequest(
    String token,
    String id, {
    required bool approved,
    String? reviewNote,
  });

  /// What the signed-in employee can take as an advance now, and from which
  /// salary: last month's until it is paid, then this month's. Null when the
  /// server does not report it.
  Future<AdvanceBalance?> getAdvanceBalance(String token);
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
    OvertimeAssignmentUpdate input, {
    String? expectedUpdatedAt,
  });
  Future<OvertimeAssignment> cancelOvertimeAssignment(String token, String id);
  Future<void> setSalaryPaymentDate(
    String token,
    String salaryMonth,
    String? paymentOn, {
    String? workplaceId,
  });

  /// Every deduction of the salary month [month] (`YYYY-MM`) the
  /// administrator may see, the latest first, with the ones taken back.
  Future<List<SalaryDeduction>> getSalaryDeductions(String token, String month);

  /// The salaries (`YYYY-MM`) a deduction can be taken from for [userId],
  /// the older first: this month's, and last month's until it is paid.
  Future<List<String>> getSalaryDeductionMonths(String token, String userId);

  /// Takes an amount off a salary; the employee is told, with the reason.
  Future<SalaryDeduction> createSalaryDeduction(
    String token,
    SalaryDeductionInput input,
  );

  /// Takes a deduction back. It stays in the list as cancelled.
  Future<SalaryDeduction> cancelSalaryDeduction(String token, String id);

  /// The people of a group whose salary of [month] one amount would change:
  /// workers and drivers, each with whether that salary is still open.
  Future<List<SalaryGroupRecipient>> previewSalaryGroup(
    String token, {
    required String month,
    required AnnouncementAudience audience,
  });

  /// Takes one amount off, or adds it to, the salary of everybody in a
  /// group; each gets a deduction of their own.
  Future<SalaryGroupResult> createSalaryGroupChange(
    String token,
    SalaryGroupInput input,
  );

  /// The common days off from three months ago on, the earliest first.
  /// The days off that touch [from]..[to].
  Future<List<CommonDayOff>> getCommonDaysOff(
    String token, {
    required DateTime from,
    required DateTime to,
  });
  Future<CommonDayOff> createCommonDayOff(
    String token,
    CommonDayOffInput input,
  );
  Future<CommonDayOff> updateCommonDayOff(
    String token,
    String id,
    CommonDayOffInput input, {
    String? expectedUpdatedAt,
  });
  Future<void> deleteCommonDayOff(String token, String id);

  /// Who works the shift [shiftTypeId] on [workDate], at [workplaceId] when
  /// one is named, and the overtime rate of that shift.
  Future<ShiftDayOvertimePreview> getShiftDayOvertime(
    String token, {
    required DateTime workDate,
    required String shiftTypeId,
    String? workplaceId,
  });

  /// Gives everybody chosen of one shift on one day the overtime of the hours
  /// they really worked.
  Future<ShiftDayOvertimeResult> assignShiftDayOvertime(
    String token,
    ShiftDayOvertimeInput input,
  );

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

const xlsxContentType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const pdfContentType = 'application/pdf';
const maxFileBytes = 5 * 1024 * 1024;

class ApiRepository implements BcRepository {
  @override
  Future<RequestPage> getRequestPage(
    String token, {
    RequestQuery query = const RequestQuery(),
    int page = 1,
    int limit = requestPageSize,
  }) async {
    final path = Uri(
      path: 'requests',
      queryParameters: {
        'page': '$page',
        'limit': '$limit',
        ...query.toParameters(),
      },
    ).toString();
    final json = _decode(await _request('GET', path, token: token));
    return RequestPage.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<RequestCounts> getRequestCounts(String token) async {
    final json = _decode(
      await _request('GET', 'requests/summary', token: token),
    );
    return RequestCounts.fromJson(json as Map<String, dynamic>);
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
      if (code == 'plan_member_conflict') {
        // Who is taken, each with the commute they are in already.
        final names = RegExp(
          r': (.+)$',
        ).firstMatch('${rawError['message'] ?? ''}')?.group(1);
        if (names != null) message = S.current.tripPlanMemberConflict(names);
      }
      if (code == 'driver_schedule_conflict' ||
          code == 'vehicle_schedule_conflict' ||
          code == 'crew_schedule_conflict') {
        // A standing trip names the first of its days that is taken.
        final day = RegExp(
          r'^(\d{4})-(\d{2})-(\d{2}):',
        ).firstMatch('${rawError['message'] ?? ''}');
        if (day != null) {
          message = '${day[3]}.${day[2]}.${day[1]}: $message';
        }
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
  LiveChannel connectLive(String token) {
    final address = _url('live');
    final uri = address.replace(
      scheme: address.scheme == 'https' ? 'wss' : 'ws',
    );
    return WebSocketLiveChannel(uri, token);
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
  Future<DirectoryPage> getDirectoryPage(
    String token, {
    DirectoryListQuery query = const DirectoryListQuery(),
    String? cursor,
    int? page,
    int limit = peoplePageSize,
  }) async {
    // An empty selection would read as "no selection" on the server.
    if (query.userIds?.isEmpty ?? false) {
      return const DirectoryPage(date: '', items: [], total: 0);
    }
    final path = Uri(
      path: 'directory',
      queryParameters: <String, dynamic>{
        ...query.toParameters(),
        // The person asking is never listed among their own colleagues.
        'excludeSelf': 'true',
        if (page != null) 'page': '$page',
        'limit': '$limit',
        'cursor': ?cursor,
        if (query.userIds != null) 'userId': query.userIds,
      },
    ).toString();
    final json = _decode(await _request('GET', path, token: token));
    return DirectoryPage.fromJson(json as Map<String, dynamic>);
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
  Future<UserPage> getUserPage(
    String token, {
    UserListQuery query = const UserListQuery(),
    String? cursor,
    int? page,
    int limit = peoplePageSize,
  }) async {
    // An empty selection would read as "no selection" on the server.
    if (query.ids?.isEmpty ?? false) {
      return const UserPage(items: [], total: 0);
    }
    final path = Uri(
      path: 'users',
      queryParameters: <String, dynamic>{
        ...query.toParameters(),
        if (page != null) 'page': '$page',
        'limit': '$limit',
        'cursor': ?cursor,
        if (query.ids != null) 'userId': query.ids,
      },
    ).toString();
    final json = _decode(await _request('GET', path, token: token));
    return UserPage.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<AppUser> getUser(String token, String id) async {
    final json = _decode(await _request('GET', 'users/$id', token: token));
    return AppUser.fromJson(json['user'] as Map<String, dynamic>);
  }

  @override
  Future<UserCounts> getUserCounts(String token) async {
    final json = _decode(await _request('GET', 'users/summary', token: token));
    return UserCounts.fromJson(json['counts'] as Map<String, dynamic>);
  }

  @override
  Future<AppUser> createUser(String token, CreateUserInput input) async {
    final json = _decode(
      await _request('POST', 'users', token: token, body: input.toJson()),
    );
    return AppUser.fromJson(json['user'] as Map<String, dynamic>);
  }

  /// [body] with the version of the record the change was made to - the
  /// `updatedAt` it was read with: the API refuses the change when the record
  /// has changed since. Left out when it is not known.
  Map<String, dynamic> _versioned(
    Map<String, dynamic> body,
    String? expectedUpdatedAt,
  ) => {...body, 'expectedUpdatedAt': ?expectedUpdatedAt};

  @override
  Future<AppUser> updateUser(
    String token,
    String id,
    UpdateUserInput input, {
    String? expectedUpdatedAt,
  }) async {
    final json = _decode(
      await _request(
        'PATCH',
        'users/$id',
        token: token,
        body: _versioned(input.toJson(), expectedUpdatedAt),
      ),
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
    String? expectedUpdatedAt,
  }) async {
    final json = _decode(
      await _request(
        'PATCH',
        'workplaces/$id',
        token: token,
        body: _versioned({
          'name': name,
          'city': city,
          'address': address,
        }, expectedUpdatedAt),
      ),
    );
    return Workplace.fromJson(json['workplace'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteWorkplace(String token, String id) async {
    await _request('DELETE', 'workplaces/$id', token: token);
  }

  @override
  Future<TransportStopPage> getStopPage(
    String token, {
    String search = '',
    int page = 1,
    int limit = stopsPageSize,
    bool activeOnly = false,
  }) async {
    final path = Uri(
      path: 'stops',
      queryParameters: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        'page': '$page',
        'limit': '$limit',
        if (activeOnly) 'active': 'true',
      },
    ).toString();
    try {
      final json = _decode(await _request('GET', path, token: token));
      return TransportStopPage.fromJson(json as Map<String, dynamic>);
    } on RepositoryException catch (exception) {
      // An API from before stops were shared has no such list yet.
      if (exception.statusCode == 404) {
        return const TransportStopPage(items: []);
      }
      rethrow;
    }
  }

  @override
  Future<TransportStop> createStop(
    String token,
    TransportStopInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'stops',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return TransportStop.fromJson(json['stop'] as Map<String, dynamic>);
  }

  @override
  Future<TransportStop> updateStop(
    String token,
    String id,
    TransportStopInput input, {
    String? expectedUpdatedAt,
  }) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'stops/$id',
                token: token,
                body: _versioned(input.toJson(), expectedUpdatedAt),
              ),
            )
            as Map<String, dynamic>;
    return TransportStop.fromJson(json['stop'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteStop(String token, String id) async {
    await _request('DELETE', 'stops/$id', token: token);
  }

  @override
  Future<TransportStop> mergeStop(
    String token,
    String id,
    String intoId,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'stops/$id/merge',
                token: token,
                body: {'intoId': intoId},
              ),
            )
            as Map<String, dynamic>;
    return TransportStop.fromJson(json['stop'] as Map<String, dynamic>);
  }

  @override
  Future<List<UserStopAssignment>> getUserStops(
    String token,
    String userId,
  ) async {
    final json =
        _decode(
              await _request(
                'GET',
                'users/${userId.trim()}/stops',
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
              UserStopAssignment.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  @override
  Future<UserStopAssignment> setUserStop(
    String token,
    String userId, {
    required String stopId,
    String? validFrom,
    String? validUntil,
  }) async {
    final json =
        _decode(
              await _request(
                'PUT',
                'users/${userId.trim()}/stops',
                token: token,
                body: {
                  'stopId': stopId.trim(),
                  if (validFrom?.trim().isNotEmpty == true)
                    'validFrom': validFrom!.trim(),
                  if (validUntil?.trim().isNotEmpty == true)
                    'validUntil': validUntil!.trim(),
                },
              ),
            )
            as Map<String, dynamic>;
    return UserStopAssignment.fromJson(
      Map<String, dynamic>.from(json['assignment'] as Map),
    );
  }

  @override
  Future<void> endUserStop(
    String token,
    String userId,
    String assignmentId,
  ) async {
    await _request(
      'DELETE',
      'users/${userId.trim()}/stops/${assignmentId.trim()}',
      token: token,
    );
  }

  @override
  Future<UserStopAssignment?> getMyStop(String token) async {
    try {
      final json =
          _decode(await _request('GET', 'me/stop', token: token))
              as Map<String, dynamic>;
      final rawAssignment = json['assignment'];
      if (rawAssignment is! Map) return null;
      return UserStopAssignment.fromJson(
        Map<String, dynamic>.from(rawAssignment),
      );
    } on RepositoryException catch (exception) {
      if (exception.statusCode == 404) return null;
      rethrow;
    }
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
  Future<HandoverTripPage> getHandoverTripPage(
    String token, {
    String search = '',
    int page = 1,
    int limit = handoverTripPageSize,
  }) async {
    final path = Uri(
      path: 'driver-handover-requests/trips',
      queryParameters: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        'page': '$page',
        'limit': '$limit',
      },
    ).toString();
    final json = _decode(await _request('GET', path, token: token));
    return HandoverTripPage.fromJson(Map<String, dynamic>.from(json as Map));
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
  Future<DriverHandoverPage> getDriverHandoverPage(
    String token, {
    HandoverQuery query = const HandoverQuery(),
    int page = 1,
    int limit = handoverPageSize,
  }) async {
    final path = Uri(
      path: 'driver-handover-requests',
      queryParameters: {
        ...query.toParameters(),
        'page': '$page',
        'limit': '$limit',
      },
    ).toString();
    final json = _decode(await _request('GET', path, token: token));
    return DriverHandoverPage.fromJson(Map<String, dynamic>.from(json as Map));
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
    required String workplaceId,
    required String serviceDate,
    required String transportDirection,
    String? shiftTypeId,
    String? shiftWorkDate,
    String departureTime = '00:00',
    int workplaceOffsetMinutes = 0,
    List<String> stopIds = const [],
  }) async {
    final query = Uri(
      queryParameters: {
        'workplaceId': workplaceId,
        'serviceDate': serviceDate,
        'transportDirection': transportDirection,
        'shiftTypeId': ?shiftTypeId,
        if (shiftTypeId != null) 'shiftWorkDate': shiftWorkDate ?? serviceDate,
        'departureTime': departureTime,
        'workplaceOffsetMinutes': '$workplaceOffsetMinutes',
        if (stopIds.isNotEmpty) 'stopIds': stopIds.join(','),
      },
    ).query;
    final json = _decode(
      await _request(
        'GET',
        'driver-assignments/passenger-preview?$query',
        token: token,
      ),
    );
    return _passengers(json['items']);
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
    VehicleInput input, {
    String? expectedUpdatedAt,
  }) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'vehicles/$id',
                token: token,
                body: _versioned(input.toJson(), expectedUpdatedAt),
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
    String? vehicleId,
    DriverAssignmentStatus? status,
    TripScope? scope,
    bool special = false,
    String search = '',
    int? page,
    int limit = tripPageSize,
  }) async {
    final parameters = <String, String>{
      'from': dateOnly(from),
      'to': dateOnly(to),
      if (driverUserId?.trim().isNotEmpty == true)
        'driverUserId': driverUserId!.trim(),
      if (vehicleId?.trim().isNotEmpty == true) 'vehicleId': vehicleId!.trim(),
      if (status != null) 'status': status.wireName,
      'seriesId': ?scope?.seriesId,
      'planId': ?scope?.planId,
      if (special) 'kind': 'special',
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (page != null) ...{'page': '$page', 'limit': '$limit'},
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
  Future<List<DriverAssignment>> getPassengerTrips(
    String token, {
    required String userId,
    required DateTime from,
    required DateTime to,
  }) async {
    final path = Uri(
      path: 'driver-assignments',
      queryParameters: {
        'from': dateOnly(from),
        'to': dateOnly(to),
        'passengerUserId': userId,
      },
    ).toString();
    final json = _decode(await _request('GET', path, token: token));
    return DriverAssignmentSchedule.fromJson(
      json as Map<String, dynamic>,
    ).items;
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
    DriverAssignmentInput input, {
    String? expectedUpdatedAt,
  }) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'driver-assignments/$id',
                token: token,
                body: _versioned(input.toJson(), expectedUpdatedAt),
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

  @override
  Future<TripCalendar> getTripCalendar(
    String token, {
    required TripScope scope,
    required DateTime from,
    required DateTime to,
  }) async {
    final path = Uri(
      path: 'transport/calendar',
      queryParameters: {
        'from': dateOnly(from),
        'to': dateOnly(to),
        'seriesId': ?scope.seriesId,
        'planId': ?scope.planId,
      },
    ).toString();
    final json = _decode(await _request('GET', path, token: token));
    return TripCalendar.fromJson(Map<String, dynamic>.from(json as Map));
  }

  @override
  Future<TransportSummary> getTransportSummary(String token) async {
    try {
      final json = _decode(
        await _request('GET', 'transport/summary', token: token),
      );
      return TransportSummary.fromJson(Map<String, dynamic>.from(json as Map));
    } on RepositoryException catch (exception) {
      // An older API counts nothing: the page shows what it has.
      if (exception.statusCode == 404) return const TransportSummary();
      rethrow;
    }
  }

  @override
  Future<AdminOverview?> getAdminOverview(
    String token, {
    int days = overviewDefaultDays,
  }) async {
    try {
      final json = _decode(
        await _request('GET', 'reports/overview?days=$days', token: token),
      );
      return AdminOverview.fromJson(Map<String, dynamic>.from(json as Map));
    } on RepositoryException catch (exception) {
      // An older API has no overview: the page says so and shows the rest.
      if (exception.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<StandingTripPage> getStandingTripPage(
    String token, {
    String search = '',
    int page = 1,
    int limit = standingTripPageSize,
  }) async {
    final path = Uri(
      path: 'transport/standing-trips',
      queryParameters: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        'page': '$page',
        'limit': '$limit',
      },
    ).toString();
    try {
      final json = _decode(await _request('GET', path, token: token));
      return StandingTripPage.fromJson(Map<String, dynamic>.from(json as Map));
    } on RepositoryException catch (exception) {
      if (exception.statusCode != 404) rethrow;
      // An older API has no paged list: both whole lists are read and the
      // page is cut out of them here.
      return StandingTripPage.of(
        plans: await getTripPlans(token),
        series: await getTripSeries(token),
        search: search,
        page: page,
        limit: limit,
      );
    }
  }

  @override
  Future<TripSeries?> getTripSeriesById(String token, String id) async {
    try {
      final json =
          _decode(await _request('GET', 'trip-series/$id', token: token))
              as Map<String, dynamic>;
      return TripSeries.fromJson(
        Map<String, dynamic>.from(json['series'] as Map),
      );
    } on RepositoryException catch (exception) {
      if (exception.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<TripPlan?> getTripPlan(String token, String id) async {
    try {
      final json =
          _decode(await _request('GET', 'trip-plans/$id', token: token))
              as Map<String, dynamic>;
      return TripPlan.fromJson(Map<String, dynamic>.from(json['plan'] as Map));
    } on RepositoryException catch (exception) {
      if (exception.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<List<TripSeries>> getTripSeries(String token) async {
    try {
      final json =
          _decode(await _request('GET', 'trip-series', token: token))
              as Map<String, dynamic>;
      return (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => TripSeries.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    } on RepositoryException catch (exception) {
      // During a rolling deployment the older API has no standing trips yet.
      if (exception.statusCode == 404) return const [];
      rethrow;
    }
  }

  @override
  Future<TripSeries> createTripSeries(
    String token,
    TripSeriesInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'trip-series',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return TripSeries.fromJson(json['series'] as Map<String, dynamic>);
  }

  @override
  Future<TripSeries> updateTripSeries(
    String token,
    String id,
    TripSeriesInput input, {
    String? expectedUpdatedAt,
  }) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'trip-series/$id',
                token: token,
                body: _versioned(input.toJson(), expectedUpdatedAt),
              ),
            )
            as Map<String, dynamic>;
    return TripSeries.fromJson(json['series'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteTripSeries(String token, String id) async {
    _decode(await _request('DELETE', 'trip-series/$id', token: token));
  }

  List<TransportPassenger> _passengers(Object? items) =>
      (items as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) =>
                TransportPassenger.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();

  @override
  Future<List<TransportPassenger>> addTripPassenger(
    String token,
    String assignmentId,
    String userId, {
    String? stopId,
  }) async {
    final json = _decode(
      await _request(
        'POST',
        'driver-assignments/$assignmentId/passengers',
        token: token,
        body: {'userId': userId, 'stopId': ?stopId},
      ),
    );
    return _passengers(json['items']);
  }

  @override
  Future<List<TransportPassenger>> removeTripPassenger(
    String token,
    String assignmentId,
    String userId,
  ) async {
    final json = _decode(
      await _request(
        'DELETE',
        'driver-assignments/$assignmentId/passengers/$userId',
        token: token,
      ),
    );
    return _passengers(json['items']);
  }

  @override
  Future<List<TripPlan>> getTripPlans(String token) async {
    try {
      final json =
          _decode(await _request('GET', 'trip-plans', token: token))
              as Map<String, dynamic>;
      return (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => TripPlan.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    } on RepositoryException catch (exception) {
      // An older API has no commutes by schedule yet.
      if (exception.statusCode == 404) return const [];
      rethrow;
    }
  }

  @override
  Future<TripPlan> saveTripPlan(
    String token,
    TripPlanInput input, {
    String? id,
    String? expectedUpdatedAt,
  }) async {
    final json =
        _decode(
              await _request(
                id == null ? 'POST' : 'PATCH',
                id == null ? 'trip-plans' : 'trip-plans/$id',
                token: token,
                body: _versioned(input.toJson(), expectedUpdatedAt),
              ),
            )
            as Map<String, dynamic>;
    return TripPlan.fromJson(json['plan'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteTripPlan(String token, String id) async {
    await _request('DELETE', 'trip-plans/$id', token: token);
  }

  @override
  Future<List<ScheduleGroup>> getScheduleGroups(
    String token, {
    required String date,
    String search = '',
    String? workplaceId,
  }) async {
    final path = Uri(
      path: 'trip-plans/schedule-groups',
      queryParameters: {
        'date': date,
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (workplaceId?.isNotEmpty == true) 'workplaceId': workplaceId!,
      },
    ).toString();
    final json =
        _decode(await _request('GET', path, token: token))
            as Map<String, dynamic>;
    return (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => ScheduleGroup.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  @override
  Future<List<TransportIssue>> getTransportIssues(String token) async {
    try {
      final json =
          _decode(await _request('GET', 'transport/issues', token: token))
              as Map<String, dynamic>;
      return (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => TransportIssue.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(growable: false);
    } on RepositoryException catch (exception) {
      if (exception.statusCode == 404) return const [];
      rethrow;
    }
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
    ShiftTypeInput input, {
    String? expectedUpdatedAt,
  }) async {
    final json = _decode(
      await _request(
        'PATCH',
        'shift-types/$id',
        token: token,
        body: _versioned(input.toJson(), expectedUpdatedAt),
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
    String? expectedUpdatedAt,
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
          'expectedUpdatedAt': ?expectedUpdatedAt,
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
  Future<void> setShiftExtraBreak(
    String token, {
    required String userId,
    required DateTime workDate,
    required int minutes,
  }) async {
    await _request(
      'PUT',
      'shifts/extra-breaks',
      token: token,
      body: {
        'userId': userId,
        'workDate': dateOnly(workDate),
        'minutes': minutes,
      },
    );
  }

  @override
  Future<ShiftRequest> requestExtraShift(
    String token, {
    required DateTime workDate,
    String? requestNote,
  }) async {
    final json = _decode(
      await _request(
        'POST',
        'shifts/requests',
        token: token,
        body: {
          'workDate': dateOnly(workDate),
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
          'reviewNote': ?textOrNull(reviewNote),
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
  Future<ShiftRequest> assignExtraShift(
    String token, {
    required String userId,
    required DateTime workDate,
    String? note,
  }) async {
    final json = _decode(
      await _request(
        'POST',
        'shifts/extra',
        token: token,
        body: {
          'userId': userId,
          'workDate': dateOnly(workDate),
          'note': note?.trim().isEmpty == true ? null : note?.trim(),
        },
      ),
    );
    return ShiftRequest.fromJson(json['assignment'] as Map<String, dynamic>);
  }

  @override
  Future<OvertimeRequest> createOvertimeRequest(
    String token, {
    required String workDate,
    required String actualEndTime,
    String? actualStartTime,
    String? requestNote,
  }) async {
    final json = _decode(
      await _request(
        'POST',
        'overtime-requests',
        token: token,
        body: {
          'workDate': workDate,
          'actualStartTime': ?actualStartTime,
          'actualEndTime': actualEndTime,
          'requestNote': ?textOrNull(requestNote),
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
          'reviewNote': ?textOrNull(reviewNote),
        },
      ),
    );
    return OvertimeRequest.fromJson(
      Map<String, dynamic>.from(json['request'] as Map),
    );
  }

  @override
  Future<AdvanceBalance?> getAdvanceBalance(String token) async {
    try {
      final json =
          _decode(
                await _request('GET', 'advance-requests/balance', token: token),
              )
              as Map<String, dynamic>;
      return AdvanceBalance.fromJson(json);
    } on RepositoryException catch (exception) {
      // An older API does not count it, and an account without a payroll
      // has none: the request itself is still checked by the server.
      if (exception.statusCode == 404) return null;
      rethrow;
    }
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
                  'requestNote': ?textOrNull(requestNote),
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
                  'reviewNote': ?textOrNull(reviewNote),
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
    OvertimeAssignmentUpdate input, {
    String? expectedUpdatedAt,
  }) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'overtime-assignments/$id',
                token: token,
                body: _versioned(input.toJson(), expectedUpdatedAt),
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
  Future<List<SalaryDeduction>> getSalaryDeductions(
    String token,
    String month,
  ) async {
    final query = Uri(queryParameters: {'month': month}).query;
    final json =
        _decode(await _request('GET', 'salary-deductions?$query', token: token))
            as Map<String, dynamic>;
    return (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) => SalaryDeduction.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  @override
  Future<List<String>> getSalaryDeductionMonths(
    String token,
    String userId,
  ) async {
    final query = Uri(queryParameters: {'userId': userId}).query;
    final json =
        _decode(
              await _request(
                'GET',
                'salary-deductions/months?$query',
                token: token,
              ),
            )
            as Map<String, dynamic>;
    return (json['months'] as List? ?? const [])
        .map((month) => '$month')
        .toList(growable: false);
  }

  @override
  Future<SalaryDeduction> createSalaryDeduction(
    String token,
    SalaryDeductionInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'salary-deductions',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return SalaryDeduction.fromJson(
      Map<String, dynamic>.from(json['deduction'] as Map),
    );
  }

  @override
  Future<SalaryDeduction> cancelSalaryDeduction(String token, String id) async {
    final json =
        _decode(
              await _request(
                'DELETE',
                'salary-deductions/${Uri.encodeComponent(id)}',
                token: token,
              ),
            )
            as Map<String, dynamic>;
    return SalaryDeduction.fromJson(
      Map<String, dynamic>.from(json['deduction'] as Map),
    );
  }

  @override
  Future<List<SalaryGroupRecipient>> previewSalaryGroup(
    String token, {
    required String month,
    required AnnouncementAudience audience,
  }) async {
    final json =
        _decode(
              await _request(
                'POST',
                'salary-deductions/group',
                token: token,
                body: {
                  'preview': true,
                  'month': month,
                  'audience': audience.toJson(),
                },
              ),
            )
            as Map<String, dynamic>;
    return [
      for (final item in objectList(json['items']))
        SalaryGroupRecipient.fromJson(item),
    ];
  }

  @override
  Future<SalaryGroupResult> createSalaryGroupChange(
    String token,
    SalaryGroupInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'salary-deductions/group',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return SalaryGroupResult.fromJson(json);
  }

  @override
  Future<List<CommonDayOff>> getCommonDaysOff(
    String token, {
    required DateTime from,
    required DateTime to,
  }) async {
    final query = Uri(
      queryParameters: {'from': dateOnly(from), 'to': dateOnly(to)},
    ).query;
    final json =
        _decode(await _request('GET', 'days-off?$query', token: token))
            as Map<String, dynamic>;
    return [
      for (final item in objectList(json['items'])) CommonDayOff.fromJson(item),
    ];
  }

  @override
  Future<CommonDayOff> createCommonDayOff(
    String token,
    CommonDayOffInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'days-off',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return CommonDayOff.fromJson(
      Map<String, dynamic>.from(json['dayOff'] as Map),
    );
  }

  @override
  Future<CommonDayOff> updateCommonDayOff(
    String token,
    String id,
    CommonDayOffInput input, {
    String? expectedUpdatedAt,
  }) async {
    final json =
        _decode(
              await _request(
                'PATCH',
                'days-off/${Uri.encodeComponent(id)}',
                token: token,
                body: _versioned(input.toJson(), expectedUpdatedAt),
              ),
            )
            as Map<String, dynamic>;
    return CommonDayOff.fromJson(
      Map<String, dynamic>.from(json['dayOff'] as Map),
    );
  }

  @override
  Future<void> deleteCommonDayOff(String token, String id) async {
    _decode(
      await _request(
        'DELETE',
        'days-off/${Uri.encodeComponent(id)}',
        token: token,
      ),
    );
  }

  @override
  Future<ShiftDayOvertimePreview> getShiftDayOvertime(
    String token, {
    required DateTime workDate,
    required String shiftTypeId,
    String? workplaceId,
  }) async {
    final query = Uri(
      queryParameters: {
        'workDate': dateOnly(workDate),
        'shiftTypeId': shiftTypeId,
        'workplaceId': ?workplaceId,
      },
    ).query;
    final json =
        _decode(
              await _request(
                'GET',
                'overtime-assignments/shift-day?$query',
                token: token,
              ),
            )
            as Map<String, dynamic>;
    return ShiftDayOvertimePreview.fromJson(json);
  }

  @override
  Future<ShiftDayOvertimeResult> assignShiftDayOvertime(
    String token,
    ShiftDayOvertimeInput input,
  ) async {
    final json =
        _decode(
              await _request(
                'POST',
                'overtime-assignments/shift-day',
                token: token,
                body: input.toJson(),
              ),
            )
            as Map<String, dynamic>;
    return ShiftDayOvertimeResult.fromJson(json);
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
}

/// Opt-in local preview. Production uses [ApiRepository].
class DemoRepository implements BcRepository {
  /// Puts requests into the demo as if they had been made earlier, for
  /// previews and tests that need a list to look at.
  void seedRequests({
    List<AdvanceRequest> advances = const [],
    List<ShiftRequest> shifts = const [],
    List<OvertimeRequest> overtime = const [],
    List<SickLeaveRequest> sickLeaves = const [],
  }) {
    _advanceRequests.addAll(advances);
    _shiftRequests.addAll(shifts);
    _overtimeRequests.addAll(overtime);
    _sickLeaves.addAll(sickLeaves);
  }

  /// Every request the signed-in account may see, of all kinds.
  Future<List<RequestEntry>> _visibleRequests(String token) async => [
    for (final request in await getAdvanceRequests(token))
      RequestEntry.advance(request),
    for (final request in await getShiftRequests(token))
      RequestEntry.shift(request),
    for (final request in await getOvertimeRequests(token))
      RequestEntry.overtime(request),
    for (final request in await getSickLeaveRequests(token))
      RequestEntry.sickLeave(request),
  ];

  @override
  Future<RequestPage> getRequestPage(
    String token, {
    RequestQuery query = const RequestQuery(),
    int page = 1,
    int limit = requestPageSize,
  }) async {
    _checkToken(token);
    // Only an administrator can ask for another employee's requests.
    final own = _activeUser().isAdmin
        ? query
        : RequestQuery(
            kind: query.kind,
            status: query.status,
            search: query.search,
          );
    return RequestPage.of(
      await _visibleRequests(token),
      query: own,
      page: page,
      limit: limit,
    );
  }

  @override
  Future<RequestCounts> getRequestCounts(String token) async {
    _checkToken(token);
    return RequestCounts.of(await _visibleRequests(token));
  }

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

  /// A trip the signed-in driver can still offer to a colleague: his own,
  /// scheduled, today or later.
  DriverAssignment _ownTripAhead(String token, String id) {
    _checkToken(token);
    final trip = _driverAssignments
        .where((item) => item.id == id && item.driverUserId == _activeUser().id)
        .firstOrNull;
    if (trip == null) {
      throw RepositoryException(S.current.e31, statusCode: 404);
    }
    if (trip.status == DriverAssignmentStatus.inProgress) {
      throw RepositoryException(
        S.current.errorTripInProgressLocked,
        statusCode: 409,
        code: 'assignment_in_progress',
      );
    }
    if (trip.status != DriverAssignmentStatus.scheduled ||
        trip.serviceDate.compareTo(dateOnly(DateTime.now())) < 0) {
      throw RepositoryException(
        S.current.errorHandoverExpired,
        statusCode: 409,
        code: 'handover_expired',
      );
    }
    return trip;
  }

  @override
  Future<List<ReplacementDriver>> getReplacementDrivers(
    String token,
    String assignmentId,
  ) async {
    _ownTripAhead(token, assignmentId);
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
    final selected = _ownTripAhead(token, assignmentId);
    final replacements = await getReplacementDrivers(token, assignmentId);
    if (!replacements.any((item) => item.id == driverUserId)) {
      throw RepositoryException(S.current.e60);
    }
    if (_handoverRequests.any(
      (item) => item.assignmentId == selected.id && item.status == 'pending',
    )) {
      throw RepositoryException(
        S.current.errorHandoverPending,
        statusCode: 409,
        code: 'handover_pending',
      );
    }
    final request = DriverHandoverRequest(
      id: 'demo-handover-${(_handoverRequests.length + 1).toString().padLeft(4, '0')}',
      assignmentId: selected.id,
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
      toDriverName:
          _users.where((u) => u.id == driverUserId).firstOrNull?.displayName ??
          '',
      status: 'pending',
      departureAt: selected.departureAt,
      createdAt: DateTime.now().toUtc().toIso8601String(),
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
  Future<HandoverTripPage> getHandoverTripPage(
    String token, {
    String search = '',
    int page = 1,
    int limit = handoverTripPageSize,
  }) async {
    _checkToken(token);
    final user = _activeUser();
    final now = DateTime.now();
    final today = dateOnly(now);
    // The days ahead the planner keeps trips for.
    _materializeTripSeries(
      DateTime(now.year, now.month, now.day),
      DateTime(now.year, now.month, now.day + 42),
    );
    final terms = searchTerms(search);
    // As the server searches: the name, the day in both spellings, the time.
    bool found(DriverAssignment trip) {
      final day = trip.serviceDate.split('-');
      final departure = trip.departureDateTime;
      final fields = [
        trip.name ?? '',
        trip.workplaceName,
        trip.serviceDate,
        if (day.length == 3) '${day[2]}.${day[1]}.${day[0]}',
        if (departure != null)
          '${departure.hour.toString().padLeft(2, '0')}:${departure.minute.toString().padLeft(2, '0')}',
      ].map((field) => field.toLowerCase()).toList(growable: false);
      return terms.every((term) => fields.any((field) => field.contains(term)));
    }

    final matching =
        _driverAssignments
            .where(
              (trip) =>
                  trip.driverUserId == user.id &&
                  trip.status == DriverAssignmentStatus.scheduled &&
                  trip.serviceDate.compareTo(today) >= 0 &&
                  found(trip),
            )
            .toList()
          ..sort((a, b) {
            final byTime = (a.departureDateTime ?? DateTime(0)).compareTo(
              b.departureDateTime ?? DateTime(0),
            );
            return byTime != 0 ? byTime : a.id.compareTo(b.id);
          });
    final pages = pageCount(matching.length, limit);
    final shown = page.clamp(1, pages);
    return HandoverTripPage(
      items: [
        for (final trip in matching.skip((shown - 1) * limit).take(limit))
          HandoverTrip(
            id: trip.id,
            name: trip.routeLabel,
            serviceDate: trip.serviceDate,
            direction: trip.transportDirection,
            departureAt: trip.departureAt,
            handoverPending: _handoverRequests.any(
              (request) =>
                  request.assignmentId == trip.id &&
                  request.status == 'pending',
            ),
          ),
      ],
      page: shown,
      pages: pages,
      total: matching.length,
    );
  }

  @override
  Future<List<DriverHandoverRequest>> getDriverHandoverRequests(
    String token,
  ) async {
    _checkToken(token);
    final user = _activeUser();
    final today = dateOnly(DateTime.now());
    return _handoverRequests
        .where((r) => r.toDriverId == user.id || r.fromDriverId == user.id)
        .where((r) => r.serviceDate.compareTo(today) >= 0)
        .map(_shownHandover)
        .toList();
  }

  /// A request as it is listed: one nobody answered before its trip left,
  /// or was started, has run out.
  DriverHandoverRequest _shownHandover(DriverHandoverRequest request) {
    if (request.status != 'pending') return request;
    final trip = _driverAssignments
        .where((item) => item.id == request.assignmentId)
        .firstOrNull;
    final open =
        request.serviceDate.compareTo(dateOnly(DateTime.now())) >= 0 &&
        trip?.status == DriverAssignmentStatus.scheduled;
    return open ? request : request.withStatus('expired');
  }

  @override
  Future<DriverHandoverPage> getDriverHandoverPage(
    String token, {
    HandoverQuery query = const HandoverQuery(),
    int page = 1,
    int limit = handoverPageSize,
  }) async {
    _checkToken(token);
    final user = _activeUser();
    final matching =
        _handoverRequests
            .where((r) => r.toDriverId == user.id || r.fromDriverId == user.id)
            .map(_shownHandover)
            .where((r) => query.matches(r, user.id))
            .toList()
          ..sort((a, b) {
            final byAsked = (b.createdAt ?? '').compareTo(a.createdAt ?? '');
            return byAsked != 0 ? byAsked : b.id.compareTo(a.id);
          });
    final pages = pageCount(matching.length, limit);
    final shown = page.clamp(1, pages);
    return DriverHandoverPage(
      items: matching.skip((shown - 1) * limit).take(limit).toList(),
      page: shown,
      pages: pages,
      total: matching.length,
    );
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
    if (request.status != 'pending') {
      throw RepositoryException(
        S.current.errorHandoverResolved,
        statusCode: 409,
        code: 'handover_resolved',
      );
    }
    // A request stays open until the day of its trip is over.
    if (request.serviceDate.compareTo(dateOnly(DateTime.now())) < 0) {
      throw RepositoryException(
        S.current.errorHandoverExpired,
        statusCode: 409,
        code: 'handover_expired',
      );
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
            trip.serviceDate != request.serviceDate ||
            trip.transportDirection != request.direction ||
            trip.status != DriverAssignmentStatus.scheduled) {
          continue;
        }
        final input = DriverAssignmentInput(
          workplaceId: trip.workplaceId,
          name: trip.name,
          driverUserId: request.toDriverId,
          vehicleId: trip.vehicleId,
          serviceDate: trip.serviceDate,
          departureAt: DateTime.parse(trip.departureAt),
          shiftTypeId: trip.shiftTypeId,
          shiftWorkDate: trip.shiftWorkDate,
          transportDirection: trip.transportDirection,
          stops: trip.stops,
          workplaceOffsetMinutes: trip.workplaceOffsetMinutes,
        );
        _validateDemoAssignment(input, exceptId: trip.id);
        // A day taken over by another driver no longer follows its template.
        changed[tripIndex] = _assignmentFromInput(
          trip.id,
          input,
          seriesId: trip.seriesId,
          planId: trip.planId,
          seriesDetached: trip.seriesId != null,
        );
      }
    }
    if (accept && changed.isEmpty) {
      throw RepositoryException(
        S.current.errorHandoverExpired,
        statusCode: 409,
        code: 'handover_expired',
      );
    }
    changed.forEach((index, trip) => _driverAssignments[index] = trip);
    _handoverRequests[index] = request.withStatus(
      accept ? 'accepted' : 'rejected',
      respondedAt: DateTime.now().toUtc().toIso8601String(),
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

  /// Every sick-leave request the signed-in account may see. The app reads
  /// requests a page at a time ([getRequestPage]); this is what the demo
  /// cuts those pages from.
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
    final note = decision == 'pending' ? null : textOrNull(reviewNote);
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
        salaryMonth: r.salaryMonth,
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
        actualStartTime: r.actualStartTime,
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
  final List<TransportStop> _stops = [
    const TransportStop(
      id: 'stop-florenc',
      name: 'Praha · Florenc',
      address: 'Křižíkova 6',
      city: 'Praha',
    ),
    const TransportStop(
      id: 'stop-cerny-most',
      name: 'Černý Most · sektor 4',
      address: 'Chlumecká',
      city: 'Praha',
    ),
  ];
  int _stopSequence = 0;
  int _seriesSequence = 0;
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
  final List<TripSeries> _tripSeries = [];
  final List<UserStopAssignment> _userStops = [];
  final List<TripPlan> _tripPlans = [];
  // Passengers put on a trip, or taken off it, by hand.
  final Map<String, Set<String>> _manualPassengers = {};
  final Map<String, Set<String>> _excludedPassengers = {};
  // The passengers a trip started with.
  final Map<String, List<TransportPassenger>> _frozenPassengers = {};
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
  LiveChannel connectLive(String token) => StreamLiveChannel(
    watchOperationalUpdates(token),
    loadPositions: () => getDriverLocations(token),
    publish: (input) => publishDriverLocation(token, input),
  );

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
    final viewerTrips = _driverAssignments
        .where(
          (trip) =>
              trip.driverUserId == viewer.id &&
              trip.serviceDate == date &&
              trip.status != DriverAssignmentStatus.cancelled,
        )
        .toList();
    final ridersById = <String, TransportPassenger>{
      for (final trip in viewerTrips)
        for (final rider in _frozenPassengers[trip.id] ?? _demoPassengers(trip))
          rider.userId: rider,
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
      final rider = viewer.roles.contains('driver') && user.id != viewer.id
          ? ridersById[user.id]
          : null;
      final passenger = rider != null;
      final stop = rider?.stopId == null
          ? null
          : _stops.where((item) => item.id == rider!.stopId).firstOrNull;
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
      // As on the server, the chief administrator is an administrator.
      if (normalizedRole?.isNotEmpty == true &&
          !person.roleCodes.contains(normalizedRole) &&
          !(normalizedRole == 'admin' &&
              person.roleCodes.contains('super_admin'))) {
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
                trip.id == routeId,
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
  Future<DirectoryPage> getDirectoryPage(
    String token, {
    DirectoryListQuery query = const DirectoryListQuery(),
    String? cursor,
    int? page,
    int limit = peoplePageSize,
  }) async {
    final feed = await getDirectory(
      token,
      role: query.role,
      sameWorkplace: query.sameWorkplace,
      sameShift: query.sameShift,
      passengerOnMyRoute: query.passengerOnMyRoute,
    );
    final search = query.search.trim().toLowerCase();
    final people = feed.items.where((person) {
      if (person.isSelf) return false;
      if (query.userIds != null && !query.userIds!.contains(person.id)) {
        return false;
      }
      if (query.role != null &&
          !person.roleCodes.contains(query.role) &&
          !(query.role == 'admin' &&
              person.roleCodes.contains('super_admin'))) {
        return false;
      }
      if (query.sameWorkplace && !person.sameWorkplace) return false;
      if (query.sameShift && !person.sameShift) return false;
      if (query.passengerOnMyRoute && !person.passengerOnMyRoute) return false;
      return search.isEmpty ||
          _directoryPersonMatches(person, search) ||
          person.roleCodes.any(query.matchRoles.contains);
    }).toList();
    int compareGroups(DirectoryPerson first, DirectoryPerson second) {
      final left = directoryGroupCategory(first.roleCodes);
      final right = directoryGroupCategory(second.roleCodes);
      final byCategory =
          query.groupOrder.indexOf(left) - query.groupOrder.indexOf(right);
      if (byCategory != 0 || left != DirectoryGroupCategory.workplace) {
        return byCategory;
      }
      final a = first.workplaceName, b = second.workplaceName;
      if (a == b) return 0;
      if (a == null) return 1;
      if (b == null) return -1;
      return a.compareTo(b);
    }

    // The feed is ordered by name; that order is kept inside a group.
    if (query.grouped) {
      final position = {
        for (var index = 0; index < people.length; index++)
          people[index].id: index,
      };
      people.sort((first, second) {
        final byGroup = compareGroups(first, second);
        return byGroup != 0
            ? byGroup
            : position[first.id]!.compareTo(position[second.id]!);
      });
    }
    final groups = <DirectoryGroupCount>[];
    if (query.grouped) {
      for (final person in people) {
        final category = directoryGroupCategory(person.roleCodes);
        final name = category == DirectoryGroupCategory.workplace
            ? person.workplaceName
            : null;
        final last = groups.lastOrNull;
        if (last != null &&
            last.category == category &&
            last.workplaceName == name) {
          groups[groups.length - 1] = DirectoryGroupCount(
            category: category,
            workplaceName: name,
            count: last.count + 1,
          );
        } else {
          groups.add(
            DirectoryGroupCount(
              category: category,
              workplaceName: name,
              count: 1,
            ),
          );
        }
      }
    }
    if (page != null) {
      // A numbered page, the way the server cuts it: the last one when a
      // later page is asked for.
      final pages = pageCount(people.length, limit);
      final shown = page.clamp(1, pages);
      return DirectoryPage(
        date: feed.date,
        items: people.skip((shown - 1) * limit).take(limit).toList(),
        total: people.length,
        page: shown,
        pages: pages,
        groups: groups,
      );
    }
    final portion = pageOf(people, cursor, limit, (person) => person.id);
    return DirectoryPage(
      date: feed.date,
      items: portion.items,
      total: people.length,
      nextCursor: portion.nextCursor,
      groups: groups,
    );
  }

  @override
  Future<List<AppUser>> getUsers(String token) async {
    _checkToken(token);
    _requireAdmin();
    return List.unmodifiable(_users.where(_visibleDemoAccount));
  }

  /// The visible accounts in the order the server lists them.
  List<AppUser> _orderedDemoUsers() {
    _requireAdmin();
    return _users.where(_visibleDemoAccount).toList()..sort((first, second) {
      final byName = first.displayName.compareTo(second.displayName);
      return byName != 0 ? byName : first.id.compareTo(second.id);
    });
  }

  /// A list row: the profile without contacts and credentials.
  AppUser _listRow(AppUser user) => AppUser(
    id: user.id,
    login: user.login,
    firstName: user.firstName,
    lastName: user.lastName,
    roles: user.roles,
    city: user.city,
    isHome: user.isHome,
    homeMonthlyFeeMinor: user.homeMonthlyFeeMinor,
    avatarUrl: user.avatarUrl,
    workplaceId: user.workplaceId,
    workplaceName: user.workplaceName,
    employmentStartedOn: user.employmentStartedOn,
    hourlyRateMinor: user.hourlyRateMinor,
    agencyHourlyRateMinor: user.agencyHourlyRateMinor,
    fixedMonthlySalaryMinor: user.fixedMonthlySalaryMinor,
    active: user.active,
  );

  @override
  Future<UserPage> getUserPage(
    String token, {
    UserListQuery query = const UserListQuery(),
    String? cursor,
    int? page,
    int limit = peoplePageSize,
  }) async {
    _checkToken(token);
    final matching = _orderedDemoUsers().where(query.matches).toList();
    if (page != null) {
      final numbered = UserPage.numbered(matching, page, limit);
      return UserPage(
        items: numbered.items.map(_listRow).toList(growable: false),
        total: numbered.total,
        page: numbered.page,
        pages: numbered.pages,
      );
    }
    final portion = pageOf(matching, cursor, limit, (user) => user.id);
    return UserPage(
      items: portion.items.map(_listRow).toList(growable: false),
      total: matching.length,
      nextCursor: portion.nextCursor,
    );
  }

  @override
  Future<AppUser> getUser(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    final user = _users
        .where((item) => item.id == id && _visibleDemoAccount(item))
        .firstOrNull;
    if (user == null) {
      throw RepositoryException(S.current.e11, statusCode: 404);
    }
    return user;
  }

  @override
  Future<UserCounts> getUserCounts(String token) async {
    _checkToken(token);
    _requireAdmin();
    return UserCounts.of(_users.where(_visibleDemoAccount));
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
      // Drivers are paid by the month, and so may a worker be.
      fixedMonthlySalaryMinor: input.fixedMonthlySalaryMinor,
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
    UpdateUserInput input, {
    String? expectedUpdatedAt,
  }) async {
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
      // Drivers are paid by the month, and so may a worker be.
      fixedMonthlySalaryMinor: input.fixedMonthlySalaryMinor,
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
    String? expectedUpdatedAt,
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
        _allSeries.any((series) => series.workplaceId == id) ||
        _driverAssignments.any((trip) => trip.workplaceId == id) ||
        _shiftTypes.any((type) => type.workplaceId == id)) {
      throw RepositoryException(S.current.e16);
    }
    final removed = _workplaces.where((item) => item.id == id).isNotEmpty;
    _workplaces.removeWhere((item) => item.id == id);
    if (!removed) throw RepositoryException(S.current.e17);
  }

  @override
  Future<TransportStopPage> getStopPage(
    String token, {
    String search = '',
    int page = 1,
    int limit = stopsPageSize,
    bool activeOnly = false,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final words = search.trim().toLowerCase().split(RegExp(r'\s+'));
    final today = dateOnly(DateTime.now());
    final found =
        _stops
            .where(
              (stop) =>
                  (!activeOnly || stop.isActive) &&
                  words.every(stop.placeLabel.toLowerCase().contains),
            )
            .map(
              (stop) => TransportStop(
                id: stop.id,
                name: stop.name,
                address: stop.address,
                city: stop.city,
                isActive: stop.isActive,
                userCount: _userStops
                    .where(
                      (item) =>
                          item.stopId == stop.id &&
                          (item.validUntil == null ||
                              item.validUntil!.compareTo(today) >= 0),
                    )
                    .length,
                templateCount:
                    [
                          ..._tripSeries,
                          for (final plan in _tripPlans) ...plan.legs,
                        ]
                        .where(
                          (series) =>
                              series.stops.any((s) => s.stopId == stop.id),
                        )
                        .length,
              ),
            )
            .toList()
          ..sort(
            (left, right) =>
                left.name.toLowerCase().compareTo(right.name.toLowerCase()),
          );
    final pages = found.isEmpty ? 1 : (found.length / limit).ceil();
    final current = page.clamp(1, pages);
    return TransportStopPage(
      items: found.skip((current - 1) * limit).take(limit).toList(),
      page: current,
      pages: pages,
      total: found.length,
    );
  }

  TransportStop _stopFromInput(String id, TransportStopInput input) {
    if (input.name.trim().length < 2 ||
        input.address.trim().length < 2 ||
        input.city.trim().length < 2) {
      throw RepositoryException(S.current.stopFieldsRequired, statusCode: 400);
    }
    return TransportStop(
      id: id,
      name: input.name.trim(),
      address: input.address.trim(),
      city: input.city.trim(),
      isActive: input.isActive,
    );
  }

  @override
  Future<TransportStop> createStop(
    String token,
    TransportStopInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final stop = _stopFromInput('demo-stop-${++_stopSequence}', input);
    _stops.add(stop);
    return stop;
  }

  /// Trips and templates that have not started show a stop as it is now.
  List<TripStop> _currentStops(List<TripStop> stops) => [
    for (final point in stops)
      switch (_stops.where((stop) => stop.id == point.stopId).firstOrNull) {
        final stop? => TripStop(
          stopId: stop.id,
          name: stop.name,
          address: stop.address,
          city: stop.city,
          offsetMinutes: point.offsetMinutes,
          passengerCount: point.passengerCount,
          isActive: stop.isActive,
        ),
        null => point,
      },
  ];

  @override
  Future<TransportStop> updateStop(
    String token,
    String id,
    TransportStopInput input, {
    String? expectedUpdatedAt,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final index = _stops.indexWhere((stop) => stop.id == id);
    if (index < 0) {
      throw RepositoryException(S.current.stopUnavailable, statusCode: 404);
    }
    final stop = _stopFromInput(id, input);
    _stops[index] = stop;
    for (var i = 0; i < _userStops.length; i++) {
      final current = _userStops[i];
      if (current.stopId != id) continue;
      _userStops[i] = UserStopAssignment(
        id: current.id,
        userId: current.userId,
        stopId: id,
        validFrom: current.validFrom,
        validUntil: current.validUntil,
        stopName: stop.name,
        stopAddress: stop.address,
        stopCity: stop.city,
        stopActive: stop.isActive,
      );
    }
    return stop;
  }

  bool _stopInUse(String id) =>
      _userStops.any((item) => item.stopId == id) ||
      _driverAssignments.any(
        (trip) => trip.stops.any((stop) => stop.stopId == id),
      ) ||
      _tripSeries.any((series) => series.stops.any((s) => s.stopId == id)) ||
      _tripPlans.any(
        (plan) => plan.legs.any((leg) => leg.stops.any((s) => s.stopId == id)),
      );

  @override
  Future<void> deleteStop(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    if (!_stops.any((stop) => stop.id == id)) {
      throw RepositoryException(S.current.stopUnavailable, statusCode: 404);
    }
    if (_stopInUse(id)) {
      throw RepositoryException(
        S.current.stopInUse,
        statusCode: 409,
        code: 'stop_in_use',
      );
    }
    _stops.removeWhere((stop) => stop.id == id);
  }

  @override
  Future<TransportStop> mergeStop(
    String token,
    String id,
    String intoId,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final into = _stops.where((stop) => stop.id == intoId).firstOrNull;
    if (into == null || id == intoId || !_stops.any((stop) => stop.id == id)) {
      throw RepositoryException(S.current.stopUnavailable, statusCode: 404);
    }
    bool both(List<TripStop> stops) =>
        stops.any((s) => s.stopId == id) &&
        stops.any((s) => s.stopId == intoId);
    if (_driverAssignments.any((trip) => both(trip.stops)) ||
        _tripSeries.any((series) => both(series.stops)) ||
        _tripPlans.any((plan) => plan.legs.any((leg) => both(leg.stops)))) {
      throw RepositoryException(
        S.current.stopMergeConflict,
        statusCode: 409,
        code: 'stop_merge_conflict',
      );
    }
    for (var i = 0; i < _userStops.length; i++) {
      final current = _userStops[i];
      if (current.stopId != id) continue;
      _userStops[i] = UserStopAssignment(
        id: current.id,
        userId: current.userId,
        stopId: into.id,
        validFrom: current.validFrom,
        validUntil: current.validUntil,
        stopName: into.name,
        stopAddress: into.address,
        stopCity: into.city,
      );
    }
    List<TripStop> moved(List<TripStop> stops) => [
      for (final point in stops)
        point.stopId == id ? TripStop.of(into, point.offsetMinutes) : point,
    ];
    for (var i = 0; i < _driverAssignments.length; i++) {
      final trip = _driverAssignments[i];
      if (trip.stops.any((s) => s.stopId == id)) {
        _driverAssignments[i] = trip.withRiders(
          stops: moved(trip.stops),
          passengerCount: trip.passengerCount,
        );
      }
    }
    _stops.removeWhere((stop) => stop.id == id);
    return into;
  }

  UserStopAssignment? _stopOf(String userId, String date) => _userStops
      .where(
        (item) =>
            item.userId == userId &&
            item.validFrom.compareTo(date) <= 0 &&
            (item.validUntil == null || item.validUntil!.compareTo(date) >= 0),
      )
      .firstOrNull;

  UserStopAssignment _withToday(UserStopAssignment item) {
    final today = dateOnly(DateTime.now());
    return UserStopAssignment(
      id: item.id,
      userId: item.userId,
      stopId: item.stopId,
      validFrom: item.validFrom,
      validUntil: item.validUntil,
      stopName: item.stopName,
      stopAddress: item.stopAddress,
      stopCity: item.stopCity,
      stopActive: item.stopActive,
      isCurrent:
          item.validFrom.compareTo(today) <= 0 &&
          (item.validUntil == null || item.validUntil!.compareTo(today) >= 0),
    );
  }

  @override
  Future<List<UserStopAssignment>> getUserStops(
    String token,
    String userId,
  ) async {
    _checkToken(token);
    _requireAdmin();
    return List.unmodifiable(
      _userStops.where((item) => item.userId == userId).map(_withToday).toList()
        ..sort((left, right) => right.validFrom.compareTo(left.validFrom)),
    );
  }

  @override
  Future<UserStopAssignment> setUserStop(
    String token,
    String userId, {
    required String stopId,
    String? validFrom,
    String? validUntil,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final user = _users.where((item) => item.id == userId).firstOrNull;
    if (user == null) throw RepositoryException(S.current.e20);
    // A stop belongs to a worker, whatever the workplace.
    if (!user.roles.contains('worker')) {
      throw RepositoryException(S.current.stopWorkerOnly);
    }
    final stop = _stops
        .where((item) => item.id == stopId && item.isActive)
        .firstOrNull;
    if (stop == null) throw RepositoryException(S.current.stopUnavailable);
    final from = validFrom?.trim().isNotEmpty == true
        ? validFrom!.trim()
        : dateOnly(DateTime.now());
    final until = validUntil?.trim().isNotEmpty == true
        ? validUntil!.trim()
        : null;
    if (until != null && until.compareTo(from) < 0) {
      throw RepositoryException(S.current.e23);
    }
    if (!_isDemoDate(from) || (until != null && !_isDemoDate(until))) {
      throw RepositoryException(S.current.e24);
    }
    String shifted(String date, int days) =>
        dateOnly(DateTime.parse(date).add(Duration(days: days)));
    UserStopAssignment period(
      UserStopAssignment item, {
      String? start,
      String? end,
      bool open = false,
    }) => UserStopAssignment(
      id: item.id,
      userId: item.userId,
      stopId: item.stopId,
      validFrom: start ?? item.validFrom,
      validUntil: open ? null : end ?? item.validUntil,
      stopName: item.stopName,
      stopAddress: item.stopAddress,
      stopCity: item.stopCity,
      stopActive: item.stopActive,
    );
    // Only the days of the new period change; earlier ones keep their stop.
    final kept = <UserStopAssignment>[];
    for (final previous in _userStops) {
      final overlaps =
          previous.userId == userId &&
          (previous.validUntil == null ||
              previous.validUntil!.compareTo(from) >= 0) &&
          (until == null || until.compareTo(previous.validFrom) >= 0);
      if (!overlaps) {
        kept.add(previous);
        continue;
      }
      final startsBefore = previous.validFrom.compareTo(from) < 0;
      final endsAfter =
          until != null &&
          (previous.validUntil == null ||
              previous.validUntil!.compareTo(until) > 0);
      if (startsBefore) kept.add(period(previous, end: shifted(from, -1)));
      if (endsAfter) {
        kept.add(
          UserStopAssignment(
            id: 'demo-user-stop-${++_stopSequence}',
            userId: userId,
            stopId: previous.stopId,
            validFrom: shifted(until, 1),
            validUntil: previous.validUntil,
            stopName: previous.stopName,
            stopAddress: previous.stopAddress,
            stopCity: previous.stopCity,
          ),
        );
      }
    }
    final assignment = UserStopAssignment(
      id: 'demo-user-stop-${++_stopSequence}',
      userId: userId,
      stopId: stop.id,
      validFrom: from,
      validUntil: until,
      stopName: stop.name,
      stopAddress: stop.address,
      stopCity: stop.city,
    );
    _userStops
      ..clear()
      ..addAll(kept)
      ..add(assignment);
    return _withToday(assignment);
  }

  @override
  Future<void> endUserStop(
    String token,
    String userId,
    String assignmentId,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final index = _userStops.indexWhere(
      (item) => item.id == assignmentId && item.userId == userId,
    );
    if (index < 0) throw RepositoryException(S.current.e25);
    final current = _userStops[index];
    final today = dateOnly(DateTime.now());
    if (current.validFrom.compareTo(today) >= 0) {
      _userStops.removeAt(index);
      return;
    }
    _userStops[index] = UserStopAssignment(
      id: current.id,
      userId: current.userId,
      stopId: current.stopId,
      validFrom: current.validFrom,
      validUntil: dateOnly(
        DateTime.parse(today).subtract(const Duration(days: 1)),
      ),
      stopName: current.stopName,
      stopAddress: current.stopAddress,
      stopCity: current.stopCity,
    );
  }

  @override
  Future<UserStopAssignment?> getMyStop(String token) async {
    _checkToken(token);
    final user = _activeUser();
    final current = _stopOf(user.id, dateOnly(DateTime.now()));
    return current == null ? null : _withToday(current);
  }

  /// Who rides [trip]: for a trip of a shift, the people who work that shift
  /// at its workplace that day - the chosen people of its commute, or
  /// everybody whose stop it passes; without a shift, the people of the
  /// workplace at its stops. People put on by hand stay, people taken off
  /// by hand stay off.
  List<TransportPassenger> _demoPassengers(DriverAssignment trip) {
    final plan = _tripPlans.where((item) => item.id == trip.planId).firstOrNull;
    final members = plan?.members.map((member) => member.id).toSet();
    final excluded = _excludedPassengers[trip.id] ?? const <String>{};
    final manual = _manualPassengers[trip.id] ?? const <String>{};
    final stopIds = trip.stops.map((stop) => stop.stopId).toSet();
    final result = <TransportPassenger>[];
    for (final worker in _users.where(
      (user) => user.active && user.roles.contains('worker'),
    )) {
      if (excluded.contains(worker.id)) continue;
      final own = _stopOf(worker.id, trip.serviceDate);
      final onTrip = own != null && stopIds.contains(own.stopId);
      var requiredAt = '';
      var transportDate = trip.serviceDate;
      if (!manual.contains(worker.id)) {
        if (members != null
            ? !members.contains(worker.id)
            : worker.workplaceId != trip.workplaceId) {
          continue;
        }
        if (trip.shiftTypeId == null || trip.shiftWorkDate == null) {
          if (!onTrip) continue;
        } else {
          final date = DateTime.parse(trip.shiftWorkDate!);
          final day = _buildSchedule(worker, date, 1).items.single;
          var shift = day.baseShift?.id == trip.shiftTypeId
              ? day.baseShift
              : null;
          for (final extra in day.approvedExtras) {
            shift ??= _shiftTypes
                .where(
                  (type) =>
                      type.id == trip.shiftTypeId &&
                      type.name == extra.shiftTypeName,
                )
                .firstOrNull;
          }
          if (shift == null) continue;
          // Without chosen people, a stop elsewhere means another trip.
          if (members == null && own != null && !onTrip) continue;
          final minutes = parseClockMinutes(shift.startTime) ?? 0;
          final start = DateTime(
            date.year,
            date.month,
            date.day,
            minutes ~/ 60,
            minutes % 60,
          );
          final need = trip.inbound
              ? start
              : start.add(Duration(minutes: shift.durationMinutes));
          requiredAt =
              '${need.hour.toString().padLeft(2, '0')}:${need.minute.toString().padLeft(2, '0')}';
          transportDate = dateOnly(need);
        }
      }
      result.add(
        TransportPassenger(
          userId: worker.id,
          fullName: worker.displayName,
          login: worker.login,
          phone: worker.phone,
          address: worker.address,
          city: worker.city,
          stopId: onTrip ? own.stopId : null,
          stopName: onTrip ? own.stopName : null,
          ownStopId: own?.stopId,
          ownStopName: own?.stopName,
          source: manual.contains(worker.id) ? 'manual' : 'auto',
          problem: onTrip
              ? null
              : own == null
              ? 'no_stop'
              : 'stop_not_in_trip',
          workplaceName: trip.workplaceName,
          workplaceAddress: trip.workplaceAddress,
          workplaceCity: trip.workplaceCity,
          transportDate: transportDate,
          requiredAt: requiredAt,
        ),
      );
    }
    return result;
  }

  /// A trip as the signed-in person sees it: who boards where and, for a
  /// passenger, the stop of their own.
  DriverAssignment _forReader(DriverAssignment trip) {
    // A started trip keeps the passengers it started with.
    final riders = _frozenPassengers[trip.id] ?? _demoPassengers(trip);
    final mine = riders
        .where((rider) => rider.userId == _activeUser().id)
        .firstOrNull;
    return trip.withRiders(
      stops: [
        for (final stop
            in trip.frozenAt == null ? _currentStops(trip.stops) : trip.stops)
          TripStop(
            stopId: stop.stopId,
            name: stop.name,
            address: stop.address,
            city: stop.city,
            offsetMinutes: stop.offsetMinutes,
            isActive: stop.isActive,
            passengerCount: riders
                .where((rider) => rider.stopId == stop.stopId)
                .length,
          ),
      ],
      passengerCount: riders.length,
      isPassenger: mine != null,
      myStopId: mine?.stopId,
    );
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
    if (assignment.status == DriverAssignmentStatus.cancelled) return [];
    return _frozenPassengers[assignment.id] ?? _demoPassengers(assignment);
  }

  @override
  Future<List<TransportPassenger>> previewTransportPassengers(
    String token, {
    required String workplaceId,
    required String serviceDate,
    required String transportDirection,
    String? shiftTypeId,
    String? shiftWorkDate,
    String departureTime = '00:00',
    int workplaceOffsetMinutes = 0,
    List<String> stopIds = const [],
  }) async {
    _checkToken(token);
    _requireAdmin();
    final workplace = _workplaces
        .where((item) => item.id == workplaceId)
        .firstOrNull;
    if (workplace == null) throw RepositoryException(S.current.e26);
    return _demoPassengers(
      DriverAssignment(
        id: '',
        stops: [
          for (final id in stopIds)
            TripStop(stopId: id, name: '', offsetMinutes: 0),
        ],
        shiftTypeId: shiftTypeId,
        shiftWorkDate: shiftTypeId == null
            ? null
            : shiftWorkDate ?? serviceDate,
        transportDirection: transportDirection,
        workplaceId: workplace.id,
        workplaceName: workplace.name,
        workplaceAddress: workplace.address ?? '',
        workplaceCity: workplace.city ?? '',
        driverUserId: '',
        driverName: '',
        vehicleId: '',
        vehicleRegistrationPlate: '',
        vehicleDisplayName: '',
        vehicleKind: 'bus',
        vehicleCapacity: 0,
        serviceDate: serviceDate,
        departureAt: '',
        status: DriverAssignmentStatus.scheduled,
      ),
    );
  }

  DriverAssignment _editableTrip(String id) {
    final trip = _driverAssignments.where((item) => item.id == id).firstOrNull;
    if (trip == null) throw RepositoryException(S.current.e31, statusCode: 404);
    if (trip.status != DriverAssignmentStatus.scheduled) {
      throw RepositoryException(
        S.current.tripPassengersFinal,
        statusCode: 409,
        code: 'trip_passengers_final',
      );
    }
    return trip;
  }

  @override
  Future<List<TransportPassenger>> addTripPassenger(
    String token,
    String assignmentId,
    String userId, {
    String? stopId,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final trip = _editableTrip(assignmentId);
    (_excludedPassengers[trip.id] ??= {}).remove(userId);
    (_manualPassengers[trip.id] ??= {}).add(userId);
    return _demoPassengers(trip);
  }

  @override
  Future<List<TransportPassenger>> removeTripPassenger(
    String token,
    String assignmentId,
    String userId,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final trip = _editableTrip(assignmentId);
    (_manualPassengers[trip.id] ??= {}).remove(userId);
    (_excludedPassengers[trip.id] ??= {}).add(userId);
    return _demoPassengers(trip);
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
    VehicleInput input, {
    String? expectedUpdatedAt,
  }) async {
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
      throw RepositoryException(
        S.current.errorVehicleHasTrips,
        statusCode: 409,
      );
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
    String? vehicleId,
    DriverAssignmentStatus? status,
    TripScope? scope,
    bool special = false,
    String search = '',
    int? page,
    int limit = tripPageSize,
  }) async {
    _checkToken(token);
    final user = _activeUser();
    final first = dateOnly(from);
    final last = dateOnly(to);
    // What is not an ordinary day is asked for a year ahead: the days of
    // standing trips are made no further than the server keeps them ready.
    final horizon = _demoHorizon;
    _materializeTripSeries(from, special && to.isAfter(horizon) ? horizon : to);
    final terms = searchTerms(search);
    // As the server searches: what the trip is called, where and with whom
    // it goes, and its day in both spellings.
    bool found(DriverAssignment trip) {
      if (terms.isEmpty) return true;
      final day = trip.serviceDate.split('-');
      final fields = [
        trip.name ?? '',
        trip.workplaceName,
        trip.driverName,
        trip.vehicleDisplayName,
        trip.shiftTypeName ?? '',
        trip.serviceDate,
        if (day.length == 3) '${day[2]}.${day[1]}.${day[0]}',
      ].map((field) => field.toLowerCase()).toList(growable: false);
      return terms.every((term) => fields.any((field) => field.contains(term)));
    }

    final items =
        _driverAssignments
            .where((assignment) {
              if (assignment.serviceDate.compareTo(first) < 0 ||
                  assignment.serviceDate.compareTo(last) > 0) {
                return false;
              }
              if (scope != null && !scope.holds(assignment)) return false;
              if (special &&
                  assignment.seriesId != null &&
                  !assignment.seriesDetached &&
                  assignment.status == DriverAssignmentStatus.scheduled) {
                return false;
              }
              if (!found(assignment)) return false;
              if (driverUserId != null &&
                  assignment.driverUserId != driverUserId) {
                return false;
              }
              if (vehicleId != null && assignment.vehicleId != vehicleId) {
                return false;
              }
              if (status != null && assignment.status != status) {
                return false;
              }
              return true;
            })
            .map(_forReader)
            // An administrator sees every trip, a driver the trips he drives,
            // a worker the trips he rides.
            .where(
              (trip) =>
                  user.isAdmin ||
                  (user.roles.contains('driver') &&
                      trip.driverUserId == user.id) ||
                  trip.isPassenger,
            )
            .toList()
          ..sort((left, right) {
            final byTime = left.departureAt.compareTo(right.departureAt);
            return byTime != 0 ? byTime : left.id.compareTo(right.id);
          });
    if (page == null) {
      return DriverAssignmentSchedule(from: first, to: last, items: items);
    }
    final pages = pageCount(items.length, limit);
    final shown = page.clamp(1, pages);
    return DriverAssignmentSchedule(
      from: first,
      to: last,
      items: items.skip((shown - 1) * limit).take(limit).toList(),
      page: shown,
      pages: pages,
      total: items.length,
    );
  }

  @override
  Future<List<DriverAssignment>> getPassengerTrips(
    String token, {
    required String userId,
    required DateTime from,
    required DateTime to,
  }) async {
    _checkToken(token);
    if (!_activeUser().isAdmin) {
      throw const RepositoryException('Forbidden', statusCode: 403);
    }
    final first = dateOnly(from);
    final last = dateOnly(to);
    _materializeTripSeries(from, to);
    final items = <DriverAssignment>[];
    for (final trip in _driverAssignments) {
      if (trip.serviceDate.compareTo(first) < 0 ||
          trip.serviceDate.compareTo(last) > 0) {
        continue;
      }
      final riders = _frozenPassengers[trip.id] ?? _demoPassengers(trip);
      final rider = riders.where((item) => item.userId == userId).firstOrNull;
      if (rider == null) continue;
      items.add(
        trip.withRiders(
          stops: _forReader(trip).stops,
          passengerCount: riders.length,
          isPassenger: true,
          myStopId: rider.stopId,
        ),
      );
    }
    return items
      ..sort((left, right) => left.departureAt.compareTo(right.departureAt));
  }

  /// How far ahead the server keeps the days of standing trips ready.
  static const _demoHorizonDays = 42;

  DateTime get _demoHorizon {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + _demoHorizonDays);
  }

  /// A standing trip with its coming days changed and cancelled by hand
  /// counted, as the server sends it.
  TripSeries _withDayCounts(TripSeries series) {
    final now = DateTime.now();
    final today = dateOnly(now);
    final days = _driverAssignments.where((trip) => trip.seriesId == series.id);
    return series.withDayCounts(
      changed: days
          .where(
            (trip) =>
                trip.seriesDetached &&
                trip.status == DriverAssignmentStatus.scheduled &&
                trip.departureDateTime?.isAfter(now) == true,
          )
          .length,
      cancelled: days
          .where(
            (trip) =>
                trip.status == DriverAssignmentStatus.cancelled &&
                trip.serviceDate.compareTo(today) >= 0,
          )
          .length,
    );
  }

  @override
  Future<TripCalendar> getTripCalendar(
    String token, {
    required TripScope scope,
    required DateTime from,
    required DateTime to,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final horizon = _demoHorizon;
    _materializeTripSeries(today, horizon);
    final series = _allSeries
        .where(
          (item) => scope.seriesId != null
              ? item.id == scope.seriesId && item.mode == 'weekdays'
              : item.planId == scope.planId,
        )
        .toList();
    if (series.isEmpty) {
      throw RepositoryException(S.current.tripSeriesNotFound, statusCode: 404);
    }
    final first = dateOnly(from);
    final last = dateOnly(to);
    bool within(String date) =>
        date.compareTo(first) >= 0 && date.compareTo(last) <= 0;
    final trips = <String, int>{};
    final editable = <String, int>{};
    final planned = <String, int>{};
    final changed = <String>{};
    final cancelled = <String>{};
    final times = <String, String>{};
    void count(Map<String, int> counts, String date) =>
        counts[date] = (counts[date] ?? 0) + 1;
    // The first departure of a day.
    void leavesAt(String date, DateTime? departure) {
      if (departure == null) return;
      final time =
          '${departure.hour.toString().padLeft(2, '0')}:${departure.minute.toString().padLeft(2, '0')}';
      final known = times[date];
      if (known == null || time.compareTo(known) < 0) times[date] = time;
    }

    // The trips that exist.
    for (final trip in _driverAssignments) {
      if (!scope.holds(trip) || !within(trip.serviceDate)) continue;
      count(trips, trip.serviceDate);
      leavesAt(trip.serviceDate, trip.departureDateTime);
      if (trip.status == DriverAssignmentStatus.cancelled) {
        cancelled.add(trip.serviceDate);
      }
      if (trip.seriesDetached) changed.add(trip.serviceDate);
      if (trip.status == DriverAssignmentStatus.scheduled &&
          trip.frozenAt == null &&
          trip.departureDateTime?.isAfter(now) == true) {
        count(editable, trip.serviceDate);
      }
    }
    for (final item in series) {
      // Days taken off by hand.
      for (final entry in item.dateTimes.entries) {
        final day = DateTime.tryParse(entry.key);
        if (entry.value != null || day == null) continue;
        final leaves = dateOnly(
          DateTime(day.year, day.month, day.day + item.serviceDayOffset),
        );
        if (within(leaves)) cancelled.add(leaves);
      }
      // Days beyond the horizon are not made yet.
      for (final (day, departure) in _comingSeriesDays(item, from, to)) {
        final leaves = dateOnly(departure);
        if (!within(leaves)) continue;
        final id = _seriesTripId(item, day);
        if (_driverAssignments.any((trip) => trip.id == id)) continue;
        count(trips, leaves);
        leavesAt(leaves, departure);
        count(planned, leaves);
        count(editable, leaves);
      }
    }
    return TripCalendar(
      from: first,
      to: last,
      horizonUntil: dateOnly(horizon),
      calendarUntil: dateOnly(
        DateTime(today.year, today.month, today.day + 366),
      ),
      days: {
        for (final date in {...trips.keys, ...cancelled})
          date: TripCalendarDay(
            date: date,
            trips: trips[date] ?? 0,
            editable: editable[date] ?? 0,
            planned: planned[date] ?? 0,
            changed: changed.contains(date),
            cancelled: cancelled.contains(date),
            time: times[date],
          ),
      },
    );
  }

  @override
  Future<TransportSummary> getTransportSummary(String token) async {
    _checkToken(token);
    _requireAdmin();
    final now = DateTime.now();
    final today = dateOnly(now);
    return TransportSummary(
      date: today,
      horizonUntil: dateOnly(_demoHorizon),
      calendarUntil: dateOnly(DateTime(now.year, now.month, now.day + 366)),
      standingTrips: _tripSeries.where((series) => series.isActive).length,
      plans: _tripPlans.length,
      specialTrips: _driverAssignments
          .where(
            (trip) =>
                trip.status == DriverAssignmentStatus.scheduled &&
                trip.serviceDate.compareTo(today) >= 0 &&
                (trip.seriesId == null || trip.seriesDetached),
          )
          .length,
      issues: _demoIssues().length,
    );
  }

  @override
  Future<AdminOverview?> getAdminOverview(
    String token, {
    int days = overviewDefaultDays,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final from = DateTime(today.year, today.month, today.day - (days - 1));
    DateTime dayOf(String date) => DateTime.parse(date);
    bool over(String date, String startTime, int durationMinutes) {
      final start = parseClockMinutes(startTime);
      if (start == null) return false;
      final day = dayOf(date);
      return !DateTime(
        day.year,
        day.month,
        day.day,
        0,
        start + durationMinutes,
      ).isAfter(now);
    }

    final daily = {
      for (var offset = 0; offset < days; offset++)
        dateOnly(DateTime(from.year, from.month, from.day + offset)): (
          planned: 0,
          worked: 0,
          overtime: 0,
        ),
    };
    var scheduled = 0, working = 0, sick = 0, vacation = 0, missed = 0, off = 0;
    final lines = <String, OverviewShiftLine>{};
    final places =
        <
          String,
          ({
            String? id,
            String? name,
            Set<String> people,
            int planned,
            int worked,
          })
        >{};
    final overtime = <OverviewOvertime>[];
    // The schedules of those who work by one: active workers. A driver is
    // paid a fixed salary and has none.
    for (final user in _users.where(
      (user) =>
          user.active &&
          user.roles.contains('worker') &&
          !user.roles.contains('driver') &&
          _visibleDemoAccount(user),
    )) {
      var extraMinutes = 0;
      for (final day in _buildSchedule(user, from, days).items) {
        final away = const {
          'no_show',
          'sick_leave',
          'vacation',
        }.contains(day.absenceReason);
        // What a missed day would have held is not worked out here: the
        // demo counts the shifts that are on the schedule as it stands.
        final shifts = [
          if (day.baseShift case final shift?)
            (
              id: shift.id,
              name: shift.name,
              start: shift.startTime,
              minutes: shift.durationMinutes,
              paid: shift.paidDurationMinutes,
            ),
          for (final extra in day.approvedExtras)
            if (extra.startTime != null && extra.durationMinutes != null)
              (
                id: 'extra:${extra.shiftTypeName}',
                name: extra.shiftTypeName,
                start: extra.startTime!,
                minutes: extra.durationMinutes!,
                paid: extra.paidDurationMinutes,
              ),
        ];
        var planned = 0, worked = 0;
        for (final shift in shifts) {
          planned += shift.paid;
          if (!away && over(day.date, shift.start, shift.minutes)) {
            worked += shift.paid;
          }
        }
        final extra = away ? 0 : day.overtimeMinutes;
        final total = daily[day.date];
        if (total != null) {
          daily[day.date] = (
            planned: total.planned + planned,
            worked: total.worked + worked,
            overtime: total.overtime + extra,
          );
        }
        extraMinutes += extra;
        if (planned > 0) {
          final key = user.workplaceId ?? '';
          final place =
              places[key] ??
              (
                id: user.workplaceId,
                name: day.workplaceName ?? user.workplaceName,
                people: <String>{},
                planned: 0,
                worked: 0,
              );
          place.people.add(user.id);
          places[key] = (
            id: place.id,
            name: place.name,
            people: place.people,
            planned: place.planned + planned,
            worked: place.worked + worked,
          );
        }
        if (day.date != dateOnly(today)) continue;
        final atWork = !away && shifts.isNotEmpty;
        switch (day.absenceReason) {
          case 'sick_leave':
            sick += 1;
          case 'vacation':
            vacation += 1;
          case 'no_show':
            missed += 1;
          default:
            atWork ? working += 1 : off += 1;
        }
        if (shifts.isNotEmpty) scheduled += 1;
        for (final shift in shifts) {
          final key = '${shift.id}@${shift.start}+${shift.minutes}';
          final line = lines[key];
          final end =
              ((parseClockMinutes(shift.start) ?? 0) + shift.minutes) % 1440;
          lines[key] = OverviewShiftLine(
            shiftTypeId: shift.id,
            name: shift.name,
            startTime: shift.start,
            endTime:
                '${(end ~/ 60).toString().padLeft(2, '0')}:${(end % 60).toString().padLeft(2, '0')}',
            scheduled: (line?.scheduled ?? 0) + 1,
            working: (line?.working ?? 0) + (atWork ? 1 : 0),
          );
        }
      }
      if (extraMinutes > 0) {
        overtime.add(
          OverviewOvertime(
            userId: user.id,
            fullName: user.displayName,
            minutes: extraMinutes,
          ),
        );
      }
    }

    final month = DateTime(today.year, today.month);
    final payroll = _buildPayrollReport(
      from: month,
      to: DateTime(today.year, today.month + 1, 0),
      includeAgency: true,
    );
    var payable = 0, advances = 0, housing = 0, deducted = 0;
    for (final row in payroll.items.where(
      (row) => _users.any(
        (user) => user.id == row.userId && _visibleDemoAccount(user),
      ),
    )) {
      payable += row.workerTotalIncomeMinor;
      advances += row.advanceDeductionMinor;
      housing += row.housingDeductionMinor;
      deducted += row.salaryDeductionMinor;
    }

    final requests = await _visibleRequests(token);
    final monday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );
    final firstWeek = DateTime(monday.year, monday.month, monday.day - 49);
    final asked = [
      for (final request in requests)
        if (DateTime.tryParse(request.askedAt ?? '')?.toLocal() case final at?)
          (request: request, at: at),
    ];
    final recent = asked.where((entry) => !entry.at.isBefore(firstWeek));
    final waiting = requests.where((request) => request.status == 'pending');
    final counts = RequestCounts.of(requests);
    final all = daily.values;
    return AdminOverview(
      date: dateOnly(today),
      days: days,
      from: dateOnly(from),
      to: dateOnly(today),
      today: OverviewToday(
        scheduled: scheduled,
        working: working,
        sickLeave: sick,
        vacation: vacation,
        noShow: missed,
        off: off,
        shifts: lines.values.toList()
          ..sort((a, b) => a.startTime.compareTo(b.startTime)),
      ),
      hours: OverviewHours(
        plannedMinutes: all.fold(0, (sum, day) => sum + day.planned),
        workedMinutes: all.fold(0, (sum, day) => sum + day.worked),
        overtimeMinutes: all.fold(0, (sum, day) => sum + day.overtime),
        daily: [
          for (final entry in daily.entries)
            OverviewDay(
              date: entry.key,
              plannedMinutes: entry.value.planned,
              workedMinutes: entry.value.worked,
              overtimeMinutes: entry.value.overtime,
            ),
        ],
      ),
      workplaces: [
        for (final place in places.values)
          OverviewWorkplace(
            workplaceId: place.id,
            name: place.name,
            people: place.people.length,
            plannedMinutes: place.planned,
            workedMinutes: place.worked,
          ),
      ]..sort((a, b) => b.plannedMinutes.compareTo(a.plannedMinutes)),
      overtimeTop: (overtime..sort((a, b) => b.minutes.compareTo(a.minutes)))
          .take(5)
          .toList(),
      payroll: OverviewPayroll(
        month: dateOnly(month).substring(0, 7),
        currency: payroll.currency,
        accruedMinor: payable + advances + housing + deducted,
        payableMinor: payable,
        advanceMinor: advances,
        housingMinor: housing,
        deductionMinor: deducted,
      ),
      requests: OverviewRequests(
        pending: counts.pending,
        pendingAdvance: counts.advance,
        pendingShift: counts.shift,
        pendingOvertime: counts.overtime,
        pendingSickLeave: counts.sickLeave,
        olderThanTwoDays: waiting
            .where(
              (request) =>
                  DateTime.tryParse(
                    request.askedAt ?? '',
                  )?.isBefore(now.subtract(const Duration(days: 2))) ??
                  false,
            )
            .length,
        weekly: [
          for (var week = 0; week < 8; week++)
            () {
              final start = DateTime(
                firstWeek.year,
                firstWeek.month,
                firstWeek.day + 7 * week,
              );
              final end = DateTime(start.year, start.month, start.day + 7);
              int of(RequestKind kind) => recent
                  .where(
                    (entry) =>
                        entry.request.kind == kind &&
                        !entry.at.isBefore(start) &&
                        entry.at.isBefore(end),
                  )
                  .length;
              return OverviewWeek(
                weekStart: dateOnly(start),
                advance: of(RequestKind.advance),
                shift: of(RequestKind.shift),
                overtime: of(RequestKind.overtime),
                sickLeave: of(RequestKind.sickLeave),
              );
            }(),
        ],
        reviewed: recent
            .where((entry) => entry.request.status != 'pending')
            .length,
        approved: recent
            .where((entry) => entry.request.status == 'approved')
            .length,
      ),
    );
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
    final day = DateTime.parse(input.serviceDate);
    // A departure is kept to the minute, on the day it is asked for.
    final dated = DriverAssignmentInput(
      workplaceId: input.workplaceId,
      name: input.name,
      shiftTypeId: input.shiftTypeId,
      shiftWorkDate: input.shiftWorkDate,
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
      stops: input.stops,
      workplaceOffsetMinutes: input.workplaceOffsetMinutes,
    );
    _validateDemoAssignment(dated);
    final assignment = _assignmentFromInput(
      'demo-assignment-${_driverAssignments.length + 1}',
      dated,
    );
    _driverAssignments.add(assignment);
    return _forReader(assignment);
  }

  @override
  Future<DriverAssignment> updateDriverAssignment(
    String token,
    String id,
    DriverAssignmentInput input, {
    String? expectedUpdatedAt,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final index = _driverAssignments.indexWhere((item) => item.id == id);
    if (index < 0) throw RepositoryException(S.current.e31);
    final current = _driverAssignments[index];
    if (current.status == DriverAssignmentStatus.completed) {
      throw RepositoryException(S.current.e32);
    }
    _validateDemoAssignment(input, exceptId: id);
    final assignment = _assignmentFromInput(
      id,
      input,
      seriesId: current.seriesId,
      planId: current.planId,
      seriesDetached: current.seriesId != null,
    );
    _driverAssignments[index] = assignment;
    return _forReader(assignment);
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
    final cancelled = current.withStatus(DriverAssignmentStatus.cancelled);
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
      throw RepositoryException('');
    }
    _driverAssignments.removeAt(index);
    _skipSeriesDay(assignment);
    return assignment;
  }

  /// How far ahead the days of templates are kept, as on the server.
  static const _tripSeriesHorizonDays = 42;

  /// Every template: the ones by days of the week and the legs of commutes
  /// by schedule.
  Iterable<TripSeries> get _allSeries => [
    ..._tripSeries,
    for (final plan in _tripPlans) ...plan.legs,
  ];

  /// A removed day of a template stays without a trip: the template notes
  /// its date as a day off. A trip that was driven has no day left to skip.
  void _skipSeriesDay(DriverAssignment trip) {
    if (trip.seriesId == null ||
        trip.status == DriverAssignmentStatus.completed) {
      return;
    }
    // The id of a day ends with its shift day.
    final date = trip.id.substring(trip.id.length - 10);
    TripSeries skipped(TripSeries series) => series.id == trip.seriesId
        ? series.withDateTimes({...series.dateTimes, date: null})
        : series;
    for (var index = 0; index < _tripSeries.length; index++) {
      _tripSeries[index] = skipped(_tripSeries[index]);
    }
    for (var index = 0; index < _tripPlans.length; index++) {
      final plan = _tripPlans[index];
      _tripPlans[index] = TripPlan(
        id: plan.id,
        name: plan.name,
        workplaceId: plan.workplaceId,
        workplaceName: plan.workplaceName,
        validFrom: plan.validFrom,
        validUntil: plan.validUntil,
        members: plan.members,
        legs: [for (final leg in plan.legs) skipped(leg)],
      );
    }
  }

  String _seriesTripId(TripSeries series, DateTime day) =>
      'series-${series.id}-${dateOnly(day)}';

  DriverAssignmentInput _seriesDayInput(
    TripSeries series,
    DateTime day,
    DateTime departure,
  ) => DriverAssignmentInput(
    workplaceId: series.workplaceId,
    name: series.name,
    shiftTypeId: series.shiftTypeId,
    shiftWorkDate: series.shiftTypeId == null ? null : dateOnly(day),
    transportDirection: series.transportDirection,
    driverUserId: series.driverUserId ?? '',
    vehicleId: series.vehicleId ?? '',
    serviceDate: dateOnly(departure),
    departureAt: departure,
    stops: series.stops,
    workplaceOffsetMinutes: series.workplaceOffsetMinutes,
  );

  /// Whether a leg of a commute by schedule has somebody to carry on [day]:
  /// one of its people works its shift then.
  bool _legHasRiders(TripSeries leg, DateTime day) {
    final plan = _tripPlans.where((item) => item.id == leg.planId).firstOrNull;
    if (plan == null) return false;
    return plan.members.any((member) {
      final user = _users
          .where((item) => item.id == member.id && item.active)
          .firstOrNull;
      if (user == null) return false;
      final scheduled = _buildSchedule(user, day, 1).items.single;
      return scheduled.baseShift?.id == leg.shiftTypeId ||
          scheduled.approvedExtras.any(
            (extra) =>
                _shiftTypes
                    .where((type) => type.id == leg.shiftTypeId)
                    .firstOrNull
                    ?.name ==
                extra.shiftTypeName,
          );
    });
  }

  /// The shift days of [series] between two dates whose departure is still
  /// ahead, with that departure. A leg of a commute by schedule runs only on
  /// days somebody rides.
  Iterable<(DateTime, DateTime)> _comingSeriesDays(
    TripSeries series,
    DateTime from,
    DateTime to,
  ) sync* {
    if (!series.isActive ||
        series.driverUserId == null ||
        series.vehicleId == null) {
      return;
    }
    final now = DateTime.now();
    // A trip home after an overnight shift belongs to an earlier shift day,
    // one that leaves the evening before a shift to the following day.
    final last = DateTime(to.year, to.month, to.day + 1);
    for (
      var day = DateTime(from.year, from.month, from.day - 2);
      !day.isAfter(last);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      final departure = series.departureOn(day);
      if (departure == null || !departure.isAfter(now)) continue;
      if (series.mode == 'schedule' && !_legHasRiders(series, day)) continue;
      yield (day, departure);
    }
  }

  /// Makes the daily trips of templates that are missing between two dates,
  /// the way the server does before trips are read.
  void _materializeTripSeries(DateTime from, DateTime to) {
    for (final series in _allSeries) {
      for (final (day, departure) in _comingSeriesDays(series, from, to)) {
        final id = _seriesTripId(series, day);
        if (_driverAssignments.any((trip) => trip.id == id)) continue;
        _driverAssignments.add(
          _assignmentFromInput(
            id,
            _seriesDayInput(series, day, departure),
            seriesId: series.id,
            planId: series.planId,
          ),
        );
      }
    }
  }

  /// Whether a daily trip still follows its template: it has not left, was
  /// not cancelled and nobody changed it by hand.
  bool _followsSeries(DriverAssignment trip, String seriesId) =>
      trip.seriesId == seriesId &&
      !trip.seriesDetached &&
      trip.status == DriverAssignmentStatus.scheduled &&
      trip.departureDateTime?.isAfter(DateTime.now()) == true;

  Workplace _demoTripWorkplace(String workplaceId) {
    final workplace = _workplaces
        .where((item) => item.id == workplaceId)
        .firstOrNull;
    if (workplace == null) throw RepositoryException(S.current.e17);
    // The address ends the way to work and starts the way back.
    if ((workplace.address ?? '').trim().isEmpty ||
        (workplace.city ?? '').trim().isEmpty) {
      throw RepositoryException(
        S.current.tripWorkplaceAddressRequired,
        statusCode: 409,
        code: 'workplace_address_required',
      );
    }
    return workplace;
  }

  /// Stops as they are listed now, each once, with times that never go back.
  List<TripStop> _demoTripStops(
    List<TripStop> stops,
    String direction,
    int workplaceOffsetMinutes,
  ) {
    var previous = 0;
    final seen = <String>{};
    for (final point in stops) {
      if (!_stops.any((stop) => stop.id == point.stopId) ||
          !seen.add(point.stopId) ||
          point.offsetMinutes < previous) {
        throw RepositoryException(S.current.tripStopsInvalid, statusCode: 400);
      }
      previous = point.offsetMinutes;
    }
    if (stops.isNotEmpty &&
        (direction == 'outbound'
            ? workplaceOffsetMinutes > stops.first.offsetMinutes
            : workplaceOffsetMinutes < stops.last.offsetMinutes)) {
      throw RepositoryException(
        S.current.tripWorkplaceOffsetInvalid,
        statusCode: 400,
      );
    }
    return _currentStops(stops);
  }

  TripSeries _tripSeriesFromInput(String id, TripSeriesInput input) {
    final workplace = _demoTripWorkplace(input.workplaceId);
    _requireDemoTripCrew(input.driverUserId, input.vehicleId);
    final driver = _users.firstWhere((item) => item.id == input.driverUserId);
    final vehicle = _vehicles.firstWhere((item) => item.id == input.vehicleId);
    final weekdays = {
      for (final day in input.weekdays)
        if (day >= 1 && day <= 7) day,
    }.toList()..sort();
    if (weekdays.isEmpty ||
        parseClockMinutes(input.departureTime) == null ||
        input.name.trim().length < 2) {
      throw RepositoryException(S.current.m626);
    }
    final today = dateOnly(DateTime.now());
    return TripSeries(
      id: id,
      name: input.name.trim(),
      workplaceId: workplace.id,
      workplaceName: workplace.name,
      workplaceAddress: workplace.address ?? '',
      workplaceCity: workplace.city ?? '',
      driverUserId: driver.id,
      driverName: driver.displayName,
      vehicleId: vehicle.id,
      vehicleDisplayName: vehicle.displayName,
      vehicleKind: vehicle.kind,
      vehicleCapacity: vehicle.capacity,
      shiftTypeId: input.shiftTypeId,
      shiftTypeName: _shiftTypes
          .where((type) => type.id == input.shiftTypeId)
          .firstOrNull
          ?.name,
      transportDirection: input.transportDirection,
      weekdays: weekdays,
      departureTime: input.departureTime,
      // Only what differs from the usual time, on days the trip runs.
      weekdayTimes: {
        for (final entry in input.weekdayTimes.entries)
          if (weekdays.contains(entry.key) &&
              entry.value != input.departureTime)
            entry.key: entry.value,
      },
      dateTimes: {
        for (final entry in input.dateTimes.entries)
          if (weekdays.contains(DateTime.tryParse(entry.key)?.weekday))
            entry.key: entry.value,
      },
      serviceDayOffset: input.serviceDayOffset,
      workplaceOffsetMinutes: input.workplaceOffsetMinutes,
      stops: _demoTripStops(
        input.stops,
        input.transportDirection,
        input.workplaceOffsetMinutes,
      ),
      validFrom: input.validFrom ?? today,
      validUntil: input.validUntil,
    );
  }

  /// Checks the coming days of [series] against the trips of the same crew
  /// and names the day that is taken.
  void _validateSeriesDays(TripSeries series) {
    final today = DateTime.now();
    final horizon = DateTime(
      today.year,
      today.month,
      today.day + _tripSeriesHorizonDays,
    );
    for (final (day, departure) in _comingSeriesDays(series, today, horizon)) {
      try {
        _validateDemoAssignment(
          _seriesDayInput(series, day, departure),
          exceptSeriesId: series.id,
        );
      } on RepositoryException catch (error) {
        // As the server does: the day that is taken is named.
        throw RepositoryException(
          '${departure.day.toString().padLeft(2, '0')}.${departure.month.toString().padLeft(2, '0')}.${departure.year}: ${error.message}',
          statusCode: error.statusCode,
          code: error.code,
        );
      }
    }
  }

  /// Saves a template and brings its coming days in line with it.
  TripSeries _saveTripSeries(TripSeries series, {required bool isNew}) {
    final today = DateTime.now();
    final horizon = DateTime(
      today.year,
      today.month,
      today.day + _tripSeriesHorizonDays,
    );
    // Other templates have their days in place before the new timetable is
    // checked against them.
    _materializeTripSeries(today, horizon);
    _validateSeriesDays(series);
    if (isNew) {
      _tripSeries.add(series);
    } else {
      _tripSeries[_tripSeries.indexWhere((item) => item.id == series.id)] =
          series;
      _driverAssignments.removeWhere((trip) => _followsSeries(trip, series.id));
    }
    _materializeTripSeries(today, horizon);
    return series;
  }

  @override
  Future<List<TripSeries>> getTripSeries(String token) async {
    _checkToken(token);
    _requireAdmin();
    return List.unmodifiable(_tripSeries.map(_withDayCounts));
  }

  @override
  Future<StandingTripPage> getStandingTripPage(
    String token, {
    String search = '',
    int page = 1,
    int limit = standingTripPageSize,
  }) async {
    _checkToken(token);
    _requireAdmin();
    return StandingTripPage.of(
      plans: _tripPlans.map(
        (plan) => plan.withLegs(plan.legs.map(_withDayCounts).toList()),
      ),
      series: _tripSeries.map(_withDayCounts),
      search: search,
      page: page,
      limit: limit,
    );
  }

  @override
  Future<TripSeries?> getTripSeriesById(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    final series = _tripSeries.where((item) => item.id == id).firstOrNull;
    return series == null ? null : _withDayCounts(series);
  }

  @override
  Future<TripSeries> createTripSeries(
    String token,
    TripSeriesInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    return _saveTripSeries(
      _tripSeriesFromInput('demo-series-${++_seriesSequence}', input),
      isNew: true,
    );
  }

  @override
  Future<TripSeries> updateTripSeries(
    String token,
    String id,
    TripSeriesInput input, {
    String? expectedUpdatedAt,
  }) async {
    _checkToken(token);
    _requireAdmin();
    if (!_tripSeries.any((item) => item.id == id)) {
      throw RepositoryException(S.current.e31, statusCode: 404);
    }
    return _saveTripSeries(_tripSeriesFromInput(id, input), isNew: false);
  }

  @override
  Future<void> deleteTripSeries(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    if (!_tripSeries.any((item) => item.id == id)) {
      throw RepositoryException(S.current.e31, statusCode: 404);
    }
    // Days that have not left yet go with it; the others stay as trips.
    _driverAssignments.removeWhere((trip) => _followsSeries(trip, id));
    _tripSeries.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<TripPlan>> getTripPlans(String token) async {
    _checkToken(token);
    _requireAdmin();
    return List.unmodifiable(
      _tripPlans.map(
        (plan) => plan.withLegs(plan.legs.map(_withDayCounts).toList()),
      ),
    );
  }

  @override
  Future<TripPlan?> getTripPlan(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    final plan = _tripPlans.where((item) => item.id == id).firstOrNull;
    return plan?.withLegs(plan.legs.map(_withDayCounts).toList());
  }

  @override
  Future<TripPlan> saveTripPlan(
    String token,
    TripPlanInput input, {
    String? id,
    String? expectedUpdatedAt,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final index = id == null
        ? -1
        : _tripPlans.indexWhere((item) => item.id == id);
    if (id != null && index < 0) {
      throw RepositoryException(S.current.e31, statusCode: 404);
    }
    final workplace = _demoTripWorkplace(input.workplaceId);
    if (input.name.trim().length < 2 ||
        input.memberIds.isEmpty ||
        input.legs.isEmpty) {
      throw RepositoryException(S.current.m626);
    }
    final members = [
      for (final memberId in input.memberIds.toSet())
        switch (_users
            .where(
              (user) => user.id == memberId && user.roles.contains('worker'),
            )
            .firstOrNull) {
          final user? => TripPlanMember(
            id: user.id,
            fullName: user.displayName,
            login: user.login,
            isActive: user.active,
          ),
          null => throw RepositoryException(S.current.tripPlanMembersInvalid),
        },
    ];
    final planId = id ?? 'demo-plan-${++_seriesSequence}';
    final previous = index < 0 ? null : _tripPlans[index];
    final today = dateOnly(DateTime.now());
    final seen = <String>{};
    final legs = <TripSeries>[];
    for (final leg in input.legs) {
      if (!seen.add('${leg.shiftTypeId}|${leg.transportDirection}')) {
        throw RepositoryException(S.current.m626);
      }
      _requireDemoTripCrew(leg.driverUserId, leg.vehicleId);
      final shift = _shiftTypes
          .where((type) => type.id == leg.shiftTypeId)
          .firstOrNull;
      if (shift == null || parseClockMinutes(leg.departureTime) == null) {
        throw RepositoryException(S.current.m626);
      }
      final driver = _users.firstWhere((item) => item.id == leg.driverUserId);
      final vehicle = _vehicles.firstWhere((item) => item.id == leg.vehicleId);
      final existing = previous?.legs
          .where(
            (item) =>
                item.shiftTypeId == leg.shiftTypeId &&
                item.transportDirection == leg.transportDirection,
          )
          .firstOrNull;
      legs.add(
        TripSeries(
          id: existing?.id ?? 'demo-leg-${++_seriesSequence}',
          name: input.name.trim(),
          workplaceId: workplace.id,
          workplaceName: workplace.name,
          workplaceAddress: workplace.address ?? '',
          workplaceCity: workplace.city ?? '',
          mode: 'schedule',
          planId: planId,
          driverUserId: driver.id,
          driverName: driver.displayName,
          vehicleId: vehicle.id,
          vehicleDisplayName: vehicle.displayName,
          vehicleKind: vehicle.kind,
          vehicleCapacity: vehicle.capacity,
          shiftTypeId: shift.id,
          shiftTypeName: shift.name,
          transportDirection: leg.transportDirection,
          weekdays: const [1, 2, 3, 4, 5, 6, 7],
          departureTime: leg.departureTime,
          // Days taken off this leg by hand stay off.
          dateTimes: existing?.dateTimes ?? const {},
          serviceDayOffset: leg.serviceDayOffset,
          workplaceOffsetMinutes: leg.workplaceOffsetMinutes,
          stops: _demoTripStops(
            leg.stops,
            leg.transportDirection,
            leg.workplaceOffsetMinutes,
          ),
          validFrom: input.validFrom ?? previous?.validFrom ?? today,
          validUntil: input.validUntil,
        ),
      );
    }
    final plan = TripPlan(
      id: planId,
      name: input.name.trim(),
      workplaceId: workplace.id,
      workplaceName: workplace.name,
      validFrom: input.validFrom ?? previous?.validFrom ?? today,
      validUntil: input.validUntil,
      members: members,
      legs: legs,
    );
    final now = DateTime.now();
    final horizon = DateTime(
      now.year,
      now.month,
      now.day + _tripSeriesHorizonDays,
    );
    _materializeTripSeries(now, horizon);
    final stored = [..._tripPlans];
    if (index < 0) {
      _tripPlans.add(plan);
    } else {
      _tripPlans[index] = plan;
    }
    try {
      for (final leg in legs) {
        _validateSeriesDays(leg);
      }
    } on RepositoryException {
      _tripPlans
        ..clear()
        ..addAll(stored);
      rethrow;
    }
    // The days of its legs follow it; days of legs it no longer has go.
    final legIds = legs.map((leg) => leg.id).toSet();
    _driverAssignments.removeWhere(
      (trip) =>
          trip.planId == planId &&
          trip.seriesId != null &&
          (_followsSeries(trip, trip.seriesId!) ||
              (!legIds.contains(trip.seriesId) &&
                  trip.status == DriverAssignmentStatus.scheduled &&
                  trip.departureDateTime?.isAfter(now) == true)),
    );
    _materializeTripSeries(now, horizon);
    return plan;
  }

  @override
  Future<void> deleteTripPlan(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    final plan = _tripPlans.where((item) => item.id == id).firstOrNull;
    if (plan == null) throw RepositoryException(S.current.e31, statusCode: 404);
    for (final leg in plan.legs) {
      _driverAssignments.removeWhere((trip) => _followsSeries(trip, leg.id));
    }
    _tripPlans.removeWhere((item) => item.id == id);
  }

  /// Workers of one workplace whose cycles hold the same shifts and stand at
  /// the same shift on [date] make one group; leave shows beside the person.
  @override
  Future<List<ScheduleGroup>> getScheduleGroups(
    String token, {
    required String date,
    String search = '',
    String? workplaceId,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final day = DateTime.tryParse(date) ?? DateTime.now();
    final words = search.trim().toLowerCase().split(RegExp(r'\s+'));
    final groups = <String, List<ScheduleGroupMember>>{};
    final shown = <String, ScheduleGroup>{};
    for (final worker in _users.where(
      (user) =>
          user.active &&
          user.roles.contains('worker') &&
          _visibleDemoAccount(user),
    )) {
      if (workplaceId != null && worker.workplaceId != workplaceId) continue;
      final text =
          '${worker.displayName} ${worker.login} ${worker.workplaceName ?? ''}'
              .toLowerCase();
      if (!words.every(text.contains)) continue;
      final plans = [...?_shiftRotations[worker.id]]
        ..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
      final plan =
          plans.where((item) => item.appliesOn(date)).lastOrNull ??
          plans
              .where((item) => item.effectiveFrom.compareTo(date) > 0)
              .firstOrNull;
      final scheduled = _buildSchedule(worker, day, 1).items.single;
      final steps = plan?.steps ?? const <ShiftType>[];
      final current = scheduled.baseShift?.id ?? steps.firstOrNull?.id;
      final start = steps.indexWhere((step) => step.id == current);
      final ordered = start <= 0
          ? steps
          : [...steps.skip(start), ...steps.take(start)];
      final key = plan == null
          ? 'none:${worker.workplaceId ?? ''}'
          : '${worker.workplaceId}|${ordered.map((step) => step.id).join(',')}';
      final own = _stopOf(worker.id, date);
      (groups[key] ??= []).add(
        ScheduleGroupMember(
          id: worker.id,
          fullName: worker.displayName,
          login: worker.login,
          stopId: own?.stopId,
          stopName: own?.stopName,
          exceptionKind: scheduled.absenceReason,
          exceptionUntil: scheduled.resumesOn,
        ),
      );
      shown.putIfAbsent(
        key,
        () => ScheduleGroup(
          key: key,
          workplaceId: worker.workplaceId,
          workplaceName: worker.workplaceName,
          hasCycle: plan != null,
          cycleDays: steps.length * 7,
          sequence: [
            for (final step in ordered)
              ScheduleGroupShift(
                shiftTypeId: step.id,
                name: step.name,
                startTime: step.startTime,
                endTime: clockAfter(step.startTime, step.durationMinutes),
                durationMinutes: step.durationMinutes,
              ),
          ],
          currentShiftTypeId: ordered.firstOrNull?.id,
          currentShiftName: ordered.firstOrNull?.name,
          members: const [],
        ),
      );
    }
    return [
      for (final entry in shown.entries)
        ScheduleGroup(
          key: entry.key,
          workplaceId: entry.value.workplaceId,
          workplaceName: entry.value.workplaceName,
          hasCycle: entry.value.hasCycle,
          cycleDays: entry.value.cycleDays,
          sequence: entry.value.sequence,
          currentShiftTypeId: entry.value.currentShiftTypeId,
          currentShiftName: entry.value.currentShiftName,
          members: groups[entry.key] ?? const [],
        ),
    ];
  }

  /// What an administrator has to look at: here, passengers of the coming
  /// trips who have no stop on them.
  @override
  Future<List<TransportIssue>> getTransportIssues(String token) async {
    _checkToken(token);
    _requireAdmin();
    return _demoIssues();
  }

  /// What an administrator has to look at, worked out from the trips.
  List<TransportIssue> _demoIssues() {
    final now = DateTime.now();
    final issues = <TransportIssue>[];
    for (final trip in _driverAssignments.where(
      (trip) =>
          trip.status == DriverAssignmentStatus.scheduled &&
          trip.departureDateTime?.isAfter(now) == true,
    )) {
      final riders = _demoPassengers(trip);
      for (final rider in riders.where((rider) => rider.problem != null)) {
        issues.add(
          TransportIssue(
            id: '${issues.length + 1}',
            kind: rider.problem!,
            serviceDate: trip.serviceDate,
            tripId: trip.id,
            tripName: trip.routeLabel,
            departureAt: trip.departureAt,
            seriesId: trip.seriesId,
            planId: trip.planId,
            userId: rider.userId,
            userName: rider.fullName,
            userLogin: rider.login,
            ownStopName: rider.ownStopName,
          ),
        );
      }
      if (riders.length > trip.vehicleCapacity) {
        issues.add(
          TransportIssue(
            id: '${issues.length + 1}',
            kind: 'over_capacity',
            serviceDate: trip.serviceDate,
            tripId: trip.id,
            tripName: trip.routeLabel,
            departureAt: trip.departureAt,
            seriesId: trip.seriesId,
            planId: trip.planId,
            details: {
              'passengers': riders.length,
              'capacity': trip.vehicleCapacity,
            },
          ),
        );
      }
    }
    return issues;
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
    // From its start on a trip keeps the passengers it left with.
    if (next == DriverAssignmentStatus.inProgress) {
      _frozenPassengers[trip.id] = _demoPassengers(trip);
    }
    final updated = trip.withProgress(next);
    _driverAssignments[index] = updated;
    return _forReader(updated);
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
    ShiftTypeInput input, {
    String? expectedUpdatedAt,
  }) async {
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
    String? expectedUpdatedAt,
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

  /// Minutes of lunch added to a shift, by `userId:date`.
  final Map<String, int> _extraBreaks = {};

  /// [shift] with [minutes] more of unpaid break: how a lunch added to one
  /// day shows in the pay of that day.
  ShiftType _withExtraBreak(ShiftType shift, int minutes) => minutes <= 0
      ? shift
      : ShiftType(
          id: shift.id,
          code: shift.code,
          name: shift.name,
          startTime: shift.startTime,
          endTime: shift.endTime,
          durationMinutes: shift.durationMinutes,
          breakMinutes: shift.breakMinutes + minutes,
          agencyHourlyRateMinor: shift.agencyHourlyRateMinor,
          agencyHourlyBonusMinor: shift.agencyHourlyBonusMinor,
          workingWeekdays: shift.workingWeekdays,
          useWeekdayPriority: shift.useWeekdayPriority,
          workplaceId: shift.workplaceId,
          workplaceName: shift.workplaceName,
          isExtra: shift.isExtra,
          active: shift.active,
        );

  @override
  Future<void> setShiftExtraBreak(
    String token, {
    required String userId,
    required DateTime workDate,
    required int minutes,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final user = _requireRotationUser(userId);
    final key = '${user.id}:${dateOnly(workDate)}';
    if (minutes < 0 || minutes > 240) {
      throw RepositoryException(S.current.extraBreakInvalid);
    }
    if (minutes == 0) {
      _extraBreaks.remove(key);
      return;
    }
    final shift = _buildSchedule(user, workDate, 1).items.single.workedShift;
    if (shift == null) {
      throw RepositoryException(S.current.extraBreakRequiresShift);
    }
    if (minutes >= shift.paidDurationMinutes) {
      throw RepositoryException(S.current.extraBreakTooLong);
    }
    _extraBreaks[key] = minutes;
  }

  /// Every extra-shift request the signed-in account may see; see
  /// [getSickLeaveRequests].
  Future<List<ShiftRequest>> getShiftRequests(String token) async {
    _checkToken(token);
    final user = _users.where((item) => item.login == _activeLogin).firstOrNull;
    final requested = _shiftRequests.where(
      (item) => !_assignedExtraShiftIds.contains(item.id),
    );
    if (user?.isAdmin == true) {
      return List.unmodifiable(requested);
    }
    return requested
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
    required DateTime workDate,
    String? requestNote,
  }) async {
    _checkToken(token);
    final user = _users.where((item) => item.login == _activeLogin).firstOrNull;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final requestedDate = DateTime(workDate.year, workDate.month, workDate.day);
    if (user == null || requestedDate.isBefore(today)) {
      throw RepositoryException(S.current.e42);
    }
    final request = _newExtraShift(user, requestedDate, requestNote, 'pending');
    _shiftRequests.add(request);
    return request;
  }

  @override
  Future<ShiftRequest> assignExtraShift(
    String token, {
    required String userId,
    required DateTime workDate,
    String? note,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final request = _newExtraShift(
      _requireRotationUser(userId),
      DateTime(workDate.year, workDate.month, workDate.day),
      note,
      'approved',
    );
    _shiftRequests.add(request);
    // The server keeps these out of the request lists as well.
    _assignedExtraShiftIds.add(request.id);
    return request;
  }

  final _assignedExtraShiftIds = <String>{};

  ShiftRequest _newExtraShift(
    AppUser user,
    DateTime requestedDate,
    String? requestNote,
    String status,
  ) {
    if (!user.roles.contains('worker') || user.workplaceId == null) {
      throw RepositoryException(S.current.e42);
    }
    final key = dateOnly(requestedDate);
    if (_shiftRequests.any(
      (request) =>
          request.userId == user.id &&
          request.workDate == key &&
          (request.status == 'pending' || request.status == 'approved'),
    )) {
      throw RepositoryException(
        S.current.extraShiftExists,
        statusCode: 409,
        code: ExtraShiftProblem.exists.code,
      );
    }
    // The same rule as the server: repeat the nearest regular shift.
    final window = _buildSchedule(
      user,
      requestedDate.subtract(const Duration(days: extraShiftLookupDays)),
      2 * extraShiftLookupDays + 1,
    );
    final resolved = resolveExtraShift(window.items, key);
    final shift = resolved.shift;
    if (shift == null) {
      final problem = resolved.problem!;
      throw RepositoryException(
        localizedApiError(problem.code, 400),
        statusCode: problem == ExtraShiftProblem.exists ? 409 : 400,
        code: problem.code,
      );
    }
    return ShiftRequest(
      id: 'demo-request-${_shiftRequests.length + 1}',
      userId: user.id,
      createdAt: DateTime.now().toUtc().toIso8601String(),
      reviewedAt: status == 'approved'
          ? DateTime.now().toUtc().toIso8601String()
          : null,
      userName: user.displayName,
      userInitials: user.initials,
      shiftTypeName: shift.name,
      startTime: shift.startTime,
      durationMinutes: shift.durationMinutes,
      breakMinutes: shift.breakMinutes,
      workDate: key,
      status: status,
      requestNote: requestNote?.trim().isEmpty == true
          ? null
          : requestNote?.trim(),
    );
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
      reviewNote: textOrNull(reviewNote),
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

  /// Every advance request the signed-in account may see; see
  /// [getSickLeaveRequests].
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
    // The same rule as the server: from the minimum, within what is earned
    // and within the limit of the salary the advance is taken from.
    final balance = _advanceBalanceOf(user);
    final problem = balance.problemFor(amountMinor);
    if (problem != null) {
      throw RepositoryException(
        localizedApiError(problem.code, 400),
        statusCode: 400,
        code: problem.code,
      );
    }
    final request = AdvanceRequest(
      id: 'demo-advance-${_advanceRequests.length + 1}',
      userId: user.id,
      userName: user.displayName,
      userLogin: user.login,
      amountMinor: amountMinor,
      salaryMonth: balance.salaryMonth,
      status: AdvanceRequestStatus.pending,
      requestedAt: DateTime.now().toUtc().toIso8601String(),
      requestNote: textOrNull(requestNote),
    );
    _advanceRequests.insert(0, request);
    return request;
  }

  @override
  Future<AdvanceBalance?> getAdvanceBalance(String token) async {
    _checkToken(token);
    final user = _activeUser();
    if (user.isAdmin || !user.roles.any(const {'worker', 'driver'}.contains)) {
      throw RepositoryException(S.current.e38, statusCode: 403);
    }
    return _advanceBalanceOf(user);
  }

  /// The day the salary of [month] (`YYYY-MM`) is paid to [user], when a
  /// day is set for it: the first one, as on the server.
  String? _salaryPaymentOn(AppUser user, String month) {
    final start = DateTime.parse('$month-01');
    final days =
        _paymentDatesFor(
              dateOnly(start),
              dateOnly(DateTime(start.year, start.month + 1, 0)),
              user.id,
            )
            .where((date) => date.salaryMonth == month)
            .map((date) => date.paymentOn)
            .toList()
          ..sort();
    return days.firstOrNull;
  }

  /// The month an advance request counts for: the salary it was asked from,
  /// or the month of the request for those made before salaries were kept.
  String _advanceMonthOf(AdvanceRequest request) =>
      request.salaryMonth ??
      dateOnly(
        (DateTime.tryParse(request.reviewedAt ?? request.requestedAt) ??
                DateTime.now())
            .toLocal(),
      ).substring(0, 7);

  /// The salary the next advance of [user] is taken from, with its figures,
  /// the way the server counts it: last month's until the day it is paid,
  /// while it still has something to give, and otherwise this month's.
  AdvanceBalance _advanceBalanceOf(AppUser user) {
    final today = dateOnly(DateTime.now());
    final current = today.substring(0, 7);
    final previous = previousSalaryMonth(current);
    final previousPaymentOn = _salaryPaymentOn(user, previous);
    final months = advanceSalaryMonths(today, previousPaymentOn);
    int sumOf(String month, AdvanceRequestStatus status) => _advanceRequests
        .where((item) {
          if (item.userId != user.id || item.status != status) return false;
          final counted = _advanceMonthOf(item);
          // A waiting request for a salary that has been paid since then
          // is decided for the current month.
          return status == AdvanceRequestStatus.pending &&
                  !months.contains(counted)
              ? month == current
              : counted == month;
        })
        .fold<int>(0, (sum, item) => sum + item.amountMinor);
    return openAdvanceSalary([
      for (final month in months)
        AdvanceBalance(
          payableMinor: demoPayableMinor(user, month),
          approvedMinor: sumOf(month, AdvanceRequestStatus.approved),
          pendingMinor: sumOf(month, AdvanceRequestStatus.pending),
          salaryMonth: month,
          paymentOn: month == previous ? previousPaymentOn : null,
        ),
    ]);
  }

  /// What [user] has earned and is payable for [month] (`YYYY-MM`), the
  /// current one by default. Tests override it, because the real figure
  /// depends on today's date.
  int demoPayableMinor(AppUser user, [String? month]) {
    final now = DateTime.now();
    final start = month == null
        ? DateTime(now.year, now.month)
        : DateTime.parse('$month-01');
    return _buildPayrollReport(
          from: start,
          to: DateTime(start.year, start.month + 1, 0),
          userId: user.id,
          includeAgency: false,
        ).items.firstOrNull?.workerTotalIncomeMinor ??
        0;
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
    // An approved advance reduces the salary it was asked from; when that
    // salary has been paid in the meantime, it comes out of this month's.
    var salaryMonth = _advanceMonthOf(current);
    if (approved) {
      final today = dateOnly(DateTime.now());
      final month = today.substring(0, 7);
      final owner = _users.where((item) => item.id == current.userId);
      final paymentOn =
          salaryMonth == previousSalaryMonth(month) && owner.isNotEmpty
          ? _salaryPaymentOn(owner.first, salaryMonth)
          : null;
      if (!advanceSalaryMonths(today, paymentOn).contains(salaryMonth)) {
        salaryMonth = month;
      }
    }
    final updated = AdvanceRequest(
      id: current.id,
      userId: current.userId,
      userName: current.userName,
      userLogin: current.userLogin,
      amountMinor: current.amountMinor,
      salaryMonth: salaryMonth,
      status: approved
          ? AdvanceRequestStatus.approved
          : AdvanceRequestStatus.rejected,
      requestedAt: current.requestedAt,
      requestNote: current.requestNote,
      reviewedAt: DateTime.now().toUtc().toIso8601String(),
      reviewedBy: reviewer.id,
      reviewerName: reviewer.displayName,
      reviewNote: textOrNull(reviewNote),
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

  /// Every overtime request the signed-in account may see; see
  /// [getSickLeaveRequests].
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
    String? actualStartTime,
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
    final after =
        (parts[0] * 60 + parts[1] - endParts[0] * 60 - endParts[1] + 1440) %
        1440;
    final startParts = shift.startTime.split(':').map(int.parse).toList();
    final normalizedStart = actualStartTime == null
        ? null
        : normalizeClockText(actualStartTime);
    final actualStartParts = normalizedStart
        ?.split(':')
        .map(int.parse)
        .toList();
    final before = actualStartParts == null
        ? 0
        : (startParts[0] * 60 +
                  startParts[1] -
                  actualStartParts[0] * 60 -
                  actualStartParts[1] +
                  1440) %
              1440;
    final extra = before + after;
    // As on the server, the shift may still be ahead.
    if (extra < 1 || extra > 720) {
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
      actualStartTime: normalizedStart,
      actualEndTime: normalizedTime,
      minutes: extra,
      status: 'pending',
      requestedAt: DateTime.now().toUtc().toIso8601String(),
      requestNote: textOrNull(requestNote),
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
      actualStartTime: r.actualStartTime,
      actualEndTime: r.actualEndTime,
      minutes: r.minutes,
      status: approved ? 'approved' : 'rejected',
      requestedAt: r.requestedAt,
      requestNote: r.requestNote,
      reviewedAt: DateTime.now().toUtc().toIso8601String(),
      reviewNote: textOrNull(reviewNote),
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
    final receivedAt = DateTime.now().toUtc().toIso8601String();
    final location = DriverLocation(
      driverId: user.id,
      driverName: user.displayName,
      avatarUrl: user.avatarUrl,
      // The map names the trip a driver is on.
      routeName: trip?.routeLabel,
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
    final start = dateOnly(from);
    final end = dateOnly(to);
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
    return List.unmodifiable(items.map(_withEarlyPart));
  }

  /// The early part an administrator named with an assignment, by its id.
  /// Without one it is what the approved request of the assignment asked for.
  final Map<String, int> _overtimeBefore = {};

  /// Of the minutes of [assignment], what was worked before the shift.
  int _earlyMinutes(OvertimeAssignment assignment) {
    final named = _overtimeBefore[assignment.id];
    final early =
        named ??
        _overtimeRequests
            .where(
              (request) =>
                  request.status == 'approved' &&
                  request.actualStartTime != null &&
                  request.overtimeAssignmentId == assignment.id,
            )
            .map(
              (request) =>
                  ((parseClockMinutes(request.plannedStartTime) ?? 0) -
                      (parseClockMinutes(request.actualStartTime!) ?? 0) +
                      1440) %
                  1440,
            )
            .firstOrNull ??
        0;
    return early.clamp(0, assignment.minutes);
  }

  /// [assignment] as it is answered: with its early part.
  OvertimeAssignment _withEarlyPart(OvertimeAssignment assignment) =>
      OvertimeAssignment(
        id: assignment.id,
        userId: assignment.userId,
        userName: assignment.userName,
        workDate: assignment.workDate,
        paymentMonth: assignment.paymentMonth,
        minutes: assignment.minutes,
        beforeMinutes: _earlyMinutes(assignment),
        workerHourlyRateMinor: assignment.workerHourlyRateMinor,
        workerIncomeMinor: assignment.workerIncomeMinor,
        agencyHourlyRateMinor: assignment.agencyHourlyRateMinor,
        agencyIncomeMinor: assignment.agencyIncomeMinor,
        note: assignment.note,
        cancelledAt: assignment.cancelledAt,
        createdAt: assignment.createdAt,
        updatedAt: assignment.updatedAt,
      );

  /// The overtime of the shift [user] has on [date] when it is worked
  /// through the named hours: all of it, and the part before the shift.
  ({int minutes, int before}) _shiftOvertime(
    AppUser user,
    DateTime date,
    String? actualStartTime,
    String actualEndTime,
  ) {
    final shift = _buildSchedule(user, date, 1).items.firstOrNull?.baseShift;
    if (shift == null) {
      throw RepositoryException(
        S.current.overtimeNoShift,
        statusCode: 400,
        code: 'overtime_no_shift',
      );
    }
    final start = actualStartTime == null
        ? null
        : parseClockMinutes(actualStartTime);
    final end = parseClockMinutes(actualEndTime);
    final before = start == null
        ? 0
        : ((parseClockMinutes(shift.startTime) ?? 0) - start + 1440) % 1440;
    final after = end == null
        ? 0
        : (end - (parseClockMinutes(shift.plannedEndClock) ?? 0) + 1440) % 1440;
    final minutes = before + after;
    if (end == null ||
        (actualStartTime != null && start == null) ||
        minutes < 1 ||
        minutes > 720) {
      throw RepositoryException(
        S.current.overtimeInvalidTime,
        statusCode: 400,
        code: 'invalid_overtime_time',
      );
    }
    return (minutes: minutes, before: before);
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
    // By the hours the shift was worked, or in minutes alone.
    final worked = input.actualEndTime == null
        ? null
        : _shiftOvertime(
            worker,
            input.workDate,
            input.actualStartTime,
            input.actualEndTime!,
          );
    final minutes = worked?.minutes ?? input.minutes ?? 0;
    if (minutes < 1 || minutes > 720) {
      throw RepositoryException(S.current.e53);
    }
    final now = DateTime.now().toUtc().toIso8601String();
    final workerRate = _overtimeRateOf(
      worker,
      input.workDate,
      input.hourlyRateMinor,
    );
    final workerIncome = minutes * workerRate ~/ 60;
    final agencyRate = worker.agencyHourlyRateMinor ?? 0;
    final assignment = OvertimeAssignment(
      id: 'demo-overtime-${_overtimeAssignments.length + 1}',
      userId: worker.id,
      userName: worker.displayName,
      workDate: dateOnly(input.workDate),
      paymentMonth: input.paymentMonth,
      minutes: minutes,
      workerHourlyRateMinor: workerRate,
      workerIncomeMinor: workerIncome,
      agencyHourlyRateMinor: agencyRate,
      agencyIncomeMinor: minutes * agencyRate ~/ 60,
      note: textOrNull(input.note),
      createdAt: now,
      updatedAt: now,
    );
    _overtimeAssignments.add(assignment);
    if (worked != null) _overtimeBefore[assignment.id] = worked.before;
    return _withEarlyPart(assignment);
  }

  /// What an hour of overtime of [worker] on [day] is paid: [named], else
  /// the rate of the day's shift, else the worker's own; an employee paid by
  /// the month has none of their own.
  int _overtimeRateOf(AppUser worker, DateTime day, int? named) {
    final shift = _buildSchedule(worker, day, 1).items.firstOrNull?.baseShift;
    final shiftRate = _shiftTypes
        .where((type) => type.id == shift?.id)
        .firstOrNull
        ?.overtimeHourlyRateMinor;
    final own = (worker.fixedMonthlySalaryMinor ?? 0) > 0
        ? null
        : worker.hourlyRateMinor;
    final rate = named ?? shiftRate ?? own;
    if (rate == null) {
      throw RepositoryException(
        S.current.overtimeRateRequired,
        statusCode: 409,
        code: 'overtime_rate_required',
      );
    }
    return rate;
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
    OvertimeAssignmentUpdate input, {
    String? expectedUpdatedAt,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final index = _overtimeAssignments.indexWhere((item) => item.id == id);
    if (index < 0) throw RepositoryException(S.current.e54);
    final current = _overtimeAssignments[index];
    if (current.isCancelled) {
      throw RepositoryException(S.current.e55);
    }
    final workDate = input.workDate ?? DateTime.parse(current.workDate);
    final worker = _users.where((item) => item.id == current.userId);
    final worked = input.actualEndTime == null || worker.isEmpty
        ? null
        : _shiftOvertime(
            worker.first,
            workDate,
            input.actualStartTime,
            input.actualEndTime!,
          );
    final minutes = worked?.minutes ?? input.minutes ?? current.minutes;
    if (minutes < 1 || minutes > 720) {
      throw RepositoryException(S.current.e53);
    }
    // The early part is named with the hours and forgotten when the minutes
    // alone are set anew; a change of anything else keeps it.
    if (worked != null) {
      _overtimeBefore[current.id] = worked.before;
    } else if (input.minutes != null) {
      _overtimeBefore.remove(current.id);
    }
    // A rate set anew, or the one it would be given now; else it stays.
    final workerRate = switch (input.rate) {
      final changed? when worker.isNotEmpty => _overtimeRateOf(
        worker.first,
        workDate,
        changed.rate,
      ),
      _ => current.workerHourlyRateMinor,
    };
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
          : dateOnly(input.workDate!),
      minutes: minutes,
      workerHourlyRateMinor: workerRate,
      workerIncomeMinor: minutes * workerRate ~/ 60,
      agencyHourlyRateMinor: current.agencyHourlyRateMinor,
      agencyIncomeMinor: minutes * current.agencyHourlyRateMinor ~/ 60,
      note: input.clearNote ? null : (textOrNull(input.note) ?? current.note),
      cancelledAt: current.cancelledAt,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _overtimeAssignments[index] = updated;
    return _withEarlyPart(updated);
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
    if (current.isCancelled) return _withEarlyPart(current);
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
    return _withEarlyPart(updated);
  }

  /// What administrators took off salaries or added to them, the latest
  /// first.
  final List<SalaryDeduction> _salaryDeductions = [];

  /// The salaries a deduction of [user] can be taken from or taken back
  /// from: the months an advance can come out of.
  List<String> _openDeductionMonths(AppUser user) {
    final today = dateOnly(DateTime.now());
    final previous = previousSalaryMonth(today.substring(0, 7));
    return advanceSalaryMonths(today, _salaryPaymentOn(user, previous));
  }

  /// [item] with whether it can still be taken back today.
  SalaryDeduction _deductionAsShown(SalaryDeduction item) {
    final user = _users.where((user) => user.id == item.userId).firstOrNull;
    return SalaryDeduction(
      id: item.id,
      userId: item.userId,
      userName: item.userName,
      isAddition: item.isAddition,
      month: item.month,
      amountMinor: item.amountMinor,
      comment: item.comment,
      createdAt: item.createdAt,
      createdByName: item.createdByName,
      cancelledAt: item.cancelledAt,
      cancelledByName: item.cancelledByName,
      cancellable:
          !item.isCancelled &&
          user != null &&
          _openDeductionMonths(user).contains(item.month),
    );
  }

  @override
  Future<List<SalaryDeduction>> getSalaryDeductions(
    String token,
    String month,
  ) async {
    _checkToken(token);
    _requireAdmin();
    return [
      for (final item in _salaryDeductions)
        if (item.month == month) _deductionAsShown(item),
    ];
  }

  @override
  Future<List<String>> getSalaryDeductionMonths(
    String token,
    String userId,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final user = _users.where((item) => item.id == userId).firstOrNull;
    if (user == null) throw RepositoryException(S.current.e11);
    return _openDeductionMonths(user);
  }

  @override
  Future<SalaryDeduction> createSalaryDeduction(
    String token,
    SalaryDeductionInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final administrator = _activeUser();
    final user = _users.where((item) => item.id == input.userId).firstOrNull;
    if (user == null ||
        !user.active ||
        !(user.roles.contains('worker') || user.roles.contains('driver'))) {
      throw RepositoryException(
        S.current.deductionInvalidUser,
        statusCode: 400,
        code: 'invalid_deduction_user',
      );
    }
    if (input.amountMinor < 1 || input.amountMinor > 100000000) {
      throw RepositoryException(
        S.current.deductionInvalidAmount,
        statusCode: 400,
        code: 'invalid_deduction_amount',
      );
    }
    final comment = input.comment.trim();
    if (comment.isEmpty || comment.length > 300) {
      throw RepositoryException(
        S.current.deductionInvalidComment,
        statusCode: 400,
        code: 'invalid_deduction_comment',
      );
    }
    if (!_openDeductionMonths(user).contains(input.month)) {
      throw RepositoryException(
        S.current.deductionMonthClosed,
        statusCode: 409,
        code: 'deduction_month_closed',
      );
    }
    final deduction = SalaryDeduction(
      id: 'demo-deduction-${_salaryDeductions.length + 1}',
      userId: user.id,
      userName: user.displayName,
      isAddition: input.isAddition,
      month: input.month,
      amountMinor: input.amountMinor,
      comment: comment,
      createdAt: DateTime.now().toUtc().toIso8601String(),
      createdByName: administrator.displayName,
      cancellable: true,
    );
    _salaryDeductions.insert(0, deduction);
    return deduction;
  }

  @override
  Future<SalaryDeduction> cancelSalaryDeduction(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    final index = _salaryDeductions.indexWhere((item) => item.id == id);
    if (index < 0) {
      throw RepositoryException(
        S.current.deductionNotFound,
        statusCode: 404,
        code: 'salary_deduction_not_found',
      );
    }
    final current = _salaryDeductions[index];
    if (current.isCancelled) return _deductionAsShown(current);
    final user = _users.where((item) => item.id == current.userId).firstOrNull;
    if (user == null || !_openDeductionMonths(user).contains(current.month)) {
      throw RepositoryException(
        S.current.deductionMonthClosed,
        statusCode: 409,
        code: 'deduction_month_closed',
      );
    }
    final cancelled = SalaryDeduction(
      id: current.id,
      userId: current.userId,
      userName: current.userName,
      isAddition: current.isAddition,
      month: current.month,
      amountMinor: current.amountMinor,
      comment: current.comment,
      createdAt: current.createdAt,
      createdByName: current.createdByName,
      cancelledAt: DateTime.now().toUtc().toIso8601String(),
      cancelledByName: _activeUser().displayName,
    );
    _salaryDeductions[index] = cancelled;
    return cancelled;
  }

  @override
  Future<List<SalaryGroupRecipient>> previewSalaryGroup(
    String token, {
    required String month,
    required AnnouncementAudience audience,
  }) async {
    final preview = await previewAnnouncement(token, audience);
    return [
      for (final person in preview.items)
        if (_users.where((user) => user.id == person.id).firstOrNull
            case final user?
            when user.roles.contains('worker') || user.roles.contains('driver'))
          SalaryGroupRecipient(
            id: person.id,
            fullName: person.fullName,
            login: person.login,
            workplaceName: person.workplaceName,
            open: _openDeductionMonths(user).contains(month),
          ),
    ];
  }

  @override
  Future<SalaryGroupResult> createSalaryGroupChange(
    String token,
    SalaryGroupInput input,
  ) async {
    final people = await previewSalaryGroup(
      token,
      month: input.month,
      audience: input.audience,
    );
    final open = people.where((person) => person.open).toList();
    if (open.isEmpty) {
      throw RepositoryException(
        S.current.salaryGroupClosed,
        statusCode: 409,
        code: 'salary_group_empty',
      );
    }
    for (final person in open) {
      await createSalaryDeduction(
        token,
        SalaryDeductionInput(
          userId: person.id,
          month: input.month,
          amountMinor: input.amountMinor,
          comment: input.comment,
          isAddition: input.isAddition,
        ),
      );
    }
    return SalaryGroupResult(
      count: open.length,
      skipped: people.length - open.length,
    );
  }

  final List<CommonDayOff> _commonDaysOff = [];
  int _commonDayOffNumber = 0;

  /// The monthly amount of [user] shared out over the days from [start] to
  /// [end]: every day of employment, less unpaid common days off without a
  /// shift set by hand; days to come are planned, the rest earned.
  ({FixedPay pay, int planned, int accrued}) _demoFixedPay(
    AppUser user,
    DateTime start,
    DateTime end,
  ) {
    final monthly = user.fixedMonthlySalaryMinor ?? 0;
    final today = dateOnly(DateTime.now());
    final firstDay = user.employmentStartedOn;
    final months = <String, ({int length, int planned, int accrued})>{};
    var paidDays = 0;
    var periodDays = 0;
    for (
      var date = DateTime(start.year, start.month, start.day);
      !date.isAfter(end);
      date = DateTime(date.year, date.month, date.day + 1)
    ) {
      periodDays++;
      final key = dateOnly(date);
      if (firstDay != null && key.compareTo(firstDay) < 0) continue;
      if (_noShows.contains('${user.id}:$key')) continue;
      final dayOff = _commonDayOffOn(user, user.workplaceId, key);
      if (dayOff != null &&
          !dayOff.isPaid &&
          _shiftOverrides['${user.id}:$key']?.shiftType == null) {
        continue;
      }
      paidDays++;
      final month = key.substring(0, 7);
      final counted =
          months[month] ??
          (
            length: DateTime(date.year, date.month + 1, 0).day,
            planned: 0,
            accrued: 0,
          );
      months[month] = (
        length: counted.length,
        planned: counted.planned + 1,
        accrued: counted.accrued + (key.compareTo(today) <= 0 ? 1 : 0),
      );
    }
    var planned = 0;
    var accrued = 0;
    for (final counted in months.values) {
      planned += monthly * counted.planned ~/ counted.length;
      accrued += monthly * counted.accrued ~/ counted.length;
    }
    return (
      pay: FixedPay(
        monthlyMinor: monthly,
        paidDays: paidDays,
        periodDays: periodDays,
      ),
      planned: planned,
      accrued: accrued,
    );
  }

  /// The common day off of [user] on [date] (`YYYY-MM-DD`), at the
  /// workplace [workplaceId] they work at then; null when there is none.
  CommonDayOffMark? _commonDayOffOn(
    AppUser user,
    String? workplaceId,
    String date,
  ) {
    for (final day in _commonDaysOff) {
      if (date.compareTo(day.startsOn) < 0 || date.compareTo(day.endsOn) > 0) {
        continue;
      }
      if (day.forEveryone ||
          day.users.any((person) => person.id == user.id) ||
          (workplaceId != null &&
              day.workplaces.any((place) => place.id == workplaceId))) {
        return CommonDayOffMark(id: day.id, name: day.name, isPaid: day.isPaid);
      }
    }
    return null;
  }

  CommonDayOff _commonDayOffFrom(String id, CommonDayOffInput input) {
    final name = input.name.trim();
    if (name.isEmpty || name.length > 120) {
      throw RepositoryException(
        S.current.dayOffNameRequired,
        statusCode: 400,
        code: 'invalid_day_off_name',
      );
    }
    final starts = DateTime.tryParse(input.startsOn);
    final ends = DateTime.tryParse(input.endsOn);
    if (starts == null ||
        ends == null ||
        ends.isBefore(starts) ||
        ends.difference(starts).inDays >= 366) {
      throw RepositoryException(
        S.current.dayOffDatesInvalid,
        statusCode: 400,
        code: 'invalid_day_off_dates',
      );
    }
    final groups = [
      input.forEveryone,
      input.workplaceIds.isNotEmpty,
      input.userIds.isNotEmpty,
    ].where((chosen) => chosen).length;
    if (groups != 1) {
      throw RepositoryException(
        S.current.dayOffAudienceRequired,
        statusCode: 400,
        code: 'invalid_day_off_audience',
      );
    }
    return CommonDayOff(
      id: id,
      name: name,
      startsOn: input.startsOn,
      endsOn: input.endsOn,
      isPaid: input.isPaid,
      forEveryone: input.forEveryone,
      workplaces: [
        for (final place in _workplaces)
          if (input.workplaceIds.contains(place.id))
            NamedRef(id: place.id, name: place.name),
      ],
      users: [
        for (final user in _users)
          if (input.userIds.contains(user.id))
            NamedRef(id: user.id, name: user.displayName),
      ],
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  @override
  Future<List<CommonDayOff>> getCommonDaysOff(
    String token, {
    required DateTime from,
    required DateTime to,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final first = dateOnly(from), last = dateOnly(to);
    return [
      for (final day in _commonDaysOff)
        if (day.endsOn.compareTo(first) >= 0 &&
            day.startsOn.compareTo(last) <= 0)
          day,
    ]..sort((a, b) => a.startsOn.compareTo(b.startsOn));
  }

  @override
  Future<CommonDayOff> createCommonDayOff(
    String token,
    CommonDayOffInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    final day = _commonDayOffFrom(
      'demo-day-off-${++_commonDayOffNumber}',
      input,
    );
    _commonDaysOff.add(day);
    return day;
  }

  @override
  Future<CommonDayOff> updateCommonDayOff(
    String token,
    String id,
    CommonDayOffInput input, {
    String? expectedUpdatedAt,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final index = _commonDaysOff.indexWhere((day) => day.id == id);
    if (index < 0) {
      throw RepositoryException(
        S.current.dayOffNotFound,
        statusCode: 404,
        code: 'day_off_not_found',
      );
    }
    if (expectedUpdatedAt != null &&
        expectedUpdatedAt != _commonDaysOff[index].updatedAt) {
      throw RepositoryException(
        S.current.recordChanged,
        statusCode: 409,
        code: 'record_changed',
      );
    }
    final day = _commonDayOffFrom(id, input);
    _commonDaysOff[index] = day;
    return day;
  }

  @override
  Future<void> deleteCommonDayOff(String token, String id) async {
    _checkToken(token);
    _requireAdmin();
    final before = _commonDaysOff.length;
    _commonDaysOff.removeWhere((day) => day.id == id);
    if (_commonDaysOff.length == before) {
      throw RepositoryException(
        S.current.dayOffNotFound,
        statusCode: 404,
        code: 'day_off_not_found',
      );
    }
  }

  /// The active workers whose regular shift on [workDate] is [shiftTypeId],
  /// at [workplaceId] when one is named.
  List<AppUser> _shiftDayWorkers(
    DateTime workDate,
    String shiftTypeId,
    String? workplaceId,
  ) => [
    for (final user in _users)
      if (user.active &&
          user.roles.contains('worker') &&
          (workplaceId == null || user.workplaceId == workplaceId) &&
          _buildSchedule(user, workDate, 1).items.single.baseShift?.id ==
              shiftTypeId)
        user,
  ];

  @override
  Future<ShiftDayOvertimePreview> getShiftDayOvertime(
    String token, {
    required DateTime workDate,
    required String shiftTypeId,
    String? workplaceId,
  }) async {
    _checkToken(token);
    _requireAdmin();
    final type = _shiftTypes.where((item) => item.id == shiftTypeId).firstOrNull;
    if (type == null) throw RepositoryException(S.current.e35);
    return ShiftDayOvertimePreview(
      overtimeHourlyRateMinor: type.overtimeHourlyRateMinor,
      items: [
        for (final user in _shiftDayWorkers(workDate, shiftTypeId, workplaceId))
          ShiftDayWorker(
            userId: user.id,
            fullName: user.displayName,
            login: user.login,
            hourlyRateMinor: (user.fixedMonthlySalaryMinor ?? 0) > 0
                ? null
                : user.hourlyRateMinor,
          ),
      ],
    );
  }

  @override
  Future<ShiftDayOvertimeResult> assignShiftDayOvertime(
    String token,
    ShiftDayOvertimeInput input,
  ) async {
    _checkToken(token);
    _requireAdmin();
    if (input.people.isEmpty) {
      throw RepositoryException(
        S.current.shiftDayPeopleRequired,
        statusCode: 400,
        code: 'invalid_shift_day_people',
      );
    }
    final type = _shiftTypes
        .where((item) => item.id == input.shiftTypeId)
        .firstOrNull;
    if (type == null) throw RepositoryException(S.current.e35);
    final workers = {
      for (final user in _shiftDayWorkers(
        input.workDate,
        input.shiftTypeId,
        input.workplaceId,
      ))
        user.id: user,
    };
    final planned = <(AppUser, int, int, int)>[];
    for (final entry in input.people.entries) {
      final worker = workers[entry.key];
      if (worker == null) {
        throw RepositoryException(
          S.current.shiftDayPeopleChanged,
          statusCode: 409,
          code: 'shift_day_people_changed',
        );
      }
      final worked = _shiftOvertime(
        worker,
        input.workDate,
        input.actualStartTime,
        input.actualEndTime,
      );
      final own = (worker.fixedMonthlySalaryMinor ?? 0) > 0
          ? null
          : worker.hourlyRateMinor;
      final rate =
          entry.value ??
          input.hourlyRateMinor ??
          type.overtimeHourlyRateMinor ??
          own;
      if (rate == null) {
        throw RepositoryException(
          S.current.overtimeRateRequired,
          statusCode: 409,
          code: 'overtime_rate_required',
        );
      }
      planned.add((worker, worked.minutes, worked.before, rate));
    }
    final key = dateOnly(input.workDate);
    var minutes = 0;
    var income = 0;
    for (final (worker, workedMinutes, before, rate) in planned) {
      // The hours of the day are named anew, not added to.
      _overtimeAssignments.removeWhere(
        (item) =>
            item.userId == worker.id && item.workDate == key && !item.isCancelled,
      );
      final now = DateTime.now().toUtc().toIso8601String();
      final agencyRate = worker.agencyHourlyRateMinor ?? 0;
      final assignment = OvertimeAssignment(
        id: 'demo-overtime-${_overtimeAssignments.length + 1}-${worker.id}',
        userId: worker.id,
        userName: worker.displayName,
        workDate: key,
        paymentMonth: input.paymentMonth,
        minutes: workedMinutes,
        workerHourlyRateMinor: rate,
        workerIncomeMinor: workedMinutes * rate ~/ 60,
        agencyHourlyRateMinor: agencyRate,
        agencyIncomeMinor: workedMinutes * agencyRate ~/ 60,
        note: textOrNull(input.note),
        createdAt: now,
        updatedAt: now,
      );
      _overtimeAssignments.add(assignment);
      _overtimeBefore[assignment.id] = before;
      minutes += workedMinutes;
      income += assignment.workerIncomeMinor;
    }
    return ShiftDayOvertimeResult(
      count: planned.length,
      minutes: minutes,
      workerIncomeMinor: income,
    );
  }

  /// What was taken off the salary of [user] in a period, or with
  /// [additions] what was added to it, the earlier first: an amount counts
  /// from the day it was made, and one made for last month after it ended
  /// belongs to the last day of that month.
  List<SalaryDeductionAmount> _salaryDeductionsIn(
    AppUser user,
    DateTime start,
    DateTime afterPeriod, {
    bool additions = false,
  }) {
    final taken = <SalaryDeductionAmount>[];
    for (final item in _salaryDeductions.reversed) {
      if (item.userId != user.id ||
          item.isCancelled ||
          item.isAddition != additions) {
        continue;
      }
      var counted = item.createdDateTime;
      final month = DateTime.tryParse('${item.month}-01');
      if (counted == null || month == null) continue;
      counted = DateTime(counted.year, counted.month, counted.day);
      final monthEnd = DateTime(month.year, month.month + 1, 0);
      if (counted.isAfter(monthEnd)) counted = monthEnd;
      if (counted.isBefore(start) || !counted.isBefore(afterPeriod)) continue;
      taken.add(
        SalaryDeductionAmount(
          amountMinor: item.amountMinor,
          deductedOn: dateOnly(counted),
          comment: item.comment,
        ),
      );
    }
    return taken;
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
      // A lunch added to a day is not paid: it comes off the regular shift
      // or, on a day off, the first extra one.
      final regularEntries = <({String date, ShiftType shift})>[
        if (!isDriver)
          for (final day in schedule.items)
            if (day.baseShift case final shift?)
              (
                date: day.date,
                shift: _withExtraBreak(shift, day.extraBreakMinutes),
              ),
      ];
      final extraEntries = <({String date, ShiftType shift})>[
        if (!isDriver)
          for (final day in schedule.items)
            for (final request in day.approvedExtras)
              if (_shiftTypes
                      .where((type) => type.name == request.shiftTypeName)
                      .firstOrNull
                  case final shift?)
                (
                  date: day.date,
                  shift:
                      day.baseShift == null &&
                          request == day.approvedExtras.first
                      ? _withExtraBreak(shift, day.extraBreakMinutes)
                      : shift,
                ),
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
          .where((entry) => shiftHasEnded(entry.date, entry.shift, now))
          .toList(growable: false);
      final accruedExtraEntries = extraEntries
          .where((entry) => shiftHasEnded(entry.date, entry.shift, now))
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
      // A worker paid by the month earns the hours nothing; the days'
      // share of the amount stands where their pay would.
      final fixedPay = !isDriver && (user.fixedMonthlySalaryMinor ?? 0) > 0
          ? _demoFixedPay(user, start, end)
          : null;
      final hourlyRate = isDriver || fixedPay != null ? 0 : user.hourlyRateMinor;
      final agencyRate = isDriver ? 0 : (user.agencyHourlyRateMinor ?? 0);
      final accruedIncome =
          accruedMinutes * hourlyRate ~/ 60 + (fixedPay?.accrued ?? 0);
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
      final fixedMonthlySalaryMinor = isDriver || fixedPay != null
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
            var counted = DateTime.tryParse(item.reviewedAt ?? '')?.toLocal();
            if (item.userId != user.id ||
                item.status != AdvanceRequestStatus.approved ||
                counted == null) {
              return false;
            }
            // Approved after its month, before that salary was paid, an
            // advance belongs to the last day of that month.
            final month = DateTime.tryParse('${item.salaryMonth}-01');
            if (month != null) {
              final monthEnd = DateTime(month.year, month.month + 1, 0);
              if (counted.isAfter(monthEnd)) counted = monthEnd;
            }
            return !counted.isBefore(start) && counted.isBefore(afterPeriod);
          })
          .fold<int>(0, (total, item) => total + item.amountMinor);
      final salaryDeductions = _salaryDeductionsIn(user, start, afterPeriod);
      final salaryDeductionMinor = salaryDeductions.fold<int>(
        0,
        (total, item) => total + item.amountMinor,
      );
      final salaryAdditions = _salaryDeductionsIn(
        user,
        start,
        afterPeriod,
        additions: true,
      );
      final salaryAdditionMinor = salaryAdditions.fold<int>(
        0,
        (total, item) => total + item.amountMinor,
      );
      rows.add(
        PayrollRow(
          userId: user.id,
          userName: user.displayName,
          isDriver: isDriver,
          hourlyRateMinor: hourlyRate,
          fixedMonthlySalaryMinor: fixedMonthlySalaryMinor,
          fixedSalaryIncomeMinor: fixedSalaryIncomeMinor,
          fixedPay: fixedPay?.pay,
          plannedShiftCount: shifts.length,
          plannedRegularShiftCount: regularShifts.length,
          plannedExtraShiftCount: extraShifts.length,
          plannedMinutes: plannedMinutes,
          plannedIncomeMinor:
              plannedMinutes * hourlyRate ~/ 60 + (fixedPay?.planned ?? 0),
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
          salaryDeductionMinor: salaryDeductionMinor,
          salaryDeductions: salaryDeductions,
          salaryAdditionMinor: salaryAdditionMinor,
          salaryAdditions: salaryAdditions,
          workerTotalIncomeMinor:
              (isDriver
                  ? fixedSalaryIncomeMinor
                  : accruedIncome + overtime.workerGrossIncomeMinor) -
              housingDeductionMinor -
              advanceDeductionMinor -
              salaryDeductionMinor +
              salaryAdditionMinor,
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

  /// The driver must be an active driver and the vehicle in service.
  void _requireDemoTripCrew(String driverUserId, String vehicleId) {
    if (!_users.any(
      (item) =>
          item.id == driverUserId &&
          item.active &&
          item.roles.contains('driver'),
    )) {
      throw RepositoryException(S.current.e60);
    }
    // A route may use different drivers for each direction and date.
    if (!_vehicles.any((item) => item.id == vehicleId && item.isActive)) {
      throw RepositoryException(S.current.e62);
    }
  }

  void _validateDemoAssignment(
    DriverAssignmentInput input, {
    String? exceptId,
    String? exceptSeriesId,
  }) {
    _demoTripWorkplace(input.workplaceId);
    _requireDemoTripCrew(input.driverUserId, input.vehicleId);
    _demoTripStops(
      input.stops,
      input.transportDirection,
      input.workplaceOffsetMinutes,
    );
    // A run lasts to its last point: the last stop, or the workplace.
    int run(List<TripStop> stops, int workplaceOffsetMinutes) =>
        stops.fold<int>(
          workplaceOffsetMinutes < 1 ? 1 : workplaceOffsetMinutes,
          (last, stop) => stop.offsetMinutes > last ? stop.offsetMinutes : last,
        );
    final nextStart = input.departureAt;
    final nextEnd = nextStart.add(
      Duration(minutes: run(input.stops, input.workplaceOffsetMinutes)),
    );
    if (input.status == DriverAssignmentStatus.cancelled) return;
    final rival = _driverAssignments
        .where(
          (item) =>
              item.id != exceptId &&
              // The days of the template being saved are not rivals.
              (exceptSeriesId == null || item.seriesId != exceptSeriesId) &&
              item.status != DriverAssignmentStatus.cancelled &&
              DateTime.parse(item.departureAt).isBefore(nextEnd) &&
              nextStart.isBefore(
                DateTime.parse(item.departureAt).add(
                  Duration(
                    minutes: run(item.stops, item.workplaceOffsetMinutes),
                  ),
                ),
              ) &&
              (item.driverUserId == input.driverUserId ||
                  item.vehicleId == input.vehicleId),
        )
        .firstOrNull;
    if (rival == null) return;
    // Says which of the two is taken, as the API does.
    final driver = rival.driverUserId == input.driverUserId;
    throw RepositoryException(
      driver ? S.current.tripDriverBusy : S.current.tripVehicleBusy,
      statusCode: 409,
      code: driver ? 'driver_schedule_conflict' : 'vehicle_schedule_conflict',
    );
  }

  DriverAssignment _assignmentFromInput(
    String id,
    DriverAssignmentInput input, {
    String? seriesId,
    String? planId,
    bool seriesDetached = false,
  }) {
    final workplace = _workplaces.firstWhere(
      (item) => item.id == input.workplaceId,
    );
    final driver = _users.firstWhere((item) => item.id == input.driverUserId);
    final vehicle = _vehicles.firstWhere((item) => item.id == input.vehicleId);
    final now = DateTime.now().toUtc().toIso8601String();
    return DriverAssignment(
      id: id,
      name: input.name?.trim().isNotEmpty == true ? input.name!.trim() : null,
      stops: _currentStops(input.stops),
      workplaceOffsetMinutes: input.workplaceOffsetMinutes,
      seriesId: seriesId,
      planId: planId,
      seriesDetached: seriesDetached,
      shiftTypeId: input.shiftTypeId,
      shiftWorkDate: input.shiftWorkDate,
      transportDirection: input.transportDirection,
      shiftTypeName: _shiftTypes
          .where((t) => t.id == input.shiftTypeId)
          .firstOrNull
          ?.name,
      workplaceId: workplace.id,
      workplaceName: workplace.name,
      workplaceAddress: workplace.address ?? '',
      workplaceCity: workplace.city ?? '',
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

  bool _isDemoDate(String value) {
    final parsed = DateTime.tryParse(value);
    return parsed != null && dateOnly(parsed) == value;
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
      overtimeHourlyRateMinor: input.overtimeHourlyRateMinor,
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
      // A one-day shift applies on any weekday.
      if (!blocked && override?.shiftType != null) {
        baseShift = override!.shiftType!;
      }
      // A common day off takes the shift of the cycle; a shift set for the
      // day by hand stays.
      final commonDayOff = blocked
          ? null
          : _commonDayOffOn(user, plan?.workplaceId ?? user.workplaceId, key);
      if (commonDayOff != null && override?.shiftType == null) {
        baseShift = null;
      }
      final overtimeForDay = blocked
          ? <OvertimeAssignment>[]
          : _overtimeAssignments
                .where(
                  (a) =>
                      a.userId == user.id &&
                      a.workDate == key &&
                      !a.isCancelled,
                )
                .toList();
      // Named with the assignment, or asked for by its approved request.
      final overtimeBeforeMinutes = overtimeForDay.fold<int>(
        0,
        (sum, assignment) => sum + _earlyMinutes(assignment),
      );
      final approvedExtras = blocked
          ? const <ShiftRequest>[]
          : _shiftRequests
                .where(
                  (request) =>
                      request.userName == user.displayName &&
                      request.status == 'approved' &&
                      request.workDate == key,
                )
                .toList(growable: false);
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
          overtimeMinutes: overtimeForDay.fold<int>(
            0,
            (sum, a) => sum + a.minutes,
          ),
          overtimeBeforeMinutes: overtimeBeforeMinutes,
          // Overtime moved to the salary of a later month.
          overtimeDeferredMinutes: overtimeForDay
              .where((a) => a.effectivePaymentMonth != key.substring(0, 7))
              .fold<int>(0, (sum, a) => sum + a.minutes),
          // A day off has no shift to add a lunch to.
          extraBreakMinutes: baseShift != null || approvedExtras.isNotEmpty
              ? _extraBreaks['${user.id}:$key'] ?? 0
              : 0,
          baseShift: baseShift,
          approvedExtras: approvedExtras,
          override: blocked ? null : override,
          commonDayOff: commonDayOff,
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
