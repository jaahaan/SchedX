import 'package:flutter/material.dart';
import 'package:schedx/pages/dayoff/day_off_page.dart';
import 'package:schedx/pages/info/faculty_info_page.dart';
import 'package:schedx/pages/routine/routine_page.dart';
import 'package:schedx/pages/saved_routine_page.dart';
import 'package:schedx/widgets/menu_card.dart';
import 'package:schedx/widgets/navigation_widget.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("SchedX")),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --------------------------------------------------
                    // HEADER
                    // --------------------------------------------------
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Hi, User 👋',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // --------------------------------------------------
                    // MENU GRID
                    // --------------------------------------------------
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.45,
                      children: [
                        menuCard(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RoutinePage(),
                              ),
                            );
                          },
                          context: context,
                          title: 'Generate Routine',
                          icon: Icons.calendar_month_outlined,
                        ),

                        menuCard(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => FacultyInfoPage(),
                              ),
                            );
                          },
                          context: context,
                          title: 'Faculty Info',
                          icon: Icons.badge_outlined,
                        ),
                        menuCard(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DayOffPage(),
                              ),
                            );
                          },
                          context: context,
                          title: 'Day Off',
                          icon: Icons.event_available_outlined,
                        ),
                        menuCard(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => SavedRoutinePage(),
                              ),
                            );
                          },
                          context: context,

                          title: 'Saved Routines',
                          icon: Icons.book,
                        ),
                        // menuCard(
                        //   onTap: () {
                        //     Navigator.push(
                        //       context,
                        //       MaterialPageRoute(
                        //         builder: (context) => FeedbackPage(),
                        //       ),
                        //     );
                        //   },
                        //   context: context,

                        //   title: 'Feedback',
                        //   icon: Icons.rate_review_outlined,
                        // ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      drawer: NavigationWidget(),
    );
  }
}
