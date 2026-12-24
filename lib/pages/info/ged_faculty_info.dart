import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:schedx/utils/service.dart';

class GedFacultyInfo extends StatefulWidget {
  const GedFacultyInfo({super.key});

  @override
  State<GedFacultyInfo> createState() => _GedFacultyInfoState();
}

class _GedFacultyInfoState extends State<GedFacultyInfo> {
  List tableHeader = [];
  List<List<dynamic>> gedFacultyData = [];
  late List<List<dynamic>> filteredTeachers;
  bool _isLoading = false;
  bool isNonDepartment = false;

  Future<void> _readInfoSheet() async {
    setState(() => _isLoading = true);

    gedFacultyData.clear();
    tableHeader.clear();

    try {
      final sheetUrl = await getTeacherUrl();
      // final sheetUrl =
      //     "https://docs.google.com/spreadsheets/d/1fT7dgQYMCrY1wSUzNsQ0JEFtN9KOMImKHU1sI5j-oEE/edit?gid=1731439085#gid=1731439085";
      final sheetId = sheetUrl.split('/')[5];

      final url =
          'https://sheets.googleapis.com/v4/spreadsheets/'
          '$sheetId/values/Teacher%20Information?key=$apiKey';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode != 200) return;

      final values = (jsonDecode(response.body)['values'] as List?) ?? [];

      bool isNonDepartment = false;

      for (final row in values.cast<List<dynamic>>()) {
        if (row.isEmpty) {
          isNonDepartment = true;
          continue;
        }

        if (isNonDepartment) {
          gedFacultyData.add(row.sublist(0));
        }
      }

      tableHeader = List.from(gedFacultyData[1].sublist(2));

      gedFacultyData = gedFacultyData.sublist(2);

      filteredTeachers = List.from(gedFacultyData);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    if (gedFacultyData.isEmpty) {
      _readInfoSheet();
    }
  }

  void searchTeacher(String query) {
    final q = query.toLowerCase().trim();

    setState(() {
      filteredTeachers =
          gedFacultyData.where((row) {
            return row.any((item) => item.toString().toLowerCase().contains(q));
          }).toList();
    });
  }

  String getValue(List row, int index) =>
      index < row.length && row[index].toString().isNotEmpty
          ? row[index].toString()
          : "-";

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
                return DataRow(
                  cells: List.generate(
                    tableHeader.length,
                    (i) => DataCell(SelectableText(getValue(row, i + 2))),
                  ),
                );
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
                : gedFacultyData.isEmpty
                ? Center()
                : teachersTable(),
          ],
        ),
      ),
    );
  }
}
