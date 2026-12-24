import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:schedx/utils/service.dart';

class CseFacultyInfo extends StatefulWidget {
  const CseFacultyInfo({super.key});

  @override
  State<CseFacultyInfo> createState() => _CseFacultyInfoState();
}

class _CseFacultyInfoState extends State<CseFacultyInfo> {
  List tableHeader = [];
  List facultyData = [];
  List gedFacultyData = [];
  late List<List<dynamic>> filteredTeachers;
  bool _isLoading = false;

  Future<void> _readInfoSheet() async {
    setState(() => _isLoading = true);
    facultyData = [];
    tableHeader = [];
    final sheetUrl = await getTeacherUrl();
    // final sheetUrl =
    //     "https://docs.google.com/spreadsheets/d/1fT7dgQYMCrY1wSUzNsQ0JEFtN9KOMImKHU1sI5j-oEE/edit?gid=1731439085#gid=1731439085";

    String sheetId = sheetUrl.split("/")[5];
    final metaUrl =
        "https://sheets.googleapis.com/v4/spreadsheets/$sheetId?key=$apiKey";

    // Get spreadsheet info (list of all sheets)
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

      if (sheetName == "Teacher Information") {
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
        var newFacultyData = [];
        if (facultyData.isEmpty) {
          newFacultyData = data['values'] ?? [];
        }

        for (var row in newFacultyData) {
          if (row.isEmpty) break;
          row.removeAt(0);
          facultyData.add(row);
        }
        tableHeader = facultyData[2];
        tableHeader.removeRange(0, 2);
        // print(tableHeader);
        facultyData.removeRange(0, 3);
        // print(facultyData);
        filteredTeachers = List.from(facultyData);
      }
    }

    setState(() => _isLoading = false);
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    if (facultyData.isEmpty) {
      _readInfoSheet();
    }
  }

  void searchTeacher(String query) {
    query = query.toLowerCase().trim();

    setState(() {
      filteredTeachers =
          facultyData
              .where((row) {
                return row.any(
                  (item) =>
                      item != null &&
                      item.toString().toLowerCase().contains(query),
                );
              })
              .cast<List<dynamic>>()
              .toList();
    });
  }

  String getValue(List row, int index) {
    if (row.length > index &&
        row[index] != null &&
        row[index].toString().isNotEmpty) {
      return row[index].toString();
    }
    return "-";
  }

  Widget teachersTable() {
    return Padding(
      padding: const EdgeInsets.all(15.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          border: TableBorder.all(color: Colors.grey),
          headingRowColor: WidgetStateProperty.all(Colors.blueGrey),
          headingTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          columnSpacing: 15,
          columns:
              tableHeader
                  .map(
                    (header) => DataColumn(label: Text(header, softWrap: true)),
                  )
                  .toList(),
          rows:
              filteredTeachers.map((row) {
                List<DataCell> cells = [];

                for (int i = 1; i <= tableHeader.length; i++) {
                  cells.add(DataCell(SelectableText(getValue(row, i + 1))));
                }

                return DataRow(cells: cells);
              }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: TextField(
                decoration: InputDecoration(
                  hintText: "Search faculty...",
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: searchTeacher,
              ),
            ),
            _isLoading
                ? Center(child: CircularProgressIndicator())
                : facultyData.isEmpty
                ? Center()
                : teachersTable(),
          ],
        ),
      ),
    );
  }
}
