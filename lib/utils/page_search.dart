/// The pages matching [query], best first: the exact name, then names starting
/// with it, names containing it, and last pages whose section matches.
/// Equal matches keep their menu order.
List<T> searchPages<T>(List<T> entries, String query,
    {required String Function(T) label, required String Function(T) section}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return entries;
  int? rank(T e) {
    final name = label(e).toLowerCase();
    if (name == q) return 0;
    if (name.startsWith(q)) return 1;
    if (name.contains(q)) return 2;
    return section(e).toLowerCase().contains(q) ? 3 : null;
  }

  return [
    for (var r = 0; r <= 3; r++)
      for (final e in entries)
        if (rank(e) == r) e,
  ];
}
