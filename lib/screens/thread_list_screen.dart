import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/sms_service.dart';
import '../services/mms_channel.dart';
import '../models/sms_thread.dart';
import 'chat_screen.dart';

class ThreadListScreen extends StatefulWidget {
  const ThreadListScreen({super.key});

  @override
  State<ThreadListScreen> createState() => _ThreadListScreenState();
}

class _ThreadListScreenState extends State<ThreadListScreen> {
  static const String _prefKeyAskedForDefault = 'has_asked_for_default_sms';

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final smsService = Provider.of<SmsService>(context, listen: false);
    await smsService.requestPermissions();
    
    // Check and prompt for default SMS app (only on first launch)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndPromptForDefaultSmsApp();
    });
    
    await smsService.loadThreads();
  }

  /// Check if app is default SMS app, and prompt user if:
  /// 1. App is NOT default, AND
  /// 2. We have never asked before
  Future<void> _checkAndPromptForDefaultSmsApp() async {
    debugPrint('🔍 Checking default SMS app status...');
    
    final mmsChannel = MmsChannel();
    final prefs = await SharedPreferences.getInstance();
    
    // Check if we're already the default SMS app
    final isDefault = await mmsChannel.isDefaultSmsApp();
    debugPrint('   isDefault: $isDefault');
    if (isDefault) {
      debugPrint('✅ App is already the default SMS app');
      return;
    }
    
    // Check if we've already asked the user before
    final hasAskedBefore = prefs.getBool(_prefKeyAskedForDefault) ?? false;
    debugPrint('   hasAskedBefore: $hasAskedBefore');
    if (hasAskedBefore) {
      debugPrint('⏭️ User was already asked before, not prompting again');
      return;
    }
    
    // This is the first time we're asking - show the dialog
    debugPrint('📱 First launch: prompting user to set as default SMS app');
    await _showDefaultSmsDialog();
    
    // Mark that we've asked (regardless of their choice)
    await prefs.setBool(_prefKeyAskedForDefault, true);
    debugPrint('💾 Saved preference: user has been asked');
  }

  Future<void> _showDefaultSmsDialog() async {
    if (!mounted) return;
    
    final shouldShow = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Set as Default SMS App'),
        content: const Text(
          'To send and receive SMS/MMS messages, this app needs to be set as your default SMS app. '
          'This is REQUIRED for MMS to work properly.\n\n'
          'You can change it back anytime in your device Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Set as Default'),
          ),
        ],
      ),
    );

    if (shouldShow == true && mounted) {
      await _requestDefaultSmsApp();
    } else {
      debugPrint('❌ User declined to set as default SMS app');
    }
  }

  Future<void> _requestDefaultSmsApp() async {
    final mmsChannel = MmsChannel();
    final accepted = await mmsChannel.requestDefaultSmsApp();
    
    if (accepted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Set as default SMS app! MMS will now work.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('⚠️ Not set as default. MMS will not work.'),
            backgroundColor: Colors.orange,
            action: SnackBarAction(
              label: 'Try Again',
              onPressed: () => _requestDefaultSmsApp(),
            ),
          ),
        );
      }
    }
  }

  Future<void> _showDeleteConfirmation(SmsThread thread) async {
    debugPrint('🔴 Long-press detected! Thread ID: ${thread.threadId}, Address: ${thread.address}');
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Conversation'),
        content: Text('Delete conversation with ${thread.address}?\n\nThread ID: ${thread.threadId}'),
        actions: [
          TextButton(
            onPressed: () {
              debugPrint('❌ Delete cancelled');
              Navigator.pop(context, false);
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              debugPrint('✅ Delete confirmed!');
              Navigator.pop(context, true);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      debugPrint('🚀 Starting delete process for thread ${thread.threadId}...');
      
      // Show progress dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      try {
        final smsService = Provider.of<SmsService>(context, listen: false);
        debugPrint('📞 Calling smsService.deleteThread(${thread.threadId})');
        await smsService.deleteThread(thread.threadId);
        debugPrint('✅ Delete completed successfully!');
        
        if (mounted) {
          Navigator.pop(context); // Close progress dialog
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Conversation deleted')),
          );
        }
      } catch (e) {
        debugPrint('❌ Error during delete: $e');
        if (mounted) {
          Navigator.pop(context); // Close progress dialog
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting conversation: $e')),
          );
        }
      }
    } else {
      debugPrint('⚠️ Delete not executed. confirmed=$confirmed, mounted=$mounted');
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(date.year, date.month, date.day);

    if (messageDate == today) {
      return DateFormat.jm().format(date);
    } else if (messageDate == yesterday) {
      return 'Yesterday';
    } else if (now.difference(date).inDays < 7) {
      return DateFormat.E().format(date);
    } else {
      return DateFormat.MMMd().format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<SmsService>(context, listen: false).loadThreads();
            },
          ),
        ],
      ),
      body: Consumer<SmsService>(
        builder: (context, smsService, child) {
          if (smsService.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (smsService.threads.isEmpty) {
            return const Center(
              child: Text(
                'No messages yet',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => smsService.loadThreads(),
            child: ListView.builder(
              itemCount: smsService.threads.length,
              itemBuilder: (context, index) {
                final thread = smsService.threads[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: Text(
                      thread.address.isNotEmpty ? thread.address[0] : '?',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(
                    thread.address,
                    style: TextStyle(
                      fontWeight: thread.hasUnread ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(
                    thread.snippet,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: thread.hasUnread ? FontWeight.w500 : FontWeight.normal,
                    ),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatDate(thread.date),
                        style: TextStyle(
                          fontSize: 12,
                          color: thread.hasUnread
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey,
                        ),
                      ),
                      if (thread.hasUnread)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.circle,
                            size: 8,
                            color: Colors.white,
                          ),
                        ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(
                          threadId: thread.threadId,
                          address: thread.address,
                        ),
                      ),
                    ).then((_) => smsService.loadThreads());
                  },
                  onLongPress: () => _showDeleteConfirmation(thread),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ChatScreen(
                threadId: 0,
                address: '',
              ),
            ),
          ).then((_) {
            Provider.of<SmsService>(context, listen: false).loadThreads();
          });
        },
        child: const Icon(Icons.message),
      ),
    );
  }
}

