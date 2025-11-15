import 'dart:math';

import 'package:quick_sign_flutter/main.dart';

import 'data_storer5000.dart';

class AuthManager {
  final DataStorer5000 storage;
  static const int maxAutoLogins = 5;

  AuthManager(this.storage);

  Future<Pair<bool, String>> tryAutoLogin() async {
    final credentials = await storage.getCredentials();
    final autoLoginCount = await storage.getAutoLoginCount();

    if (credentials == null || autoLoginCount >= maxAutoLogins) {
      return Pair<bool, String>(false, "null");
    }
    final success =
      await attemptLogin(credentials['id']!, credentials['password']!, credentials['user_type']!);
    if (success.first) {
      await storage.incrementAutoLoginCount();
    }
    return success;
  }

  Future<void> resetAutoLoginCount() => storage.setAutoLoginCount(0);

  Future<Pair<bool, String>> attemptLogin(String id, String password, String type) async {
    final resp = await QrScannerMain.manager.sendMessage(
      {
        "command": "login",
        "id": id,
        "password": password,
        "role": type,
      },
      awaitResponse: true,
    );

    if (resp != null && resp['command'] == "login_ack" && resp['status'] == "success") {
      QrScannerMain.userCode = id;
      return Pair<bool, String>(true, type);
    } else {
      return Pair<bool, String>(false, "null");
    }
  }
}

class Pair<T, U> {
  T first;
  U second;
  Pair(this.first, this.second);
}
