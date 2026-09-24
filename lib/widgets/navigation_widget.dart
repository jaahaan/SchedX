import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:schedx/pages/day_off_page.dart';
import 'package:schedx/pages/faculty_info_page.dart';
import 'package:schedx/pages/faculty_routine_page.dart';
import 'package:schedx/pages/feedback_page.dart';
import 'package:schedx/pages/student_routine_page.dart';

class NavigationWidget extends StatefulWidget {
  const NavigationWidget({super.key});

  @override
  State<NavigationWidget> createState() => _NavigationWidgetState();
}

class _NavigationWidgetState extends State<NavigationWidget> {
  int _currentIndex = 0;
  final _pages = [RoutinePage(), StudentRoutinePage()];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        title: Text("SchedX"),
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              DrawerHeader(
                margin: EdgeInsets.all(0),
                padding: EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Colors.blueGrey),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(25),
                  child: Image.asset('assets/icon/icon.png', fit: BoxFit.cover),
                ),
              ),

              Expanded(
                child: ListView(
                  // padding: EdgeInsets.zero,
                  children: [
                    ListTile(
                      title: Text(
                        "Faculty Routine",
                        style: TextStyle(fontSize: 14),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        setState(() {
                          _currentIndex = 0;
                        });
                      },
                    ),
                    Divider(),
                    ListTile(
                      title: Text(
                        "Student Routine",
                        style: TextStyle(fontSize: 14),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        setState(() {
                          _currentIndex = 1;
                        });
                      },
                    ),
                    Divider(),

                    ListTile(
                      title: Text("Day Off", style: TextStyle(fontSize: 14)),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => DayOffPage()),
                        );
                      },
                    ),
                    Divider(),

                    ListTile(
                      title: Text(
                        "Faculty Info",
                        style: TextStyle(fontSize: 14),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => FacultyInfoPage(),
                          ),
                        );
                      },
                    ),

                    Divider(),
                    ListTile(
                      title: Text("Feedback", style: TextStyle(fontSize: 14)),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => FeedbackPage(),
                          ),
                        );
                      },
                    ),
                    const Divider(),
                  ],
                ),
              ),
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(
                  FirebaseAuth.instance.currentUser?.displayName ?? 'User',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  FirebaseAuth.instance.currentUser?.email ?? '',
                  style: const TextStyle(fontSize: 12),
                ),
              ),

              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Developed by NJN',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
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
