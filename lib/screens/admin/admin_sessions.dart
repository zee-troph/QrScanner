import 'package:flutter/material.dart';
import 'package:quick_sign_flutter/main.dart';
import 'package:quick_sign_flutter/utils/PdfDownloader.dart';
import 'admin_people_connected.dart';

/// View to display list of sessions and navigate to attendance list
class AdminSessionView extends StatefulWidget {
  final List<Session> sessions;
  const AdminSessionView({super.key, required this.sessions});

  @override
  AdminSessionViewState createState() => AdminSessionViewState();
}

class AdminSessionViewState extends State<AdminSessionView> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sessions')),
      body: ListView.builder(
        scrollDirection: Axis.vertical,
        shrinkWrap: true,
        itemCount: widget.sessions.length,
        itemBuilder: (context, index) {
          final session = widget.sessions[index];
          return ListTile(
            title: Text('Code: ${session.code}', overflow: TextOverflow.ellipsis,),
            subtitle: Text('Expires: ${session.expires.toLocal()}'),
            trailing: SizedBox(
              width: 500, // adjust based on how wide your downloader is
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.arrow_forward),
                  SizedBox(width: 8),
                  PdfDownloader(
                    sessionId: session.sessionId,
                    sendToServer: (msg) => QrScannerMain.manager.sendMessage(msg),
                  ),
                ],
              ),
            ),
            onTap: () {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  // Fetch attendances for this session and navigate
                  QrScannerMain.manager
                      .sendMessage(
                    {'command': 'get_attendances',
                      'session_id': session.sessionId,
                    },
                    awaitResponse: true,
                  )
                      .then((resp) {
                    final attendList = (resp['attendances'] as List)
                        .map((j) => Attendance.fromJson(j))
                        .toList();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AdminAttendanceView(
                              userAttendances: attendList,
                            ),
                      ),
                    );
                  });
                }
              });
            },
          );
        },
      ),
    );
  }
}

/// Model representing a session created by an admin
class Session {
  final String sessionId;
  final String code;
  final DateTime expires;

  Session({
    required this.sessionId,
    required this.code,
    required this.expires,
  });

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      sessionId: json['session_id'] as String,  // ← map the correct key
      code:      json['code']       as String,
      expires:   DateTime.parse(json['expires'] as String),
    );
  }
}