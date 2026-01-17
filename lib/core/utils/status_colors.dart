import 'package:flutter/material.dart';

class StatusColors {
  static Color getColor(String status) {
    switch (status) {
      case 'To Do':
        return Colors.cyanAccent; // #00E5FF
      case 'In Progress':
        return Colors.orangeAccent; // #FFAB40
      case 'Review':
        return Colors.purpleAccent; // #E040FB
      case 'Done':
        return Colors.greenAccent; // #69F0AE
      default:
        return Colors.grey;
    }
  }
}
