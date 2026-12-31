import 'package:material_ui/material_ui.dart';

import '../utils/series_sort.dart';

class SeriesSortDropdown extends StatelessWidget {
  const SeriesSortDropdown({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final SeriesSortOption value;
  final ValueChanged<SeriesSortOption> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<SeriesSortOption>(
        key: const ValueKey('series-sort-dropdown'),
        value: value,
        items: [
          for (final option in SeriesSortOption.values)
            DropdownMenuItem(
              key: ValueKey('series-sort-option-${option.name}'),
              value: option,
              child: Text(option.label),
            ),
        ],
        onChanged: (option) {
          if (option != null) onChanged(option);
        },
      ),
    );
  }
}
