import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:quick_sign_flutter/screens/students/student_homepage.dart';
import 'package:quick_sign_flutter/utils/PdfManager.dart';
import 'package:quick_sign_flutter/utils/data_storer5000.dart';
import 'package:quick_sign_flutter/utils/socket_listener.dart';
import 'screens/commons/login_signup.dart';
import 'screens/admin/admin_homepage.dart';
import 'package:lottie/lottie.dart';

/*
  TODO:
   - Time out between Qr scanning [A circular loading to be exact]
   - Camera zooming capability
   - 
 */

void main() {
  runApp(MaterialApp(builder: EasyLoading.init(),home: StartupScreen()));
}

class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key});

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);

    QrScannerMain.manager.processPayLoad = (payload, socket) {
      print('[Payload] Received: $payload');
      if (payload is! Map<String, dynamic> ||
          !payload.containsKey('command')) {
        print("⚠️ No command: ${payload['command']}");
        return;
      }
      switch (payload['command'] as String) {
        case "pdf_chunk":
        case "pdf_done":
        case "pdf_error":
          QrScannerMain.pdfManager.handleMessage(payload);
          break;
        default:
          print("⚠️ Unknown command: ${payload['command']}");
      }
    };

    Future.microtask(() async {
      try {
        await QrScannerMain.manager.connectWithRetry(context);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => QrScannerMain()),
        );
      } catch (e) {
        print('Failed to connect even after retries: $e');
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Lottie.asset(
          'assets/gifs/blue_roller.json',
          width: 300,
          height: 300,
          controller: _controller,
          onLoaded: (composition) {
            _controller
              ..duration = composition.duration ~/ 2
              ..repeat();
          },
        ),
      ),
    );
  }
}

class QrScannerMain extends StatelessWidget {
  QrScannerMain({super.key});
  final Map<String, AttendanceData> userAttendances = HashMap();
  static final SocketManager manager = SocketManager(host: "qrscannerserver-production.up.railway.app", port: 8080);
  static final PdfManager pdfManager = PdfManager();
  static final DataStorer5000 dataStorer = DataStorer5000();
  static String userCode = "";

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Attendance App',
      theme: ThemeData(primarySwatch: Colors.blue),
      initialRoute: '/login_signup',
      routes: {
        '/login_signup': (_) => const Login(),
        '/student_home': (_) => const StudentHomePage(),
        '/admin_home': (_) => AdminHomePage(userAttendances: userAttendances,),
      },
    );
  }
}
