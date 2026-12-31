List<String> readSeriesGenres(Object? value) {
  if (value is! Iterable) return const [];

  final genres = <String>[];
  for (final entry in value) {
    final name = entry is Map ? entry['name'] : entry;
    if (name is String && name.trim().isNotEmpty && !genres.contains(name)) {
      genres.add(name);
    }
  }
  return genres;
}
