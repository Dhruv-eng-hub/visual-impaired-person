import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/history_item.dart';

class HistoryService with ChangeNotifier {
  static final HistoryService _instance = HistoryService._internal();
  factory HistoryService() => _instance;

  Database? _db;
  List<HistoryItem> _cachedItems = [];
  int _navIndex = 0;

  List<HistoryItem> get items => List.unmodifiable(_cachedItems);
  int get currentIndex => _navIndex;
  int get count => _cachedItems.length;

  HistoryService._internal();

  Future<void> initialize() async {
    if (_db != null) return;

    try {
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, 'vision_voice_history.db');

      _db = await openDatabase(
        path,
        version: 1,
        onCreate: (Database db, int version) async {
          await db.execute('''
            CREATE TABLE history (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              type TEXT NOT NULL,
              title TEXT NOT NULL,
              content TEXT NOT NULL,
              timestamp TEXT NOT NULL
            )
          ''');
        },
      );

      await loadHistory();
    } catch (e) {
      debugPrint('HistoryService initialization error: $e');
    }
  }

  Future<List<HistoryItem>> loadHistory() async {
    if (_db == null) await initialize();
    try {
      final List<Map<String, dynamic>> maps = await _db!.query(
        'history',
        orderBy: 'timestamp DESC',
      );

      _cachedItems = maps.map((m) => HistoryItem.fromMap(m)).toList();
      _navIndex = 0;
      notifyListeners();
      return _cachedItems;
    } catch (e) {
      debugPrint('Error loading history: $e');
      return [];
    }
  }

  Future<int> addItem({
    required String type,
    required String title,
    required String content,
  }) async {
    if (_db == null) await initialize();
    final item = HistoryItem(
      type: type,
      title: title,
      content: content,
      timestamp: DateTime.now(),
    );

    try {
      final id = await _db!.insert('history', item.toMap());
      await loadHistory();
      return id;
    } catch (e) {
      debugPrint('Error saving history item: $e');
      return -1;
    }
  }

  HistoryItem? getCurrentItem() {
    if (_cachedItems.isEmpty) return null;
    if (_navIndex < 0 || _navIndex >= _cachedItems.length) {
      _navIndex = 0;
    }
    return _cachedItems[_navIndex];
  }

  HistoryItem? getNextItem() {
    if (_cachedItems.isEmpty) return null;
    if (_navIndex < _cachedItems.length - 1) {
      _navIndex++;
      notifyListeners();
      return _cachedItems[_navIndex];
    }
    return null; // Already at the oldest item
  }

  HistoryItem? getPreviousItem() {
    if (_cachedItems.isEmpty) return null;
    if (_navIndex > 0) {
      _navIndex--;
      notifyListeners();
      return _cachedItems[_navIndex];
    }
    return null; // Already at the newest item
  }

  void resetNavigation() {
    _navIndex = 0;
    notifyListeners();
  }

  Future<void> clearAll() async {
    if (_db == null) await initialize();
    try {
      await _db!.delete('history');
      _cachedItems.clear();
      _navIndex = 0;
      notifyListeners();
    } catch (e) {
      debugPrint('Error clearing history: $e');
    }
  }
}

