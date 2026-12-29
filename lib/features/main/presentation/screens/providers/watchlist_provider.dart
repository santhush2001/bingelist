import 'package:material_ui/material_ui.dart';

import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

class WatchlistProvider extends ChangeNotifier {
  final List<WatchlistItem> _items = [];

  List<WatchlistItem> get items => List.unmodifiable(_items);

  // Add a series to the watchlist.
  void addToWatchlist(WatchlistItem item) {
    final existingIndex = _items.indexWhere(
      (element) => element.seriesId == item.seriesId,
    );

    if (existingIndex != -1) {
      return;
    }

    _items.add(item);
    notifyListeners();
  }

  // Remove a series from the watchlist.
  void removeFromWatchlist(int seriesId) {
    _items.removeWhere((item) => item.seriesId == seriesId);

    notifyListeners();
  }

  // Check whether a series is already in the watchlist.
  bool isInWatchlist(int seriesId) {
    return _items.any((item) => item.seriesId == seriesId);
  }

  // Update a series' watch status.
  void updateStatus(int seriesId, WatchStatus newStatus) {
    final index = _items.indexWhere((item) => item.seriesId == seriesId);

    if (index == -1) return;

    _items[index].status = newStatus;
    notifyListeners();
  }
}
