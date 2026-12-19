typedef Json = Map<String, dynamic>;

/// Reads a JSON object. An embedded relation can arrive as a one-item list,
/// so the first row is used in that case.
Json? asJson(Object? value) {
  if (value is Map) return value.cast<String, dynamic>();
  if (value is List && value.isNotEmpty) return asJson(value.first);
  return null;
}

List<Json> asRows(Object? value) => value is List
    ? [
        for (final row in value)
          if (row is Map) row.cast<String, dynamic>(),
      ]
    : const [];

/// Tolerant readers, so a missing or null column never breaks a screen.
extension JsonRead on Json {
  String? str(String key) {
    final value = this[key];
    if (value == null || value is Map || value is List) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  String text(String key, [String fallback = '']) => str(key) ?? fallback;

  num? maybeNumber(String key) {
    final value = this[key];
    if (value is num) return value;
    return value is String ? num.tryParse(value) : null;
  }

  num number(String key) => maybeNumber(key) ?? 0;

  int integer(String key) => number(key).round();

  bool flag(String key) => this[key] == true;

  Json? object(String key) => asJson(this[key]);

  List<Json> rows(String key) => asRows(this[key]);

  List<String> strings(String key) {
    final value = this[key];
    return value is List
        ? [
            for (final item in value)
              if (item != null && '$item'.trim().isNotEmpty) '$item'.trim(),
          ]
        : const [];
  }

  DateTime? time(String key) => DateTime.tryParse(text(key));
}
