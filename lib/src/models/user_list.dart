import 'models.dart';
import 'request_feed.dart' show pageCount;

/// Rows fetched for one portion of the team directory or a people picker.
const peoplePageSize = 30;

/// Employees on one numbered page of the administrator's list.
const usersPageSize = 10;

/// People on one numbered page of the team list of a worker or a driver.
const teamPageSize = 10;

/// How many stops of the shared list one page shows.
const stopsPageSize = 10;

/// The most rows the server returns for one page.
const maxPeoplePageSize = 100;

/// What the paged employee list is narrowed to. The server applies it, so a
/// row can be found by a field its list row does not carry, such as a phone.
class UserListQuery {
  const UserListQuery({
    this.search = '',
    this.kind,
    this.role,
    this.active,
    this.admins,
    this.ids,
  });

  /// Words typed into the search; every one has to occur in the account.
  final String search;
  final AccountKind? kind;

  /// Only accounts that hold this role code.
  final String? role;
  final bool? active;

  /// `false` leaves administrators out, `true` keeps only them.
  final bool? admins;

  /// Only these accounts, to look up people already named elsewhere.
  final List<String>? ids;

  /// The words of [search] in lower case, as the server matches them.
  List<String> get terms => search
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((term) => term.isNotEmpty)
      .take(5)
      .toList(growable: false);

  /// Query parameters; [ids] travel separately because they repeat.
  Map<String, String> toParameters() => {
    if (search.trim().isNotEmpty) 'search': search.trim(),
    if (kind != null) 'kind': kind!.name,
    'role': ?role,
    if (active != null) 'active': '$active',
    if (admins != null) 'admins': '$admins',
  };

  /// Whether [user] belongs to this query, for a backend that keeps every
  /// account in memory.
  bool matches(AppUser user) {
    if (ids != null && !ids!.contains(user.id)) return false;
    if (kind != null && user.kind != kind) return false;
    if (role != null && !user.roles.contains(role)) return false;
    if (active != null && user.active != active) return false;
    if (admins != null && user.isAdmin != admins) return false;
    final fields = <String?>[
      user.displayName,
      user.login,
      user.email,
      user.phone,
      user.city,
      user.address,
      user.workplaceName,
    ].whereType<String>().map((field) => field.toLowerCase()).toList();
    return terms.every((term) => fields.any((field) => field.contains(term)));
  }

  @override
  bool operator ==(Object other) =>
      other is UserListQuery &&
      other.search.trim() == search.trim() &&
      other.kind == kind &&
      other.role == role &&
      other.active == active &&
      other.admins == admins &&
      (other.ids == null) == (ids == null) &&
      (other.ids ?? const []).join(',') == (ids ?? const []).join(',');

  @override
  int get hashCode =>
      Object.hash(search.trim(), kind, role, active, admins, ids?.join(','));
}

/// One page of the employee list; [total] counts every account the query
/// matches. Read by number it knows its [page] among [pages]; read by cursor,
/// as the pickers do, [nextCursor] continues it.
class UserPage {
  const UserPage({
    required this.items,
    required this.total,
    this.nextCursor,
    this.page = 1,
    this.pages = 1,
  });

  final List<AppUser> items;
  final int total;
  final String? nextCursor;

  /// The page these items are, from 1. The server answers with the last
  /// page when a later one is asked for.
  final int page;
  final int pages;

  factory UserPage.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => AppUser.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
    return UserPage(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      nextCursor: json['nextCursor'] as String?,
      page: (json['page'] as num?)?.toInt() ?? 1,
      pages: (json['pages'] as num?)?.toInt() ?? 1,
    );
  }

  /// Cuts numbered page [page] out of a list that is already in its final
  /// order, the way the server does: the last page when [page] is past it.
  factory UserPage.numbered(List<AppUser> ordered, int page, int limit) {
    final pages = pageCount(ordered.length, limit);
    final shown = page.clamp(1, pages);
    return UserPage(
      items: ordered.skip((shown - 1) * limit).take(limit).toList(),
      total: ordered.length,
      page: shown,
      pages: pages,
    );
  }
}

/// How many accounts there are of each kind; the overview figures.
class UserCounts {
  const UserCounts({
    this.total = 0,
    this.active = 0,
    this.workers = 0,
    this.drivers = 0,
    this.activeWorkers = 0,
    this.activeDrivers = 0,
    this.activeWithDriverRole = 0,
    this.assignableWorkers = 0,
  });

  final int total;
  final int active;
  final int workers;
  final int drivers;
  final int activeWorkers;
  final int activeDrivers;

  /// Active accounts that may drive, administrators among them.
  final int activeWithDriverRole;

  /// Active workers who are not administrators: the people shifts and
  /// overtime can be planned for.
  final int assignableWorkers;

  factory UserCounts.fromJson(Map<String, dynamic> json) {
    int count(String field) => (json[field] as num?)?.toInt() ?? 0;
    return UserCounts(
      total: count('total'),
      active: count('active'),
      workers: count('workers'),
      drivers: count('drivers'),
      activeWorkers: count('activeWorkers'),
      activeDrivers: count('activeDrivers'),
      activeWithDriverRole: count('activeWithDriverRole'),
      assignableWorkers: count('assignableWorkers'),
    );
  }

  factory UserCounts.of(Iterable<AppUser> users) {
    final list = users.toList(growable: false);
    int count(bool Function(AppUser user) test) => list.where(test).length;
    return UserCounts(
      total: list.length,
      active: count((user) => user.active),
      workers: count((user) => user.kind == AccountKind.worker),
      drivers: count((user) => user.kind == AccountKind.driver),
      activeWorkers: count(
        (user) => user.active && user.kind == AccountKind.worker,
      ),
      activeDrivers: count(
        (user) => user.active && user.kind == AccountKind.driver,
      ),
      activeWithDriverRole: count(
        (user) => user.active && user.roles.contains('driver'),
      ),
      assignableWorkers: count(
        (user) => user.active && !user.isAdmin && user.roles.contains('worker'),
      ),
    );
  }
}

/// Cuts one page out of a list that is already in its final order, the way
/// the server does. The cursor names the last row of the previous page.
({List<T> items, String? nextCursor}) pageOf<T>(
  List<T> ordered,
  String? cursor,
  int limit,
  String Function(T item) idOf,
) {
  final after = cursor == null
      ? -1
      : ordered.indexWhere((item) => idOf(item) == cursor);
  final start = after + 1;
  final end = (start + limit).clamp(0, ordered.length);
  final items = ordered.sublist(start.clamp(0, ordered.length), end);
  return (
    items: items,
    nextCursor: end < ordered.length && items.isNotEmpty
        ? idOf(items.last)
        : null,
  );
}
