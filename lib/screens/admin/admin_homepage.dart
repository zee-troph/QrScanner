import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:quick_sign_flutter/main.dart';
import 'package:uuid/uuid.dart';

import 'admin_sessions.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key, required this.userAttendances});
  final Map<String, AttendanceData> userAttendances;
  @override
  State<AdminHomePage> createState() =>
      _AdminHomePageState(userAttendances: userAttendances);
}

class _AdminHomePageState extends State<AdminHomePage> {
  _AdminHomePageState({required this.userAttendances});

  final nameController = TextEditingController();

  final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  final Map<String, AttendanceData> userAttendances;
  String? generatedData;
  String primaryKey = "";
  bool showScanner = false;
  int _selectedHours = 0;
  int _selectedMinutes = 15;

  void prepareList() {
    QrScannerMain.manager
        .sendMessage({'command': 'get_sessions', 'admin_id': QrScannerMain.userCode},
        awaitResponse: true)
        .then((resp) {
      final sessions = (resp['sessions'] as List)
          .map((j) => Session.fromJson(j))
          .toList();
      Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AdminSessionView(sessions: sessions),
          ));
    });
  }

  @override
  void initState() {
    super.initState();
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    //const windows = WindowsInitializationSettings(appName: "Quick Sign", appUserModelId: "1.0.0-ALPHA", guid: "SOMEVERYLONGGUID")
    await flutterLocalNotificationsPlugin.initialize(
      const InitializationSettings(android: android, /*windows: windows*/),
    );
  }

  Future<void> _showNotification(String name) async {
    const details = AndroidNotificationDetails(
      'attendance_channel',
      'Attendance Notifications',
      importance: Importance.max,
      priority: Priority.high,
    );
    await flutterLocalNotificationsPlugin.show(
      0,
      'QR Code Scanned',
      'Details of person: $name',
      NotificationDetails(android: details),
    );
  }

  Widget buildDurationPicker() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        DropdownButton<int>(
          value: _selectedHours,
          items:
          List.generate(24, (i) => DropdownMenuItem(value: i, child: Text('$i h'))),
          onChanged: (val) => setState(() => _selectedHours = val!),
        ),
        const SizedBox(width: 16),
        DropdownButton<int>(
          value: _selectedMinutes,
          items: List.generate(60, (i) => DropdownMenuItem(value: i, child: Text('$i m'))),
          onChanged: (val) => setState(() => _selectedMinutes = val!),
        ),
      ],
    );
  }

  QrImageView generateQRCode(String data) {
    return QrImageView(
      data: jsonEncode({
        "course_code": data,
        "session_id": primaryKey,
        "for": DateTime.now().toIso8601String(),
      }),
      version: QrVersions.auto,
      size: 250,
      gapless: false,
      errorStateBuilder: (cxt, err) {
        return Center(
          child: Text(
            'Uh oh! Something went wrong... You might have an issue with your network :{',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.red),
          ),
        );
      },
    );
  }

  void _onBarcodeDetected(BarcodeCapture capture) {
    final code = capture.barcodes.first.rawValue;
    if (code != null) {
      _showNotification(code);
      setState(() => showScanner = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Home'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 4,
              shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'Generate QR Code for Session',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Course Code',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.code),
                      ),
                    ),
                    const SizedBox(height: 16),
                    buildDurationPicker(),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (nameController.text.isNotEmpty) {
                          setState(() {
                            generatedData = nameController.text;
                            primaryKey = const Uuid().v4();
                            final duration = Duration(
                                hours: _selectedHours, minutes: _selectedMinutes);
                            final expiryTimestamp =
                            DateTime.now().add(duration);
                            QrScannerMain.manager.sendMessage({
                              "command": "create_session",
                              "admin_id": QrScannerMain.userCode,
                              "code": nameController.text,
                              "session_id": primaryKey,
                              "expires": expiryTimestamp.toIso8601String()
                            });
                          });
                        }
                      },
                      icon: const Icon(Icons.qr_code_2),
                      label: const Text('Generate QR'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    if (generatedData != null) ...[
                      const SizedBox(height: 20),
                      Center(child: generateQRCode(generatedData!)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              elevation: 4,
              shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    ElevatedButton.icon(
                      onPressed: prepareList,
                      icon: const Icon(Icons.list_alt),
                      label: const Text("View Attendances"),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () =>
                      {
                        QrScannerMain.userCode = "",
                        Navigator.pushNamed(context, "/login_signup")
                      },
                      icon: Icon(Icons.exit_to_app),
                      label: Text('Logout'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        backgroundColor: Colors.redAccent,
                      ),
                    ),
                    if (showScanner) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 300,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: MobileScanner(
                            onDetect: _onBarcodeDetected,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AttendanceData {
  final DateTime time;
  final String courseCode;
  final int userLevel;
  AttendanceData(this.time, this.courseCode, this.userLevel);
}