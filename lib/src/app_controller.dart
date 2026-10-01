import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'api/api_repository.dart';
import 'api/session_store.dart';
import 'localization/app_localizations.dart';
import 'models/directory_models.dart';
import 'models/models.dart';
import 'models/transport_models.dart';
import 'notifications/notification_device.dart';
import 'notifications/notifications_controller.dart';

class AppController extends ChangeNotifier {
  AppController(
    this.repository, {
    SessionStore? sessionStore,
    NotificationDevice? notificationDevice,
  }) : sessionStore = sessionStore ?? MemorySessionStore(),
       notifications = NotificationsController(
         repository,
         device: notificationDevice,
         // The in-memory demo has no remote events to poll.
         autoPoll: repository is! DemoRepository,
       );

  final BcRepository repository;
  final SessionStore sessionStore;
  final NotificationsController notifications;

  Session? _session;
  AccountKind? _activeExperienceKind;
  bool initialized = false;
  bool _initializing = false;
  bool loading = false;
  bool actionLoading = false;
  String? error;
  ThemeMode themeMode = ThemeMode.light;
  String language = 'ru';
  bool preferencesSaving = false;
  bool experienceLoading = false;
  List<AppUser> users = const [];
  List<RoleDefinition> roles = const [];
  List<Workplace> workplaces = const [];
  List<TransportRoute> routes = const [];
  List<Vehicle> vehicles = const [];
  List<DriverAssignment> driverAssignments = const [];
  List<ShiftType> shiftTypes = const [];
  List<ShiftRequest> shiftRequests = const [];
  List<AdvanceRequest> advanceRequests = const [];
  List<OvertimeRequest> overtimeRequests = const [];
  List<SickLeaveRequest> sickLeaveRequests = const [];
  bool requestsLoading = false;
  String? requestsError;
  ShiftSchedule? shiftSchedule;
  UserRouteStopAssignment? myRouteStopAssignment;
  List<ShiftRotationPlan> selectedShiftRotations = const [];
  PayrollReport? payrollReport;
  int requestDecisionsRevision = 0;

  /// Administrator-selected overtime assignments for the current report range.
  List<OvertimeAssignment> overtimeAssignments = const [];

  /// Employee-safe personal salary report. It intentionally has no agency
  /// economics because it is loaded from `/reports/payroll/me`.
  PayrollReport? myPayrollReport;
  WorkLog? currentWorkday;
  List<WorkLog> workLogs = const [];
  DriverTrackingFeed? driverTrackingFeed;
  DriverTrackingState? myDriverTracking;
  DirectoryFeed? directoryFeed;
  bool directoryLoading = false;
  String? directoryError;
  bool trackingLoading = false;
  bool trackingPublishing = false;
  bool _liveRefreshInProgress = false;
  bool _liveRefreshPending = false;
  StreamSubscription<void>? _operationalUpdateSubscription;
  Timer? _operationalUpdateReconnectTimer;
  Timer? _shiftCompletionRefreshTimer;
  String? _observedToken;
  int _operationalUpdateGeneration = 0;
  bool _disposed = false;
  Uint8List? avatarBytes;
  bool avatarLoading = false;
  String? _avatarUrl;

  AppUser? get currentUser => _session?.user;
  String? get token => _session?.token;
  AccountKind get activeExperienceKind {
    final user = currentUser;
    if (user == null) return AccountKind.worker;
    final selected = _activeExperienceKind;
    if (selected != null && _canUseExperience(user, selected)) {
      return selected;
    }
    return _defaultExperienceFor(user);
  }

  List<AccountKind> get availableExperienceKinds {
    final user = currentUser;
    if (user == null) return const [];
    final kinds = <AccountKind>[
      for (final kind in AccountKind.values)
        if (_canUseExperience(user, kind)) kind,
    ];
    return kinds.isEmpty ? const [AccountKind.worker] : kinds;
  }

  bool _canUseExperience(AppUser user, AccountKind kind) => switch (kind) {
    AccountKind.admin => user.isAdmin,
    AccountKind.driver => user.roles.contains('driver'),
    // Accounts with a custom operational role retain the employee interface
    // until that role receives its own workspace definition.
    AccountKind.worker =>
      user.roles.contains('worker') ||
          !user.roles.any(
            (role) =>
                isAdministratorRole(role) ||
                role == 'driver' ||
                role == 'worker',
          ),
  };

  AccountKind _defaultExperienceFor(AppUser user) {
    for (final kind in const [
      AccountKind.admin,
      AccountKind.driver,
      AccountKind.worker,
    ]) {
      if (_canUseExperience(user, kind)) return kind;
    }
    return AccountKind.worker;
  }

  List<ShiftRequest> get pendingShiftRequests => shiftRequests
      .where((request) => request.status == 'pending')
      .toList(growable: false);

  List<AdvanceRequest> get pendingAdvanceRequests => advanceRequests
      .where((request) => request.status == AdvanceRequestStatus.pending)
      .toList(growable: false);

  List<OvertimeRequest> get pendingOvertimeRequests =>
      overtimeRequests.where((r) => r.status == 'pending').toList();

  Future<List<OvertimeRequest>> _getOvertimeRequests(String authToken) async {
    try {
      return await repository.getOvertimeRequests(authToken);
    } on RepositoryException catch (exception) {
      // Allow a client rollout before the expand-only API deployment finishes.
      if (exception.statusCode != 404) rethrow;
      return const [];
    }
  }

  Future<List<SickLeaveRequest>> _getSickLeaveRequests(String authToken) async {
    try {
      return await repository.getSickLeaveRequests(authToken);
    } on RepositoryException catch (exception) {
      // A new optional module must not turn valid credentials into a login
      // failure while the client and API are being upgraded independently.
      // Authentication/server errors still propagate; writes never fall back.
      if (exception.statusCode != 404) rethrow;
      return const [];
    }
  }

  Future<void> initialize() async {
    if (initialized || _initializing) return;
    _initializing = true;
    notifyListeners();
    try {
      final stored = await sessionStore.read();
      if (stored == null) return;

      _session = stored;
      avatarBytes = null;
      _avatarUrl = null;
      try {
        final refreshedUser = await repository.getCurrentUser(stored.token);
        if (!refreshedUser.active) {
          throw RepositoryException(S.current.m617, statusCode: 401);
        }
        await _replaceCurrentUser(refreshedUser);
        await _loadSessionData();
        if (activeExperienceKind == AccountKind.admin) {
          await _loadAdminData();
        }
        _startOperationalUpdates();
      } on RepositoryException catch (exception) {
        if (exception.isAuthenticationFailure) {
          await _clearLocalSession();
          error = exception.message == S.current.m617
              ? exception.message
              : S.current.m618;
        } else {
          error = exception.message;
        }
      } catch (_) {
        error = S.current.m619;
      }
    } catch (_) {
      await _clearLocalSession(clearStore: false);
      error = S.current.m620;
    } finally {
      initialized = true;
      _initializing = false;
      notifyListeners();
    }
  }

  Future<bool> login(String login, String password) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      _session = await repository.login(login, password);
      if (!_session!.user.active) {
        throw RepositoryException(S.current.m617, statusCode: 401);
      }
      _activeExperienceKind = _defaultExperienceFor(_session!.user);
      _applyAccountPreferences(_session!.user);
      avatarBytes = null;
      _avatarUrl = null;
      await _loadSessionData();
      if (activeExperienceKind == AccountKind.admin) {
        await _loadAdminData();
      }
      _startOperationalUpdates();
      try {
        await sessionStore.write(_session!);
      } catch (_) {
        // Authentication still works if secure storage is temporarily
        // unavailable; the next launch will simply require a new login.
      }
      return true;
    } on RepositoryException catch (exception) {
      error = exception.message;
      _session = null;
      if (exception.isAuthenticationFailure) {
        try {
          await sessionStore.clear();
        } catch (_) {
          // A failed cleanup must not hide the authentication error.
        }
      }
      return false;
    } catch (_) {
      error = S.current.m621;
      _session = null;
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadSessionData() async {
    final authToken = token!;
    final experience = activeExperienceKind;
    final values = await Future.wait([
      repository.getShiftTypes(authToken),
      repository.getShiftRequests(authToken),
    ]);
    shiftTypes = values[0] as List<ShiftType>;
    overtimeRequests = await _getOvertimeRequests(authToken);
    sickLeaveRequests = await _getSickLeaveRequests(authToken);
    final loadedRequests = values[1] as List<ShiftRequest>;
    shiftRequests = experience == AccountKind.worker
        ? loadedRequests
              .where(
                (request) => request.userId != null
                    ? request.userId == currentUser?.id
                    : request.userName == currentUser?.displayName,
              )
              .toList(growable: false)
        : loadedRequests;
    try {
      advanceRequests = await repository.getAdvanceRequests(authToken);
    } on RepositoryException catch (exception) {
      // During a rolling deployment the older API has no advances route yet.
      if (exception.statusCode != 404) rethrow;
      advanceRequests = const [];
    }
    if (experience != AccountKind.admin) {
      users = const [];
      roles = const [];
      workplaces = const [];
      final loadedRoutes = await repository.getRoutes(authToken);
      routes = _routesForExperience(loadedRoutes, experience);
      final today = DateTime.now();
      try {
        final loadedAssignments = (await repository.getDriverAssignments(
          authToken,
          from: DateTime(today.year, today.month, today.day - 1),
          to: DateTime(today.year, today.month, today.day + 7),
        )).items;
        driverAssignments = _assignmentsForExperience(
          loadedAssignments,
          experience,
        );
      } on RepositoryException catch (exception) {
        if (exception.statusCode != 404) rethrow;
        driverAssignments = const [];
      }
    } else {
      routes = const [];
      vehicles = const [];
      driverAssignments = const [];
    }
    if (experience == AccountKind.worker) {
      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);
      final scheduleFrom = today.day == 1
          ? todayDate.subtract(const Duration(days: 1))
          : DateTime(today.year, today.month);
      final monthEnd = DateTime(today.year, today.month + 1, 0);
      final lookAhead = todayDate.add(const Duration(days: 21));
      final scheduleUntil = lookAhead.isAfter(monthEnd) ? lookAhead : monthEnd;
      final scheduleDays =
          calendarDayDifference(scheduleFrom, scheduleUntil) + 1;
      try {
        shiftSchedule = await repository.getShiftSchedule(
          authToken,
          from: scheduleFrom,
          days: scheduleDays,
        );
      } on RepositoryException catch (exception) {
        if (exception.statusCode != 404) rethrow;
        shiftSchedule = ShiftSchedule(
          userId: currentUser!.id,
          from: dateOnly(scheduleFrom),
          days: scheduleDays,
          items: const [],
        );
      }
      try {
        myRouteStopAssignment = await repository.getMyRouteStop(authToken);
      } on RepositoryException catch (exception) {
        if (exception.statusCode != 404) rethrow;
        // Older deployed APIs may not expose personal boarding stops yet.
        myRouteStopAssignment = null;
      }
      try {
        myPayrollReport = await repository.getMyPayrollReport(
          authToken,
          from: DateTime(today.year, today.month),
          to: monthEnd,
        );
      } on RepositoryException catch (exception) {
        if (exception.statusCode != 404) rethrow;
        // A rolling update can temporarily serve an API without the
        // employee-safe payroll endpoint. The dashboard still derives a
        // completed-shift fallback until that endpoint becomes available.
        myPayrollReport = null;
      }
    } else {
      shiftSchedule = null;
      myRouteStopAssignment = null;
      myPayrollReport = null;
    }
    if (experience == AccountKind.driver) {
      final workday = await repository.getWorkday(authToken);
      currentWorkday = workday.current;
      workLogs = workday.items;
      try {
        myDriverTracking = await repository.getMyDriverTracking(authToken);
      } on RepositoryException catch (exception) {
        if (exception.statusCode != 404) rethrow;
        myDriverTracking = DriverTrackingState(
          sharingEnabled: false,
          workdayOpen: currentWorkday?.isOpen ?? false,
        );
      }
    } else {
      currentWorkday = null;
      workLogs = const [];
      myDriverTracking = null;
    }
    _scheduleShiftCompletionRefresh();
  }

  void _scheduleShiftCompletionRefresh() {
    _shiftCompletionRefreshTimer?.cancel();
    _shiftCompletionRefreshTimer = null;
    if (_disposed || activeExperienceKind != AccountKind.worker) return;
    final schedule = shiftSchedule;
    if (schedule == null) return;
    final now = DateTime.now();
    DateTime? nextEnd;
    void consider(String date, ShiftType shift) {
      final end = _scheduledShiftEnd(date, shift);
      if (end == null || !end.isAfter(now)) return;
      if (nextEnd == null || end.isBefore(nextEnd!)) nextEnd = end;
    }

    for (final day in schedule.items) {
      if (day.baseShift case final shift?) consider(day.date, shift);
      for (final request in day.approvedExtras) {
        final shift = shiftTypes
            .where((item) => item.name == request.shiftTypeName)
            .firstOrNull;
        if (shift != null) consider(day.date, shift);
      }
    }
    final target = nextEnd;
    if (target == null) return;
    _shiftCompletionRefreshTimer = Timer(
      target.difference(now) + const Duration(seconds: 1),
      () => unawaited(refreshLiveData()),
    );
  }

  DateTime? _scheduledShiftEnd(String dateValue, ShiftType shift) {
    final date = DateTime.tryParse(dateValue);
    final startMinutes = parseClockMinutes(shift.startTime);
    if (date == null || startMinutes == null) return null;
    return DateTime(
      date.year,
      date.month,
      date.day,
      startMinutes ~/ 60,
      startMinutes % 60,
    ).add(Duration(minutes: shift.durationMinutes));
  }

  List<TransportRoute> _routesForExperience(
    List<TransportRoute> source,
    AccountKind experience,
  ) {
    final user = currentUser;
    if (user == null || experience == AccountKind.admin) return source;
    return switch (experience) {
      AccountKind.driver => source,
      AccountKind.worker =>
        source
            .where((route) => route.workplaceId == user.workplaceId)
            .toList(growable: false),
      AccountKind.admin => source,
    };
  }

  List<DriverAssignment> _assignmentsForExperience(
    List<DriverAssignment> source,
    AccountKind experience,
  ) {
    final user = currentUser;
    if (user == null || experience == AccountKind.admin) return source;
    return switch (experience) {
      AccountKind.driver =>
        source
            .where((assignment) => assignment.driverUserId == user.id)
            .toList(growable: false),
      AccountKind.worker =>
        source
            .where((assignment) => assignment.workplaceId == user.workplaceId)
            .toList(growable: false),
      AccountKind.admin => source,
    };
  }

  Future<void> _loadAdminData() async {
    final authToken = token!;
    final today = DateTime.now();
    final values = await Future.wait([
      repository.getUsers(authToken),
      repository.getRoles(authToken),
      repository.getWorkplaces(authToken),
      repository.getRoutes(authToken),
      repository.getVehicles(authToken),
      repository.getDriverAssignments(
        authToken,
        from: DateTime(today.year, today.month, today.day),
        to: DateTime(today.year, today.month, today.day + 35),
      ),
    ]);
    users = values[0] as List<AppUser>;
    roles = values[1] as List<RoleDefinition>;
    workplaces = values[2] as List<Workplace>;
    routes = values[3] as List<TransportRoute>;
    vehicles = values[4] as List<Vehicle>;
    driverAssignments = (values[5] as DriverAssignmentSchedule).items;
  }

  Future<void> refreshAdminData() async {
    if (token == null || activeExperienceKind != AccountKind.admin) return;
    actionLoading = true;
    error = null;
    notifyListeners();
    try {
      await _loadSessionData();
      await _loadAdminData();
    } on RepositoryException catch (exception) {
      await _recordRepositoryError(exception);
    } finally {
      actionLoading = false;
      notifyListeners();
    }
  }

  /// Silently refreshes operational data for an employee who keeps the app
  /// open while an administrator changes shifts, overtime, or account data.
  Future<void> refreshLiveData() async {
    final authToken = token;
    if (authToken == null) {
      return;
    }
    if (_liveRefreshInProgress ||
        loading ||
        actionLoading ||
        experienceLoading) {
      _liveRefreshPending = true;
      return;
    }
    _liveRefreshInProgress = true;
    try {
      if (activeExperienceKind == AccountKind.admin) {
        // Refresh incoming requests without clearing the administrator's open
        // route, rotation, or employee editor during an event notification.
        final requests = await Future.wait([
          repository.getAdvanceRequests(authToken),
          repository.getShiftRequests(authToken),
          _getOvertimeRequests(authToken),
          _getSickLeaveRequests(authToken),
        ]);
        if (token == authToken && !_disposed) {
          advanceRequests = requests[0] as List<AdvanceRequest>;
          shiftRequests = requests[1] as List<ShiftRequest>;
          overtimeRequests = requests[2] as List<OvertimeRequest>;
          sickLeaveRequests = requests[3] as List<SickLeaveRequest>;
          notifyListeners();
        }
        return;
      }
      final refreshedUser = await repository.getCurrentUser(authToken);
      if (!refreshedUser.active) {
        throw RepositoryException(S.current.m617, statusCode: 401);
      }
      await _replaceCurrentUser(refreshedUser, persist: false);
      await _loadSessionData();
      notifyListeners();
    } on RepositoryException catch (exception) {
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
        notifyListeners();
      }
      // Temporary network failures keep the last complete dashboard visible.
    } catch (_) {
      // The event stream reconnects automatically; the last complete
      // dashboard remains visible during a temporary network failure.
    } finally {
      _liveRefreshInProgress = false;
      if (_liveRefreshPending && token != null && !_disposed) {
        _liveRefreshPending = false;
        unawaited(Future<void>.microtask(refreshLiveData));
      }
    }
  }

  /// Keeps a targeted server-event subscription open. The API only emits an
  /// event to this account when its own schedule or payroll inputs changed.
  void ensureLiveUpdates() => _startOperationalUpdates();

  void _startOperationalUpdates() {
    final authToken = token;
    if (_disposed || authToken == null) {
      _stopOperationalUpdates();
      return;
    }
    notifications.bind(authToken, currentUser!.id, language);
    if (_operationalUpdateSubscription != null && _observedToken == authToken) {
      return;
    }

    _stopOperationalUpdates();
    _observedToken = authToken;
    final generation = ++_operationalUpdateGeneration;
    try {
      _operationalUpdateSubscription = repository
          .watchOperationalUpdates(authToken)
          .listen(
            (_) {
              unawaited(notifications.refresh());
              unawaited(refreshLiveData());
            },
            onError: (Object error) async {
              if (generation != _operationalUpdateGeneration || _disposed) {
                return;
              }
              if (error is RepositoryException &&
                  error.isAuthenticationFailure) {
                await _recordRepositoryError(error);
                if (!_disposed) notifyListeners();
              } else {
                _scheduleOperationalUpdateReconnect(generation);
              }
            },
            onDone: () => _scheduleOperationalUpdateReconnect(generation),
            cancelOnError: true,
          );
    } catch (_) {
      _scheduleOperationalUpdateReconnect(generation);
    }
  }

  void _scheduleOperationalUpdateReconnect(int generation) {
    if (_disposed || generation != _operationalUpdateGeneration) return;
    _operationalUpdateSubscription = null;
    _operationalUpdateReconnectTimer?.cancel();
    _operationalUpdateReconnectTimer = Timer(
      const Duration(seconds: 3),
      _startOperationalUpdates,
    );
  }

  void _stopOperationalUpdates() {
    _operationalUpdateGeneration += 1;
    _operationalUpdateReconnectTimer?.cancel();
    _operationalUpdateReconnectTimer = null;
    _observedToken = null;
    final subscription = _operationalUpdateSubscription;
    _operationalUpdateSubscription = null;
    if (subscription != null) unawaited(subscription.cancel());
  }

  /// Changes only the visible workspace for an account that has more than one
  /// operational role. Authorization is still enforced by the API on every
  /// request; this selector merely loads the corresponding client data.
  Future<bool> setActiveExperienceKind(AccountKind kind) async {
    final user = currentUser;
    if (user == null || !_canUseExperience(user, kind)) return false;
    if (activeExperienceKind == kind && !experienceLoading) return true;

    final previous = activeExperienceKind;
    _activeExperienceKind = kind;
    directoryFeed = null;
    directoryError = null;
    driverTrackingFeed = null;
    experienceLoading = true;
    error = null;
    notifyListeners();
    try {
      await _loadSessionData();
      if (kind == AccountKind.admin) {
        await _loadAdminData();
      }
      _startOperationalUpdates();
      return true;
    } on RepositoryException catch (exception) {
      _activeExperienceKind = previous;
      await _recordRepositoryError(exception);
      return false;
    } catch (_) {
      _activeExperienceKind = previous;
      error = S.current.m622;
      return false;
    } finally {
      experienceLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createUser(CreateUserInput input) async {
    return _perform(() async {
      final user = await repository.createUser(token!, input);
      users = [...users, user];
    });
  }

  Future<bool> refreshDriverAssignments({DateTime? from, DateTime? to}) async {
    final authToken = token;
    if (authToken == null) return false;
    final start = from ?? DateTime.now();
    final end = to ?? start.add(const Duration(days: 35));
    actionLoading = true;
    error = null;
    notifyListeners();
    try {
      final schedule = await repository.getDriverAssignments(
        authToken,
        from: DateTime(start.year, start.month, start.day),
        to: DateTime(end.year, end.month, end.day),
      );
      driverAssignments = schedule.items;
      return true;
    } on RepositoryException catch (exception) {
      await _recordRepositoryError(exception);
      return false;
    } finally {
      actionLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createVehicle(VehicleInput input) async {
    return _perform(() async {
      final vehicle = await repository.createVehicle(token!, input);
      vehicles = [...vehicles, vehicle]
        ..sort((left, right) => left.displayName.compareTo(right.displayName));
    });
  }

  Future<bool> updateVehicle(Vehicle vehicle, VehicleInput input) async {
    return _perform(() async {
      final updated = await repository.updateVehicle(token!, vehicle.id, input);
      vehicles = [
        for (final item in vehicles)
          if (item.id == vehicle.id) updated else item,
      ];
    });
  }

  Future<bool> deactivateVehicle(Vehicle vehicle) async {
    return _perform(() async {
      final updated = await repository.deactivateVehicle(token!, vehicle.id);
      vehicles = [
        for (final item in vehicles)
          if (item.id == vehicle.id) updated else item,
      ];
    });
  }

  /// Null on failure; otherwise whether trip history keeps it archived.
  Future<bool?> deleteVehicle(Vehicle vehicle) async {
    var archived = false;
    final success = await _perform(() async {
      archived = await repository.deleteVehicle(token!, vehicle.id);
      vehicles = vehicles.where((item) => item.id != vehicle.id).toList();
    });
    return success ? archived : null;
  }

  Future<bool> createDriverAssignment(DriverAssignmentInput input) async {
    return _perform(() async {
      final assignment = await repository.createDriverAssignment(token!, input);
      if (input.repeatUntil == null) {
        driverAssignments = [...driverAssignments, assignment]
          ..sort((left, right) => left.departureAt.compareTo(right.departureAt));
      } else {
        try {
          final repeated = await repository.getDriverAssignments(token!,
            from: DateTime.parse(input.serviceDate),
            to: DateTime.parse(input.repeatUntil!));
          final byId = {for (final item in driverAssignments) item.id: item,
            for (final item in repeated.items) item.id: item};
          driverAssignments = byId.values.toList()
            ..sort((left, right) => left.departureAt.compareTo(right.departureAt));
        } catch (_) {
          driverAssignments = [...driverAssignments, assignment];
        }
      }
    });
  }

  Future<bool> updateDriverAssignment(
    DriverAssignment assignment,
    DriverAssignmentInput input,
  ) async {
    return _perform(() async {
      final updated = await repository.updateDriverAssignment(
        token!,
        assignment.id,
        input,
      );
      driverAssignments = [
        for (final item in driverAssignments)
          if (item.id == assignment.id) updated else item,
      ]..sort((left, right) => left.departureAt.compareTo(right.departureAt));
    });
  }

  Future<bool> cancelDriverAssignment(DriverAssignment assignment) async {
    return _perform(() async {
      final updated = await repository.cancelDriverAssignment(
        token!,
        assignment.id,
      );
      driverAssignments = [
        for (final item in driverAssignments)
          if (item.id != assignment.id)
            item
          else if (assignment.status != DriverAssignmentStatus.completed)
            updated,
      ];
    });
  }

  Future<bool> archiveDriverAssignment(DriverAssignment assignment) async {
    return _perform(() async {
      await repository.archiveDriverAssignment(token!, assignment.id);
      driverAssignments = [
        for (final item in driverAssignments)
          if (item.id != assignment.id) item,
      ];
    });
  }

  Future<bool> progressDriverTrip(
    DriverAssignment assignment, {
    required bool complete,
  }) => _perform(() async {
    final updated = complete
        ? await repository.completeDriverTrip(token!, assignment.id)
        : await repository.startDriverTrip(token!, assignment.id);
    driverAssignments = [
      for (final item in driverAssignments)
        if (item.id == assignment.id) updated else item,
    ]..sort((left, right) => left.departureAt.compareTo(right.departureAt));
  });

  Future<bool> updateUser(AppUser user, UpdateUserInput input) async {
    return _perform(() async {
      final updated = await repository.updateUser(token!, user.id, input);
      users = [
        for (final item in users)
          if (item.id == user.id) updated else item,
      ];
    });
  }

  Future<List<UserRouteStopAssignment>> getUserRouteStops(String userId) async {
    final authToken = token;
    if (authToken == null) return const [];
    try {
      return await repository.getUserRouteStops(authToken, userId);
    } on RepositoryException catch (exception) {
      if (exception.statusCode == 404) return const [];
      rethrow;
    }
  }

  Future<bool> setUserRouteStop(
    String userId, {
    required String routeStopId,
    String? validFrom,
    String? validUntil,
  }) {
    return _perform(() async {
      final assignment = await repository.setUserRouteStop(
        token!,
        userId,
        routeStopId: routeStopId,
        validFrom: validFrom,
        validUntil: validUntil,
      );
      if (currentUser?.id == userId) {
        myRouteStopAssignment = assignment;
      }
    });
  }

  Future<bool> deleteUserRouteStop(String userId, String assignmentId) {
    return _perform(() async {
      await repository.deleteUserRouteStop(token!, userId, assignmentId);
      if (currentUser?.id == userId &&
          myRouteStopAssignment?.id == assignmentId) {
        myRouteStopAssignment = null;
      }
    });
  }

  Future<bool> deleteUser(AppUser user) async {
    return _perform(() async {
      await repository.deleteUser(token!, user.id);
      users = users.where((item) => item.id != user.id).toList();
    });
  }

  Future<bool> createRole(String name) async {
    return _perform(() async {
      final role = await repository.createRole(token!, name);
      roles = [...roles, role];
    });
  }

  Future<bool> deleteRole(RoleDefinition role) async {
    return _perform(() async {
      await repository.deleteRole(token!, role.id);
      roles = roles.where((item) => item.id != role.id).toList();
    });
  }

  Future<bool> createWorkplace({
    required String name,
    String? city,
    String? address,
  }) async {
    return _perform(() async {
      final workplace = await repository.createWorkplace(
        token!,
        name: name,
        city: city,
        address: address,
      );
      workplaces = [...workplaces, workplace];
    });
  }

  Future<bool> deleteWorkplace(Workplace workplace) async {
    return _perform(() async {
      await repository.deleteWorkplace(token!, workplace.id);
      workplaces = workplaces.where((item) => item.id != workplace.id).toList();
    });
  }

  Future<bool> updateWorkplace(
    Workplace workplace, {
    required String name,
    required String city,
    required String address,
  }) => _perform(() async {
    await repository.updateWorkplace(
      token!,
      workplace.id,
      name: name,
      city: city,
      address: address,
    );
    await _loadSessionData();
    await _loadAdminData();
  });

  Future<bool> createRoute(TransportRouteInput input) async {
    return _perform(() async {
      final route = await repository.createRoute(token!, input);
      routes = [...routes, route];
    });
  }

  Future<bool> deleteRoute(TransportRoute route) => _perform(() async {
    await repository.deleteRoute(token!, route.id);
    await _loadSessionData();
    await _loadAdminData();
  });

  Future<bool> createShiftType(ShiftTypeInput input) async {
    return _perform(() async {
      final type = await repository.createShiftType(token!, input);
      shiftTypes = [...shiftTypes, type];
    });
  }

  Future<bool> updateShiftType(ShiftType type, ShiftTypeInput input) async {
    return _perform(() async {
      final updated = await repository.updateShiftType(token!, type.id, input);
      shiftTypes = [
        for (final item in shiftTypes)
          if (item.id == type.id) updated else item,
      ];
      selectedShiftRotations = [
        for (final plan in selectedShiftRotations)
          ShiftRotationPlan(
            id: plan.id,
            userId: plan.userId,
            effectiveFrom: plan.effectiveFrom,
            workingWeekdays: plan.workingWeekdays,
            steps: [
              for (final step in plan.steps)
                if (step.id == type.id) updated else step,
            ],
          ),
      ];
      final schedule = shiftSchedule;
      if (schedule != null) {
        shiftSchedule = ShiftSchedule(
          userId: schedule.userId,
          from: schedule.from,
          days: schedule.days,
          historyStartedOn: schedule.historyStartedOn,
          items: [
            for (final day in schedule.items)
              ShiftScheduleDay(
                date: day.date,
                workplaceName: day.workplaceName,
                absenceReason: day.absenceReason,
                resumesOn: day.resumesOn,
                overtimeMinutes: day.overtimeMinutes,
                baseShift: day.baseShift?.id == type.id
                    ? updated
                    : day.baseShift,
                approvedExtras: day.approvedExtras,
                override: day.override == null
                    ? null
                    : ShiftScheduleOverride(
                        id: day.override!.id,
                        isDayOff: day.override!.isDayOff,
                        shiftType: day.override!.shiftType?.id == type.id
                            ? updated
                            : day.override!.shiftType,
                      ),
              ),
          ],
        );
      }
    });
  }

  Future<bool> deleteShiftType(ShiftType type) async {
    return _perform(() async {
      await repository.deleteShiftType(token!, type.id);
      shiftTypes = shiftTypes.where((item) => item.id != type.id).toList();
      selectedShiftRotations = selectedShiftRotations
          .where((plan) => plan.steps.every((step) => step.id != type.id))
          .toList();
    });
  }

  Future<bool> loadShiftRotations(AppUser user) async {
    return _perform(() async {
      selectedShiftRotations = await repository.getShiftRotations(
        token!,
        user.id,
      );
    });
  }

  Future<bool> saveShiftRotation(
    AppUser user, {
    required DateTime effectiveFrom,
    required List<String> shiftTypeIds,
    required List<int> workingWeekdays,
    bool typeDaysOnly = false,
  }) async {
    return _perform(() async {
      await repository.saveShiftRotation(
        token!,
        user.id,
        effectiveFrom: effectiveFrom,
        shiftTypeIds: shiftTypeIds,
        workingWeekdays: workingWeekdays,
        typeDaysOnly: typeDaysOnly,
      );
      selectedShiftRotations = await repository.getShiftRotations(
        token!,
        user.id,
      );
    });
  }

  Future<bool> interruptShiftRotation(
    AppUser user, {
    required DateTime from,
    DateTime? through,
    required String reason,
  }) => _perform(() async {
    selectedShiftRotations = await repository.interruptShiftRotation(
      token!,
      user.id,
      from: from,
      through: through,
      reason: reason,
    );
  });

  Future<bool> updateShiftInterruption(
    ShiftRotationPlan plan, {
    required DateTime from,
    DateTime? through,
  }) => _perform(() async {
    selectedShiftRotations = await repository.updateShiftInterruption(
      token!,
      plan,
      from: from,
      through: through,
    );
  });

  Future<bool> cancelShiftInterruption(ShiftRotationPlan plan) =>
      _perform(() async {
        selectedShiftRotations = await repository.cancelShiftInterruption(
          token!,
          plan,
        );
      });

  Future<bool> updateRequestDecision({
    required String type,
    required String id,
    required String expectedStatus,
    required String? expectedReviewedAt,
    required String decision,
    String? reviewNote,
  }) => _perform(() async {
    await repository.updateRequestDecision(
      token!,
      type: type,
      id: id,
      expectedStatus: expectedStatus,
      expectedReviewedAt: expectedReviewedAt,
      decision: decision,
      reviewNote: reviewNote,
    );
    requestDecisionsRevision++;
    await refreshRequests();
  });

  Future<ShiftSchedule?> loadUserSchedule(
    AppUser user, {
    required DateTime from,
    int days = 21,
  }) async {
    ShiftSchedule? result;
    final success = await _perform(() async {
      result = await repository.getShiftSchedule(
        token!,
        from: from,
        days: days,
        userId: user.id,
      );
    });
    return success ? result : null;
  }

  Future<bool> setShiftOverride(
    AppUser user, {
    required DateTime workDate,
    String? shiftTypeId,
    String? startTime,
    String? endTime,
  }) => _perform(() async {
    await repository.setShiftOverride(
      token!,
      userId: user.id,
      workDate: workDate,
      shiftTypeId: shiftTypeId,
      startTime: startTime,
      endTime: endTime,
    );
  });

  Future<bool> deleteShiftOverride(String id) => _perform(() async {
    await repository.deleteShiftOverride(token!, id);
  });

  Future<bool> deleteShiftRequest(ShiftRequest request) => _perform(() async {
    await repository.deleteShiftRequest(token!, request.id);
    shiftRequests = shiftRequests
        .where((item) => item.id != request.id)
        .toList(growable: false);
  });

  Future<bool> requestAdvance({
    required int amountMinor,
    String? requestNote,
  }) => _perform(() async {
    final advance = await repository.createAdvanceRequest(
      token!,
      amountMinor: amountMinor,
      requestNote: requestNote,
    );
    advanceRequests = [advance, ...advanceRequests];
  });

  /// Refreshes all request histories without resetting other page editors.
  Future<void> refreshRequests() async {
    final authToken = token;
    final userId = currentUser?.id;
    if (authToken == null || requestsLoading) return;
    requestsLoading = true;
    requestsError = null;
    notifyListeners();
    try {
      final values = await Future.wait([
        repository.getShiftRequests(authToken),
        repository.getAdvanceRequests(authToken),
        _getOvertimeRequests(authToken),
        _getSickLeaveRequests(authToken),
      ]);
      if (_disposed || token != authToken || currentUser?.id != userId) return;
      shiftRequests = values[0] as List<ShiftRequest>;
      advanceRequests = values[1] as List<AdvanceRequest>;
      overtimeRequests = values[2] as List<OvertimeRequest>;
      sickLeaveRequests = values[3] as List<SickLeaveRequest>;
    } on RepositoryException catch (exception) {
      if (!_disposed && token == authToken && currentUser?.id == userId) {
        requestsError = exception.message;
        if (exception.isAuthenticationFailure) {
          await _recordRepositoryError(exception);
        }
      }
    } catch (_) {
      if (!_disposed && token == authToken && currentUser?.id == userId) {
        requestsError = S.current.requestsLoadFailed;
      }
    } finally {
      requestsLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> reviewAdvanceRequest(
    AdvanceRequest request, {
    required bool approved,
    String? reviewNote,
  }) => _perform(() async {
    final updated = await repository.reviewAdvanceRequest(
      token!,
      request.id,
      approved: approved,
      reviewNote: reviewNote,
    );
    advanceRequests = advanceRequests
        .map((item) => item.id == updated.id ? updated : item)
        .toList(growable: false);
  });

  Future<bool> requestSickLeave({
    required String from,
    required String through,
    String? note,
    Uint8List? photo,
  }) => _perform(() async {
    await repository.createSickLeaveRequest(
      token!,
      from: from,
      through: through,
      note: note,
      photo: photo,
    );
    sickLeaveRequests = await repository.getSickLeaveRequests(token!);
  });
  Future<bool> reviewSickLeave(
    SickLeaveRequest request, {
    required bool approved,
    String? note,
  }) => _perform(() async {
    await repository.reviewSickLeaveRequest(
      token!,
      request.id,
      approved: approved,
      note: note,
    );
    sickLeaveRequests = await repository.getSickLeaveRequests(token!);
  });
  Future<bool> setWorkerNoShow(AppUser user, ShiftScheduleDay day) =>
      _perform(() async {
        await repository.setWorkerNoShow(
          token!,
          user.id,
          day.date,
          absent: !day.isNoShow,
        );
      });

  Future<bool> requestOvertime({
    required String workDate,
    required String actualEndTime,
    String? requestNote,
  }) => _perform(() async {
    final saved = await repository.createOvertimeRequest(
      token!,
      workDate: workDate,
      actualEndTime: actualEndTime,
      requestNote: requestNote,
    );
    overtimeRequests = [saved, ...overtimeRequests];
  });

  Future<bool> reviewOvertimeRequest(
    OvertimeRequest request, {
    required bool approved,
    String? reviewNote,
  }) => _perform(() async {
    final saved = await repository.reviewOvertimeRequest(
      token!,
      request.id,
      approved: approved,
      reviewNote: reviewNote,
    );
    overtimeRequests = [
      for (final item in overtimeRequests)
        if (item.id == saved.id) saved else item,
    ];
  });

  Future<bool> loadPayrollReport({
    required DateTime from,
    required DateTime to,
    String? userId,
  }) async {
    return _perform(() async {
      payrollReport = await repository.getPayrollReport(
        token!,
        from: from,
        to: to,
        userId: userId,
      );
    });
  }

  Future<bool> loadOvertimeAssignments({
    required DateTime from,
    required DateTime to,
    String? userId,
    bool includeCancelled = false,
  }) {
    return _perform(() async {
      overtimeAssignments = await repository.getOvertimeAssignments(
        token!,
        from: from,
        to: to,
        userId: userId,
        includeCancelled: includeCancelled,
      );
    });
  }

  Future<bool> createOvertimeAssignment(OvertimeAssignmentInput input) {
    return _perform(() async {
      final assignment = await repository.createOvertimeAssignment(
        token!,
        input,
      );
      overtimeAssignments = [assignment, ...overtimeAssignments]
        ..sort((left, right) => right.workDate.compareTo(left.workDate));
    });
  }

  Future<bool> setSalaryPaymentDate(
    String salaryMonth,
    DateTime? paymentOn, {
    String? workplaceId,
  }) => _perform(() async {
    await repository.setSalaryPaymentDate(
      token!,
      salaryMonth,
      paymentOn == null ? null : dateOnly(paymentOn),
      workplaceId: workplaceId,
    );
  });

  Future<bool> updateOvertimeAssignment(
    OvertimeAssignment assignment,
    OvertimeAssignmentUpdate input,
  ) {
    return _perform(() async {
      final updated = await repository.updateOvertimeAssignment(
        token!,
        assignment.id,
        input,
      );
      overtimeAssignments = [
        for (final item in overtimeAssignments)
          if (item.id == updated.id) updated else item,
      ]..sort((left, right) => right.workDate.compareTo(left.workDate));
    });
  }

  Future<bool> cancelOvertimeAssignment(OvertimeAssignment assignment) {
    return _perform(() async {
      final updated = await repository.cancelOvertimeAssignment(
        token!,
        assignment.id,
      );
      overtimeAssignments = [
        for (final item in overtimeAssignments)
          if (item.id == updated.id) updated else item,
      ];
    });
  }

  Future<Uint8List?> exportUsersXlsx() async {
    Uint8List? result;
    final success = await _perform(() async {
      result = await repository.exportUsersXlsx(token!);
    });
    return success ? result : null;
  }

  Future<UserImportSummary?> importUsersXlsx(Uint8List bytes) async {
    UserImportSummary? result;
    final success = await _perform(() async {
      result = await repository.importUsersXlsx(token!, bytes);
      users = await repository.getUsers(token!);
    });
    return success ? result : null;
  }

  Future<Uint8List?> downloadPayroll({
    required PayrollFileFormat format,
    required DateTime from,
    required DateTime to,
    String? userId,
  }) async {
    Uint8List? result;
    final success = await _perform(() async {
      result = await repository.downloadPayroll(
        token!,
        format: format,
        from: from,
        to: to,
        userId: userId,
      );
    });
    return success ? result : null;
  }

  Future<Uint8List?> downloadShiftSchedulePdf({
    required AppUser user,
    required DateTime month,
  }) async {
    Uint8List? result;
    final success = await _perform(() async {
      result = await repository.downloadShiftSchedulePdf(
        token!,
        userId: user.id,
        month: month,
      );
    });
    return success ? result : null;
  }

  Future<bool> loadCurrentUserAvatar({bool force = false}) async {
    final authToken = token;
    final avatarUrl = currentUser?.avatarUrl;
    if (authToken == null || avatarUrl == null || avatarUrl.isEmpty) {
      if (avatarBytes != null || _avatarUrl != null) {
        avatarBytes = null;
        _avatarUrl = null;
        notifyListeners();
      }
      return true;
    }
    if (!force && _avatarUrl == avatarUrl && avatarBytes != null) return true;

    avatarLoading = true;
    avatarBytes = null;
    _avatarUrl = avatarUrl;
    notifyListeners();
    try {
      avatarBytes = await repository.getAvatarBytes(authToken, avatarUrl);
      return true;
    } on RepositoryException catch (exception) {
      await _recordRepositoryError(exception);
      return false;
    } catch (_) {
      error = S.current.m623;
      return false;
    } finally {
      avatarLoading = false;
      notifyListeners();
    }
  }

  /// Loads another visible directory member's photo without changing the
  /// current-account avatar state or surfacing an unrelated global error.
  Future<Uint8List?> loadDirectoryAvatar(String? avatarUrl) async {
    final authToken = token;
    if (authToken == null || avatarUrl == null || avatarUrl.isEmpty) {
      return null;
    }
    try {
      return await repository.getAvatarBytes(authToken, avatarUrl);
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadCurrentUserAvatar(Uint8List bytes, String mimeType) async {
    return _perform(() async {
      final updated = await repository.uploadAvatar(token!, bytes, mimeType);
      await _replaceCurrentUser(updated);
      avatarBytes = null;
      _avatarUrl = null;
    });
  }

  Future<bool> deleteCurrentUserAvatar() async {
    return _perform(() async {
      final updated = await repository.deleteAvatar(token!);
      await _replaceCurrentUser(updated);
      avatarBytes = null;
      _avatarUrl = null;
    });
  }

  Future<bool> updateRoute(
    TransportRoute route,
    TransportRouteInput input,
  ) async {
    return _perform(() async {
      final updated = await repository.updateRoute(token!, route.id, input);
      routes = [
        for (final item in routes)
          if (item.id == route.id) updated else item,
      ];
      users = [
        for (final user in users)
          if (user.routeId == updated.id)
            AppUser(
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
              workplaceId: updated.workplaceId,
              workplaceName: updated.workplaceName,
              routeId: updated.id,
              routeName: updated.name,
              employmentStartedOn: user.employmentStartedOn,
              locale: user.locale,
              theme: user.theme,
              hourlyRateMinor: user.hourlyRateMinor,
              agencyHourlyRateMinor: user.agencyHourlyRateMinor,
              temporaryPassword: user.temporaryPassword,
              active: user.active,
            )
          else
            user,
      ];
    });
  }

  Future<bool> requestExtraShift({
    required String shiftTypeId,
    required DateTime workDate,
    String? requestNote,
  }) async {
    return _perform(() async {
      final request = await repository.requestExtraShift(
        token!,
        shiftTypeId: shiftTypeId,
        workDate: workDate,
        requestNote: requestNote,
      );
      shiftRequests = [request, ...shiftRequests];
    });
  }

  Future<bool> reviewShiftRequest(
    ShiftRequest request, {
    required bool approved,
    String? reviewNote,
  }) async {
    return _perform(() async {
      final reviewed = await repository.reviewShiftRequest(
        token!,
        request.id,
        approved: approved,
        reviewNote: reviewNote,
      );
      shiftRequests = [
        for (final item in shiftRequests)
          if (item.id == request.id) reviewed else item,
      ];
    });
  }

  Future<bool> startWorkday() async {
    return _perform(() async {
      try {
        // The server may already have an open day after a page reload or a
        // failed location-permission prompt. Reuse it instead of posting a
        // second start request (older API instances answer that with 409).
        final snapshot = await repository.getWorkday(token!);
        final existing = snapshot.current;
        if (existing != null && existing.isOpen) {
          final sharing = await repository.setDriverLocationSharing(token!, true);
          if (!sharing) {
            throw RepositoryException(S.current.m455,
                code: 'location_sharing_disabled');
          }
          _setOpenWorkday(existing, snapshot.items, sharingEnabled: sharing);
          await _refreshDriverAssignmentsAfterWorkday();
          return;
        }
        final workLog = await repository.startWorkday(token!);
        // Keep the client compatible with API instances where starting a
        // workday does not itself enable location sharing.
        final sharing = await repository.setDriverLocationSharing(token!, true);
        if (!sharing) {
          throw RepositoryException(S.current.m455,
              code: 'location_sharing_disabled');
        }
        _setOpenWorkday(workLog, [
          workLog,
          ...workLogs.where((item) => item.id != workLog.id),
        ], sharingEnabled: sharing);
        await _refreshDriverAssignmentsAfterWorkday();
      } on RepositoryException catch (startError) {
        if (startError.isAuthenticationFailure) rethrow;

        try {
          final snapshot = await repository.getWorkday(token!);
          final open = snapshot.current;
          if (open != null && open.isOpen) {
            _setOpenWorkday(open, snapshot.items, sharingEnabled: false);
            final sharing = await repository.setDriverLocationSharing(
              token!,
              true,
            );
            if (!sharing) {
              throw RepositoryException(S.current.m455,
                  code: 'location_sharing_disabled');
            }
            _setOpenWorkday(open, snapshot.items, sharingEnabled: sharing);
            await _refreshDriverAssignmentsAfterWorkday();
            return;
          }
        } on RepositoryException catch (syncError) {
          if (syncError.isAuthenticationFailure) rethrow;
        } catch (_) {
          // Preserve the original start error if reconciliation is unavailable.
        }
        rethrow;
      }
    });
  }

  void _setOpenWorkday(
    WorkLog workLog,
    List<WorkLog> logs, {
    required bool sharingEnabled,
  }) {
    currentWorkday = workLog;
    workLogs = logs;
    final state = myDriverTracking;
    myDriverTracking = DriverTrackingState(
      sharingEnabled: sharingEnabled,
      workdayOpen: true,
      updatedAt: state?.updatedAt,
      location: state?.location,
    );
  }

  Future<void> _refreshDriverAssignmentsAfterWorkday() async {
    final authToken = token;
    if (authToken == null) return;
    final today = DateTime.now();
    try {
      final loaded = (await repository.getDriverAssignments(
        authToken,
        from: DateTime(today.year, today.month, today.day),
        to: DateTime(today.year, today.month, today.day + 7),
      )).items;
      driverAssignments = _assignmentsForExperience(
        loaded,
        activeExperienceKind,
      );
    } on RepositoryException catch (exception) {
      if (exception.isAuthenticationFailure) rethrow;
      if (exception.statusCode == 404) {
        driverAssignments = const [];
      }
      // A workday action succeeds even when the optional transport refresh
      // is temporarily unavailable. Existing assignments stay on screen.
    } catch (_) {
      // Keep the completed workday state if a transport refresh is unavailable.
    }
  }

  Future<bool> finishWorkday() async {
    return _perform(() async {
      final workLog = await repository.finishWorkday(token!);
      currentWorkday = null;
      workLogs = [
        for (final item in workLogs)
          if (item.id == workLog.id) workLog else item,
      ];
      myDriverTracking = DriverTrackingState(
        sharingEnabled: false,
        workdayOpen: false,
        updatedAt: myDriverTracking?.updatedAt,
        location: myDriverTracking?.location,
      );
      await _refreshDriverAssignmentsAfterWorkday();
    });
  }

  Future<bool> loadDriverLocations({String? driverId}) async {
    final authToken = token;
    if (authToken == null) return false;
    trackingLoading = true;
    notifyListeners();
    try {
      driverTrackingFeed = await repository.getDriverLocations(
        authToken,
        driverId: driverId,
      );
      error = null;
      return true;
    } on RepositoryException catch (exception) {
      await _recordRepositoryError(exception);
      return false;
    } catch (_) {
      error = S.current.m624;
      return false;
    } finally {
      trackingLoading = false;
      notifyListeners();
    }
  }

  /// Loads the privacy-limited directory exposed to the current account.
  ///
  /// The screen applies its presentation filters locally, while this method
  /// still supports the API filters for future narrow searches and integrations.
  Future<bool> loadDirectory({
    String? query,
    String? role,
    String? workplaceId,
    String? routeId,
    bool sameWorkplace = false,
    bool sameShift = false,
    bool passengerOnMyRoute = false,
  }) async {
    final authToken = token;
    if (authToken == null) return false;
    directoryLoading = true;
    directoryError = null;
    notifyListeners();
    try {
      directoryFeed = await repository.getDirectory(
        authToken,
        query: query,
        role: role,
        workplaceId: workplaceId,
        routeId: routeId,
        sameWorkplace: sameWorkplace,
        sameShift: sameShift,
        passengerOnMyRoute: passengerOnMyRoute,
      );
      error = null;
      return true;
    } on RepositoryException catch (exception) {
      directoryError = exception.message;
      await _recordRepositoryError(exception);
      return false;
    } catch (_) {
      directoryError = S.current.m625;
      return false;
    } finally {
      directoryLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loadMyDriverTracking() async {
    final authToken = token;
    if (authToken == null || activeExperienceKind != AccountKind.driver) {
      return false;
    }
    try {
      myDriverTracking = await repository.getMyDriverTracking(authToken);
      notifyListeners();
      return true;
    } on RepositoryException catch (exception) {
      await _recordRepositoryError(exception);
      notifyListeners();
      return false;
    }
  }

  Future<bool> setDriverLocationSharing(bool enabled) async {
    return _perform(() async {
      final sharing = await repository.setDriverLocationSharing(
        token!,
        enabled,
      );
      final state = myDriverTracking;
      myDriverTracking = DriverTrackingState(
        sharingEnabled: sharing,
        workdayOpen: currentWorkday?.isOpen ?? state?.workdayOpen ?? false,
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        location: state?.location,
      );
    });
  }

  Future<bool> publishDriverLocation(DriverLocationInput input) async {
    final authToken = token;
    if (authToken == null) return false;
    trackingPublishing = true;
    try {
      DriverLocation location;
      try {
        location = await repository.publishDriverLocation(authToken, input);
      } on RepositoryException catch (exception) {
        if (exception.code != 'location_sharing_disabled' ||
            currentWorkday?.isOpen != true ||
            myDriverTracking?.sharingEnabled != true) {
          rethrow;
        }
        // A stale server-side sharing flag can occur after restoring a day.
        // Re-enable it once before retrying the same position.
        final enabled = await repository.setDriverLocationSharing(authToken, true);
        if (!enabled) rethrow;
        location = await repository.publishDriverLocation(authToken, input);
      }
      final state = myDriverTracking;
      myDriverTracking = DriverTrackingState(
        sharingEnabled: state?.sharingEnabled ?? true,
        workdayOpen: currentWorkday?.isOpen ?? state?.workdayOpen ?? false,
        updatedAt: state?.updatedAt,
        location: location,
      );
      error = null;
      return true;
    } on RepositoryException catch (exception) {
      await _recordRepositoryError(exception);
      return false;
    } catch (_) {
      error = S.current.m455;
      return false;
    } finally {
      trackingPublishing = false;
      notifyListeners();
    }
  }

  Future<void> _replaceCurrentUser(
    AppUser updated, {
    bool persist = true,
  }) async {
    final session = _session;
    if (session == null) return;
    _session = Session(token: session.token, user: updated);
    if (_activeExperienceKind == null ||
        !_canUseExperience(updated, _activeExperienceKind!)) {
      _activeExperienceKind = _defaultExperienceFor(updated);
    }
    _applyAccountPreferences(updated);
    users = [
      for (final user in users)
        if (user.id == updated.id) updated else user,
    ];
    if (persist) {
      try {
        await sessionStore.write(_session!);
      } catch (_) {
        // The active session remains usable when storage is unavailable.
      }
    }
  }

  Future<bool> _perform(Future<void> Function() operation) async {
    actionLoading = true;
    error = null;
    notifyListeners();
    try {
      await operation();
      return true;
    } on RepositoryException catch (exception) {
      await _recordRepositoryError(exception);
      return false;
    } catch (_) {
      error = S.current.m626;
      return false;
    } finally {
      actionLoading = false;
      notifyListeners();
      if (_liveRefreshPending && token != null && !_disposed) {
        _liveRefreshPending = false;
        unawaited(Future<void>.microtask(refreshLiveData));
      }
    }
  }

  Future<void> logout() async {
    final authToken = token;
    await _clearLocalSession();
    error = null;
    notifyListeners();
    if (authToken != null) {
      try {
        await repository.logout(authToken);
      } catch (_) {
        // Local logout must still succeed while the API is unavailable.
      }
    }
  }

  Future<void> _recordRepositoryError(RepositoryException exception) async {
    if (exception.isAuthenticationFailure) {
      await _clearLocalSession();
      error = S.current.m618;
    } else {
      error = exception.message;
    }
  }

  Future<void> _clearLocalSession({bool clearStore = true}) async {
    notifications.clear();
    _stopOperationalUpdates();
    _shiftCompletionRefreshTimer?.cancel();
    _shiftCompletionRefreshTimer = null;
    _session = null;
    _activeExperienceKind = null;
    experienceLoading = false;
    users = const [];
    roles = const [];
    workplaces = const [];
    routes = const [];
    vehicles = const [];
    driverAssignments = const [];
    shiftTypes = const [];
    shiftRequests = const [];
    advanceRequests = const [];
    shiftSchedule = null;
    myRouteStopAssignment = null;
    selectedShiftRotations = const [];
    payrollReport = null;
    overtimeAssignments = const [];
    overtimeRequests = const [];
    sickLeaveRequests = const [];
    requestsError = null;
    myPayrollReport = null;
    currentWorkday = null;
    workLogs = const [];
    driverTrackingFeed = null;
    myDriverTracking = null;
    directoryFeed = null;
    directoryLoading = false;
    directoryError = null;
    trackingLoading = false;
    trackingPublishing = false;
    avatarBytes = null;
    avatarLoading = false;
    _avatarUrl = null;
    if (clearStore) {
      try {
        await sessionStore.clear();
      } catch (_) {
        // In-memory authorization is cleared even if storage is unavailable.
      }
    }
  }

  Future<bool> setTheme(ThemeMode value) => _savePreferences(
    theme: value == ThemeMode.system ? ThemeMode.light : value,
  );

  Future<bool> setLanguage(String value) => _savePreferences(language: value);

  Future<bool> _savePreferences({ThemeMode? theme, String? language}) async {
    final previousTheme = themeMode;
    final previousLanguage = this.language;
    final nextTheme = theme ?? themeMode;
    final nextLanguage = _supportedLanguage(language ?? this.language);
    if (nextTheme == previousTheme && nextLanguage == previousLanguage) {
      return true;
    }
    themeMode = nextTheme;
    this.language = nextLanguage;
    final authToken = token;
    if (authToken == null) {
      notifyListeners();
      return true;
    }
    preferencesSaving = true;
    error = null;
    notifyListeners();
    try {
      final updated = await repository.updateMyPreferences(
        authToken,
        locale: this.language,
        theme: _themeWireName(themeMode),
      );
      await _replaceCurrentUser(updated);
      return true;
    } on RepositoryException catch (exception) {
      themeMode = previousTheme;
      this.language = previousLanguage;
      await _recordRepositoryError(exception);
      return false;
    } catch (_) {
      themeMode = previousTheme;
      this.language = previousLanguage;
      error = S.current.m627;
      return false;
    } finally {
      preferencesSaving = false;
      notifyListeners();
    }
  }

  void _applyAccountPreferences(AppUser user) {
    language = _supportedLanguage(user.locale);
    notifications.language = language;
    themeMode = switch (user.theme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.light,
    };
  }

  String _supportedLanguage(String value) {
    final languageCode = value.trim().split('-').first.toLowerCase();
    return switch (languageCode) {
      'cs' || 'uk' || 'ru' || 'en' => languageCode,
      _ => 'ru',
    };
  }

  String _themeWireName(ThemeMode value) => switch (value) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'light',
  };

  void clearError() {
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    notifications.dispose();
    _stopOperationalUpdates();
    _shiftCompletionRefreshTimer?.cancel();
    super.dispose();
  }
}
