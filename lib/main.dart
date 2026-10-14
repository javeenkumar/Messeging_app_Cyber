import 'dart:ui';
import 'package:flutter/material.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Production error boundary: log errors and prevent red/gray render crash screens
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('SafeShare FlutterError caught: ${details.exceptionAsString()}');
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('SafeShare PlatformDispatcher error caught: $error');
    return true; // Mark as handled to prevent app exit
  };

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: const Color(0xFFF7F8FA),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_outlined, size: 40.0, color: Color(0xFF2457C5)),
              const SizedBox(height: 12.0),
              const Text(
                'Interface Refresh Needed',
                style: TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF20242B),
                ),
              ),
              const SizedBox(height: 8.0),
              const Text(
                'A layout refresh occurred. Pull down to refresh or switch tabs.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.0, color: Color(0xFF687180)),
              ),
            ],
          ),
        ),
      ),
    );
  };

  runApp(const SafeShareApp());
}
