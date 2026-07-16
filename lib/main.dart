import 'dart:io';
import 'package:flutter/material.dart';

import 'login.dart';
import 'maindashborad.dart';
import 'utils/session_manager.dart';

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final secureContext = context ?? SecurityContext(withTrustedRoots: true);
    try {
      secureContext.allowLegacyUnsafeRenegotiation = true;
    } catch (e) {
      debugPrint("Could not set allowLegacyUnsafeRenegotiation: $e");
    }
    return super.createHttpClient(secureContext);
  }
}

void main() {
  HttpOverrides.global = MyHttpOverrides();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String? _token;
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final token = await SessionManager.getToken();
    setState(() {
      _token = token;
      _checkingSession = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingSession) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: Colors.black),
          ),
        ),
      );
    }

    return MaterialApp(
      title: 'Flutter Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: _token != null ? MainDashboardPage(token: _token!) : const LoginPage(),
    );
  }
}


