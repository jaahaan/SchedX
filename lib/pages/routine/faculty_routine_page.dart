import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;
import 'package:schedx/utils/saved_routine_service.dart';
import 'package:schedx/utils/service.dart';
import 'package:schedx/widgets/input_field.dart';
import 'package:schedx/widgets/reuseable_widget.dart';

class FacultyRoutinePage extends StatefulWidget {
  const FacultyRoutinePage({super.key});

  @override
  State<FacultyRoutinePage> createState() => _FacultyRoutinePageState();
}

class _FacultyRoutinePageState extends State<FacultyRoutinePage> {
  final _repaintKey = GlobalKey();
  final _formKey = GlobalKey<FormState>();
  final _linkController = TextEditingController();
  final _initialController = TextEditingController();
  bool _isSaved = false;
  bool _isSaving = false;
  String _routineSourceUrl = '';

  final _savedRoutineService = SavedRoutineService.instance;

  List timetable = [];
  Map<String, Map<dynamic, dynamic>> routineList = {};
  bool _isLoading = false;
  bool _isDownloading = false;

  String initial = "";

  @override
  void initState() {
    super.initState();
    _savedRoutineService.changes.addListener(_onSavedRoutinesChanged);
  }

  @override
  void dispose() {
    _savedRoutineService.changes.removeListener(_onSavedRoutinesChanged);
    _linkController.dispose();
    _initialController.dispose();
    super.dispose();
  }

  void _onSavedRoutinesChanged() {
    if (!mounted || _isLoading || _isSaving || routineList.isEmpty) return;
    checkSavedRoutine().catchError((Object error) {
      if (mounted) {
        mySnackBar(context, "Could not check saved routine: $error");
      }
    });
  }

  // Match the generated faculty routine and its spreadsheet. Earlier
  // snapshots did not record a spreadsheet URL, so keep recognizing them.
  bool _matchesSavedRoutine(
    SavedRoutine routine,
    String title,
    String sourceUrl,
  ) {
    final storedUrl = routine.sourceUrl?.trim() ?? '';
    return routine.type.toLowerCase() == 'faculty' &&
        routine.title.trim().toUpperCase() == title.toUpperCase() &&
        (storedUrl.isEmpty || storedUrl == sourceUrl);
  }

  Future<void> checkSavedRoutine() async {
    final title = "$initial's Routine";
    final sourceUrl = _routineSourceUrl;

    final savedRoutines = await _savedRoutineService.getSavedRoutines();
    final isAlreadySaved = savedRoutines.any(
      (routine) => _matchesSavedRoutine(routine, title, sourceUrl),
    );

    if (!mounted ||
        title != "$initial's Routine" ||
        sourceUrl != _routineSourceUrl) {
      return;
    }

    setState(() => _isSaved = isAlreadySaved);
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

  Future<void> _readAllSheets() async {
    if (_isLoading || _isSaving) return;

    setState(() {
      _isLoading = true;
      _isSaved = false;
      _routineSourceUrl = _linkController.text.trim();
      initial = _initialController.text.trim().toUpperCase();
      routineList = {};
      timetable = [];
    });

    try {
      final url = _routineSourceUrl;

      final match = RegExp(r'/spreadsheets/d/([^/]+)').firstMatch(url);

      if (match == null) {
        throw Exception("Invalid Google Sheets link");
      }

      final sheetId = match.group(1)!;

      // Get spreadsheet metadata.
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

      // Collect all distinct time ranges and all faculty classes per day.
      final slotLabels = <int, String>{};
      final breakSlots = <int>{};
      final teachingSlots = <int>{};
      final dayClasses = <String, Map<int, Set<String>>>{};

      for (final sheet in sheets) {
        final String sheetName = sheet['properties']['title'];

        // Ignore non-routine sheets, such as "Teacher Day Off".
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

        // Row 2 contains the time headers; columns D onward contain slots.
        final headers = rows[1] as List;
        final columnSlotMap = <int, int>{};

        for (int j = 3; j < headers.length; j++) {
          final header = headers[j].toString().trim();
          final slotKey = _getTimeSlotKey(header);

          if (slotKey == null) continue;

          columnSlotMap[j] = slotKey;

          slotLabels.putIfAbsent(
            slotKey,
            () => header.replaceAll(RegExp(r'\s*[-–—−]\s*'), '-\n'),
          );
        }

        // Match classes using the header belonging to their own sheet.
        for (int i = 2; i < rows.length; i++) {
          final row = rows[i] as List;

          if (row.length < 3) continue;

          for (final entry in columnSlotMap.entries) {
            final column = entry.key;
            final slotKey = entry.value;

            if (column >= row.length) continue;

            final cell = row[column].toString().trim();
            if (cell.isEmpty) continue;

            if (cell.toUpperCase().replaceAll(RegExp(r'\s+'), '') == 'BREAK') {
              breakSlots.add(slotKey);
              continue;
            }

            // Accept CSE-4116, CSE -4116, CSE- 4116, CSE - 4116,
            // and course codes without a hyphen. Preserve the full room name.
            final courseMatch = RegExp(
              r'^([A-Za-z]+)\s*[-–—−]?\s*(\d+[A-Za-z]?)\s+(\S+)(?:\s+([\s\S]+))?$',
              caseSensitive: false,
            ).firstMatch(cell);

            if (courseMatch == null) continue;

            teachingSlots.add(slotKey);

            final batch = row[1].toString().trim();
            final section = row[2].toString().trim();

            final courseCode =
                "${courseMatch.group(1)!.toUpperCase()}-${courseMatch.group(2)!}";
            final faculty = courseMatch.group(3)!;
            final room = (courseMatch.group(4) ?? '').trim();

            // Exact faculty matching, including comma/slash-separated initials.
            final facultyInitials = faculty.toUpperCase().split(
              RegExp(r'[,/&+]+'),
            );
            if (!facultyInitials.contains(initial)) continue;

            final text = "$batch $section\n$courseCode\n$faculty\n$room";

            classes.putIfAbsent(slotKey, () => <String>{}).add(text);
          }
        }
      }

      // Keep the shared break column, but do not add a separate longer
      // Friday-only break if it contains another day's actual teaching slot.
      // Never remove a slot that contains a real class on any day.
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

      if (!mounted) return;

      timetable = ["Days", ...sortedSlots.map((slot) => slotLabels[slot]!)];

      // Translate time keys into the DataTable's final column indexes.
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
                  "$initial's Routine",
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
              dataRowHeight: 90,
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
                                "Generate Faculty Routine",
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 20),
                              InputField(
                                controller: _initialController,
                                keyboardType: TextInputType.text,
                                hint: "Enter your initial",
                                label: "Faculty Initial",
                                validator: (value) {
                                  if (value.isEmpty) {
                                    return "Field is Empty!!";
                                  }
                                },
                                icon: Icons.person,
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
                                  228,
                                  228,
                                  238,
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
                                  228,
                                  228,
                                  238,
                                ),
                              ),
                              onPressed: () async {
                                await savePdf();
                              },
                            ),
                            const SizedBox(width: 10),
                            IconButton(
                              onPressed:
                                  _isLoading || _isSaving ? null : saveRoutine,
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
                                          228,
                                          228,
                                          238,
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
        "initials": initial,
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
      "$path/routine_${initial}_${DateTime.now().microsecondsSinceEpoch}.pdf",
    );
    await file.writeAsBytes(await pdf.save());
    setState(() => _isDownloading = false);
    successAlertdialog(context, "PDF Downloaded");
  }

  // Tapping the same button again removes the locally saved snapshot.
  Future<void> saveRoutine() async {
    if (_isLoading || _isSaving || routineList.isEmpty) return;

    setState(() => _isSaving = true);

    final title = "$initial's Routine";
    final sourceUrl = _routineSourceUrl;

    try {
      // Read current storage rather than relying on a possibly stale icon.
      final savedRoutines = await _savedRoutineService.getSavedRoutines();

      final existing =
          savedRoutines
              .where(
                (routine) => _matchesSavedRoutine(routine, title, sourceUrl),
              )
              .toList();

      final bool nowSaved;

      if (existing.isNotEmpty) {
        // Remove the matching snapshot(s), including legacy duplicates.
        for (final routine in existing) {
          await _savedRoutineService.deleteRoutine(routine.id);
        }
        nowSaved = false;
      } else {
        await _savedRoutineService.saveRoutine(
          title: title,
          type: 'faculty',
          timetable: timetable,
          routineList: routineList,
          sourceUrl: sourceUrl,
        );
        nowSaved = true;
      }

      if (!mounted) return;

      setState(() => _isSaved = nowSaved);
      if (nowSaved) {
        successAlertdialog(context, "Routine saved!!");
      } else {
        dangerAlertdialog(context, "Routine unsaved!!");
      }
    } catch (error) {
      if (!mounted) return;

      mySnackBar(context, "Could not update saved routine: $error");

      // Recheck storage if one of the operations failed.
      try {
        await checkSavedRoutine();
      } catch (_) {
        // Keep the last known button state if local storage is unavailable.
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}
