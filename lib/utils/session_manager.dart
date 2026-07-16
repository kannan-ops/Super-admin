import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

class SessionManager {
  static const String _fileName = "session_token.json";

  // Get file from system temp
  static File _getFile() {
    return File("${Directory.systemTemp.path}/$_fileName");
  }

  // Save token
  static Future<void> saveToken(String token) async {
    try {
      final file = _getFile();
      final data = {
        "token": token,
        "saved_at": DateTime.now().millisecondsSinceEpoch,
      };
      await file.writeAsString(jsonEncode(data));
      debugPrint("Token successfully saved to cache: ${file.path}");
    } catch (e) {
      debugPrint("Error saving token: $e");
    }
  }

  // Retrieve valid token
  static Future<String?> getToken() async {
    try {
      final file = _getFile();
      if (!await file.exists()) {
        return null;
      }
      final content = await file.readAsString();
      final data = jsonDecode(content);
      if (data is Map && data.containsKey("token")) {
        final token = data["token"]?.toString() ?? "";
        if (token.isNotEmpty && !isTokenExpired(token)) {
          return token;
        } else {
          debugPrint("Token expired or empty, clearing session.");
          await clearSession();
        }
      }
    } catch (e) {
      debugPrint("Error reading token: $e");
    }
    return null;
  }

  // Clear session
  static Future<void> clearSession() async {
    try {
      final file = _getFile();
      if (await file.exists()) {
        await file.delete();
      }
      debugPrint("Session cleared.");
    } catch (e) {
      debugPrint("Error clearing session: $e");
    }
  }

  // Decode JWT and check expiration
  static bool isTokenExpired(String token) {
    final parts = token.split('.');
    if (parts.length < 2) return true;
    try {
      // Decode base64 payload
      var normalizedSource = base64Url.normalize(parts[1]);
      var payloadString = utf8.decode(base64Url.decode(normalizedSource));
      final payload = jsonDecode(payloadString);
      
      if (payload is Map && payload.containsKey("exp")) {
        final expSeconds = payload["exp"] as int?;
        if (expSeconds != null) {
          final expiryDate = DateTime.fromMillisecondsSinceEpoch(expSeconds * 1000);
          final isExpired = DateTime.now().isAfter(expiryDate);
          debugPrint("Token expiry check: Expiration = $expiryDate, Is expired = $isExpired");
          return isExpired;
        }
      }
    } catch (e) {
      debugPrint("Error decoding token for expiration check: $e");
    }
    // Default to expired if anything goes wrong or format is invalid
    return true;
  }
}
