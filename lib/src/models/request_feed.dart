import 'models.dart';

/// Requests are read ten at a time.
const requestPageSize = 10;

/// How many pages [total] rows fill; a list without rows is one empty page.
int pageCount(int total, int limit) =>
    total <= 0 ? 1 : (total + limit - 1) ~/ limit;

/// The kinds of request an employee can make.
enum RequestKind {
  advance('advance'),
  shift('shift'),
  overtime('overtime'),
  sickLeave('sick_leave');

  const RequestKind(this.wire);

  /// The name of the kind in the API and in widget keys.
  final String wire;

  static RequestKind? fromWire(Object? value) {
    for (final kind in values) {
      if (kind.wire == value) return kind;
    }
    return null;
  }
}

/// One request of any kind, the way the request lists show them together.
class RequestEntry {
  const RequestEntry.advance(AdvanceRequest request)
    : kind = RequestKind.advance,
      advance = request,
      shift = null,
      overtime = null,
      sickLeave = null;
  const RequestEntry.shift(ShiftRequest request)
    : kind = RequestKind.shift,
      advance = null,
      shift = request,
      overtime = null,
      sickLeave = null;
  const RequestEntry.overtime(OvertimeRequest request)
    : kind = RequestKind.overtime,
      advance = null,
      shift = null,
      overtime = request,
      sickLeave = null;
  const RequestEntry.sickLeave(SickLeaveRequest request)
    : kind = RequestKind.sickLeave,
      advance = null,
      shift = null,
      overtime = null,
      sickLeave = request;

  final RequestKind kind;
  final AdvanceRequest? advance;
  final ShiftRequest? shift;
  final OvertimeRequest? overtime;
  final SickLeaveRequest? sickLeave;

  String get id => switch (kind) {
    RequestKind.advance => advance!.id,
    RequestKind.shift => shift!.id,
    RequestKind.overtime => overtime!.id,
    RequestKind.sickLeave => sickLeave!.id,
  };

  /// Tells requests of different kinds apart; also the suffix of widget keys.
  String get key => '${kind.wire}-$id';

  String? get userId => switch (kind) {
    RequestKind.advance => advance!.userId,
    RequestKind.shift => shift!.userId,
    RequestKind.overtime => overtime!.userId,
    RequestKind.sickLeave => sickLeave!.userId,
  };

  String? get userName => switch (kind) {
    RequestKind.advance => advance!.userName,
    RequestKind.shift => shift!.userName,
    RequestKind.overtime => overtime!.userName,
    RequestKind.sickLeave => sickLeave!.userName,
  };

  /// `pending`, `approved` or `rejected`.
  String get status => switch (kind) {
    RequestKind.advance => advance!.status.name,
    RequestKind.shift => shift!.status,
    RequestKind.overtime => overtime!.status,
    RequestKind.sickLeave => sickLeave!.status,
  };

  /// When the request was made; the list is ordered by it, newest first.
  String? get askedAt => switch (kind) {
    RequestKind.advance => advance!.requestedAt,
    RequestKind.shift => shift!.createdAt,
    RequestKind.overtime => overtime!.requestedAt,
    RequestKind.sickLeave => sickLeave!.requestedAt,
  };

  String? get reviewedAt => switch (kind) {
    RequestKind.advance => advance!.reviewedAt,
    RequestKind.shift => shift!.reviewedAt,
    RequestKind.overtime => overtime!.reviewedAt,
    RequestKind.sickLeave => sickLeave!.reviewedAt,
  };

  String? get requestNote => switch (kind) {
    RequestKind.advance => advance!.requestNote,
    RequestKind.shift => shift!.requestNote,
    RequestKind.overtime => overtime!.requestNote,
    RequestKind.sickLeave => sickLeave!.requestNote,
  };

  String? get reviewNote => switch (kind) {
    RequestKind.advance => advance!.reviewNote,
    RequestKind.shift => shift!.reviewNote,
    RequestKind.overtime => overtime!.reviewNote,
    RequestKind.sickLeave => sickLeave!.reviewNote,
  };

  /// The working day a shift or overtime request is about.
  String? get workDate => switch (kind) {
    RequestKind.shift => shift!.workDate,
    RequestKind.overtime => overtime!.workDate,
    _ => null,
  };

  /// What a search looks through, as the server does: the employee, both
  /// notes, and what is particular to the kind.
  List<String> get searchText => [
    ?userName,
    ?requestNote,
    ?reviewNote,
    ...switch (kind) {
      RequestKind.advance => [
        ?advance!.userLogin,
        '${advance!.amountMinor ~/ 100}',
      ],
      RequestKind.shift => [
        shift!.shiftTypeName,
        ..._dateTexts(shift!.workDate),
      ],
      RequestKind.overtime => [
        overtime!.shiftName,
        ..._dateTexts(overtime!.workDate),
      ],
      RequestKind.sickLeave => [
        ..._dateTexts(sickLeave!.from),
        ..._dateTexts(sickLeave!.through),
      ],
    },
  ];

  /// A date as it is stored and as it is written: `2026-10-09`, `09.10.2026`.
  static List<String> _dateTexts(String date) {
    final parts = date.split('-');
    return [date, if (parts.length == 3) '${parts[2]}.${parts[1]}.${parts[0]}'];
  }

  /// From an item of the request list; null for a kind this version of the
  /// app does not know yet.
  static RequestEntry? fromJson(Map<String, dynamic> json) {
    final request = json['request'];
    if (request is! Map) return null;
    final fields = Map<String, dynamic>.from(request);
    return switch (RequestKind.fromWire(json['type'])) {
      RequestKind.advance => RequestEntry.advance(
        AdvanceRequest.fromJson(fields),
      ),
      RequestKind.shift => RequestEntry.shift(ShiftRequest.fromJson(fields)),
      RequestKind.overtime => RequestEntry.overtime(
        OvertimeRequest.fromJson(fields),
      ),
      RequestKind.sickLeave => RequestEntry.sickLeave(
        SickLeaveRequest.fromJson(fields),
      ),
      null => null,
    };
  }
}

/// Which requests a page is taken from. The server applies it, so a filter
/// or a search reaches requests that are on no page read so far.
class RequestQuery {
  const RequestQuery({this.kind, this.status, this.search = '', this.userId});

  /// The requests an administrator has to decide.
  static const waiting = RequestQuery(status: 'pending');

  final RequestKind? kind;

  /// `pending`, `approved`, `rejected`, or `reviewed` for the last two
  /// together; null for requests of every status.
  final String? status;

  /// Words typed into the search; every one has to occur in the request.
  final String search;

  /// One employee's requests. Only an administrator can ask for another's.
  final String? userId;

  /// The words of [search] in lower case, as the server matches them.
  List<String> get terms => search
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((term) => term.isNotEmpty)
      .take(5)
      .toList(growable: false);

  Map<String, String> toParameters() => {
    if (kind != null) 'type': kind!.wire,
    'status': ?status,
    if (search.trim().isNotEmpty) 'search': search.trim(),
    'userId': ?userId,
  };

  RequestQuery copyWith({
    RequestKind? Function()? kind,
    String? Function()? status,
    String? search,
  }) => RequestQuery(
    kind: kind == null ? this.kind : kind(),
    status: status == null ? this.status : status(),
    search: search ?? this.search,
    userId: userId,
  );

  /// Whether [entry] belongs to this query, for a backend that keeps every
  /// request in memory.
  bool matches(RequestEntry entry) {
    if (kind != null && entry.kind != kind) return false;
    if (userId != null && entry.userId != userId) return false;
    if (status == 'reviewed') {
      if (entry.status != 'approved' && entry.status != 'rejected') {
        return false;
      }
    } else if (status != null && entry.status != status) {
      return false;
    }
    final fields = entry.searchText
        .map((field) => field.toLowerCase())
        .toList(growable: false);
    return terms.every((term) => fields.any((field) => field.contains(term)));
  }

  @override
  bool operator ==(Object other) =>
      other is RequestQuery &&
      other.kind == kind &&
      other.status == status &&
      other.search.trim() == search.trim() &&
      other.userId == userId;

  @override
  int get hashCode => Object.hash(kind, status, search.trim(), userId);
}

/// One page of requests, newest first, with its place among all pages.
class RequestPage {
  const RequestPage({
    required this.items,
    this.page = 1,
    this.pages = 1,
    this.total = 0,
  });

  final List<RequestEntry> items;

  /// The page these items are, from 1. The server answers with the last
  /// page when a later one is asked for.
  final int page;
  final int pages;

  /// How many requests the query matches on all pages together.
  final int total;

  factory RequestPage.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => RequestEntry.fromJson(Map<String, dynamic>.from(item)))
        .whereType<RequestEntry>()
        .toList(growable: false);
    return RequestPage(
      items: items,
      page: (json['page'] as num?)?.toInt() ?? 1,
      pages: (json['pages'] as num?)?.toInt() ?? 1,
      total: (json['total'] as num?)?.toInt() ?? items.length,
    );
  }

  /// Cuts page [page] out of [entries] the way the server does: those that
  /// [query] matches, newest first, the last page when [page] is past it.
  factory RequestPage.of(
    Iterable<RequestEntry> entries, {
    RequestQuery query = const RequestQuery(),
    int page = 1,
    int limit = requestPageSize,
  }) {
    final matching = entries.where(query.matches).toList()
      ..sort((a, b) {
        final byAsked = (b.askedAt ?? '').compareTo(a.askedAt ?? '');
        if (byAsked != 0) return byAsked;
        final byKind = a.kind.wire.compareTo(b.kind.wire);
        return byKind != 0 ? byKind : b.id.compareTo(a.id);
      });
    final pages = pageCount(matching.length, limit);
    final shown = page.clamp(1, pages);
    return RequestPage(
      items: matching.skip((shown - 1) * limit).take(limit).toList(),
      page: shown,
      pages: pages,
      total: matching.length,
    );
  }
}

/// How many requests wait for a decision: an employee's own, or everybody's
/// for an administrator.
class RequestCounts {
  const RequestCounts({
    this.advance = 0,
    this.shift = 0,
    this.overtime = 0,
    this.sickLeave = 0,
  });

  final int advance;
  final int shift;
  final int overtime;
  final int sickLeave;

  int get pending => advance + shift + overtime + sickLeave;

  factory RequestCounts.fromJson(Map<String, dynamic> json) {
    final pending = json['pending'];
    int count(String field) =>
        pending is Map ? (pending[field] as num?)?.toInt() ?? 0 : 0;
    return RequestCounts(
      advance: count('advance'),
      shift: count('shift'),
      overtime: count('overtime'),
      sickLeave: count('sickLeave'),
    );
  }

  /// Counts the waiting ones among [entries].
  factory RequestCounts.of(Iterable<RequestEntry> entries) {
    int count(RequestKind kind) => entries
        .where((entry) => entry.kind == kind && entry.status == 'pending')
        .length;
    return RequestCounts(
      advance: count(RequestKind.advance),
      shift: count(RequestKind.shift),
      overtime: count(RequestKind.overtime),
      sickLeave: count(RequestKind.sickLeave),
    );
  }
}
