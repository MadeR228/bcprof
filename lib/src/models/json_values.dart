/// What the models share when they read an answer of the server.
library;

/// A JSON array as a list of objects; anything else in it is left out.
List<Map<String, dynamic>> objectList(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false)
    : const [];

/// The text of [value] without the spaces around it; null when nothing is
/// left of it.
String? textOrNull(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

/// A numbered page of a list as the server sends it: the items, each read
/// by [item] and left out when that gives null, and where the page stands
/// among the others.
({List<T> items, int page, int pages, int total}) pageFromJson<
  T extends Object
>(Map<String, dynamic> json, T? Function(Map<String, dynamic> json) item) {
  final items = (json['items'] as List? ?? const [])
      .whereType<Map>()
      .map((entry) => item(Map<String, dynamic>.from(entry)))
      .whereType<T>()
      .toList(growable: false);
  return (
    items: items,
    page: (json['page'] as num?)?.toInt() ?? 1,
    pages: (json['pages'] as num?)?.toInt() ?? 1,
    total: (json['total'] as num?)?.toInt() ?? items.length,
  );
}
