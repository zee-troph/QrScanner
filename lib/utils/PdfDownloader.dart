import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:quick_sign_flutter/main.dart';

class PdfDownloader extends StatefulWidget {
  final String sessionId;
  final Function(Map<String, dynamic>) sendToServer;

  const PdfDownloader({required this.sessionId, required this.sendToServer, super.key});

  @override
  State<PdfDownloader> createState() => _PdfDownloaderState();
}

class _PdfDownloaderState extends State<PdfDownloader> {
  double progress = 0;
  bool isDone = false;
  bool isDownloading = false;
  bool isError = false;
  bool hasDownloadedBefore = false;
  String? filePath;
  String? errorMessage;
  late String fileId;

  List<String>? chunks;
  int totalChunks = 0;

  @override
  void initState() {
    super.initState();
    fileId = widget.sessionId;
    QrScannerMain.pdfManager.register(fileId, handleMessage);
    QrScannerMain.dataStorer.getDownloadedSessions().then((list) {
      setState(() {
        hasDownloadedBefore = list.contains(widget.sessionId);
      });
    });
  }

  @override
  void dispose() {
    QrScannerMain.pdfManager.unregister(fileId);
    super.dispose();
  }

  void startDownload() {
    widget.sendToServer({
      'command': 'gen_attendance_pdf',
      'session_id': widget.sessionId,
    });

    fileId = widget.sessionId;
    chunks = null;
    totalChunks = 0;

    setState(() {
      isDownloading = true;
      progress = 0;
      isDone = false;
      isError = false;
    });
  }

  void handleMessage(Map<String, dynamic> msg) async {
    if (msg['file_id'].toString() != fileId.toString()) return;

    if (msg['command'] == 'pdf_chunk') {
      totalChunks = msg['total_chunks'];
      final index = msg['chunk_index'];
      final data = msg['data'];

      chunks ??= List.filled(totalChunks, "");
      chunks![index] = data;

      setState(() {
        progress = chunks!.where((e) => e.isNotEmpty).length / totalChunks;
      });
    }

    if (msg['command'] == 'pdf_done') {
      final filledChunks = chunks!.where((e) => e.isNotEmpty).length;
      debugPrint('Chunks received: $filledChunks / $totalChunks');

      final allBytes = <int>[];
      for (final base64Chunk in chunks!) {
        allBytes.addAll(base64Decode(base64Chunk));
      }

      final dir = await getApplicationDocumentsDirectory();
      final name = msg['file_name'];
      final path = '${dir.path}/$name';
      final file = File(path);
      await file.writeAsBytes(allBytes);

      await QrScannerMain.dataStorer.addDownloadedSession(widget.sessionId);
      setState(() {
        isDone = true;
        isDownloading = false;
        filePath = path;
        hasDownloadedBefore = true;
      });
    }

    if (msg['command'] == 'pdf_error') {
      setState(() {
        isDone = false;
        isError = true;
        errorMessage = msg['error'];
        isDownloading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isDownloading && !isDone && !isError)
            ElevatedButton.icon(
              onPressed: startDownload,
              icon: const Icon(Icons.download),
              label: const Text("Download PDF", style: TextStyle(color: Colors.white60)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          if (isDownloading || isDone)
            Column(
              children: [
                SizedBox(
                  width: 200,
                  child: LinearProgressIndicator(
                    value: isDone ? 1.0 : progress,
                    backgroundColor: Colors.grey[300],
                    color: isDone ? Colors.green : Colors.orange,
                    minHeight: 10,
                  ),
                ),
                const SizedBox(height: 12),
                if (isDone)
                  ElevatedButton.icon(
                    onPressed: () {
                      if (filePath != null) {
                        OpenFile.open(filePath);
                      }
                    },
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text("Open PDF", style: TextStyle(color: Colors.white60)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                if (hasDownloadedBefore)
                  TextButton.icon(
                    onPressed: startDownload,
                    icon: const Icon(Icons.refresh),
                    label: const Text("Re-download"),
                    style: TextButton.styleFrom(foregroundColor: Colors.orange),
                  )
              ],
            ),
          if (isError)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                "❌ Error: $errorMessage",
                style: const TextStyle(color: Colors.red),
              ),
            ),
        ],
      ),
    );
  }
}
