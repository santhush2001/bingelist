import 'package:flutter_test/flutter_test.dart';

import 'package:bingelist/core/utils/series_runtime.dart';

void main() {
  test('averages positive episode runtimes and falls back when missing', () {
    expect(readAverageEpisodeRuntimeMinutes([40, 60]), 50);
    expect(readAverageEpisodeRuntimeMinutes([0, -10]), 45);
    expect(readAverageEpisodeRuntimeMinutes(null), 45);
  });
}
