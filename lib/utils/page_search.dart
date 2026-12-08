/// The pages matching [query], best first: the exact name, then names starting
/// with it, names containing it, and last pages whose section matches.
/// Equal matches keep their menu order.
List<T> searchPages<T>(List<T> entries, String query,
    {required String Function(T) label, required String Function(T) section}) {
  final q = _fold(query.trim());
  if (q.isEmpty) return entries;
  int? rank(T e) {
    final name = _fold(label(e));
    if (name == q) return 0;
    if (name.startsWith(q)) return 1;
    if (name.contains(q)) return 2;
    return _fold(section(e)).contains(q) ? 3 : null;
  }

  return [
    for (var r = 0; r <= 3; r++)
      for (final e in entries)
        if (rank(e) == r) e,
  ];
}

/// Ignores case, and the Arabic spellings people type interchangeably.
String _fold(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');
