import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool _smsGranted = false;
  bool _phoneGranted = false;
  bool _contactsGranted = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final sms = await Permission.sms.status;
    final phone = await Permission.phone.status;
    final contacts = await Permission.contacts.status;

    setState(() {
      _smsGranted = sms.isGranted;
      _phoneGranted = phone.isGranted;
      _contactsGranted = contacts.isGranted;
    });
  }

  Future<void> _requestAllPermissions() async {
    await Permission.sms.request();
    await Permission.phone.request();
    await Permission.contacts.request();
    await _checkPermissions();

    if (_smsGranted && _phoneGranted && _contactsGranted) {
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Permissions Required'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.security, size: 80, color: Colors.blue),
            const SizedBox(height: 24),
            const Text(
              'This app needs the following permissions:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _buildPermissionTile('SMS', _smsGranted, 'Send and receive messages'),
            _buildPermissionTile('Phone', _phoneGranted, 'Read phone state'),
            _buildPermissionTile('Contacts', _contactsGranted, 'Access contacts'),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _requestAllPermissions,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
              child: const Text(
                'Grant Permissions',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionTile(String name, bool granted, String description) {
    return ListTile(
      leading: Icon(
        granted ? Icons.check_circle : Icons.cancel,
        color: granted ? Colors.green : Colors.red,
      ),
      title: Text(name),
      subtitle: Text(description),
    );
  }
}

