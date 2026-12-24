import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:schedx/utils/service.dart';

class StudentDayOff extends StatefulWidget {
  const StudentDayOff({super.key});

  @override
  State<StudentDayOff> createState() => _StudentDayOffState();
}

class _StudentDayOffState extends State<StudentDayOff> {
  List<Map<String, dynamic>> studentOffDays = [];
  bool _isLoading = false;

  Future<void> _readInfoSheet() async {
    setState(() => _isLoading = true);
    List facultyData = [];
    final sheetUrl = await getSheetUrl();

    String sheetId = sheetUrl.split("/")[5];
    final metaUrl =
        "https://sheets.googleapis.com/v4/spreadsheets/$sheetId?key=$apiKey";

    // 1. Get spreadsheet info (list of all sheets)
    final metaResponse = await http.get(Uri.parse(metaUrl));

    if (metaResponse.statusCode != 200) {
      print("Failed to get sheet list");
      return;
    }

    final metaData = json.decode(metaResponse.body);
    final sheets = metaData['sheets'];

    // 2. Loop through each sheet
    for (var sheet in sheets) {
      String sheetName = sheet['properties']['title'];

      if (sheetName == "Student Day Off") {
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
        if (facultyData.isEmpty) {
          facultyData = data['values'] ?? [];
        }
        // print(facultyData);
        for (var row in facultyData) {
          // Skip invalid rows
          if (row.length < 9) continue;

          String batch = row[1].toString();
          String section = row[2].toString();
          List<String> offDays = [];

          for (int i = 0; i < 7; i++) {
            if (row[i + 2].toString() == "TRUE") {
              offDays.add(validDays[i]);
            }
          }

          studentOffDays.add({
            "batch": batch,
            "section": section,
            "offDays": offDays.join(", "),
          });

          Map<String, String> studentOffDayMap = {};

          for (var row in facultyData) {
            if (row.length < 9) continue;

            List<String> offDays = [];

            for (int i = 0; i < 7; i++) {
              if (row[i + 2].toString() == "TRUE") {
                offDays.add(validDays[i]);
              }
            }

            studentOffDayMap[row[1].toString()] = offDays.join(", ");
          }
        }
      }
    }
    studentOffDays.removeAt(0);
    // print(studentOffDays);
    setState(() => _isLoading = false);
  }

  @override
  void initState() {
    // TODO: implement initState
    _readInfoSheet();
    super.initState();
  }

  Widget studentsTable() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        border: TableBorder.all(color: Colors.grey),
        headingRowColor: WidgetStateProperty.all(Colors.blueGrey),
        headingTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
        columnSpacing: 15,
        columns: const [
          DataColumn(
            label: Text(
              "Batch",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
          DataColumn(
            label: Text(
              "Section",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
          DataColumn(label: Text("Off Days")),
        ],
        rows:
            studentOffDays.map<DataRow>((student) {
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      student['batch'].toString(),
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataCell(
                    Center(
                      child: Text(
                        student['section'].toString(),
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      student['offDays'].toString(),
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              );
            }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child:
                _isLoading
                    ? CircularProgressIndicator()
                    : studentOffDays.isEmpty
                    ? Text("No data found!!")
                    : studentsTable(),
          ),
        ),
      ),
    );
  }
}
