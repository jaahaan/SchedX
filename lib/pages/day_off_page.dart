import 'package:flutter/material.dart';
import 'package:schedx/pages/faculty_day_off.dart';
import 'package:schedx/pages/student_day_off.dart';

class DayOffPage extends StatefulWidget {
  const DayOffPage({super.key});

  @override
  State<DayOffPage> createState() => _DayOffPageState();
}

class _DayOffPageState extends State<DayOffPage> {
  int _currentIndex = 0;
  final _pages = [FacultyDayOff(), StudentDayOff()];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        title: Text("Day Off"),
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
          BottomNavigationBarItem(label: "Faculty", icon: Icon(Icons.person)),
          BottomNavigationBarItem(label: "Student", icon: Icon(Icons.people)),
        ],
      ),
    );
  }
}
