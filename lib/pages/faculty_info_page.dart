import 'package:flutter/material.dart';
import 'package:schedx/pages/cse_faculty_info.dart';
import 'package:schedx/pages/ged_faculty_info.dart';

class FacultyInfoPage extends StatefulWidget {
  const FacultyInfoPage({super.key});

  @override
  State<FacultyInfoPage> createState() => _FacultyInfoPageState();
}

class _FacultyInfoPageState extends State<FacultyInfoPage> {
  int _currentIndex = 0;
  final _pages = [CseFacultyInfo(), GedFacultyInfo()];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        title: Text("Faculty Information"),
      ),

      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (value) {
          setState(() {
            _currentIndex = value;
          });
        },
        items: [
          BottomNavigationBarItem(label: "CSE", icon: Icon(Icons.people)),
          BottomNavigationBarItem(label: "GED/Guest", icon: Icon(Icons.people)),
        ],
      ),
    );
  }
}
