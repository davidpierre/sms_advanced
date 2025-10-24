import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sms_advanced/sms_advanced.dart';
import '../models/sms_message.dart' as models;
import '../models/sms_thread.dart' as models;

class SmsService extends ChangeNotifier {
  static const MethodChannel _channel = MethodChannel('com.example.sms_advanced/mms_channel');
  final SmsRemover _remover = SmsRemover();
  List<models.SmsThread> _threads = [];
  bool _isLoading = false;

  List<models.SmsThread> get threads => _threads;
  bool get isLoading => _isLoading;

  /// Normalize phone number by removing + and spaces for comparison
  String _normalizePhone(String phone) {
    return phone.replaceAll('+', '').replaceAll(' ', '').replaceAll('-', '');
  }

  Future<void> requestPermissions() async {
    await Permission.sms.request();
    await Permission.phone.request();
    await Permission.contacts.request();
  }

  Future<void> loadThreads() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Query SMS messages
      final query = SmsQuery();
      List<SmsMessage> sentMessages = await query.querySms(
        kinds: [SmsQueryKind.Sent],
        count: 1000,
      );
      List<SmsMessage> receivedMessages = await query.querySms(
        kinds: [SmsQueryKind.Inbox],
        count: 1000,
      );
      List<SmsMessage> allSmsMessages = [...sentMessages, ...receivedMessages];
      
      // Query MMS messages via platform channel
      List<Map<String, dynamic>> allMmsMessages = await _getAllMmsMessages();
      
      debugPrint('📨 Loaded ${allSmsMessages.length} SMS + ${allMmsMessages.length} MMS');

      // Combine SMS and MMS by thread/address
      Map<String, List<models.SmsMessage>> groupedMessages = {};
      
      // Add SMS messages
      for (var sms in allSmsMessages) {
        String address = sms.address ?? 'Unknown';
        String normalizedAddress = _normalizePhone(address);
        if (!groupedMessages.containsKey(normalizedAddress)) {
          groupedMessages[normalizedAddress] = [];
        }
        groupedMessages[normalizedAddress]!.add(models.SmsMessage(
          id: sms.id ?? 0,
          address: address,
          body: sms.body ?? '',
          date: sms.date ?? DateTime.now(),
          isRead: sms.isRead ?? false,
          type: sms.kind == SmsMessageKind.Sent ? 2 : 1,
          threadId: sms.threadId ?? 0,
          attachments: null,
        ));
      }
      
      // Add MMS messages
      for (var mms in allMmsMessages) {
        String address = mms['address'] ?? 'Unknown';
        String normalizedAddress = _normalizePhone(address);
        if (!groupedMessages.containsKey(normalizedAddress)) {
          groupedMessages[normalizedAddress] = [];
        }
        
        // Extract text and images from MMS parts
        String body = '';
        List<models.MmsAttachment>? attachments;
        
        List<dynamic> parts = mms['parts'] ?? [];
        List<models.MmsAttachment> mmsAttachments = [];
        
        for (var part in parts) {
          String contentType = part['contentType'] ?? '';
          if (contentType.startsWith('text/') && part['text'] != null) {
            body = part['text'];
          } else if (contentType.startsWith('image/') || 
                     contentType.startsWith('video/') || 
                     contentType.startsWith('audio/')) {
            String? filePath = part['filePath'] ?? part['contentUri'];
            if (filePath != null) {
              mmsAttachments.add(models.MmsAttachment(
                id: part['id'] ?? 0,
                contentType: contentType,
                filePath: filePath,
              ));
            }
          }
        }
        
        if (mmsAttachments.isNotEmpty) {
          attachments = mmsAttachments;
        }
        
        groupedMessages[normalizedAddress]!.add(models.SmsMessage(
          id: mms['id'] ?? 0,
          address: address,
          body: body.isEmpty ? '📷 Photo' : body,
          date: DateTime.fromMillisecondsSinceEpoch(mms['date'] ?? 0),
          isRead: true,
          type: mms['type'] ?? 1,
          threadId: mms['threadId'] ?? 0,
          attachments: attachments,
          isMms: true, // Mark as MMS
        ));
      }

      debugPrint('📱 Found ${groupedMessages.length} conversations');

      // Convert to thread models
      _threads = groupedMessages.entries.map((entry) {
        String normalizedAddress = entry.key;
        List<models.SmsMessage> messages = entry.value;
        
        // Sort messages by date (newest first)
        messages.sort((a, b) => b.date.compareTo(a.date));
        
        var latestMessage = messages.first;
        // Use the original address from the latest message (preserves + sign)
        String address = latestMessage.address;
        var hasUnread = messages.any((msg) => !msg.isRead);
        var hasMms = messages.any((msg) => msg.attachments != null && msg.attachments!.isNotEmpty);
        
        String snippet = latestMessage.body;
        if (snippet.length > 50) {
          snippet = '${snippet.substring(0, 50)}...';
        }

        return models.SmsThread(
          threadId: latestMessage.threadId,
          address: address,
          snippet: snippet,
          date: latestMessage.date,
          messageCount: messages.length,
          hasUnread: hasUnread,
          hasMms: hasMms,
        );
      }).toList();

      // Sort threads by date (newest first)
      _threads.sort((a, b) => b.date.compareTo(a.date));
      
      debugPrint('✅ Loaded ${_threads.length} threads (with MMS)');
    } catch (e) {
      debugPrint('❌ Error loading threads: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Query all MMS messages from native side
  Future<List<Map<String, dynamic>>> _getAllMmsMessages() async {
    try {
      final result = await _channel.invokeMethod('getAllMmsMessages', {'limit': 1000});
      return List<Map<String, dynamic>>.from(
        (result as List).map((item) => Map<String, dynamic>.from(item))
      );
    } catch (e) {
      debugPrint('❌ Error loading MMS: $e');
      return [];
    }
  }

  Future<List<models.SmsMessage>> loadMessagesForThread(int threadId) async {
    try {
      // Find the thread by threadId to get the address
      var thread = _threads.firstWhere(
        (t) => t.threadId == threadId,
        orElse: () => _threads.first,
      );
      
      String address = thread.address;
      String normalizedAddress = _normalizePhone(address);
      
      // Query SMS messages for this address
      final query = SmsQuery();
      List<SmsMessage> allSmsMessages = await query.querySms(
        address: address,
        count: 1000,
      );
      
      // Query MMS messages - match by threadId instead of address for group MMS support
      List<Map<String, dynamic>> allMmsMessages = await _getAllMmsMessages();
      debugPrint('🔍 Looking for MMS with threadId=$threadId');
      for (var mms in allMmsMessages) {
        debugPrint('   MMS ${mms['id']} has threadId=${mms['threadId']}, address=${mms['address']}');
      }
      List<Map<String, dynamic>> threadMmsMessages = allMmsMessages
          .where((mms) => (mms['threadId'] ?? 0) == threadId)
          .toList();
      
      debugPrint('📬 Loaded ${allSmsMessages.length} SMS + ${threadMmsMessages.length} MMS for thread $threadId (address: $address)');

      List<models.SmsMessage> messages = [];
      
      // Add SMS messages
      for (var sms in allSmsMessages) {
        messages.add(models.SmsMessage(
          id: sms.id ?? 0,
          address: sms.address ?? '',
          body: sms.body ?? '',
          date: sms.date ?? DateTime.now(),
          isRead: sms.isRead ?? false,
          type: sms.kind == SmsMessageKind.Sent ? 2 : 1,
          threadId: sms.threadId ?? 0,
          attachments: null,
        ));
      }
      
      // Add MMS messages
      for (var mms in threadMmsMessages) {
        debugPrint('🎯 Processing MMS ${mms['id']}: ${mms['parts']?.length ?? 0} parts');
        String body = '';
        List<models.MmsAttachment> mmsAttachments = [];
        
        List<dynamic> parts = mms['parts'] ?? [];
        for (var part in parts) {
          String contentType = part['contentType'] ?? '';
          debugPrint('   Part: $contentType, filePath=${part['filePath']}, contentUri=${part['contentUri']}');
          if (contentType.startsWith('text/') && part['text'] != null) {
            body = part['text'];
          } else if (contentType.startsWith('image/') || 
                     contentType.startsWith('video/') || 
                     contentType.startsWith('audio/')) {
            String? filePath = part['filePath'] ?? part['contentUri'];
            if (filePath != null) {
              debugPrint('   ✅ Adding attachment: $filePath');
              mmsAttachments.add(models.MmsAttachment(
                id: part['id'] ?? 0,
                contentType: contentType,
                filePath: filePath,
              ));
            } else {
              debugPrint('   ⚠️ Skipping attachment - no filePath or contentUri');
            }
          }
        }
        debugPrint('   Total attachments: ${mmsAttachments.length}');
        
        messages.add(models.SmsMessage(
          id: mms['id'] ?? 0,
          address: address,
          body: body.isEmpty ? '📷 Photo' : body,
          date: DateTime.fromMillisecondsSinceEpoch(mms['date'] ?? 0),
          isRead: true,
          type: mms['type'] ?? 1,
          threadId: mms['threadId'] ?? 0,
          attachments: mmsAttachments.isNotEmpty ? mmsAttachments : null,
          isMms: true, // Mark as MMS
        ));
      }

      // Sort by date (oldest first for chat display)
      messages.sort((a, b) => a.date.compareTo(b.date));
      
      debugPrint('✅ Returning ${messages.length} messages (SMS + MMS)');
      return messages;
    } catch (e) {
      debugPrint('❌ Error loading messages: $e');
      return [];
    }
  }

  Future<void> sendSms(String address, String body) async {
    try {
      debugPrint('📤 Sending SMS to $address');
      SmsSender sender = SmsSender();
      SmsMessage message = SmsMessage(address, body);
      
      // Listen for delivery status
      message.onStateChanged.listen((state) {
        if (state == SmsMessageState.Sent) {
          debugPrint('   ✅ SMS sent to $address');
        } else if (state == SmsMessageState.Delivered) {
          debugPrint('   ✅ SMS delivered to $address');
        }
      });
      
      await sender.sendSms(message);
      
      // CRITICAL: As the default SMS app, WE must write sent messages to the database!
      debugPrint('   💾 Writing sent SMS to database');
      await writeSmsToDatabase(
        address: address,
        body: body,
        date: DateTime.now().millisecondsSinceEpoch,
      );
      debugPrint('   ✅ SMS saved to database');
      
      // Wait a bit then refresh
      await Future.delayed(const Duration(milliseconds: 500));
      await loadThreads(); // Refresh after sending
    } catch (e) {
      debugPrint('❌ Error sending SMS: $e');
      rethrow;
    }
  }

  Future<void> sendMms(String address, String body, List<String> attachments) async {
    try {
      debugPrint('🚀 sendMms called with: address=$address, body=$body, attachments=${attachments.length}');
      
      if (attachments.isEmpty) {
        debugPrint('   No attachments, sending as SMS');
        // No attachments, send as regular SMS
        await sendSms(address, body);
        return;
      }

      debugPrint('   Sending MMS via native channel with ${attachments.length} attachment(s)');
      
      // Send MMS via native method channel (uses system compose intent)
      const channel = MethodChannel('com.example.sms_advanced/mms_channel');

      for (String filePath in attachments) {
        debugPrint('   📎 Attachment path: $filePath');
        final result = await channel.invokeMethod('sendMmsMessage', {
          'recipient': address,
          'message': body.isEmpty ? null : body,
          'filePath': filePath,
        });
        debugPrint('   ✅ MMS send result: $result');
      }

      // Wait a bit for the message to be written to the database
      await Future.delayed(const Duration(milliseconds: 500));
      await loadThreads(); // Refresh after sending
    } catch (e) {
      debugPrint('❌ Error sending MMS: $e');
      rethrow;
    }
  }

  Future<void> deleteThread(int threadId) async {
    try {
      debugPrint('🗑️ Deleting thread ID: $threadId');
      
      // Delete all messages in the thread (both SMS and MMS)
      List<models.SmsMessage> messages = await loadMessagesForThread(threadId);
      debugPrint('   Found ${messages.length} messages to delete');
      
      int smsDeleted = 0;
      int mmsDeleted = 0;
      
      for (var message in messages) {
        if (message.isMms) {
          // Delete MMS message
          debugPrint('   Deleting MMS ${message.id}');
          await _deleteMmsMessage(message.id);
          mmsDeleted++;
        } else {
          // Delete SMS message
          debugPrint('   Deleting SMS ${message.id}');
          await _remover.removeSmsById(message.id, threadId);
          smsDeleted++;
        }
      }
      
      debugPrint('✅ Deleted $smsDeleted SMS and $mmsDeleted MMS messages');
      
      // Delete the thread itself from the conversation list
      debugPrint('🗑️ Deleting thread entry from conversation list');
      const channel = MethodChannel('com.example.sms_advanced/mms_channel');
      await channel.invokeMethod('deleteThread', {'threadId': threadId});
      debugPrint('✅ Thread entry deleted');
      
      await loadThreads(); // Refresh after deleting
      notifyListeners();
      debugPrint('✅ Thread list refreshed');
    } catch (e, stackTrace) {
      debugPrint('❌ Error deleting thread: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }
  
  /// Delete MMS message by ID
  Future<void> _deleteMmsMessage(int mmsId) async {
    try {
      const channel = MethodChannel('com.example.sms_advanced/mms_channel');
      await channel.invokeMethod('deleteMms', {'mmsId': mmsId});
    } catch (e) {
      debugPrint('❌ Error deleting MMS: $e');
    }
  }
  
  /// Write SMS to database via platform channel
  /// This is required when we're the default SMS app
  Future<int> writeSmsToDatabase({
    required String address,
    required String body,
    required int date,
  }) async {
    try {
      const channel = MethodChannel('com.example.sms_advanced/mms_channel');
      final result = await channel.invokeMethod('writeSmsToDatabase', {
        'address': address,
        'body': body,
        'date': date,
      });
      return result ?? -1;
    } catch (e) {
      debugPrint('Error writing SMS to database: $e');
      rethrow;
    }
  }
}

