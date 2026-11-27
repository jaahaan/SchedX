import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;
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

  List timetable = [];
  Map<String, Map<dynamic, dynamic>> routineList = {};
  bool _isLoading = false;
  bool _isDownloading = false;

  String initial = "";
  Future<void> _readAllSheets() async {
    setState(() => _isLoading = true);

    initial = "";
    routineList = {};
    timetable = [];
    final url = _linkController.text.trim();
    initial = _initialController.text.trim();
    // final url =
    //     "https://docs.google.com/spreadsheets/d/1dFoeP5-5xms_hS6aLFaw-6nEQclCrGv5e_W0jpH4CaI/edit?usp=drivesdk";
    // https://docs.google.com/spreadsheets/d/1r8qX4NBU3cW2lK_MCBx3fwDzOuRpyuba/edit?gid=1902904361#gid=1902904361
    // initial = "NJN";
    String sheetId = url.split("/")[5];

    // 1. Get spreadsheet info (list of all sheets)
    final metaUrl =
        "https://sheets.googleapis.com/v4/spreadsheets/$sheetId?key=$apiKey";
    final metaResponse = await http.get(Uri.parse(metaUrl));

    if (metaResponse.statusCode != 200) {
      mySnackBar(context, "Failed to get sheet list");
      // print("Failed to get sheet list");
      return;
    }

    final metaData = json.decode(metaResponse.body);
    final sheets = metaData['sheets'];

    // 2. Loop through each sheet
    try {
      for (var sheet in sheets) {
        String sheetName = sheet['properties']['title'];

        if (validDays.contains(sheetName)) {
          // print("Sheet: $sheetName");

          // 3. Read values from this sheet
          final dataUrl =
              "https://sheets.googleapis.com/v4/spreadsheets/$sheetId/values/$sheetName?key=$apiKey";

          final dataResponse = await http.get(Uri.parse(dataUrl));

          if (dataResponse.statusCode != 200) {
            print("Failed to read $sheetName");
            continue;
          }

          final data = json.decode(dataResponse.body);
          // print(data);
          List rows = data['values'] ?? [];
          if (timetable.isEmpty) {
            timetable = ["Days", ...rows[1].sublist(3, rows[1].length - 1)];
          }
          print(timetable.length);

          Map a = {};

          for (int i = 0; i < rows.length; i++) {
            // print("inside loop");
            final row = rows[i] as List<dynamic>;
            // print(row);

            for (int j = 0; j < row.length; j++) {
              if (row[j].toString().contains(initial)) {
                final value =
                    row[j]
                        .toString()
                        .split(' ')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();
                // print(value);
                final first = rows[i][1];
                final second = rows[i][2];
                final isEmpty =
                    first.toString().isEmpty && second.toString().isEmpty;

                final text =
                    isEmpty
                        ? initial
                        : "$first $second\n${value[0]}\n${value[1]}\n${value[2]}";

                final key =
                    (sheetName == validDays[5] && j > 5) ? j - 1 : j - 2;

                a[key] = text;
              }
            }
          }

          routineList[sheetName] = a;

          // print(routineList);
        }
      }
      timetable = timetable.map((e) => e.replaceAll('-', '-\n')).toList();
    } catch (e) {
      setState(() => _isLoading = false);
      mySnackBar(context, e.toString());
    } finally {
      setState(() => _isLoading = false);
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
                            ElevatedButton.icon(
                              icon: const Icon(Icons.save_alt_outlined),
                              label: const Text(
                                "Image",
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueGrey,
                                foregroundColor: Colors.white,
                                minimumSize: Size(120, 40),
                              ),

                              onPressed: () async {
                                await saveImageToGallery();
                              },
                            ),
                            const SizedBox(width: 20),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.picture_as_pdf_outlined),
                              label: const Text(
                                "PDF",
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                foregroundColor: Colors.blueGrey,
                                minimumSize: Size(120, 40),
                              ),
                              onPressed: () async {
                                await savePdf();
                              },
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
        myAlertdialog(context, "Image Downloaded");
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
    myAlertdialog(context, "PDF Downloaded");
  }
}
