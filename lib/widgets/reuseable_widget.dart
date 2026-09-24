import 'package:flutter/material.dart';

snackBar(context, content) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(content)));
}

var buttonStyle = ElevatedButton.styleFrom(
  // backgroundColor: Colors.white,
  foregroundColor: Colors.blueGrey,
  minimumSize: Size(double.infinity, 50),
);
