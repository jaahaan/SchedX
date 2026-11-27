import 'package:flutter/material.dart';

final ThemeData lightTheme = ThemeData(
  brightness: Brightness.light,
  useMaterial3: true,

  colorScheme: ColorScheme.fromSeed(
    seedColor: Colors.blueGrey,
    brightness: Brightness.light,
  ),

  scaffoldBackgroundColor: const Color(0xFFF5F7FA),

  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.blueGrey,
    foregroundColor: Colors.white,
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: Colors.blueGrey,
    unselectedItemColor: Colors.white,
    selectedItemColor: const Color.fromARGB(255, 185, 223, 255),
  ),
  cardTheme: const CardThemeData(
    elevation: 5,
    margin: EdgeInsets.zero,
    color: Color.fromARGB(255, 207, 216, 220),
  ),
);

final ThemeData darkTheme = ThemeData(
  brightness: Brightness.dark,
  useMaterial3: true,

  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF64B5F6),
    brightness: Brightness.dark,
  ),

  scaffoldBackgroundColor: const Color(0xFF121212),

  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF1E1E1E),
    // backgroundColor: Colors.blueGrey,
    foregroundColor: Colors.white,
    // elevation: 0,
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: Color(0xFF1E1E1E),
    unselectedItemColor: Colors.white,
    selectedItemColor: const Color.fromARGB(255, 126, 177, 219),
  ),

  cardTheme: const CardThemeData(
    elevation: 2,
    margin: EdgeInsets.zero,
    color: Colors.blueGrey,
  ),
);
