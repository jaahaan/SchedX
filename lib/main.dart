import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:schedx/firebase_options.dart';
import 'package:schedx/widgets/navigation_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // theme: ThemeData(textTheme: GoogleFonts.senTextTheme()),
      debugShowCheckedModeBanner: false,
      home: NavigationWidget(),
    );
  }
}
