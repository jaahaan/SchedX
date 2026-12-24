import 'package:flutter/material.dart';
import 'package:schedx/pages/dayoff/day_off_page.dart';
import 'package:schedx/pages/feedback_page.dart';
import 'package:schedx/pages/info/faculty_info_page.dart';
import 'package:schedx/pages/routine/routine_page.dart';
import 'package:schedx/pages/saved_routine_page.dart';

class NavigationWidget extends StatefulWidget {
  const NavigationWidget({super.key});

  @override
  State<NavigationWidget> createState() => _NavigationWidgetState();
}

class _NavigationWidgetState extends State<NavigationWidget> {
  // final _pages = [RoutinePage(), StudentRoutinePage()];
  @override
  Widget build(BuildContext context) {
    return Drawer(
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
                      "Generate Routine",
                      style: TextStyle(fontSize: 14),
                    ),
                    leading: Icon(Icons.calendar_month_outlined),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => RoutinePage()),
                      );
                    },
                  ),
                  Divider(),

                  ListTile(
                    title: Text("Faculty Info", style: TextStyle(fontSize: 14)),
                    leading: Icon(Icons.badge_outlined),
                    trailing: const Icon(Icons.chevron_right),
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
                    title: Text("Day Off", style: TextStyle(fontSize: 14)),
                    leading: Icon(Icons.event_available_outlined),
                    trailing: const Icon(Icons.chevron_right),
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
                      "Saved Routines",
                      style: TextStyle(fontSize: 14),
                    ),
                    leading: Icon(Icons.book),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SavedRoutinePage(),
                        ),
                      );
                    },
                  ),
                  Divider(),

                  ListTile(
                    title: Text("Feedback", style: TextStyle(fontSize: 14)),
                    leading: Icon(Icons.rate_review_outlined),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => FeedbackPage()),
                      );
                    },
                  ),
                  const Divider(),
                ],
              ),
            ),
            // ListTile(
            //   leading: const CircleAvatar(child: Icon(Icons.person)),
            //   title: Text(
            //     'User',
            //     // FirebaseAuth.instance.currentUser?.displayName ?? 'User',
            //     style: const TextStyle(
            //       fontSize: 16,
            //       fontWeight: FontWeight.w500,
            //     ),
            //   ),
            //   // subtitle: Text(
            //   //   FirebaseAuth.instance.currentUser?.email ?? '',
            //   //   style: const TextStyle(fontSize: 12),
            //   // ),
            // ),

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
    );
  }
}
