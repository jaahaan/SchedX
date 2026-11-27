import 'package:flutter/material.dart';
import 'package:schedx/pages/routine/faculty_routine_page.dart';
import 'package:schedx/pages/routine/student_routine_page.dart';

class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
  int _currentIndex = 0;
  final _pages = [FacultyRoutinePage(), StudentRoutinePage()];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Routine")),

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
