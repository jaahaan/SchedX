import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;
import 'package:schedx/utils/service.dart';
import 'package:schedx/widgets/input_field.dart';
import 'package:schedx/widgets/reuseable_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StudentRoutinePage extends StatefulWidget {
  const StudentRoutinePage({super.key});

  @override
  State<StudentRoutinePage> createState() => _StudentRoutinePageState();
}

class _StudentRoutinePageState extends State<StudentRoutinePage> {
  final _repaintKey = GlobalKey();
  final _formKey = GlobalKey<FormState>();
  final _linkController = TextEditingController();
  final _batchController = TextEditingController();
  final _sectionController = TextEditingController();

  List timetable = [];
  Map<String, Map<dynamic, dynamic>> routineList = {};
  bool _isLoading = false;
  bool _isDownloading = false;
  bool _isSaved = false;
  bool _isSaving = false;

  String batch = "";
  String section = "";

  bool _matchesCurrentRoutine(String item) {
    try {
      final data = jsonDecode(item);
      return data is Map &&
          data['title'] == "Routine $batch $section" &&
          data['type'] == 'student';
    } catch (_) {
      return false;
    }
  }

  Future<void> checkSavedRoutine() async {
    final prefs = SharedPreferencesAsync();
    final savedRoutines = await prefs.getStringList('saved_routines') ?? [];

    final isAlreadySaved = savedRoutines.any(_matchesCurrentRoutine);

    if (mounted) {
      setState(() {
        _isSaved = isAlreadySaved;
      });
    }
  }

  // Convert the time header to an absolute, sortable start/end key.
  // The same clock range has the same key on every weekday sheet.
  int? _getTimeSlotKey(String header) {
    final regex = RegExp(
      r'\b(\d{1,2})[:.](\d{2})\s*(AM|PM)?\s*[-–—−]\s*(\d{1,2})[:.](\d{2})\s*(AM|PM)?\b',
      caseSensitive: false,
    );

    final match = regex.firstMatch(header);
    if (match == null) return null;

    List<int> candidates(int hour, int minute, String? period) {
      if (hour > 23 || minute > 59) return [];

      if (period != null) {
        if (hour < 1 || hour > 12) return [];
        return [
          (hour % 12) * 60 + minute + (period.toUpperCase() == 'PM' ? 720 : 0),
        ];
      }

      if (hour == 0 || hour > 12) {
        return [hour * 60 + minute];
      }

      return [(hour % 12) * 60 + minute, (hour % 12) * 60 + minute + 720];
    }

    final starts = candidates(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      match.group(3),
    );
    final ends = candidates(
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      match.group(6),
    );

    int? bestKey;
    int bestScore = 999999;

    for (final start in starts) {
      for (final end in ends) {
        final duration = end - start;
        if (duration <= 0 || duration > 360) continue;

        // Prefer daytime university hours if AM/PM is omitted.
        final score = duration + (start >= 420 && end <= 1260 ? 0 : 1440);

        if (score < bestScore) {
          bestScore = score;
          bestKey = start * 1440 + end;
        }
      }
    }

    return bestKey;
  }

  // Normalize section labels without confusing A with AA, for example.
  Set<String> _sectionTokens(String value) {
    return value
        .trim()
        .toUpperCase()
        .split(RegExp(r'\s*[+,/&]\s*'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toSet();
  }

  bool sectionMatch(String sheetSection, String userSection) {
    final sheetSections = _sectionTokens(sheetSection);
    final userSections = _sectionTokens(userSection);

    if (sheetSections.isEmpty || userSections.isEmpty) return false;

    return sheetSections.contains('ALL') ||
        sheetSections.any(userSections.contains);
  }

  String _normalizeBatch(String value) {
    // Google Sheets normally returns formatted numbers, but also accept 62.0.
    final normalized = value.trim().toUpperCase();
    return normalized.replaceFirstMapped(
      RegExp(r'^(\d+)\.0+$'),
      (match) => match.group(1)!,
    );
  }

  // Parse the course, faculty, and complete room label, tolerating whitespace
  // around the course code (for example, CSE -4116 NJN NL).
  static final _coursePattern = RegExp(
    r'^([A-Za-z]+)\s*[-–—−]?\s*(\d+[A-Za-z]?)\s+(\S+)(?:\s+([\s\S]+))?$',
    caseSensitive: false,
  );

  String _formatClassCell(String value, RegExpMatch? courseMatch) {
    if (courseMatch == null) {
      // Preserve special entries such as TBA or project information.
      return value.trim().replaceAll(RegExp(r'[ \t]+'), ' ');
    }

    final course =
        "${courseMatch.group(1)!.toUpperCase()}-${courseMatch.group(2)!}";
    final faculty = courseMatch.group(3)!;
    final room = (courseMatch.group(4) ?? '').trim().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );

    return [course, faculty, if (room.isNotEmpty) room].join('\n');
  }

  Future<void> _readAllSheets() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      batch = _batchController.text.trim();
      section = _sectionController.text.trim().toUpperCase();
      routineList = {};
      timetable = [];
      _isSaved = false;
    });

    try {
      final url = _linkController.text.trim();
      final match = RegExp(r'/spreadsheets/d/([^/]+)').firstMatch(url);

      if (match == null) {
        throw Exception("Invalid Google Sheets link");
      }

      final sheetId = match.group(1)!;
      final selectedBatch = _normalizeBatch(batch);

      // Fetch the spreadsheet metadata to find each available weekday tab.
      final metaUrl = Uri.https(
        'sheets.googleapis.com',
        '/v4/spreadsheets/$sheetId',
        {'key': apiKey},
      );
      final metaResponse = await http.get(metaUrl);

      if (metaResponse.statusCode != 200) {
        throw Exception("Failed to get sheet list");
      }

      final metaData = json.decode(metaResponse.body);
      final sheets = metaData['sheets'] as List;

      final slotLabels = <int, String>{};
      final breakSlots = <int>{};
      final teachingSlots = <int>{};
      final dayClasses = <String, Map<int, Set<String>>>{};
      bool foundSelection = false;

      for (final sheet in sheets) {
        final String sheetName = sheet['properties']['title'];

        // Do not process teacher information, student days off, etc.
        if (!validDays.contains(sheetName)) continue;

        final classes = <int, Set<String>>{};
        dayClasses[sheetName] = classes;

        final dataUrl = Uri.https(
          'sheets.googleapis.com',
          '/v4/spreadsheets/$sheetId/values/$sheetName',
          {'key': apiKey},
        );
        final dataResponse = await http.get(dataUrl);

        if (dataResponse.statusCode != 200) {
          throw Exception("Failed to read $sheetName");
        }

        final data = json.decode(dataResponse.body);
        final List rows = data['values'] ?? [];

        if (rows.length < 2) continue;

        // Match each sheet's columns to that sheet's own time headers.
        final headers = rows[1] as List;
        final columnSlotMap = <int, int>{};

        for (int j = 3; j < headers.length; j++) {
          final header = (headers[j] ?? '').toString().trim();
          final slotKey = _getTimeSlotKey(header);
          if (slotKey == null) continue;

          columnSlotMap[j] = slotKey;
          slotLabels.putIfAbsent(
            slotKey,
            () => header.replaceAll(RegExp(r'\s*[-–—−]\s*'), '-\n'),
          );
        }

        String activeBatch = '';
        String activeSection = '';

        // Do not stop at the first matching row. A regular section may
        // also appear in a separate combined-section row (e.g. F+G).
        for (int i = 2; i < rows.length; i++) {
          final row = rows[i] as List;
          if (row.length < 3) continue;

          final rawBatch = (row[1] ?? '').toString().trim();
          final rawSection = (row[2] ?? '').toString().trim();

          // Footer labels are not student batch or section entries.
          final footer = rawBatch.toUpperCase();
          if (footer == 'BUS TIME' ||
              footer == 'STUDENT NO.' ||
              footer == 'STUDENT NO') {
            activeBatch = '';
            activeSection = '';
            continue;
          }

          // Support blank batch cells in vertically merged batch groups.
          if (rawBatch.isNotEmpty) {
            activeBatch = _normalizeBatch(rawBatch);
            activeSection = '';
          }

          if (rawSection.isNotEmpty) {
            activeSection = rawSection;
          }

          final isContinuation = rawBatch.isEmpty && rawSection.isEmpty;
          final isSelected =
              activeBatch == selectedBatch &&
              sectionMatch(activeSection, section);

          if (isSelected && !isContinuation) {
            foundSelection = true;
          }

          for (final entry in columnSlotMap.entries) {
            final column = entry.key;
            final slotKey = entry.value;
            if (column >= row.length) continue;

            final cell = (row[column] ?? '').toString().trim();
            if (cell.isEmpty) continue;

            // Some sheets spell BREAK vertically using single letters
            // in merged cells. Do not treat those letters as classes.
            final marker = cell.toUpperCase().replaceAll(RegExp(r'\s+'), '');
            final duration = slotKey % 1440 - slotKey ~/ 1440;
            final isBreak =
                marker == 'BREAK' ||
                (duration <= 30 && RegExp(r'^[BREAK]$').hasMatch(marker));
            if (isBreak) {
              breakSlots.add(slotKey);
              continue;
            }

            final courseMatch = _coursePattern.firstMatch(cell);
            if (courseMatch != null) {
              teachingSlots.add(slotKey);
            }

            if (!isSelected) continue;

            // A continuation row may contain the second part of a merged
            // section. Only take actual course entries from unlabeled rows.
            if (isContinuation && courseMatch == null) continue;

            teachingSlots.add(slotKey);
            final formatted = _formatClassCell(cell, courseMatch);

            classes.putIfAbsent(slotKey, () => <String>{}).add(formatted);
          }
        }
      }

      // Keep shared time columns, but omit a redundant long Friday break
      // when a shorter teaching slot from another day lies inside it.
      // A time slot occupied by a real class is never removed.
      final sortedSlots =
          slotLabels.keys.where((slot) {
              if (!breakSlots.contains(slot) || teachingSlots.contains(slot)) {
                return true;
              }

              final start = slot ~/ 1440;
              final end = slot % 1440;

              return !teachingSlots.any((other) {
                if (other == slot) return false;
                return other ~/ 1440 >= start && other % 1440 <= end;
              });
            }).toList()
            ..sort();

      if (sortedSlots.isEmpty) {
        throw Exception("No valid time slots found");
      }

      if (!foundSelection) {
        throw Exception("No matching batch and section found");
      }

      if (!mounted) return;

      timetable = ["Days", ...sortedSlots.map((slot) => slotLabels[slot]!)];

      // Set column indexes after all sheets have been read and sorted.
      for (final day in validDays) {
        final classes = dayClasses[day];
        if (classes == null) continue;

        final mappedClasses = <int, String>{};

        for (int i = 0; i < sortedSlots.length; i++) {
          final entries = classes[sortedSlots[i]];
          if (entries != null && entries.isNotEmpty) {
            mappedClasses[i + 1] = entries.join('\n\n');
          }
        }

        routineList[day] = mappedClasses;
      }

      // Match the generated batch/section against locally saved routines.
      await checkSavedRoutine();
    } catch (e) {
      if (mounted) {
        mySnackBar(context, e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget routineTable() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          children: [
            Container(
              width: 695,
              padding: const EdgeInsets.symmetric(vertical: 10),
              color: Colors.blueGrey,
              child: Center(
                child: Text(
                  "Routine $batch $section",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            DataTable(
              border: TableBorder.all(color: Colors.grey),
              headingRowColor: WidgetStateProperty.all(Colors.blueGrey),
              headingTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              dataRowMinHeight: 90,
              dataRowMaxHeight: double.infinity,
              columnSpacing: 20,
              columns:
                  timetable
                      .map(
                        (header) =>
                            DataColumn(label: Text(header, softWrap: true)),
                      )
                      .toList(),
              rows:
                  routineList.entries.map((entry) {
                    final day = entry.key;
                    final slotMap = entry.value;
                    List<DataCell> cells = [];

                    // Day column
                    cells.add(
                      DataCell(
                        Text(
                          day,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blueGrey,
                          ),
                        ),
                      ),
                    );

                    for (int slot = 1; slot < timetable.length; slot++) {
                      final text = slotMap[slot] ?? "--";

                      cells.add(
                        DataCell(
                          Center(
                            child: Text(
                              text,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.black),
                            ),
                          ),
                        ),
                      );
                    }

                    return DataRow(cells: cells);
                  }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(5.0),
              child: Column(
                children: [
                  // Inputs
                  SizedBox(
                    width: double.infinity,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(15.0),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Generate Student Routine",
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 20),
                              InputField(
                                controller: _batchController,
                                keyboardType: TextInputType.number,
                                hint: "Enter your Batch",
                                label: "Batch",
                                validator: (value) {
                                  if (value.isEmpty) {
                                    return "Field is Empty!!";
                                  }
                                },
                                icon: Icons.numbers,
                              ),
                              const SizedBox(height: 20),
                              InputField(
                                controller: _sectionController,
                                keyboardType: TextInputType.text,
                                hint: "Enter your Section",
                                label: "Section",
                                validator: (value) {
                                  if (value.isEmpty) {
                                    return "Field is Empty!!";
                                  }
                                },
                                icon: Icons.abc,
                              ),
                              const SizedBox(height: 20),
                              InputField(
                                controller: _linkController,
                                keyboardType: TextInputType.url,
                                hint: "Enter a Link",
                                label: "Link",
                                validator: (value) {
                                  if (value.isEmpty) {
                                    return "Field is Empty!!";
                                  }
                                },
                                icon: Icons.link,
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: () {
                                  if (_formKey.currentState!.validate()) {
                                    FocusManager.instance.primaryFocus
                                        ?.unfocus();
                                    _readAllSheets();
                                  }
                                },
                                style: buttonStyle,
                                child: Text("Generate Routine"),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 5),

                  // Routine
                  _isLoading
                      ? Center(child: CircularProgressIndicator())
                      : routineList.isEmpty
                      ? Center()
                      : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: RepaintBoundary(
                          key: _repaintKey,
                          child: routineTable(),
                        ),
                      ),

                  // Download Buttons
                  routineList.isEmpty
                      ? Center()
                      : Padding(
                        padding: const EdgeInsets.all(5.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.save_alt_rounded),
                              style: IconButton.styleFrom(
                                foregroundColor: Colors.blueGrey,
                                backgroundColor: const Color.fromARGB(
                                  255,
                                  218,
                                  218,
                                  235,
                                ),
                              ),

                              onPressed: () async {
                                await saveImageToGallery();
                              },
                            ),
                            const SizedBox(width: 10),
                            IconButton(
                              icon: const Icon(Icons.picture_as_pdf_outlined),
                              style: IconButton.styleFrom(
                                foregroundColor: Colors.blueGrey,
                                backgroundColor: const Color.fromARGB(
                                  255,
                                  218,
                                  218,
                                  235,
                                ),
                              ),
                              onPressed: () async {
                                await savePdf();
                              },
                            ),
                            const SizedBox(width: 10),
                            IconButton(
                              onPressed:
                                  _isLoading || _isSaving
                                      ? null
                                      : toggleSaveRoutine,
                              icon: Icon(
                                _isSaved
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                              ),

                              style: IconButton.styleFrom(
                                backgroundColor:
                                    _isSaved
                                        ? Colors.blueGrey
                                        : const Color.fromARGB(
                                          255,
                                          218,
                                          218,
                                          235,
                                        ),
                                foregroundColor:
                                    _isSaved ? Colors.white : Colors.blueGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
        if (_isDownloading) ...[
          ModalBarrier(
            dismissible: false,
            color: Colors.black.withOpacity(0.3),
          ),
          Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }

  final MethodChannel _channel = MethodChannel('gallery_saver');

  Future<void> saveImageToGallery() async {
    setState(() => _isDownloading = true);
    try {
      final bytes = await captureWidget(_repaintKey);
      await _channel.invokeMethod('saveImage', {
        "bytes": bytes,
        "initials": batch + section,
      });

      if (mounted) {
        successAlertdialog(context, "Image Downloaded");
      }
    } catch (e) {
      if (mounted) {
        mySnackBar(context, "Error: $e");
      }
    } finally {
      setState(() => _isDownloading = false);
    }
  }

  Future<void> savePdf() async {
    setState(() => _isDownloading = true);

    final imageBytes = await captureWidget(_repaintKey);
    final pdf = pw.Document();
    final pdfImage = pw.MemoryImage(imageBytes);
    pdf.addPage(
      pw.Page(build: (context) => pw.Center(child: pw.Image(pdfImage))),
    );

    final path = await getSavePath();
    if (path == null) {
      mySnackBar(context, "Permission denied");
      return;
    }
    final file = File(
      "$path/routine_$batch$section${DateTime.now().microsecondsSinceEpoch}.pdf",
    );
    await file.writeAsBytes(await pdf.save());
    setState(() => _isDownloading = false);
    successAlertdialog(context, "PDF Downloaded");
  }

  Future<void> toggleSaveRoutine() async {
    if (_isSaving || routineList.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      final prefs = SharedPreferencesAsync();
      final savedRoutines = await prefs.getStringList('saved_routines') ?? [];

      if (_isSaved) {
        // Remove this batch/section routine from local storage.
        savedRoutines.removeWhere(_matchesCurrentRoutine);

        await prefs.setStringList('saved_routines', savedRoutines);

        if (mounted) {
          setState(() => _isSaved = false);
          dangerAlertdialog(context, "Routine Unsaved!!");
        }
      } else {
        // Avoid creating a duplicate if it was already saved elsewhere.
        final alreadyExists = savedRoutines.any(_matchesCurrentRoutine);

        if (alreadyExists) {
          if (mounted) {
            setState(() => _isSaved = true);
            mySnackBar(context, "Routine already saved");
          }
          return;
        }

        final data = {
          "title": "Routine $batch $section",
          "type": "student",
          "timetable": timetable,
          "routineList": routineList.map(
            (day, slots) => MapEntry(
              day,
              slots.map((key, value) => MapEntry(key.toString(), value)),
            ),
          ),
          "savedAt": DateTime.now().toIso8601String(),
        };

        savedRoutines.add(jsonEncode(data));

        await prefs.setStringList('saved_routines', savedRoutines);

        if (mounted) {
          setState(() => _isSaved = true);
          successAlertdialog(context, "Routine saved!!");
        }
      }
    } catch (e) {
      if (mounted) {
        mySnackBar(context, "Unable to update saved routine: $e");
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _linkController.dispose();
    _batchController.dispose();
    _sectionController.dispose();
    super.dispose();
  }
}
