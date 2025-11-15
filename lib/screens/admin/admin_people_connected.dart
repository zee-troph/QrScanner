
import 'package:flutter/material.dart';

class AdminAttendanceView extends StatefulWidget {
  final List<Attendance> userAttendances;
  const AdminAttendanceView({super.key, required this.userAttendances});

  @override
  State<AdminAttendanceView> createState() => _AdminAttendanceViewState();
}

class _AdminAttendanceViewState extends State<AdminAttendanceView> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendances')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Table(
          border: TableBorder.all(),
          columnWidths: const { 0: FlexColumnWidth(), 1: FlexColumnWidth() },
          children: [
            TableRow(
              decoration: BoxDecoration(color: Colors.grey[300]),
              children: const [
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text('User ID', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text('Timestamp', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            for (final att in widget.userAttendances)
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(att.userId),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(att.dateTime.toIso8601String()),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class Attendance {
  final String userId;
  final DateTime dateTime;
  Attendance({required this.userId, required this.dateTime});

  factory Attendance.fromJson(Map<String, dynamic> json) {
    return Attendance(
      userId: json['user_id'] as String,
      dateTime: DateTime.parse(json['timestamp'] as String),
    );
  }
}
