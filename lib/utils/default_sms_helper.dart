import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

class DefaultSmsHelper {
  static const MethodChannel _channel = MethodChannel('sms_advanced/default_sms');

  /// Request to become the default SMS app
  /// On Android Q (10) and above, this will prompt the user with a system dialog
  static Future<void> requestDefaultSmsRole(BuildContext context) async {
    try {
      await _channel.invokeMethod('requestDefaultSmsRole');
    } on PlatformException catch (e) {
      debugPrint('Error requesting default SMS role: ${e.message}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please set this app as your default SMS app in Settings: ${e.message}'),
            action: SnackBarAction(
              label: 'Open Settings',
              onPressed: () => openDefaultSmsSettings(),
            ),
          ),
        );
      }
    }
  }

  /// Check if this app is the default SMS app
  static Future<bool> isDefaultSmsApp() async {
    try {
      final result = await _channel.invokeMethod<bool>('isDefaultSmsApp');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('Error checking default SMS status: ${e.message}');
      return false;
    }
  }

  /// Open system settings for default SMS app
  static Future<void> openDefaultSmsSettings() async {
    try {
      await _channel.invokeMethod('openDefaultSmsSettings');
    } on PlatformException catch (e) {
      debugPrint('Error opening settings: ${e.message}');
    }
  }

  /// Show a dialog prompting user to set as default SMS app
  static Future<void> showDefaultSmsDialog(BuildContext context) async {
    final isDefault = await isDefaultSmsApp();
    
    if (!isDefault && context.mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Set as Default SMS App'),
          content: const Text(
            'To send and receive SMS/MMS messages, this app needs to be set as your default SMS app. '
            'You can change it back anytime in Settings.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Later'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                requestDefaultSmsRole(context);
              },
              child: const Text('Set as Default'),
            ),
          ],
        ),
      );
    }
  }
}

