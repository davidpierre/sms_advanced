import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sms_advanced/sms_advanced.dart';
import 'screens/thread_list_screen.dart';
import 'services/sms_service.dart';
import 'services/mms_receiver_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final SmsReceiver _smsReceiver = SmsReceiver();
  final MmsReceiverService _mmsReceiver = MmsReceiverService();
  late SmsService _smsService;
  
  @override
  void initState() {
    super.initState();
    _smsService = SmsService();
    _setupMessageReceivers();
  }

  void _setupMessageReceivers() {
    // Listen for incoming SMS messages
    _smsReceiver.onSmsReceived?.listen((SmsMessage msg) async {
      debugPrint('📱 New SMS received from ${msg.address}: ${msg.body}');
      
      // As the default SMS app, WE must write the message to the database
      try {
        final messageId = await _smsService.writeSmsToDatabase(
          address: msg.address ?? '',
          body: msg.body ?? '',
          date: msg.date?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch,
        );
        debugPrint('✅ Saved to database with ID: $messageId');
      } catch (e) {
        debugPrint('❌ Error saving SMS: $e');
      }

      // Wait a moment and reload threads
      Future.delayed(const Duration(milliseconds: 500), () {
        debugPrint('⏱️ Reloading threads...');
        _smsService.loadThreads();
      });
    });
    
    // Listen for incoming MMS messages (custom implementation)
    _mmsReceiver.onMmsReceived.listen((MmsMessage mms) {
      debugPrint('📷 New MMS received from ${mms.address}');
      debugPrint('   Text: ${mms.textContent}');
      debugPrint('   Images: ${mms.imageFilePaths.length}');
      
      // Wait for Android to write the MMS to database, then reload
      Future.delayed(const Duration(milliseconds: 1500), () {
        debugPrint('⏱️ Reloading threads after delay...');
        _smsService.loadThreads();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _smsService,
      child: MaterialApp(
        title: 'SMS Advanced',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const ThreadListScreen(),
      ),
    );
  }
}

