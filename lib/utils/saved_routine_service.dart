import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A complete, locally stored snapshot of a generated routine.
class SavedRoutine {
  final String id;
  final String title;
  final String type;
  final List<String> timetable;
  final Map<String, Map<int, String>> routineList;
  final DateTime savedAt;
  final String? sourceUrl;

  const SavedRoutine({
    required this.id,
    required this.title,
    required this.type,
    required this.timetable,
    required this.routineList,
    required this.savedAt,
    this.sourceUrl,
  });

  /// The same type, title and spreadsheet identifies the same routine.
  static String makeId(String type, String title, String? sourceUrl) {
    return jsonEncode([
      type.trim().toLowerCase(),
      title.trim().toUpperCase(),
      sourceUrl?.trim() ?? '',
    ]);
  }

  /// JSON requires string keys. Convert the numeric DataTable slot indexes
  /// to strings when saving and back to integers when reading.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'type': type,
      'timetable': timetable,
      'routineList': routineList.map(
        (day, slots) => MapEntry(
          day,
          slots.map((index, value) => MapEntry(index.toString(), value)),
        ),
      ),
      'savedAt': savedAt.toUtc().toIso8601String(),
      'sourceUrl': sourceUrl,
    };
  }

  factory SavedRoutine.fromJson(Map<String, dynamic> json) {
    final title = (json['title'] as String? ?? '').trim();
    final type = (json['type'] as String? ?? 'unknown').trim();
    final sourceUrl = json['sourceUrl'] as String?;
    final headers = json['timetable'];
    final days = json['routineList'];

    if (title.isEmpty || headers is! List || headers.isEmpty || days is! Map) {
      throw const FormatException('Invalid saved routine data');
    }

    final routineList = <String, Map<int, String>>{};

    for (final entry in days.entries) {
      if (entry.value is! Map) {
        throw const FormatException('Invalid saved day data');
      }

      final slots = <int, String>{};

      for (final slot in (entry.value as Map).entries) {
        final index = int.tryParse(slot.key.toString());

        if (index == null || index <= 0 || index >= headers.length) {
          throw const FormatException('Invalid saved time-slot index');
        }

        slots[index] = slot.value.toString();
      }

      routineList[entry.key.toString()] = slots;
    }

    return SavedRoutine(
      id: json['id'] as String? ?? makeId(type, title, sourceUrl),
      title: title,
      type: type,
      timetable: headers.map((header) => header.toString()).toList(),
      routineList: routineList,
      savedAt:
          DateTime.tryParse(json['savedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      sourceUrl: sourceUrl,
    );
  }
}

/// Shared storage for both the faculty and student routine pages.
class SavedRoutineService {
  SavedRoutineService._();

  static final SavedRoutineService instance = SavedRoutineService._();

  static const _storageKey = 'saved_routines';

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  final ValueNotifier<int> _revision = ValueNotifier<int>(0);

  /// Lets the Saved tab refresh immediately after either generator saves
  /// a routine, including when tabs are kept alive in an IndexedStack.
  ValueListenable<int> get changes => _revision;

  // Serialize local modifications so two rapid saves cannot overwrite
  // each other's changes.
  Future<void> _pendingWrite = Future<void>.value();

  Future<T> _withWriteLock<T>(Future<T> Function() operation) {
    final result = _pendingWrite.then((_) => operation());
    _pendingWrite = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  Future<List<SavedRoutine>> _readRoutines() async {
    final records = await _prefs.getStringList(_storageKey) ?? [];
    final byId = <String, SavedRoutine>{};

    for (final record in records) {
      final decoded = jsonDecode(record);

      if (decoded is! Map) {
        throw const FormatException('Invalid saved routine record');
      }

      final routine = SavedRoutine.fromJson(Map<String, dynamic>.from(decoded));

      // Older implementations may have stored duplicate snapshots.
      // Keep the most recently saved version for the same identifier.
      final previous = byId[routine.id];
      if (previous == null || !routine.savedAt.isBefore(previous.savedAt)) {
        byId[routine.id] = routine;
      }
    }

    final routines = byId.values.toList();
    routines.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return routines;
  }

  Future<void> _writeRoutines(List<SavedRoutine> routines) async {
    final records =
        routines.map((routine) => jsonEncode(routine.toJson())).toList();

    await _prefs.setStringList(_storageKey, records);
    _revision.value++;
  }

  /// Load saved snapshots from the current device / browser.
  Future<List<SavedRoutine>> getSavedRoutines() async {
    await _pendingWrite;
    return _readRoutines();
  }

  /// Save a generated routine, updating the existing snapshot if present.
  Future<SavedRoutine> saveRoutine({
    required String title,
    required String type,
    required List<dynamic> timetable,
    required Map<String, Map<dynamic, dynamic>> routineList,
    String? sourceUrl,
  }) {
    if (title.trim().isEmpty || timetable.isEmpty || routineList.isEmpty) {
      throw ArgumentError('Generate a routine before saving');
    }

    // Copy the timetable and day maps so later changes in the generator
    // cannot mutate an already queued saved snapshot.
    final headers = timetable.map((header) => header.toString()).toList();
    final dayMaps = <String, Map<int, String>>{};

    for (final dayEntry in routineList.entries) {
      final slots = <int, String>{};

      for (final slotEntry in dayEntry.value.entries) {
        final index = int.tryParse(slotEntry.key.toString());

        if (index == null || index <= 0 || index >= headers.length) {
          throw ArgumentError('Invalid routine time-slot index');
        }

        slots[index] = slotEntry.value.toString();
      }

      dayMaps[dayEntry.key] = slots;
    }

    final normalizedType = type.trim().toLowerCase();
    final normalizedTitle = title.trim();
    final normalizedUrl = sourceUrl?.trim();

    final routine = SavedRoutine(
      id: SavedRoutine.makeId(normalizedType, normalizedTitle, normalizedUrl),
      title: normalizedTitle,
      type: normalizedType,
      timetable: headers,
      routineList: dayMaps,
      savedAt: DateTime.now().toUtc(),
      sourceUrl: normalizedUrl,
    );

    return _withWriteLock(() async {
      final routines = await _readRoutines();

      routines.removeWhere((item) => item.id == routine.id);
      routines.insert(0, routine);

      await _writeRoutines(routines);
      return routine;
    });
  }

  /// Delete just the selected routine from local storage.
  Future<void> deleteRoutine(String id) {
    return _withWriteLock(() async {
      final routines = await _readRoutines();
      routines.removeWhere((routine) => routine.id == id);
      await _writeRoutines(routines);
    });
  }
}
