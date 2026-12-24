// import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:schedx/pages/home_page.dart';
import 'package:schedx/widgets/theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  //add yours supabase project url and anonkey
  await Supabase.initialize(
    url: 'https://xdwomorlcvtvvxoqzmmw.supabase.co',
    anonKey: 'sb_publishable_WKQzLEdRvDXe0Y6OFwkzeA_czVIIREq',
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SchedX',

      theme: lightTheme,
      darkTheme: darkTheme,

      // Follow mobile system theme
      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}
