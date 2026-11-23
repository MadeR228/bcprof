import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'api/api_repository.dart';
import 'api/avatar_cache.dart';
import 'api/avatar_picture.dart';
import 'api/live_channel.dart';
import 'api/session_store.dart';
import 'driver_positions_feed.dart';
import 'localization/app_localizations.dart';
import 'models/admin_overview.dart';
import 'models/advance_rules.dart';
import 'models/announcement_models.dart';
import 'models/directory_models.dart';
import 'models/extra_shift.dart';
import 'models/models.dart';
import 'models/request_feed.dart';
import 'models/transport_models.dart';
import 'models/trip_cache.dart';
import 'models/user_list.dart';
import 'notifications/notification_device.dart';
import 'notifications/notifications_controller.dart';

class AppController extends ChangeNotifier {
  AppController(
    this.repository, {
    SessionStore? sessionStore,
    NotificationDevice? notificationDevice,
    AvatarCache? avatarCache,
  }) : sessionStore = sessionStore ?? MemorySessionStore(),
       _avatarCache = avatarCache,
       notifications = NotificationsController(
         repository,
         device: notificationDevice,
         // The in-memory demo has no remote events to poll.
         autoPoll: repository is! DemoRepository,
       );

  final BcRepository repository;
  final SessionStore sessionStore;
  final NotificationsController notifications;

  /// Photos kept on the device between runs of the application. There is
  /// none in the demo, nor in a browser, which keeps them itself.
  final AvatarCache? _avatarCache;

  Session? _session;
  AccountKind? _activeExperienceKind;
  bool initialized = false;
  bool _initializing = false;
  bool loading = false;
  bool actionLoading = false;
  String? error;
  ThemeMode themeMode = ThemeMode.light;
  String language = 'cs';
  bool preferencesSaving = false;
  bool experienceLoading = false;

  /// The page of the employee list on screen: [usersPage] of [usersPages]
  /// for [usersQuery], in the server's order. It is never the whole staff;
  /// another page, a filter or a search asks the server again, and search
  /// fields elsewhere ask it with [findUsers].
  List<AppUser> users = const [];
  UserListQuery usersQuery = const UserListQuery();
  int usersPage = 1;
  int usersPages = 1;

  /// How many accounts [usersQuery] matches on all pages together.
  int usersTotal = 0;
  bool usersLoading = false;
  String? usersError;
  UserCounts userCounts = const UserCounts();
  int _usersGeneration = 0;
  // Accounts seen in list pages and searches, for lookups by id.
  final _knownUsers = <String, AppUser>{};
  List<RoleDefinition> roles = const [];
  List<Workplace> workplaces = const [];
  List<Vehicle> vehicles = const [];

  /// The trips of the signed-in driver or worker around today. An
  /// administrator reads trips one date at a time; see [dayTrips].
  List<DriverAssignment> driverAssignments = const [];

  /// The page of standing trips on screen - commutes by the employees'
  /// schedule first, then standing trips by days of the week: [standingPage]
  /// of [standingPages] for the words of [standingSearch]. The server keeps
  /// the rest and does the searching. Only settings are kept here; the days
  /// of a standing trip are read when a date is opened.
  List<StandingTrip> standingTrips = const [];
  String standingSearch = '';
  int standingPage = 1;
  int standingPages = 1;

  /// How many standing trips [standingSearch] finds on all pages together.
  int standingTotal = 0;
  bool standingLoading = false;
  String? standingError;
  int _standingGeneration = 0;

  /// The standing trips by days of the week on that page: one record for
  /// all the days a shift is worked.
  List<TripSeries> get tripSeries => [
    for (final item in standingTrips) ?item.series,
  ];

  /// The commutes by the employees' schedule on that page: chosen people
  /// and, for every shift, a trip to work and a trip back.
  List<TripPlan> get tripPlans => [
    for (final item in standingTrips) ?item.plan,
  ];

  /// What an administrator has to look at in transport.
  List<TransportIssue> transportIssues = const [];

  /// The figures of the transport page, counted by the server.
  TransportSummary transportSummary = const TransportSummary();

  /// What an administrator looks at first, counted by the server for the
  /// last [overviewDays] days; null until it has been read, and from a
  /// server that does not count it ([overviewUnavailable]).
  AdminOverview? adminOverview;
  int overviewDays = overviewDefaultDays;
  bool overviewLoading = false;
  bool overviewUnavailable = false;
  String? overviewError;

  /// What is kept of the overview has to be read again before it is shown.
  bool overviewStale = true;
  int _overviewGeneration = 0;

  /// The trips that leave today, as the overview shows them.
  List<DriverAssignment> todayTrips = const [];

  /// The date whose trips an administrator looks at, and the trips that
  /// leave on it. Another date is read when it is opened and kept: coming
  /// back to it asks nothing while nothing has changed.
  DateTime tripsDate = _dateOf(DateTime.now());
  List<DriverAssignment> dayTrips = const [];
  bool dayTripsLoading = false;
  String? dayTripsError;
  int _dayTripsGeneration = 0;

  /// Goes up whenever trips may have changed. A page that shows trips reads
  /// the ones on screen again; every other date waits until it is opened.
  int tripsRevision = 0;
  final _tripDays = AnswerCache<TripDayKey, List<DriverAssignment>>();
  final _tripCalendars = AnswerCache<TripCalendarKey, TripCalendar>();

  // An action that knows which trips it changed has said so itself.
  bool _tripChangeKnown = false;

  // The revision of trips the figures were last read for.
  int _figuresRevision = -1;

  /// Whether the counters and what needs a look were read before trips last
  /// changed.
  bool get transportFiguresStale => _figuresRevision != tripsRevision;

  static DateTime _dateOf(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// The page of the shared stops on screen: [stopsPage] of [stopsPages]
  /// for [stopsQuery]. The server keeps the rest and does the searching.
  List<TransportStop> stops = const [];
  String stopsQuery = '';
  int stopsPage = 1;
  int stopsPages = 1;
  int stopsTotal = 0;
  bool stopsLoading = false;
  bool stopsLoaded = false;
  String? stopsError;
  int _stopsGeneration = 0;
  List<ShiftType> shiftTypes = const [];

  /// The page of requests on screen: [requestsPage] of [requestsPages] for
  /// [requestsQuery], newest first, of every kind together. The server keeps
  /// the rest; another page, a filter or a search asks it again.
  List<RequestEntry> requests = const [];
  RequestQuery requestsQuery = const RequestQuery();
  int requestsPage = 1;
  int requestsPages = 1;

  /// How many requests [requestsQuery] matches on all pages together.
  int requestsTotal = 0;
  bool requestsLoading = false;
  String? requestsError;
  int _requestsGeneration = 0;
  // Whose requests the page shows; another account or workspace starts anew.
  String? _requestsOwner;

  /// How many requests wait for a decision, counted by the server.
  RequestCounts requestCounts = const RequestCounts();

  /// The signed-in worker's own request for an extra shift that still waits
  /// for a decision; the home page reminds of it.
  ShiftRequest? pendingShiftRequest;

  /// What the signed-in employee can take as an advance and from which
  /// salary, as the server counts it. Null for an administrator, until it is
  /// read, and with a server that does not report it.
  AdvanceBalance? advanceBalance;
  ShiftSchedule? shiftSchedule;

  /// The stop the signed-in worker boards at today, if one is assigned.
  UserStopAssignment? myStop;
  List<ShiftRotationPlan> selectedShiftRotations = const [];
  PayrollReport? payrollReport;
  int requestDecisionsRevision = 0;

  /// Administrator-selected overtime assignments for the current report range.
  List<OvertimeAssignment> overtimeAssignments = const [];

  /// What administrators took off the salaries of [salaryDeductionsMonth],
  /// the latest first, with what was taken back.
  List<SalaryDeduction> salaryDeductions = const [];

  /// The salary month (`YYYY-MM`) [salaryDeductions] belongs to.
  String? salaryDeductionsMonth;

  /// The common days off of the period on screen, the earliest first; null
  /// until they were read.
  List<CommonDayOff>? commonDaysOff;

  /// The period [commonDaysOff] is of, as `from|to`.
  String? _daysOffKey;

  /// The days off of the periods read before, by `from|to`: going back to
  /// one asks the server nothing. Emptied when somebody else may have
  /// changed a day off.
  final Map<String, List<CommonDayOff>> _daysOffCache = {};

  /// Somebody may have changed a day off: the one on screen is read again
  /// with the next live refresh.
  bool _daysOffChanged = false;

  /// Employee-safe personal salary report. It intentionally has no agency
  /// economics because it is loaded from `/reports/payroll/me`.
  PayrollReport? myPayrollReport;
  WorkLog? currentWorkday;
  List<WorkLog> workLogs = const [];

  /// The buses on the map, kept apart so a moving bus rebuilds the map
  /// and nothing else. Filled while a map watches, see
  /// [watchDriverPositions].
  final driverPositions = DriverPositionsFeed();
  DriverTrackingState? myDriverTracking;

  /// The page of the team directory on screen: [directoryPage] of
  /// [directoryPages] for [directoryQuery].
  List<DirectoryPerson> directoryPeople = const [];
  DirectoryListQuery directoryQuery = const DirectoryListQuery();
  int directoryPage = 1;
  int directoryPages = 1;

  /// How many people [directoryQuery] matches on all its pages.
  int directoryTotal = 0;
  bool directoryLoaded = false;
  bool directoryLoading = false;
  String? directoryError;
  int _directoryGeneration = 0;

  /// The page of trip handover requests on a driver's screen:
  /// [handoverPage] of [handoverPages] for [handoverQuery], newest first.
  List<DriverHandoverRequest> handoverRequests = const [];
  HandoverQuery handoverQuery = const HandoverQuery();
  int handoverPage = 1;
  int handoverPages = 1;

  /// How many requests [handoverQuery] matches on all its pages.
  int handoverTotal = 0;
  bool handoverLoaded = false;
  bool handoverLoading = false;
  String? handoverError;
  int _handoverGeneration = 0;

  /// Colleagues on the same shift today, for the home page of a worker.
  int? teamOnShiftCount;
  // Photos already downloaded, newest last. Their URLs carry a version, so a
  // kept photo never goes stale.
  final _avatars = <String, _Avatar>{};
  bool trackingPublishing = false;
  bool _liveRefreshInProgress = false;
  bool _liveRefreshPending = false;
  StreamSubscription<LiveEvent>? _operationalUpdateSubscription;

  /// The live connection while it is open.
  LiveChannel? _live;

  /// The session whose live connection was ready last: a new connection of
  /// the same session reads what it may have missed.
  String? _liveReadyToken;

  /// Live connections in a row that ended before they were ready. After a
  /// few the server's event stream stands in until [_eventStreamUntil].
  int _liveFailures = 0;
  DateTime? _eventStreamUntil;

  /// How many maps watch the buses now.
  int _positionWatchers = 0;
  Timer? _positionPolling;

  /// Whether the application is on screen; in the background no map is
  /// seen, so the buses are not asked for.
  bool _foreground = true;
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

  /// The requests the list of the signed-in account opens with: those that
  /// wait for an administrator's decision, or all an employee has made.
  RequestQuery get defaultRequestsQuery =>
      activeExperienceKind == AccountKind.admin
      ? RequestQuery.waiting
      // Named explicitly: an administrator working as an employee would
      // otherwise be answered with everybody's requests.
      : RequestQuery(userId: currentUser?.id);

  /// The signed-in worker's own waiting request for an extra shift.
  RequestQuery get _ownPendingShift => RequestQuery(
    kind: RequestKind.shift,
    status: 'pending',
    userId: currentUser?.id,
  );

  void _showRequests(RequestPage page) {
    requests = page.items;
    requestsPage = page.page;
    requestsPages = page.pages;
    requestsTotal = page.total;
    requestsError = null;
  }

  /// Reads everything the app shows about requests: the page on screen, the
  /// number that waits, and a worker's own waiting extra shift. Throws when
  /// the server cannot be read.
  Future<void> _readRequests(String authToken) async {
    final generation = ++_requestsGeneration;
    final values = await Future.wait([
      repository.getRequestPage(
        authToken,
        query: requestsQuery,
        page: requestsPage,
      ),
      repository.getRequestCounts(authToken),
      if (activeExperienceKind == AccountKind.worker)
        repository.getRequestPage(authToken, query: _ownPendingShift, limit: 1),
    ]);
    if (token != authToken) return;
    if (generation == _requestsGeneration) {
      _showRequests(values[0] as RequestPage);
      // A page asked for meanwhile gave way to this answer.
      requestsLoading = false;
    }
    requestCounts = values[1] as RequestCounts;
    pendingShiftRequest = values.length > 2
        ? (values[2] as RequestPage).items.firstOrNull?.shift
        : null;
  }

  /// Rereads the requests after something changed them. A failure is
  /// ignored: the change that led here has succeeded, and the next load
  /// brings the page up to date.
  Future<void> _reloadRequests() async {
    final authToken = token;
    if (authToken == null) return;
    try {
      await _readRequests(authToken);
    } catch (_) {
      // The page on screen stays as it is.
    }
  }

  /// Reads page [page] of the requests for [query]; the current query and
  /// page when omitted. A changed query starts from its first page. The page
  /// on screen stays in place until the answer arrives.
  Future<void> loadRequests({RequestQuery? query, int? page}) async {
    final authToken = token;
    if (authToken == null) return;
    final generation = ++_requestsGeneration;
    final asked = query ?? requestsQuery;
    final number = page ?? (asked == requestsQuery ? requestsPage : 1);
    requestsQuery = asked;
    requestsLoading = true;
    requestsError = null;
    notifyListeners();
    try {
      final answer = await repository.getRequestPage(
        authToken,
        query: asked,
        page: number,
      );
      if (generation != _requestsGeneration || token != authToken) return;
      _showRequests(answer);
    } on RepositoryException catch (exception) {
      if (generation != _requestsGeneration) return;
      if (exception.statusCode == 404) {
        // An API that cannot page requests yet has none to show.
        _showRequests(const RequestPage(items: []));
        return;
      }
      requestsError = exception.message;
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
      }
    } catch (_) {
      if (generation != _requestsGeneration) return;
      requestsError = S.current.requestsLoadFailed;
    } finally {
      if (generation == _requestsGeneration && !_disposed) {
        requestsLoading = false;
        notifyListeners();
      }
    }
  }

  void _showHandoverRequests(DriverHandoverPage page) {
    handoverRequests = page.items;
    handoverPage = page.page;
    handoverPages = page.pages;
    handoverTotal = page.total;
    handoverLoaded = true;
    handoverError = null;
  }

  void _resetHandoverRequests() {
    _handoverGeneration += 1;
    handoverRequests = const [];
    handoverQuery = const HandoverQuery();
    handoverPage = 1;
    handoverPages = 1;
    handoverTotal = 0;
    handoverLoaded = false;
    handoverLoading = false;
    handoverError = null;
  }

  /// Reads page [page] of the handover requests for [query]; the current
  /// query and page when omitted. A changed query starts from its first
  /// page. The page on screen stays in place until the answer arrives.
  Future<void> loadHandoverRequests({HandoverQuery? query, int? page}) async {
    final authToken = token;
    if (authToken == null) return;
    final generation = ++_handoverGeneration;
    final asked = query ?? handoverQuery;
    final number = page ?? (asked == handoverQuery ? handoverPage : 1);
    handoverQuery = asked;
    handoverLoading = true;
    handoverError = null;
    notifyListeners();
    try {
      final answer = await repository.getDriverHandoverPage(
        authToken,
        query: asked,
        page: number,
      );
      if (generation != _handoverGeneration || token != authToken) return;
      _showHandoverRequests(answer);
    } on RepositoryException catch (exception) {
      if (generation != _handoverGeneration) return;
      handoverError = exception.message;
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
      }
    } catch (_) {
      if (generation != _handoverGeneration) return;
      handoverError = S.current.requestsLoadFailed;
    } finally {
      if (generation == _handoverGeneration && !_disposed) {
        handoverLoading = false;
        notifyListeners();
      }
    }
  }

  /// Rereads the page of handover requests on screen after something changed
  /// them. Nothing is read before the page was first opened, and a failure
  /// is ignored: the next load brings the page up to date.
  Future<void> _reloadHandoverRequests(String authToken) async {
    if (!handoverLoaded) return;
    final generation = _handoverGeneration;
    try {
      final answer = await repository.getDriverHandoverPage(
        authToken,
        query: handoverQuery,
        page: handoverPage,
      );
      // A page asked for meanwhile is newer than this answer.
      if (generation == _handoverGeneration && token == authToken) {
        _showHandoverRequests(answer);
      }
    } catch (_) {
      // The page on screen stays as it is.
    }
  }

  /// Brings the page of handover requests up to date after a request was
  /// sent or answered elsewhere in the app.
  Future<void> refreshHandoverRequests() async {
    final authToken = token;
    if (authToken == null) return;
    await _reloadHandoverRequests(authToken);
    if (!_disposed && token == authToken) notifyListeners();
  }

  /// Answers a handover request the signed-in driver received. Returns what
  /// went wrong, or null when the answer was given.
  Future<String?> decideHandover(
    DriverHandoverRequest request, {
    required bool accept,
  }) async {
    final authToken = token;
    if (authToken == null) return S.current.m618;
    String? problem;
    try {
      await repository.decideDriverHandover(
        authToken,
        request.id,
        accept: accept,
      );
    } on RepositoryException catch (exception) {
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
        notifyListeners();
        return exception.message;
      }
      // Answered already, or the trip has left: show what is true now.
      problem = exception.message;
    }
    if (_disposed || token != authToken) return problem;
    await _reloadHandoverRequests(authToken);
    // A trip taken over is the driver's own from now on.
    await refreshDriverAssignments();
    return problem;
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
    shiftTypes = await repository.getShiftTypes(authToken);
    // Another account or workspace opens its own list from the first page;
    // a refresh of the same one keeps the page and filters on screen.
    final owner = '$authToken|${experience.name}|${currentUser?.id}';
    if (_requestsOwner != owner) {
      _requestsOwner = owner;
      requests = const [];
      requestsQuery = defaultRequestsQuery;
      requestsPage = 1;
      requestsPages = 1;
      requestsTotal = 0;
    }
    try {
      await _readRequests(authToken);
    } on RepositoryException catch (exception) {
      // An API that cannot page requests yet shows none instead of failing
      // the sign-in.
      if (exception.statusCode != 404) rethrow;
      requests = const [];
      requestCounts = const RequestCounts();
      pendingShiftRequest = null;
    }
    advanceBalance = experience == AccountKind.admin
        ? null
        : await _readAdvanceBalance(authToken);
    if (experience != AccountKind.admin) {
      _resetUsers();
      roles = const [];
      workplaces = const [];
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
      vehicles = const [];
      driverAssignments = const [];
    }
    if (experience != AccountKind.admin) {
      _resetStandingTrips();
      transportIssues = const [];
      _resetTrips();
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
        myStop = await repository.getMyStop(authToken);
      } on RepositoryException catch (exception) {
        if (exception.statusCode != 404) rethrow;
        // Older deployed APIs may not expose personal stops yet.
        myStop = null;
      }
      await _loadTeamOnShiftCount(authToken);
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
      myStop = null;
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
      await _reloadHandoverRequests(authToken);
    } else {
      currentWorkday = null;
      workLogs = const [];
      myDriverTracking = null;
      _resetHandoverRequests();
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
      // The server lists a worker the trips he is a passenger of.
      AccountKind.worker =>
        source
            .where((assignment) => assignment.isPassenger)
            .toList(growable: false),
      AccountKind.admin => source,
    };
  }

  // ------------------------------------------- trips, a date at a time --

  /// Whose answers the kept trips are: another account never sees them.
  String get _tripAccount => currentUser?.id ?? '';

  TripDayKey _dayKey(DateTime date, {TripScope? scope, String? driverUserId}) =>
      TripDayKey(
        account: _tripAccount,
        date: dateOnly(date),
        scope: scope,
        driverUserId: driverUserId,
      );

  /// Whether the trips of [tripsDate] have to be read before they are shown.
  bool get dayTripsStale => !_tripDays.isCurrent(_dayKey(tripsDate));

  /// Whether the server keeps the trips of [date] ready: later days of a
  /// standing trip are made when they are opened.
  bool tripsReadyOn(DateTime date) {
    final until = transportSummary.horizonUntil;
    return until.isEmpty || dateOnly(date).compareTo(until) <= 0;
  }

  Future<List<DriverAssignment>> _readTripDay(
    TripDayKey key, {
    bool refresh = false,
  }) {
    final authToken = token!;
    final day = DateTime.parse(key.date);
    return _tripDays.read(
      key,
      () async => (await repository.getDriverAssignments(
        authToken,
        from: day,
        to: day,
        scope: key.scope,
        driverUserId: key.driverUserId,
      )).items,
      refresh: refresh,
    );
  }

  /// Shows the trips of [date] - of [tripsDate] when omitted. What is kept
  /// of the day is shown at once and read again only when it is stale or
  /// [refresh] asks for it. When another date is opened before the answer
  /// comes, the answer is kept for its own day and not shown.
  Future<void> openTripDay({DateTime? date, bool refresh = false}) async {
    if (token == null) return;
    final generation = ++_dayTripsGeneration;
    tripsDate = _dateOf(date ?? tripsDate);
    final key = _dayKey(tripsDate);
    dayTrips = _tripDays.peek(key) ?? const [];
    dayTripsError = null;
    if (!refresh && _tripDays.isCurrent(key)) {
      dayTripsLoading = false;
      notifyListeners();
      return;
    }
    dayTripsLoading = true;
    notifyListeners();
    try {
      final trips = await _readTripDay(key, refresh: refresh);
      if (generation != _dayTripsGeneration) return;
      dayTrips = trips;
    } on RepositoryException catch (exception) {
      if (generation != _dayTripsGeneration) return;
      dayTripsError = exception.message;
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
      }
    } catch (_) {
      if (generation != _dayTripsGeneration) return;
      dayTripsError = S.current.tripsLoadFailed;
    } finally {
      if (generation == _dayTripsGeneration && !_disposed) {
        dayTripsLoading = false;
        notifyListeners();
      }
    }
  }

  /// The trips of [date] for a dialog: all of them, the days of [scope] or
  /// those of one driver. Kept answers are used while they are current, and
  /// a day read as a whole answers for its parts. A day of [scope] further
  /// ahead than the server keeps trips ready is made by this very request.
  Future<List<DriverAssignment>> tripsOn(
    DateTime date, {
    TripScope? scope,
    String? driverUserId,
  }) async {
    final whole = _dayKey(date);
    final ready = scope == null || tripsReadyOn(date);
    if ((scope != null || driverUserId != null) &&
        ready &&
        _tripDays.isCurrent(whole)) {
      return [
        for (final trip in _tripDays.peek(whole)!)
          if ((scope == null || scope.holds(trip)) &&
              (driverUserId == null || trip.driverUserId == driverUserId))
            trip,
      ];
    }
    final trips = await _readTripDay(
      _dayKey(date, scope: scope, driverUserId: driverUserId),
    );
    // The whole of the day on screen was read: it is what the list of the
    // day shows from now on, without being asked for again.
    if (scope == null &&
        driverUserId == null &&
        whole == _dayKey(tripsDate) &&
        !dayTripsLoading) {
      dayTrips = trips;
      dayTripsError = null;
    }
    // Making a far day may have found its crew taken: that is an issue now.
    if (!ready) unawaited(refreshTransportFigures());
    return trips;
  }

  TripCalendarKey _calendarKey(TripScope scope, DateTime month) =>
      TripCalendarKey(
        account: _tripAccount,
        scope: scope,
        from: dateOnly(DateTime(month.year, month.month)),
        to: dateOnly(DateTime(month.year, month.month + 1, 0)),
      );

  /// Whether the kept calendar of [scope] for [month] can still be shown.
  bool tripCalendarCurrent(TripScope scope, DateTime month) =>
      _tripCalendars.isCurrent(_calendarKey(scope, month));

  /// The calendar of [scope] for the month [month] lies in: the days its
  /// trips leave on, without the trips. Read when the month is shown and
  /// kept until trips change.
  Future<TripCalendar> tripCalendar(TripScope scope, DateTime month) {
    final authToken = token!;
    return _tripCalendars.read(
      _calendarKey(scope, month),
      () => repository.getTripCalendar(
        authToken,
        scope: scope,
        from: DateTime(month.year, month.month),
        to: DateTime(month.year, month.month + 1, 0),
      ),
    );
  }

  /// Rereads the counters of the transport page and what needs a look.
  Future<void> refreshTransportFigures() async {
    final authToken = token;
    if (authToken == null || activeExperienceKind != AccountKind.admin) return;
    final revision = tripsRevision;
    try {
      final values = await Future.wait([
        repository.getTransportSummary(authToken),
        repository.getTransportIssues(authToken),
      ]);
      if (_disposed || token != authToken) return;
      transportSummary = values[0] as TransportSummary;
      transportIssues = values[1] as List<TransportIssue>;
      _figuresRevision = revision;
      notifyListeners();
    } catch (_) {
      // The figures on screen stay as they are.
    }
  }

  /// Reads the overview of an administrator for the last [days] days - the
  /// period chosen before when omitted - and the trips of today with it. An
  /// answer for a period that is no longer asked for is dropped.
  Future<void> loadAdminOverview({int? days}) async {
    final authToken = token;
    if (authToken == null || activeExperienceKind != AccountKind.admin) return;
    final generation = ++_overviewGeneration;
    overviewDays = days ?? overviewDays;
    overviewLoading = true;
    overviewError = null;
    notifyListeners();
    try {
      final overview = await repository.getAdminOverview(
        authToken,
        days: overviewDays,
      );
      if (generation != _overviewGeneration || token != authToken) return;
      adminOverview = overview;
      overviewUnavailable = overview == null;
      overviewStale = false;
      // The trips of today come from what the transport page keeps of them;
      // without them the rest of the overview still stands.
      try {
        final trips = await tripsOn(_dateOf(DateTime.now()));
        if (generation != _overviewGeneration || token != authToken) return;
        todayTrips = trips;
      } catch (_) {
        // What was read before stays on screen.
      }
    } on RepositoryException catch (exception) {
      if (generation != _overviewGeneration) return;
      overviewError = exception.message;
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
      }
    } catch (_) {
      if (generation != _overviewGeneration) return;
      overviewError = S.current.overviewLoadFailed;
    } finally {
      if (generation == _overviewGeneration && !_disposed) {
        overviewLoading = false;
        notifyListeners();
      }
    }
  }

  /// Trips may have changed: what is kept of them is read again when it is
  /// next shown. [dates] narrows this to the trips leaving on these days;
  /// without it every kept day and calendar is stale.
  void _tripsChanged({Iterable<String>? dates}) {
    final days = dates?.toSet();
    _tripDays.markStale(days == null ? null : (key) => days.contains(key.date));
    _tripCalendars.markStale(
      days == null
          ? null
          : (key) => days.any(
              (date) =>
                  date.compareTo(key.from) >= 0 && date.compareTo(key.to) <= 0,
            ),
    );
    // Schedules, requests and trips are what the overview counts.
    overviewStale = true;
    tripsRevision += 1;
  }

  /// Puts a saved trip in the place of its earlier copy wherever one is
  /// kept or shown, or takes it out when it is [removed] or has moved to
  /// another day.
  void _showSavedTrip(DriverAssignment saved, {bool removed = false}) {
    List<DriverAssignment>? swap(List<DriverAssignment> trips, String? date) {
      if (!trips.any((trip) => trip.id == saved.id)) return null;
      final stays = !removed && (date == null || saved.serviceDate == date);
      return [
        for (final trip in trips)
          if (trip.id != saved.id) trip else if (stays) saved,
      ];
    }

    _tripDays.update((key, trips) => swap(trips, key.date));
    dayTrips = swap(dayTrips, dateOnly(tripsDate)) ?? dayTrips;
  }

  /// What follows a change of dated trips: their days and the calendars of
  /// those days are read again when next shown, and the figures they touch
  /// - the counters, what needs a look and the counts of their standing
  /// trips - are read now. No other day is asked for.
  Future<void> _afterTripChange(Iterable<DriverAssignment> trips) async {
    final authToken = token!;
    _tripChangeKnown = true;
    _tripsChanged(dates: {for (final trip in trips) trip.serviceDate});
    await Future.wait([
      refreshTransportFigures(),
      for (final id in {
        for (final trip in trips)
          if (trip.planId == null) ?trip.seriesId,
      })
        _refreshTripSeries(authToken, id),
      for (final id in {for (final trip in trips) ?trip.planId})
        _refreshTripPlan(authToken, id),
    ]);
  }

  /// What follows a change of what trips are made from - the settings of a
  /// standing trip, a commute, a stop: every kept day is stale, and the
  /// figures are read now.
  Future<void> _afterSettingsChange() async {
    _tripsChanged();
    await refreshTransportFigures();
  }

  void _showStandingTrips(StandingTripPage page) {
    standingTrips = page.items;
    standingPage = page.page;
    standingPages = page.pages;
    standingTotal = page.total;
    standingError = null;
  }

  void _resetStandingTrips() {
    _standingGeneration += 1;
    standingTrips = const [];
    standingSearch = '';
    standingPage = 1;
    standingPages = 1;
    standingTotal = 0;
    standingLoading = false;
    standingError = null;
  }

  /// Reads page [page] of the standing trips for the words of [search]; the
  /// page and the words on screen when omitted. Other words start from
  /// their first page. The page on screen stays until the answer arrives.
  Future<void> loadStandingTrips({String? search, int? page}) async {
    final authToken = token;
    if (authToken == null) return;
    final generation = ++_standingGeneration;
    final asked = search ?? standingSearch;
    final number =
        page ?? (asked.trim() == standingSearch.trim() ? standingPage : 1);
    standingSearch = asked;
    standingLoading = true;
    standingError = null;
    notifyListeners();
    try {
      final answer = await repository.getStandingTripPage(
        authToken,
        search: asked,
        page: number,
      );
      if (generation != _standingGeneration || token != authToken) return;
      _showStandingTrips(answer);
    } on RepositoryException catch (exception) {
      if (generation != _standingGeneration) return;
      standingError = exception.message;
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
      }
    } catch (_) {
      if (generation != _standingGeneration) return;
      standingError = S.current.tripsLoadFailed;
    } finally {
      if (generation == _standingGeneration && !_disposed) {
        standingLoading = false;
        notifyListeners();
      }
    }
  }

  /// Rereads the page of standing trips on screen after one was saved or
  /// removed: its place in the list and the number of pages may have
  /// changed. A failure leaves the page as it is.
  Future<void> _reloadStandingTrips(String authToken) async {
    final generation = _standingGeneration;
    try {
      final answer = await repository.getStandingTripPage(
        authToken,
        search: standingSearch,
        page: standingPage,
      );
      // A page asked for meanwhile is newer than this answer.
      if (generation == _standingGeneration && token == authToken) {
        _showStandingTrips(answer);
      }
    } catch (_) {
      // The next refresh brings it up to date.
    }
  }

  /// Puts a standing trip that was read again in the place of its copy on
  /// the page; one that is on another page waits until that page is read.
  void _putStandingTrip(StandingTrip current) {
    standingTrips = [
      for (final item in standingTrips)
        if (item.id == current.id &&
            (item.plan == null) == (current.plan == null))
          current
        else
          item,
    ];
  }

  /// Rereads one standing trip: its counters and single dates change with
  /// its days. A failure leaves the copy on screen.
  Future<void> _refreshTripSeries(String authToken, String id) async {
    try {
      final current = await repository.getTripSeriesById(authToken, id);
      if (token != authToken) return;
      if (current == null) {
        await _reloadStandingTrips(authToken);
      } else {
        _putStandingTrip(StandingTrip.series(current));
      }
    } catch (_) {
      // The next refresh brings it up to date.
    }
  }

  Future<void> _refreshTripPlan(String authToken, String id) async {
    try {
      final current = await repository.getTripPlan(authToken, id);
      if (token != authToken) return;
      if (current == null) {
        await _reloadStandingTrips(authToken);
      } else {
        _putStandingTrip(StandingTrip.plan(current));
      }
    } catch (_) {
      // The next refresh brings it up to date.
    }
  }

  /// Forgets what an administrator read of trips; reads under way are
  /// ignored.
  void _resetTrips() {
    _tripDays.clear();
    _tripCalendars.clear();
    _dayTripsGeneration += 1;
    transportSummary = const TransportSummary();
    tripsDate = _dateOf(DateTime.now());
    dayTrips = const [];
    dayTripsLoading = false;
    dayTripsError = null;
    _overviewGeneration += 1;
    adminOverview = null;
    overviewDays = overviewDefaultDays;
    overviewLoading = false;
    overviewUnavailable = false;
    overviewError = null;
    overviewStale = true;
    todayTrips = const [];
    tripsRevision += 1;
  }

  Future<void> _loadAdminData() async {
    final authToken = token!;
    // Only the page of the staff on screen is read.
    final generation = ++_usersGeneration;
    final values = await Future.wait([
      repository.getUserPage(
        authToken,
        query: usersQuery,
        page: usersPage,
        limit: usersPageSize,
      ),
      repository.getUserCounts(authToken),
      repository.getRoles(authToken),
      repository.getWorkplaces(authToken),
      repository.getVehicles(authToken),
      // The page of standing trips on screen and the figures; the trips of
      // a date are read when the date is shown.
      repository.getStandingTripPage(
        authToken,
        search: standingSearch,
        page: standingPage,
      ),
      repository.getTransportIssues(authToken),
      repository.getTransportSummary(authToken),
    ]);
    if (generation == _usersGeneration) _showUsers(values[0] as UserPage);
    userCounts = values[1] as UserCounts;
    roles = values[2] as List<RoleDefinition>;
    workplaces = values[3] as List<Workplace>;
    vehicles = values[4] as List<Vehicle>;
    _showStandingTrips(values[5] as StandingTripPage);
    transportIssues = values[6] as List<TransportIssue>;
    transportSummary = values[7] as TransportSummary;
    // Whatever is kept of trips was read before this.
    _tripsChanged();
    _figuresRevision = tripsRevision;
  }

  /// Saves a commute by schedule; its trips are made at once for the days
  /// its people work.
  Future<bool> saveTripPlan(TripPlanInput input, {TripPlan? plan}) =>
      _perform(() async {
        await repository.saveTripPlan(
          token!,
          input,
          id: plan?.id,
          expectedUpdatedAt: plan?.updatedAt,
        );
        // Its place in the list may be another now.
        await _reloadStandingTrips(token!);
        await _afterSettingsChange();
      }, whenChanged: () => _reloadStandingTrips(token!));

  Future<bool> deleteTripPlan(TripPlan plan) => _perform(() async {
    await repository.deleteTripPlan(token!, plan.id);
    await _reloadStandingTrips(token!);
    await _afterSettingsChange();
  });

  /// The commute as the server holds it now, to start editing from; null
  /// when it no longer exists, the copy at hand when the server cannot be
  /// asked. Only this commute is read.
  Future<TripPlan?> currentTripPlan(TripPlan plan) async {
    final authToken = token;
    if (authToken == null) return plan;
    try {
      final current = await repository.getTripPlan(authToken, plan.id);
      if (token != authToken) return current;
      if (current == null) {
        await _reloadStandingTrips(authToken);
      } else {
        _putStandingTrip(StandingTrip.plan(current));
      }
      notifyListeners();
      return current;
    } on RepositoryException {
      return plan;
    }
  }

  /// Employees sorted into groups with a common schedule on [date], to
  /// choose the people of a commute from.
  Future<List<ScheduleGroup>> scheduleGroups({
    required DateTime date,
    String search = '',
    String? workplaceId,
  }) => repository.getScheduleGroups(
    token!,
    date: dateOnly(date),
    search: search,
    workplaceId: workplaceId,
  );

  /// Workers a search finds, for putting one on a trip by hand.
  Future<List<AppUser>> searchWorkers(String search) async {
    final page = await repository.getUserPage(
      token!,
      query: UserListQuery(search: search, role: 'worker', active: true),
      limit: 20,
    );
    _remember(page.items);
    return page.items;
  }

  /// Stops for a picker: what [search] finds among the stops in use.
  Future<List<TransportStop>> searchStops(String search) async =>
      (await repository.getStopPage(
        token!,
        search: search,
        limit: 30,
        activeOnly: true,
      )).items;

  /// Reads a page of the shared stops. Without arguments it rereads the page
  /// on screen; a new search starts from its first page. The page shown
  /// stays until the new one has come.
  Future<void> loadStops({String? query, int? page}) async {
    final authToken = token;
    if (authToken == null) return;
    final nextQuery = query ?? stopsQuery;
    final nextPage = page ?? (query == null ? stopsPage : 1);
    final generation = ++_stopsGeneration;
    stopsQuery = nextQuery;
    stopsLoading = true;
    stopsError = null;
    notifyListeners();
    try {
      final loaded = await repository.getStopPage(
        authToken,
        search: nextQuery,
        page: nextPage,
      );
      if (generation != _stopsGeneration || token != authToken) return;
      stops = loaded.items;
      stopsPage = loaded.page;
      stopsPages = loaded.pages;
      stopsTotal = loaded.total;
      stopsLoaded = true;
    } on RepositoryException catch (exception) {
      if (generation != _stopsGeneration) return;
      stopsError = exception.message;
    } finally {
      if (generation == _stopsGeneration) {
        stopsLoading = false;
        notifyListeners();
      }
    }
  }

  /// Creates a stop, or changes [stop]. Returns the saved stop, or null
  /// when it could not be saved.
  Future<TransportStop?> saveStop(
    TransportStopInput input, {
    TransportStop? stop,
  }) async {
    TransportStop? saved;
    final success = await _perform(() async {
      saved = stop == null
          ? await repository.createStop(token!, input)
          : await repository.updateStop(
              token!,
              stop.id,
              input,
              expectedUpdatedAt: stop.updatedAt,
            );
      await _reloadStops();
    }, whenChanged: _reloadStops);
    return success ? saved : null;
  }

  Future<bool> deleteStop(TransportStop stop) => _perform(() async {
    await repository.deleteStop(token!, stop.id);
    await _reloadStops();
  });

  /// Makes [stop] and [into] one stop: everything that named the first
  /// names the second afterwards.
  Future<bool> mergeStop(TransportStop stop, TransportStop into) =>
      _perform(() async {
        await repository.mergeStop(token!, stop.id, into.id);
        await _reloadStops();
      });

  /// Stops are named on standing trips, commutes and trips: the settings of
  /// the first two are read again, and every kept day is stale.
  Future<void> _reloadStops() async {
    await _reloadTripSettings();
    if (stopsLoaded) await loadStops();
  }

  /// Puts a person on a trip by hand, or takes one off. [serviceDate] is the
  /// day the trip leaves on, when the caller knows it.
  Future<List<TransportPassenger>?> changeTripPassenger({
    required String tripId,
    required String userId,
    required bool add,
    String? stopId,
    String? serviceDate,
  }) async {
    List<TransportPassenger>? riders;
    final success = await _perform(() async {
      riders = add
          ? await repository.addTripPassenger(
              token!,
              tripId,
              userId,
              stopId: stopId,
            )
          : await repository.removeTripPassenger(token!, tripId, userId);
      // Whoever rides this trip now does not ride another of that day.
      _tripChangeKnown = serviceDate != null;
      _tripsChanged(dates: serviceDate == null ? null : {serviceDate});
      await refreshTransportFigures();
    });
    return success ? riders : null;
  }

  Future<bool> createTripSeries(TripSeriesInput input) => _perform(() async {
    await repository.createTripSeries(token!, input);
    // Its place in the list is the server's to say.
    await _reloadStandingTrips(token!);
    await _afterSettingsChange();
  });

  Future<bool> updateTripSeries(TripSeries series, TripSeriesInput input) =>
      _perform(() async {
        await repository.updateTripSeries(
          token!,
          series.id,
          input,
          expectedUpdatedAt: series.updatedAt,
        );
        await _reloadStandingTrips(token!);
        await _afterSettingsChange();
      }, whenChanged: () => _reloadStandingTrips(token!));

  Future<bool> deleteTripSeries(TripSeries series) => _perform(() async {
    await repository.deleteTripSeries(token!, series.id);
    await _reloadStandingTrips(token!);
    await _afterSettingsChange();
  });

  /// The settings of a standing trip as the server holds them now, to start
  /// editing from: the server adds to them on its own when one of its days
  /// is removed, and another administrator may have changed them. Null when
  /// the standing trip no longer exists; the copy at hand when the server
  /// cannot be asked. Only this standing trip is read.
  Future<TripSeries?> currentTripSeries(TripSeries series) async {
    final authToken = token;
    if (authToken == null) return series;
    try {
      final current = await repository.getTripSeriesById(authToken, series.id);
      if (token != authToken) return current;
      if (current == null) {
        await _reloadStandingTrips(authToken);
      } else {
        _putStandingTrip(StandingTrip.series(current));
      }
      notifyListeners();
      return current;
    } on RepositoryException {
      return series;
    }
  }

  /// Rereads the page of standing trips on screen with the figures of the
  /// transport page; the days they have are stale and wait until they are
  /// opened. A failure is ignored: the change that led here has succeeded,
  /// and the next refresh brings the page up to date.
  Future<void> _reloadTripSettings() async {
    final authToken = token;
    if (authToken == null) return;
    _tripsChanged();
    try {
      final values = await Future.wait([
        _reloadStandingTrips(authToken),
        repository.getTransportIssues(authToken),
        repository.getTransportSummary(authToken),
      ]);
      if (token != authToken) return;
      transportIssues = values[1] as List<TransportIssue>;
      transportSummary = values[2] as TransportSummary;
      _figuresRevision = tripsRevision;
    } catch (_) {
      // Shown lists stay as they are.
    }
  }

  /// Forgets the employee list; a read still under way is ignored.
  void _resetUsers() {
    _usersGeneration += 1;
    users = const [];
    usersQuery = const UserListQuery();
    usersPage = 1;
    usersPages = 1;
    usersTotal = 0;
    usersLoading = false;
    usersError = null;
    userCounts = const UserCounts();
  }

  void _showUsers(UserPage page) {
    users = page.items;
    usersPage = page.page;
    usersPages = page.pages;
    usersTotal = page.total;
    usersLoading = false;
    usersError = null;
    _remember(page.items);
  }

  void _remember(Iterable<AppUser> seen) {
    for (final user in seen) {
      _knownUsers[user.id] = user;
    }
  }

  /// How long a search field waits for typing to pause before it asks the
  /// server. The in-memory demo answers at once and needs no pause.
  Duration get searchDelay => repository is DemoRepository
      ? Duration.zero
      : const Duration(milliseconds: 300);

  /// An account seen in a list page or a search, by its id.
  AppUser? knownUser(String? id) => id == null ? null : _knownUsers[id];

  /// Whether the session a page was opened in is still the one in use: the
  /// same sign-in, the same account, and the same side of it on screen.
  bool sameSession({
    required String? token,
    required String? userId,
    required AccountKind kind,
  }) =>
      token != null &&
      this.token == token &&
      currentUser?.id == userId &&
      activeExperienceKind == kind;

  /// The workplace with this id among those that were read.
  Workplace? workplaceById(String? id) =>
      workplaces.where((item) => item.id == id).firstOrNull;

  AppUser? knownUserByLogin(String login) =>
      _knownUsers.values.where((user) => user.login == login).firstOrNull;

  /// Reads page [page] of the employee list for [query]; the current query
  /// and page when omitted. A changed query starts from its first page. The
  /// page on screen stays in place until the answer arrives.
  Future<void> loadUsers({UserListQuery? query, int? page}) async {
    final authToken = token;
    if (authToken == null) return;
    final generation = ++_usersGeneration;
    final asked = query ?? usersQuery;
    final number = page ?? (asked == usersQuery ? usersPage : 1);
    usersQuery = asked;
    usersLoading = true;
    usersError = null;
    notifyListeners();
    try {
      final answer = await repository.getUserPage(
        authToken,
        query: asked,
        page: number,
        limit: usersPageSize,
      );
      if (generation != _usersGeneration || token != authToken) return;
      _showUsers(answer);
    } on RepositoryException catch (exception) {
      if (generation != _usersGeneration) return;
      usersError = exception.message;
      await _recordRepositoryError(exception);
    } catch (_) {
      if (generation != _usersGeneration) return;
      usersError = S.current.m626;
    } finally {
      if (generation == _usersGeneration && !_disposed) {
        usersLoading = false;
        notifyListeners();
      }
    }
  }

  /// People for a search field: the first [limit] accounts matching [text]
  /// and how many match in all. A failed search finds nobody, so the field
  /// simply stays empty.
  Future<UserPage> findUsers(
    String text, {
    String? role,
    AccountKind? kind,
    bool? active = true,
    bool? admins,
    int limit = 20,
  }) async {
    const nobody = UserPage(items: [], total: 0);
    final authToken = token;
    if (authToken == null) return nobody;
    try {
      final page = await repository.getUserPage(
        authToken,
        query: UserListQuery(
          search: text,
          role: role,
          kind: kind,
          active: active,
          admins: admins,
        ),
        limit: limit,
      );
      _remember(page.items);
      return page;
    } on RepositoryException catch (exception) {
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
        notifyListeners();
      }
      return nobody;
    } catch (_) {
      return nobody;
    }
  }

  /// Makes the accounts behind [ids] known, so [knownUser] can tell their
  /// login. People named by a report or a trip are looked up this way, a
  /// request per hundred instead of the whole staff.
  Future<void> rememberUsers(Iterable<String> ids) async {
    final authToken = token;
    final unknown = {
      for (final id in ids)
        if (!_knownUsers.containsKey(id)) id,
    }.toList();
    if (authToken == null || unknown.isEmpty) return;
    try {
      for (var start = 0; start < unknown.length; start += maxPeoplePageSize) {
        final page = await repository.getUserPage(
          authToken,
          query: UserListQuery(
            ids: unknown.skip(start).take(maxPeoplePageSize).toList(),
          ),
          limit: maxPeoplePageSize,
        );
        _remember(page.items);
      }
    } catch (_) {
      // Unknown people are simply shown without the extra details.
    }
  }

  /// Every active driver who is not an administrator, for choosing who
  /// drives a trip. Drivers are a small part of the staff, so they are read
  /// in full, a page at a time.
  Future<List<AppUser>> activeDrivers() async {
    final authToken = token;
    if (authToken == null) return const [];
    const query = UserListQuery(role: 'driver', active: true, admins: false);
    final drivers = <AppUser>[];
    try {
      String? cursor;
      do {
        final page = await repository.getUserPage(
          authToken,
          query: query,
          cursor: cursor,
          limit: maxPeoplePageSize,
        );
        drivers.addAll(page.items);
        cursor = page.nextCursor;
      } while (cursor != null);
      _remember(drivers);
    } on RepositoryException catch (exception) {
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
        notifyListeners();
      }
    } catch (_) {
      // The drivers read so far are still offered.
    }
    return drivers;
  }

  /// Reads the complete profile of an account. A list row leaves out the
  /// contacts and the temporary password, which only the editor needs.
  Future<AppUser?> loadUserProfile(String id) async {
    if (token == null) return null;
    AppUser? profile;
    await _perform(() async {
      final user = await repository.getUser(token!, id);
      _knownUsers[user.id] = user;
      profile = user;
    });
    return profile;
  }

  /// An account by id: one already seen, otherwise read from the server.
  /// A lookup that fails finds nobody; callers have a fallback for that.
  Future<AppUser?> userById(String id) async {
    final known = knownUser(id);
    final authToken = token;
    if (known != null || authToken == null) return known;
    try {
      final user = await repository.getUser(authToken, id);
      _knownUsers[user.id] = user;
      return user;
    } on RepositoryException catch (exception) {
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
        notifyListeners();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Rereads the page of the list on screen and the overview figures after
  /// an account was added, changed or removed. A failure is ignored: the
  /// change that led here has succeeded, and the next load brings the list
  /// up to date.
  Future<void> _refreshUsers() async {
    final authToken = token;
    if (authToken == null) return;
    final generation = ++_usersGeneration;
    try {
      final values = await Future.wait([
        repository.getUserPage(
          authToken,
          query: usersQuery,
          page: usersPage,
          limit: usersPageSize,
        ),
        repository.getUserCounts(authToken),
      ]);
      if (token != authToken) return;
      if (generation == _usersGeneration) _showUsers(values[0] as UserPage);
      userCounts = values[1] as UserCounts;
    } catch (_) {
      // Shown rows stay as they are.
    }
  }

  Future<void> _refreshUserCounts() async {
    final authToken = token;
    if (authToken == null) return;
    try {
      final counts = await repository.getUserCounts(authToken);
      if (token == authToken) userCounts = counts;
    } catch (_) {
      // The figures catch up on the next load.
    }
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
        await _readRequests(authToken);
        // The days off on screen are read again only when somebody changed
        // one, or the connection was away and that could not be heard.
        if (_daysOffChanged) {
          _daysOffChanged = false;
          if (_daysOffKey case final key?) {
            try {
              await _readDaysOff(authToken, key);
            } on RepositoryException catch (exception) {
              if (exception.isAuthenticationFailure) rethrow;
            }
          }
        }
        // Somebody may have changed a trip: the kept days are stale, and
        // only the one on screen is read again.
        _tripsChanged();
        if (token == authToken && !_disposed) notifyListeners();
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

  /// Keeps the live connection of the session open. The API tells it only
  /// what concerns this account: its schedule, requests, trips and pay,
  /// news in its inbox, and to a map that asked, where the buses moved.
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
    // Where the live connection could not be opened - a proxy that refuses
    // it, say - the server's event stream stands in for a while.
    final eventStream = _eventStreamUntil?.isAfter(DateTime.now()) ?? false;
    var ready = false;
    try {
      final live = eventStream
          ? StreamLiveChannel(
              repository.watchOperationalUpdates(authToken),
              loadPositions: () => repository.getDriverLocations(authToken),
              publish: (input) =>
                  repository.publishDriverLocation(authToken, input),
            )
          : repository.connectLive(authToken);
      _live = live;
      _operationalUpdateSubscription = live.events.listen(
        (event) {
          if (generation != _operationalUpdateGeneration || _disposed) return;
          switch (event) {
            case LiveReady():
              ready = true;
              _liveFailures = 0;
              notifications.livePush = live.pushesNotifications;
              if (_positionWatchers > 0 && _foreground) {
                if (live.pushesPositions) {
                  _stopPositionPolling();
                  live.watchPositions(true);
                } else {
                  _startPositionPolling();
                }
              }
              // A connection of the same session again: what was said while
              // there was none is read now.
              if (_liveReadyToken == authToken) {
                _forgetDaysOff();
                unawaited(notifications.refresh());
                unawaited(refreshLiveData());
              }
              _liveReadyToken = authToken;
            case LiveUpdate(:final reason):
              if (reason == 'common-day-off') _forgetDaysOff();
              unawaited(notifications.refresh());
              unawaited(refreshLiveData());
            case LiveNotifications():
              unawaited(notifications.refresh());
            case LivePositions(:final items, :final freshnessSeconds):
              if (_positionWatchers > 0) {
                driverPositions.replaceAll(
                  items,
                  freshnessSeconds: freshnessSeconds,
                );
              }
            case LivePositionChanges(:final items, :final removed):
              if (_positionWatchers > 0 &&
                  !driverPositions.apply(items, removed)) {
                // A bus the map does not know yet: the whole map again.
                live.watchPositions(true);
              }
          }
        },
        onError: (Object error) async {
          if (generation != _operationalUpdateGeneration || _disposed) return;
          _liveEnded(ready: ready, eventStream: eventStream);
          if (error is RepositoryException && error.isAuthenticationFailure) {
            await _recordRepositoryError(error);
            if (!_disposed) notifyListeners();
          } else {
            _scheduleOperationalUpdateReconnect(generation);
          }
        },
        onDone: () {
          if (generation != _operationalUpdateGeneration || _disposed) return;
          _liveEnded(ready: ready, eventStream: eventStream);
          _scheduleOperationalUpdateReconnect(generation);
        },
        cancelOnError: true,
      );
    } catch (_) {
      _liveEnded(ready: ready, eventStream: eventStream);
      _scheduleOperationalUpdateReconnect(generation);
    }
  }

  /// A live connection ended: the maps read the buses themselves until the
  /// next one is ready, and the inbox is asked more often.
  void _liveEnded({required bool ready, required bool eventStream}) {
    _live = null;
    notifications.livePush = false;
    if (!ready && !eventStream && ++_liveFailures >= 3) {
      _liveFailures = 0;
      _eventStreamUntil = DateTime.now().add(const Duration(minutes: 5));
    }
    if (_positionWatchers > 0 && _foreground) _startPositionPolling();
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
    _live = null;
    notifications.livePush = false;
    final subscription = _operationalUpdateSubscription;
    _operationalUpdateSubscription = null;
    if (subscription != null) unawaited(subscription.cancel());
  }

  /// Starts the bus positions for a map that opened; a map calls
  /// [unwatchDriverPositions] when it closes. The live connection sends the
  /// changes as they happen; without one they are read every 20 seconds.
  void watchDriverPositions() {
    if (_disposed || _positionWatchers++ > 0) return;
    _resumePositions();
  }

  /// Tells whether the application is on screen. In the background the bus
  /// positions stop; they start again when it comes back.
  void setForeground(bool foreground) {
    if (_disposed || _foreground == foreground) return;
    _foreground = foreground;
    // Away, the application may have missed a change of a day off.
    if (foreground && _daysOffKey != null) {
      _forgetDaysOff();
      unawaited(refreshLiveData());
    }
    if (_positionWatchers == 0) return;
    if (foreground) {
      _resumePositions();
    } else {
      _live?.watchPositions(false);
      _stopPositionPolling();
    }
  }

  void _resumePositions() {
    if (!_foreground) return;
    final live = _live;
    if (live != null && live.ready && live.pushesPositions) {
      live.watchPositions(true);
    } else {
      _startPositionPolling();
    }
  }

  void unwatchDriverPositions() {
    // A map may close after the application did: nothing is left to stop.
    if (_disposed || _positionWatchers == 0 || --_positionWatchers > 0) {
      return;
    }
    _live?.watchPositions(false);
    _stopPositionPolling();
    driverPositions.clear();
  }

  /// Asks for every bus again, as the refresh button of a map does.
  Future<void> refreshDriverPositions() async {
    final live = _live;
    if (live != null && live.ready && live.pushesPositions) {
      live.watchPositions(true);
      return;
    }
    await loadDriverLocations();
  }

  void _startPositionPolling() {
    if (_positionPolling != null) return;
    _positionPolling = Timer.periodic(
      const Duration(seconds: 20),
      (_) => unawaited(loadDriverLocations()),
    );
    unawaited(loadDriverLocations());
  }

  void _stopPositionPolling() {
    _positionPolling?.cancel();
    _positionPolling = null;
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
    _resetDirectory();
    driverPositions.clear();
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
      _knownUsers[user.id] = user;
      // The new account takes its place in the server's order.
      await _refreshUsers();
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
    return _perform(
      () async {
        final updated = await repository.updateVehicle(
          token!,
          vehicle.id,
          input,
          expectedUpdatedAt: vehicle.updatedAt,
        );
        vehicles = [
          for (final item in vehicles)
            if (item.id == vehicle.id) updated else item,
        ];
      },
      whenChanged: () async => vehicles = await repository.getVehicles(token!),
    );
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
      final created = await repository.createDriverAssignment(token!, input);
      // Its day is read again when shown: whoever now rides this trip
      // does not ride another.
      await _afterTripChange([created]);
    });
  }

  Future<bool> updateDriverAssignment(
    DriverAssignment assignment,
    DriverAssignmentInput input,
  ) async {
    return _perform(
      () async {
        final updated = await repository.updateDriverAssignment(
          token!,
          assignment.id,
          input,
          expectedUpdatedAt: assignment.updatedAt,
        );
        // Shown at once where the trip is on screen; the day it left and the
        // day it leaves on now are read again when shown.
        _showSavedTrip(updated);
        await _afterTripChange([assignment, updated]);
      },
      // Its day is read again when shown, with the trip as it is now.
      whenChanged: () async => _tripsChanged(dates: {assignment.serviceDate}),
    );
  }

  Future<bool> cancelDriverAssignment(DriverAssignment assignment) async {
    return _perform(() async {
      final updated = await repository.cancelDriverAssignment(
        token!,
        assignment.id,
      );
      // A trip that was over or cancelled already leaves the lists.
      _showSavedTrip(
        updated,
        removed:
            assignment.status == DriverAssignmentStatus.completed ||
            assignment.status == DriverAssignmentStatus.cancelled,
      );
      await _afterTripChange([assignment]);
    });
  }

  Future<bool> archiveDriverAssignment(DriverAssignment assignment) async {
    return _perform(() async {
      await repository.archiveDriverAssignment(token!, assignment.id);
      _showSavedTrip(assignment, removed: true);
      // Its standing trip now lists the date as a day without the trip.
      await _afterTripChange([assignment]);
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
    return _perform(
      () async {
        final updated = await repository.updateUser(
          token!,
          user.id,
          input,
          expectedUpdatedAt: user.updatedAt,
        );
        _knownUsers[updated.id] = updated;
        if (usersQuery.matches(updated)) {
          // The row is replaced where it stands.
          users = [
            for (final item in users)
              if (item.id == user.id) updated else item,
          ];
          await _refreshUserCounts();
        } else {
          // It left the list it no longer belongs to; the page is filled up
          // again from the server.
          await _refreshUsers();
        }
      },
      // The account itself is read whole whenever it is opened.
      whenChanged: _refreshUsers,
    );
  }

  /// Every stop a worker has had, the newest period first.
  Future<List<UserStopAssignment>> getUserStops(String userId) async {
    final authToken = token;
    if (authToken == null) return const [];
    try {
      return await repository.getUserStops(authToken, userId);
    } on RepositoryException catch (exception) {
      if (exception.statusCode == 404) return const [];
      rethrow;
    }
  }

  /// Gives a worker a stop from [validFrom] on; earlier days keep theirs.
  Future<bool> setUserStop(
    String userId, {
    required String stopId,
    String? validFrom,
    String? validUntil,
  }) {
    return _perform(() async {
      final assignment = await repository.setUserStop(
        token!,
        userId,
        stopId: stopId,
        validFrom: validFrom,
        validUntil: validUntil,
      );
      if (currentUser?.id == userId && assignment.isCurrent) {
        myStop = assignment;
      }
      if (activeExperienceKind == AccountKind.admin) {
        await _afterSettingsChange();
      }
    });
  }

  Future<bool> endUserStop(String userId, String assignmentId) {
    return _perform(() async {
      await repository.endUserStop(token!, userId, assignmentId);
      if (currentUser?.id == userId && myStop?.id == assignmentId) {
        myStop = null;
      }
      if (activeExperienceKind == AccountKind.admin) {
        await _afterSettingsChange();
      }
    });
  }

  Future<bool> deleteUser(AppUser user) async {
    return _perform(() async {
      await repository.deleteUser(token!, user.id);
      _knownUsers.remove(user.id);
      // The page is filled up again from the server.
      await _refreshUsers();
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
  }) => _perform(
    () async {
      await repository.updateWorkplace(
        token!,
        workplace.id,
        name: name,
        city: city,
        address: address,
        expectedUpdatedAt: workplace.updatedAt,
      );
      await _loadSessionData();
      await _loadAdminData();
    },
    whenChanged: () async =>
        workplaces = await repository.getWorkplaces(token!),
  );

  Future<bool> createShiftType(ShiftTypeInput input) async {
    return _perform(() async {
      final type = await repository.createShiftType(token!, input);
      shiftTypes = [...shiftTypes, type];
    });
  }

  Future<bool> updateShiftType(ShiftType type, ShiftTypeInput input) async {
    return _perform(
      () async {
        final updated = await repository.updateShiftType(
          token!,
          type.id,
          input,
          expectedUpdatedAt: type.updatedAt,
        );
        shiftTypes = [
          for (final item in shiftTypes)
            if (item.id == type.id) updated else item,
        ];
        // The cycles keep their periods and the version they were read with.
        selectedShiftRotations = [
          for (final plan in selectedShiftRotations)
            plan.withSteps([
              for (final step in plan.steps)
                if (step.id == type.id) updated else step,
            ]),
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
                  overtimeBeforeMinutes: day.overtimeBeforeMinutes,
                  overtimeDeferredMinutes: day.overtimeDeferredMinutes,
                  extraBreakMinutes: day.extraBreakMinutes,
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
      },
      whenChanged: () async =>
          shiftTypes = await repository.getShiftTypes(token!),
    );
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
    Future<void> reload() async => selectedShiftRotations = await repository
        .getShiftRotations(token!, user.id);
    return _perform(() async {
      await repository.saveShiftRotation(
        token!,
        user.id,
        effectiveFrom: effectiveFrom,
        shiftTypeIds: shiftTypeIds,
        workingWeekdays: workingWeekdays,
        typeDaysOnly: typeDaysOnly,
        expectedUpdatedAt: _rotationsVersion(user.id),
      );
      await reload();
    }, whenChanged: reload);
  }

  /// The version of the cycles of [userId] as they were read: the latest
  /// `updatedAt` among them. A new cycle replaces those from its first day
  /// on; null when none of theirs is known.
  String? _rotationsVersion(String userId) {
    String? latest;
    for (final plan in selectedShiftRotations) {
      final version = plan.updatedAt;
      if (plan.userId != userId || version == null) continue;
      if (latest == null || version.compareTo(latest) > 0) latest = version;
    }
    return latest;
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
    await _reloadRequests();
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

  /// Gives [user] an extra shift on a day off; it repeats the regular shift.
  Future<bool> assignExtraShift(
    AppUser user, {
    required DateTime workDate,
    String? note,
  }) => _perform(() async {
    await repository.assignExtraShift(
      token!,
      userId: user.id,
      workDate: workDate,
      note: note,
    );
  });

  Future<bool> deleteShiftOverride(String id) => _perform(() async {
    await repository.deleteShiftOverride(token!, id);
  });

  /// Adds an unpaid lunch of [minutes] to the shift [user] has on [day], on
  /// top of the break of the shift type; 0 takes it back.
  Future<bool> setShiftExtraBreak(
    AppUser user,
    ShiftScheduleDay day,
    int minutes,
  ) => _perform(() async {
    await repository.setShiftExtraBreak(
      token!,
      userId: user.id,
      workDate: DateTime.parse(day.date),
      minutes: minutes,
    );
  });

  Future<bool> deleteShiftRequest(ShiftRequest request) => _perform(() async {
    await repository.deleteShiftRequest(token!, request.id);
    await _reloadRequests();
  });

  Future<bool> requestAdvance({
    required int amountMinor,
    String? requestNote,
  }) => _perform(() async {
    final authToken = token!;
    await repository.createAdvanceRequest(
      authToken,
      amountMinor: amountMinor,
      requestNote: requestNote,
    );
    await _reloadRequests();
    // The request has taken its share of what was available.
    final balance = await _readAdvanceBalance(authToken);
    if (token == authToken) advanceBalance = balance;
  });

  /// The advance balance as the server counts it, or null when it cannot be
  /// had: the dialog then falls back on the figures at hand, and the server
  /// still checks every request.
  Future<AdvanceBalance?> _readAdvanceBalance(String authToken) async {
    try {
      return await repository.getAdvanceBalance(authToken);
    } on RepositoryException catch (exception) {
      if (exception.isAuthenticationFailure) rethrow;
      return null;
    }
  }

  /// Rereads [advanceBalance]: it changes with every decision, with what is
  /// earned, and on the day last month's salary is paid.
  Future<void> refreshAdvanceBalance() async {
    final authToken = token;
    if (authToken == null || activeExperienceKind == AccountKind.admin) return;
    try {
      final balance = await _readAdvanceBalance(authToken);
      if (_disposed || token != authToken) return;
      advanceBalance = balance;
      notifyListeners();
    } on RepositoryException {
      // A lost session is reported by the next action.
    }
  }

  /// Rereads the page of requests on screen and the number that waits,
  /// without resetting other page editors.
  Future<void> refreshRequests() async {
    final authToken = token;
    if (authToken == null) return;
    await loadRequests();
    try {
      final counts = await repository.getRequestCounts(authToken);
      if (_disposed || token != authToken) return;
      requestCounts = counts;
      notifyListeners();
    } catch (_) {
      // The page itself reports what went wrong.
    }
  }

  Future<bool> reviewAdvanceRequest(
    AdvanceRequest request, {
    required bool approved,
    String? reviewNote,
  }) => _perform(() async {
    await repository.reviewAdvanceRequest(
      token!,
      request.id,
      approved: approved,
      reviewNote: reviewNote,
    );
    await _reloadRequests();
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
    await _reloadRequests();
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
    await _reloadRequests();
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
    String? actualStartTime,
    String? requestNote,
  }) => _perform(() async {
    await repository.createOvertimeRequest(
      token!,
      workDate: workDate,
      actualStartTime: actualStartTime,
      actualEndTime: actualEndTime,
      requestNote: requestNote,
    );
    await _reloadRequests();
  });

  Future<bool> reviewOvertimeRequest(
    OvertimeRequest request, {
    required bool approved,
    String? reviewNote,
  }) => _perform(() async {
    await repository.reviewOvertimeRequest(
      token!,
      request.id,
      approved: approved,
      reviewNote: reviewNote,
    );
    await _reloadRequests();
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
    _overtimeQuery = (
      from: from,
      to: to,
      userId: userId,
      includeCancelled: includeCancelled,
    );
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

  /// What [loadOvertimeAssignments] was asked for last: read again when a
  /// change of one of them finds it changed.
  ({DateTime from, DateTime to, String? userId, bool includeCancelled})?
  _overtimeQuery;

  /// Reads what was taken off the salaries of [month] (`YYYY-MM`).
  Future<bool> loadSalaryDeductions(String month) {
    return _perform(() async {
      try {
        salaryDeductions = await repository.getSalaryDeductions(token!, month);
      } on RepositoryException catch (exception) {
        // A server from before deductions has none to list.
        if (exception.statusCode != 404) rethrow;
        salaryDeductions = const [];
      }
      salaryDeductionsMonth = month;
    });
  }

  /// What [userId] is paid for [month] (`YYYY-MM`) as it stands now; null
  /// when it could not be read. The report on screen is left as it is.
  Future<int?> salaryPayable(String userId, String month) async {
    final authToken = token;
    final first = DateTime.tryParse('$month-01');
    if (authToken == null || first == null) return null;
    try {
      final report = await repository.getPayrollReport(
        authToken,
        from: first,
        to: DateTime(first.year, first.month + 1, 0),
        userId: userId,
      );
      return report.items
          .where((row) => row.userId == userId)
          .firstOrNull
          ?.workerTotalIncomeMinor;
    } on RepositoryException {
      return null;
    }
  }

  /// The salaries a deduction of [userId] can be taken from, the older
  /// first; nothing when they could not be read.
  Future<List<String>> salaryDeductionMonths(String userId) async {
    final authToken = token;
    if (authToken == null) return const [];
    try {
      return await repository.getSalaryDeductionMonths(authToken, userId);
    } on RepositoryException catch (exception) {
      await _recordRepositoryError(exception);
      notifyListeners();
      return const [];
    }
  }

  /// Takes an amount off a salary. The list on screen gains it when it is
  /// of the month that is shown.
  Future<bool> createSalaryDeduction(SalaryDeductionInput input) {
    return _perform(() async {
      final deduction = await repository.createSalaryDeduction(token!, input);
      if (deduction.month == salaryDeductionsMonth) {
        salaryDeductions = [deduction, ...salaryDeductions];
      }
    });
  }

  /// The people of a group one amount would reach, with whether their
  /// salary of [month] is still open; null when they could not be read, and
  /// [error] says why.
  Future<List<SalaryGroupRecipient>?> previewSalaryGroup(
    String month,
    AnnouncementAudience audience,
  ) async {
    final authToken = token;
    if (authToken == null) return null;
    try {
      error = null;
      return await repository.previewSalaryGroup(
        authToken,
        month: month,
        audience: audience,
      );
    } on RepositoryException catch (exception) {
      await _recordRepositoryError(exception);
      notifyListeners();
      return null;
    }
  }

  /// Takes one amount off, or adds it to, the salary of everybody of a
  /// group. Null when it failed; [error] says why.
  Future<SalaryGroupResult?> createSalaryGroupChange(
    SalaryGroupInput input,
  ) async {
    SalaryGroupResult? result;
    final saved = await _perform(() async {
      result = await repository.createSalaryGroupChange(token!, input);
      if (salaryDeductionsMonth case final month?) {
        salaryDeductions = await repository.getSalaryDeductions(token!, month);
      }
    });
    return saved ? result : null;
  }

  /// Shows the common days off of [from]..[to]. A period read before and
  /// not changed since is shown as it was, without asking the server. Only
  /// a reading: the trips stay as they are.
  Future<bool> loadCommonDaysOff({
    required DateTime from,
    required DateTime to,
  }) async {
    final authToken = token;
    if (authToken == null) return false;
    final key = '${dateOnly(from)}|${dateOnly(to)}';
    _daysOffKey = key;
    if (_daysOffCache[key] case final kept?) {
      commonDaysOff = kept;
      if (!_disposed) notifyListeners();
      return true;
    }
    try {
      await _readDaysOff(authToken, key);
    } on RepositoryException catch (exception) {
      if (exception.statusCode == 404) {
        // A server from before days off has none to list.
        if (_daysOffKey == key) commonDaysOff = const [];
      } else {
        await _recordRepositoryError(exception);
        if (!_disposed) notifyListeners();
        return false;
      }
    }
    if (token == authToken && !_disposed) notifyListeners();
    return true;
  }

  /// Reads the days off of the period [key] and keeps them.
  Future<void> _readDaysOff(String authToken, String key) async {
    final period = key.split('|');
    final items = await repository.getCommonDaysOff(
      authToken,
      from: DateTime.parse(period[0]),
      to: DateTime.parse(period[1]),
    );
    if (token != authToken) return;
    _daysOffCache[key] = items;
    if (_daysOffKey == key) commonDaysOff = items;
  }

  /// Somebody else may have changed a day off: what was kept is read anew.
  void _forgetDaysOff() {
    _daysOffCache.clear();
    if (_daysOffKey != null) _daysOffChanged = true;
  }

  /// Puts [day], as saved, into every kept period it touches, and out of
  /// the others; with [removed] out of all of them.
  void _placeDayOff(CommonDayOff day, {bool removed = false}) {
    List<CommonDayOff> placed(String key, List<CommonDayOff> before) {
      final period = key.split('|');
      final items = [
        for (final item in before)
          if (item.id != day.id) item,
      ];
      if (!removed &&
          day.endsOn.compareTo(period[0]) >= 0 &&
          day.startsOn.compareTo(period[1]) <= 0) {
        items
          ..add(day)
          ..sort((a, b) => a.startsOn.compareTo(b.startsOn));
      }
      return items;
    }

    for (final key in _daysOffCache.keys.toList(growable: false)) {
      _daysOffCache[key] = placed(key, _daysOffCache[key]!);
    }
    if (_daysOffKey case final key?) {
      commonDaysOff =
          _daysOffCache[key] ??
          placed(key, commonDaysOff ?? const <CommonDayOff>[]);
    }
  }

  /// Saves a new day off, or [editing] changed to [input].
  Future<bool> saveCommonDayOff(
    CommonDayOffInput input, {
    CommonDayOff? editing,
  }) => _perform(
    () async {
      final saved = editing == null
          ? await repository.createCommonDayOff(token!, input)
          : await repository.updateCommonDayOff(
              token!,
              editing.id,
              input,
              expectedUpdatedAt: editing.updatedAt,
            );
      _placeDayOff(saved);
    },
    whenChanged: () async {
      // Somebody saved it first: what is kept is read anew.
      _daysOffCache.clear();
      if (_daysOffKey case final key?) await _readDaysOff(token!, key);
    },
  );

  /// Takes a day off back: the shifts of the cycle come back.
  Future<bool> deleteCommonDayOff(CommonDayOff day) => _perform(() async {
    await repository.deleteCommonDayOff(token!, day.id);
    _placeDayOff(day, removed: true);
  });

  /// Who works [shiftTypeId] on [workDate]; null when it could not be read,
  /// and [error] says why.
  Future<ShiftDayOvertimePreview?> shiftDayOvertime({
    required DateTime workDate,
    required String shiftTypeId,
    String? workplaceId,
  }) async {
    final authToken = token;
    if (authToken == null) return null;
    try {
      error = null;
      return await repository.getShiftDayOvertime(
        authToken,
        workDate: workDate,
        shiftTypeId: shiftTypeId,
        workplaceId: workplaceId,
      );
    } on RepositoryException catch (exception) {
      await _recordRepositoryError(exception);
      notifyListeners();
      return null;
    }
  }

  /// Gives the people of one shift on one day the overtime of the hours
  /// they really worked. Null when it failed; [error] says why.
  Future<ShiftDayOvertimeResult?> assignShiftDayOvertime(
    ShiftDayOvertimeInput input,
  ) async {
    ShiftDayOvertimeResult? result;
    final saved = await _perform(() async {
      result = await repository.assignShiftDayOvertime(token!, input);
      final query = _overtimeQuery;
      if (query != null) {
        overtimeAssignments = await repository.getOvertimeAssignments(
          token!,
          from: query.from,
          to: query.to,
          userId: query.userId,
          includeCancelled: query.includeCancelled,
        );
      }
    });
    return saved ? result : null;
  }

  /// Takes a deduction back; it stays in the list as cancelled.
  Future<bool> cancelSalaryDeduction(SalaryDeduction deduction) {
    return _perform(() async {
      final updated = await repository.cancelSalaryDeduction(
        token!,
        deduction.id,
      );
      salaryDeductions = [
        for (final item in salaryDeductions)
          if (item.id == updated.id) updated else item,
      ];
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
    return _perform(
      () async {
        final updated = await repository.updateOvertimeAssignment(
          token!,
          assignment.id,
          input,
          expectedUpdatedAt: assignment.updatedAt,
        );
        overtimeAssignments = [
          for (final item in overtimeAssignments)
            if (item.id == updated.id) updated else item,
        ]..sort((left, right) => right.workDate.compareTo(left.workDate));
      },
      whenChanged: () async {
        if (_overtimeQuery case final query?) {
          overtimeAssignments = await repository.getOvertimeAssignments(
            token!,
            from: query.from,
            to: query.to,
            userId: query.userId,
            includeCancelled: query.includeCancelled,
          );
        }
      },
    );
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
      await _refreshUsers();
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
      avatarBytes = await _avatarPhoto(authToken, avatarUrl, fresh: force);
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
  ///
  /// A photo is downloaded once: scrolling back to a person, or opening
  /// their profile, shows the kept bytes without another request.
  Future<Uint8List?> loadDirectoryAvatar(String? avatarUrl) {
    final authToken = token;
    if (authToken == null || avatarUrl == null || avatarUrl.isEmpty) {
      return Future.value();
    }
    final kept = _avatars.remove(avatarUrl);
    if (kept != null) {
      // Re-inserting marks the photo as the most recently shown.
      _avatars[avatarUrl] = kept;
      return kept.loading;
    }
    final avatar = _Avatar();
    avatar.loading = _avatarPhoto(authToken, avatarUrl).then<Uint8List?>(
      (bytes) => avatar.bytes = bytes,
      onError: (Object _) {
        // A failed download is retried the next time the photo shows.
        if (identical(_avatars[avatarUrl], avatar)) {
          _avatars.remove(avatarUrl);
        }
        return null;
      },
    );
    _avatars[avatarUrl] = avatar;
    if (_avatars.length > _maxKeptAvatars) {
      _avatars.remove(_avatars.keys.first);
    }
    return avatar.loading;
  }

  /// The photo behind [avatarUrl] when it has already been downloaded.
  Uint8List? keptDirectoryAvatar(String? avatarUrl) =>
      _avatars[avatarUrl]?.bytes;

  /// The photo behind [avatarUrl]: the copy kept on the device when there
  /// is one, otherwise downloaded and then kept. An address names one
  /// version of a photo, so a kept copy never goes out of date; [fresh]
  /// asks the server all the same.
  Future<Uint8List> _avatarPhoto(
    String authToken,
    String avatarUrl, {
    bool fresh = false,
  }) async {
    final cache = _avatarCache;
    if (cache == null) return repository.getAvatarBytes(authToken, avatarUrl);
    if (!fresh) {
      final kept = await cache.read(avatarUrl);
      if (kept != null) return kept;
    }
    final bytes = await repository.getAvatarBytes(authToken, avatarUrl);
    // Kept for the account that asked, unless it has signed out since.
    if (token == authToken) unawaited(cache.write(avatarUrl, bytes));
    return bytes;
  }

  Future<bool> uploadCurrentUserAvatar(Uint8List bytes, String mimeType) async {
    return _perform(() async {
      // A photo from a camera is many times larger than an avatar needs:
      // it is brought down on the device and not sent whole.
      final picture = await prepareAvatarPicture(bytes, mimeType);
      final updated = await repository.uploadAvatar(
        token!,
        picture.bytes,
        picture.mimeType,
      );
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

  Future<bool> requestExtraShift({
    required DateTime workDate,
    String? requestNote,
  }) async {
    return _perform(() async {
      await repository.requestExtraShift(
        token!,
        workDate: workDate,
        requestNote: requestNote,
      );
      await _reloadRequests();
    });
  }

  /// The regular shift an extra shift on [workDate] would repeat, or the
  /// reason the date cannot be requested. Throws when the schedule cannot be
  /// loaded.
  ///
  /// An administrator passes the [worker] the shift is meant for.
  Future<ExtraShiftResolution> previewExtraShift(
    DateTime workDate, {
    AppUser? worker,
  }) async {
    final day = DateTime(workDate.year, workDate.month, workDate.day);
    final window = await repository.getShiftSchedule(
      token!,
      from: day.subtract(const Duration(days: extraShiftLookupDays)),
      days: 2 * extraShiftLookupDays + 1,
      userId: worker?.id,
    );
    final key = dateOnly(day);
    // A request for that day that still waits; the server looks for it by
    // the date, so the whole list of requests is not needed.
    final waiting = await repository.getRequestPage(
      token!,
      query: RequestQuery(
        kind: RequestKind.shift,
        status: 'pending',
        search: key,
        userId: (worker ?? currentUser)?.id,
      ),
    );
    if (waiting.items.any((entry) => entry.shift?.workDate == key)) {
      return const ExtraShiftResolution.problem(ExtraShiftProblem.exists);
    }
    return resolveExtraShift(window.items, key);
  }

  Future<bool> reviewShiftRequest(
    ShiftRequest request, {
    required bool approved,
    String? reviewNote,
  }) async {
    return _perform(() async {
      await repository.reviewShiftRequest(
        token!,
        request.id,
        approved: approved,
        reviewNote: reviewNote,
      );
      await _reloadRequests();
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
          final sharing = await repository.setDriverLocationSharing(
            token!,
            true,
          );
          if (!sharing) {
            throw RepositoryException(
              S.current.m455,
              code: 'location_sharing_disabled',
            );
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
          throw RepositoryException(
            S.current.m455,
            code: 'location_sharing_disabled',
          );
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
              throw RepositoryException(
                S.current.m455,
                code: 'location_sharing_disabled',
              );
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

  /// Reads the buses from the server into [driverPositions]: where the
  /// live connection does not send them, and when a map asks again.
  Future<bool> loadDriverLocations({String? driverId}) async {
    final authToken = token;
    if (authToken == null) return false;
    driverPositions.setLoading(true);
    try {
      final feed = await repository.getDriverLocations(
        authToken,
        driverId: driverId,
      );
      if (token != authToken) return false;
      driverPositions.replaceAll(
        feed.items,
        freshnessSeconds: feed.freshnessSeconds,
      );
      return true;
    } on RepositoryException catch (exception) {
      driverPositions.setError(exception.message);
      if (exception.isAuthenticationFailure) {
        await _recordRepositoryError(exception);
        notifyListeners();
      }
      return false;
    } catch (_) {
      driverPositions.setError(S.current.m624);
      return false;
    } finally {
      driverPositions.setLoading(false);
    }
  }

  void _resetDirectory() {
    _directoryGeneration += 1;
    directoryPeople = const [];
    directoryQuery = const DirectoryListQuery();
    directoryPage = 1;
    directoryPages = 1;
    directoryTotal = 0;
    directoryLoaded = false;
    directoryLoading = false;
    directoryError = null;
    teamOnShiftCount = null;
  }

  /// Counts the colleagues on the reader's shift today. Asked on its own, so
  /// the figure does not depend on what the team list happens to show.
  Future<void> _loadTeamOnShiftCount(String authToken) async {
    try {
      final answer = await repository.getDirectoryPage(
        authToken,
        query: const DirectoryListQuery(sameShift: true),
        page: 1,
        limit: 1,
      );
      if (token == authToken) teamOnShiftCount = answer.total;
    } on RepositoryException {
      // Without the figure its card shows a dash; nothing else depends on it.
      if (token == authToken) teamOnShiftCount = null;
    }
  }

  /// Reads page [page] of the privacy-limited team directory for [query];
  /// the current query and page when omitted. A changed query starts from
  /// its first page.
  ///
  /// The server narrows and orders the list, so a page holds only people who
  /// are shown. The page on screen stays in place until the answer arrives.
  Future<bool> loadDirectory({DirectoryListQuery? query, int? page}) async {
    final authToken = token;
    if (authToken == null) return false;
    final generation = ++_directoryGeneration;
    final next = query ?? directoryQuery;
    final number = page ?? (next == directoryQuery ? directoryPage : 1);
    directoryQuery = next;
    directoryLoading = true;
    directoryError = null;
    notifyListeners();
    try {
      final answer = await repository.getDirectoryPage(
        authToken,
        query: next,
        page: number,
        limit: teamPageSize,
      );
      if (generation != _directoryGeneration || token != authToken) {
        return false;
      }
      directoryPeople = answer.items;
      directoryPage = answer.page;
      directoryPages = answer.pages;
      directoryTotal = answer.total;
      directoryLoaded = true;
      if (next == const DirectoryListQuery(sameShift: true)) {
        teamOnShiftCount = answer.total;
      }
      error = null;
      return true;
    } on RepositoryException catch (exception) {
      if (generation != _directoryGeneration) return false;
      directoryError = exception.message;
      await _recordRepositoryError(exception);
      return false;
    } catch (_) {
      if (generation != _directoryGeneration) return false;
      directoryError = S.current.m625;
      return false;
    } finally {
      if (generation == _directoryGeneration && !_disposed) {
        directoryLoading = false;
        notifyListeners();
      }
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
    // Through the live connection when it is open; as a request when it is
    // not, or did not answer.
    Future<DriverLocation> send() async {
      final live = _live;
      if (live != null && live.ready && live.pushesPositions) {
        try {
          return await live.sendLocation(input);
        } on LiveUnavailable {
          // Sent as a request below.
        } on TimeoutException {
          // Sent as a request below.
        }
      }
      return repository.publishDriverLocation(authToken, input);
    }

    try {
      DriverLocation location;
      try {
        location = await send();
      } on RepositoryException catch (exception) {
        if (exception.code != 'location_sharing_disabled' ||
            currentWorkday?.isOpen != true ||
            myDriverTracking?.sharingEnabled != true) {
          rethrow;
        }
        // A stale server-side sharing flag can occur after restoring a day.
        // Re-enable it once before retrying the same position.
        final enabled = await repository.setDriverLocationSharing(
          authToken,
          true,
        );
        if (!enabled) rethrow;
        location = await send();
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

  /// Runs [operation], an action of the person signed in. A change the
  /// server refuses because somebody changed the record after it was read
  /// has [whenChanged] read it again first: the record is opened anew from
  /// what is there now.
  Future<bool> _perform(
    Future<void> Function() operation, {
    Future<void> Function()? whenChanged,
  }) async {
    actionLoading = true;
    error = null;
    notifyListeners();
    _tripChangeKnown = false;
    try {
      await operation();
      // Schedules, stops and crews decide who rides what: whatever was
      // changed, the kept days are read again when they are next shown -
      // unless the action has named the trips it changed itself.
      if (!_tripChangeKnown && activeExperienceKind == AccountKind.admin) {
        _tripsChanged();
      }
      return true;
    } on RepositoryException catch (exception) {
      if (exception.code == 'record_changed' &&
          whenChanged != null &&
          token != null) {
        try {
          await whenChanged();
        } catch (_) {
          // The next reading brings it.
        }
      }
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
    _resetUsers();
    _knownUsers.clear();
    _avatars.clear();
    roles = const [];
    workplaces = const [];
    vehicles = const [];
    driverAssignments = const [];
    _resetStandingTrips();
    transportIssues = const [];
    _resetTrips();
    _stopsGeneration += 1;
    stops = const [];
    stopsQuery = '';
    stopsPage = 1;
    stopsPages = 1;
    stopsTotal = 0;
    stopsLoading = false;
    stopsLoaded = false;
    stopsError = null;
    shiftTypes = const [];
    _requestsGeneration += 1;
    _requestsOwner = null;
    requests = const [];
    requestsQuery = const RequestQuery();
    requestsPage = 1;
    requestsPages = 1;
    requestsTotal = 0;
    requestsLoading = false;
    requestCounts = const RequestCounts();
    pendingShiftRequest = null;
    advanceBalance = null;
    shiftSchedule = null;
    myStop = null;
    selectedShiftRotations = const [];
    payrollReport = null;
    overtimeAssignments = const [];
    salaryDeductions = const [];
    salaryDeductionsMonth = null;
    commonDaysOff = null;
    _daysOffKey = null;
    _daysOffCache.clear();
    _daysOffChanged = false;
    requestsError = null;
    myPayrollReport = null;
    currentWorkday = null;
    workLogs = const [];
    driverPositions.clear();
    myDriverTracking = null;
    _resetHandoverRequests();
    _resetDirectory();
    trackingPublishing = false;
    avatarBytes = null;
    avatarLoading = false;
    _avatarUrl = null;
    if (clearStore) {
      // The photos kept on the device were shown to this account.
      final cache = _avatarCache;
      if (cache != null) unawaited(cache.clear());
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
      _ => 'cs',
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
    _stopOperationalUpdates();
    notifications.dispose();
    _stopPositionPolling();
    driverPositions.dispose();
    _shiftCompletionRefreshTimer?.cancel();
    super.dispose();
  }
}

/// Photos kept in memory; the least recently shown one leaves first.
const _maxKeptAvatars = 200;

/// A profile photo that is being downloaded or already was.
class _Avatar {
  late Future<Uint8List?> loading;
  Uint8List? bytes;
}
