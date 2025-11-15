import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../main.dart';

class StudentHomePage extends StatefulWidget {
  const StudentHomePage({super.key});

  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  bool attendanceMarked = false;
  bool scannerActive = true;  // Controls if camera is shown
  String finalCode = "";
  String errorMessage = "";

  void _onBarcodeDetected(BarcodeCapture capture) {
    final raw = capture.barcodes.first.rawValue;
    if (raw != null && !attendanceMarked && scannerActive) {
      final Map<String, dynamic> code = jsonDecode(raw);
      QrScannerMain.manager.sendMessage({
        "command": "attendance",
        "user_id": QrScannerMain.userCode,
        "code": code['course_code'],
        'session_id': code['session_id'],
      }, awaitResponse: true).then((resp) {
        if (resp != null && resp['command'] == "new_attendance") {
          setState(() {
            attendanceMarked = true;
            errorMessage = "";
            finalCode = code['course_code'];
            scannerActive = false; // Stop scanner after success
          });
          Fluttertoast.showToast(
            msg: "Attendance marked successfully for: ${code['course_code']}",
            toastLength: Toast.LENGTH_LONG,
            gravity: ToastGravity.BOTTOM,
          );
        } else if (resp != null && resp['command'] == "attendance_nok") {
          setState(() {
            attendanceMarked = false;
            errorMessage = resp['reason'] ?? "Unknown error";
            scannerActive = false; // Stop scanner on failure
          });
          Fluttertoast.showToast(
            msg:
            "Failed to mark attendance for: ${code['course_code']}. ${resp['reason']}",
            toastLength: Toast.LENGTH_LONG,
            gravity: ToastGravity.BOTTOM,
          );
        } else {
          setState(() {
            attendanceMarked = false;
            errorMessage = resp?['reason'] ?? "Invalid response";
            scannerActive = false; // Stop scanner on error
          });
          Fluttertoast.showToast(
              msg:
              "An error occurred while scanning the attendance...",
              toastLength: Toast.LENGTH_LONG,
              gravity: ToastGravity.BOTTOM,
              textColor: Colors.red
          );
        }
      });
    }
  }

  void restartScan() {
    setState(() {
      attendanceMarked = false;
      errorMessage = "";
      scannerActive = true;  // Reactivate the scanner
      finalCode = "";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
            "Qr SCANNER",
          style: TextStyle(
            fontSize: 28,
            color: Colors.black,
            letterSpacing: 0.9,
          )
        ),
        backgroundColor: Colors.green,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Expanded(
                flex: 4,
                child: Card(
                  elevation: 5,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  clipBehavior: Clip.hardEdge,
                  child: scannerActive
                      ? MobileScanner(
                    onDetect: _onBarcodeDetected,
                  )
                      : Center(
                    child: Icon(
                      Icons.qr_code_scanner,
                      size: 100,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (errorMessage.isNotEmpty)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errorMessage,
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                flex: 2,
                child: Center(
                  child: attendanceMarked
                      ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 60,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "Attendance marked for\n$finalCode!",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: restartScan,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text("Scan Again"),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(160, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  )
                      : !scannerActive
                      ? ElevatedButton.icon(
                    onPressed: restartScan,
                    icon: const Icon(Icons.refresh),
                    label: const Text("Scan Again"),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(160, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                      : const Text(
                    "Scan the QR Code to mark attendance",
                    style: TextStyle(fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
