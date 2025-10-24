import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

/// Platform Channel for MMS operations and Default SMS App management
class MmsChannel {
  static const MethodChannel _channel = MethodChannel('com.example.sms_advanced/mms_channel');

  /// Check if this app is currently set as the default SMS app
  Future<bool> isDefaultSmsApp() async {
    try {
      final bool result = await _channel.invokeMethod('isDefaultSmsApp');
      return result;
    } on PlatformException catch (e) {
      debugPrint("Failed to check default SMS app status: ${e.message}");
      return false;
    }
  }

  /// Request the Android OS to prompt the user to set this app as the default SMS handler
  /// 
  /// Returns true if the user accepted, false if declined
  /// 
  /// Required for:
  /// - Reliable MMS reception
  /// - Full SMS/MMS functionality
  Future<bool> requestDefaultSmsApp() async {
    try {
      final bool result = await _channel.invokeMethod('requestDefaultSmsApp');
      return result;
    } on PlatformException catch (e) {
      debugPrint("Failed to request default SMS app: ${e.message}");
      return false;
    }
  }

  /// Send an MMS message using native implementation
  /// 
  /// NOTE: In practice, you should use the sms_advanced package's
  /// SmsSender.sendSms() with the attachments parameter instead.
  /// This method is here for demonstration and fallback purposes.
  /// 
  /// Requires being the default app for reliable delivery.
  /// [filePath] must be a path to a readable file (e.g., from image_picker)
  Future<String> sendMmsMessage({
    required String recipient,
    required String filePath,
    String? message,
  }) async {
    try {
      final String result = await _channel.invokeMethod(
        'sendMmsMessage',
        {
          'recipient': recipient,
          'filePath': filePath,
          'message': message,
        },
      );
      return result;
    } on PlatformException catch (e) {
      return "MMS Send Failed: ${e.message}";
    }
  }
}

