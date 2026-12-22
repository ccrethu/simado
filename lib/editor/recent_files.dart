import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The files opened or saved last, the latest first. Kept for the next
/// start when there is a [SharedPreferences] store.
class RecentFiles extends ChangeNotifier {
  RecentFiles([this._store]) {
    _paths = [...?_store?.getStringList(_key)?.take(limit)];
  }

  /// How many are kept.
  static const limit = 10;
  static const _key = 'recentFiles';

  final SharedPreferences? _store;
  late List<String> _paths;

  List<String> get paths => List.unmodifiable(_paths);

  bool get isEmpty => _paths.isEmpty;

  /// Puts [path] first; it is in the list once.
  void add(String path) {
    if (_paths.firstOrNull == path) return;
    _change([path, ..._paths.where((other) => other != path)]);
  }

  /// Takes [path] out: the file is gone.
  void remove(String path) {
    if (_paths.contains(path)) {
      _change(_paths.where((other) => other != path));
    }
  }

  void clear() {
    if (_paths.isNotEmpty) _change(const []);
  }

  void _change(Iterable<String> paths) {
    _paths = paths.take(limit).toList();
    _store?.setStringList(_key, _paths);
    notifyListeners();
  }
}
