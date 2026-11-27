import 'package:flutter/material.dart';

snackBar(context, content) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(content)));
}

var buttonStyle = ElevatedButton.styleFrom(
  minimumSize: Size(double.infinity, 50),
);
