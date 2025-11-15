import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../main.dart';

/// A class to manage socket communication over LAN, listening and sending JSON packets,
/// and awaiting responses by message ID.
class SocketManager {
  WebSocket? _client;
  final _completers = <String, Completer>{};
  final _uuid = Uuid();
  Map<String, List<String>> _pdfChunks = {};
  Map<String, int> _chunkCounts = {};

  final host;
  final port;
  SocketManager({required this.host, required this.port});

  /// Payload factory override if needed
  dynamic Function(Map<String, dynamic>)? payloadFactory;

  /// Connect to a server at [host] and [port].
  Future<void> connectToServer() async {
    try {
      _client = await WebSocket.connect('wss://$host');
      print('Connected to WebSocket server at $host:$port');

      _client!.listen(
            (data) {
          if (data is String) {
            try {
              final payload = jsonDecode(data) as Map<String, dynamic>;
              print("Got command: ${payload['command']}");
              if (payload.containsKey('inReplyTo')) {
                final replyId = payload['inReplyTo'] as String;
                final completer = _completers.remove(replyId);
                completer?.complete(payload);

                // ✅ Also forward to processPayLoad if available
                if (_processPayLoad != null) {
                  print("📤 Dispatching payload (reply) to processPayLoad: $payload");
                  _processPayLoad!(payload, _client!);
                }
              } else {
                if (_processPayLoad != null) {
                  print("📤 Dispatching payload to processPayLoad: $payload");
                  _processPayLoad!(payload, _client!);
                }
              }
            } catch (e) {
              print('Invalid JSON: $e');
            }
          }
        },
        onDone: () => print('WebSocket closed'),
        onError: (e) => print('WebSocket error: $e'),
      );
    } catch (e) {
      print('Failed to connect: $e');
      rethrow; // So caller can handle it
    }
  }

  Future<void> connectWithRetry(BuildContext context) async {
    const maxRetries = 5;

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        await QrScannerMain.manager.connectToServer();
        final response = await QrScannerMain.manager.sendMessage({'command': 'ping'}, awaitResponse: true);
        if (response != null && response['status'] == 'ok') {
          print('Ping response: $response');
          return; // Only return if successful
        } else {
          throw Exception('Ping failed or invalid response');
        }
      } catch (e) {
        print('Attempt $attempt failed: $e');
        if (attempt == 1) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => AlertDialog(
              backgroundColor: Colors.transparent,
              contentPadding: EdgeInsets.zero,
              content: Container(
                width: 200,
                height: 200,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/gifs/loading.gif', width: 120, height: 120),
                    const SizedBox(height: 16),
                    Text(
                      'Retrying connection',
                      style: TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        await Future.delayed(Duration(seconds: 1));
      }
    }

    Navigator.of(context).pop(); // Close dialog
    bool retry = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Text('Unable to Connect'),
        content: Container(
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/images/error.png', width: 300, height: 300),
              const SizedBox(height: 16),
              Text('Please check your network and try again.',
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Close'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Retry'),
          ),
        ],
      ),
    ) ?? false; // fallback to false if dialog was dismissed

    if (retry) {
      await connectWithRetry(context); // try again
    } else {
      exit(0); // or handle differently
    }
  }


  /// Send a message and optionally await a response.
  Future<dynamic> sendMessage(Map<String, dynamic> message, {bool awaitResponse = false}) {
    final id = _uuid.v4().toString();
    message['messageId'] = id;
    final jsonString = jsonEncode(message);
    _client?.add(jsonString);
    if (awaitResponse) {
      final completer = Completer<dynamic>();
      _completers[id] = completer;
      return completer.future.timeout(Duration(seconds: 5), onTimeout: () {
        _completers.remove(id); // Clean up the map
        return {
          'success': 'false',
          'reason': 'Connection Timeout'
        };
      });
    } else {
      return Future.value(null);
    }
  }

  /// Reply to a message, ensuring the 'inReplyTo' field is set.
  void replyTo(Map<String, dynamic> request, Map<String, dynamic> response, WebSocket socket) {
    final replyId = request['messageId'];
    if (replyId != null) {
      response['inReplyTo'] = replyId;
    }
    socket.add(jsonEncode(response));
  }

  /// Override this to handle incoming messages.
  /// To reply, include 'inReplyTo': received messageId
  void Function(dynamic payload, WebSocket socket)? _processPayLoad;

  set processPayLoad(void Function(dynamic, WebSocket)? fn) {
    print("✅ processPayLoad has been assigned");
    _processPayLoad = fn;
  }

  /// Gracefully close sockets.
  Future<void> dispose() async {
    await _client?.close();
  }
}
