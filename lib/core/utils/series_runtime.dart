const int defaultEpisodeRuntimeMinutes = 45;

int readAverageEpisodeRuntimeMinutes(Object? value) {
  if (value is! Iterable) return defaultEpisodeRuntimeMinutes;

  final runtimes = value.whereType<num>().where((runtime) => runtime > 0);
  var totalMinutes = 0;
  var count = 0;
  for (final runtime in runtimes) {
    totalMinutes += runtime.round();
    count++;
  }

  if (count == 0) return defaultEpisodeRuntimeMinutes;
  return (totalMinutes / count).round();
}
