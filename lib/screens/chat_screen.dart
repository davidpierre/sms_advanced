import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/sms_message.dart';
import '../services/sms_service.dart';

class ChatScreen extends StatefulWidget {
  final int threadId;
  final String address;

  const ChatScreen({
    super.key,
    required this.threadId,
    required this.address,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  List<SmsMessage> _messages = [];
  final List<XFile> _attachments = [];
  bool _isLoading = false;
  bool _isNewConversation = false;
  SmsService? _smsService;

  @override
  void initState() {
    super.initState();
    _isNewConversation = widget.threadId == 0;
    if (!_isNewConversation) {
      _loadMessages();
    } else {
      _addressController.text = widget.address;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Listen to SmsService changes and reload messages
    if (_smsService == null) {
      _smsService = Provider.of<SmsService>(context);
      _smsService!.addListener(_onMessagesUpdated);
    }
  }

  void _onMessagesUpdated() {
    // Reload messages when the service notifies of changes
    debugPrint('🔄 ChatScreen: Service updated, reloading messages...');
    if (!_isNewConversation && mounted) {
      _loadMessages();
    }
  }

  Future<void> _loadMessages() async {
    setState(() => _isLoading = true);
    final smsService = Provider.of<SmsService>(context, listen: false);
    final messages = await smsService.loadMessagesForThread(widget.threadId);
    
    if (mounted) {
      setState(() {
        _messages = messages;
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _attachments.add(image);
      });
    }
  }

  Future<void> _takePicture() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      setState(() {
        _attachments.add(photo);
      });
    }
  }

  void _removeAttachment(int index) {
    setState(() {
      _attachments.removeAt(index);
    });
  }

  Future<void> _sendMessage() async {
    debugPrint('📤 _sendMessage called');
    final message = _messageController.text.trim();
    final address = _isNewConversation
        ? _addressController.text.trim()
        : widget.address;

    debugPrint('   Message: "$message"');
    debugPrint('   Address: $address');
    debugPrint('   Attachments: ${_attachments.length}');

    if (message.isEmpty && _attachments.isEmpty) {
      debugPrint('   ⚠️ Empty message and no attachments, returning');
      return;
    }
    if (address.isEmpty) {
      debugPrint('   ⚠️ Empty address');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a phone number')),
      );
      return;
    }

    final smsService = Provider.of<SmsService>(context, listen: false);

    try {
      if (_attachments.isNotEmpty) {
        // Send MMS with attachments
        debugPrint('   🖼️ Sending MMS with ${_attachments.length} attachment(s)');
        final attachmentPaths = _attachments.map((f) => f.path).toList();
        await smsService.sendMms(address, message, attachmentPaths);
      } else {
        // Send SMS
        debugPrint('   💬 Sending SMS');
        await smsService.sendSms(address, message);
      }

      debugPrint('   ✅ Message sent, clearing UI');
      _messageController.clear();
      setState(() {
        _attachments.clear();
      });

      if (!_isNewConversation) {
        await _loadMessages();
      } else {
        // After sending first message, navigate back
        if (mounted) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      debugPrint('   ❌ Error in _sendMessage: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending message: $e')),
        );
      }
    }
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take a picture'),
                onTap: () {
                  Navigator.pop(context);
                  _takePicture();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatMessageTime(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(date.year, date.month, date.day);

    if (messageDate == today) {
      return DateFormat.jm().format(date);
    } else {
      return DateFormat('MMM d, h:mm a').format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNewConversation ? 'New Message' : widget.address),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          if (_isNewConversation)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                keyboardType: TextInputType.phone,
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? const Center(
                        child: Text(
                          'No messages yet',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        reverse: true,
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _messages[_messages.length - 1 - index];
                          final isMe = message.isSent;

                          return Align(
                            alignment: isMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.of(context).size.width * 0.75,
                              ),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.grey[300],
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Show MMS image attachments
                                  if (message.hasMmsAttachments)
                                    ...message.attachments!.map((attachment) {
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 8),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: _buildAttachmentImage(attachment),
                                        ),
                                      );
                                    }),
                                  // Show message text
                                  if (message.body.isNotEmpty)
                                    Text(
                                      message.body,
                                      style: TextStyle(
                                        color: isMe ? Colors.white : Colors.black87,
                                        fontSize: 15,
                                      ),
                                    ),
                                  const SizedBox(height: 4),
                                  // Show timestamp
                                  Text(
                                    _formatMessageTime(message.date),
                                    style: TextStyle(
                                      color: isMe ? Colors.white70 : Colors.black54,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            if (_attachments.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  border: Border(
                    top: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                child: SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _attachments.length,
                    itemBuilder: (context, index) {
                      final attachment = _attachments[index];
                      return Stack(
                        children: [
                          Container(
                            margin: const EdgeInsets.only(right: 8.0),
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8.0),
                              image: DecorationImage(
                                image: FileImage(File(attachment.path)),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: GestureDetector(
                              onTap: () => _removeAttachment(index),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  if (_isNewConversation)
                    Expanded(
                      child: TextField(
                        controller: _addressController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          hintText: 'Recipient',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ),
                  if (_isNewConversation) const SizedBox(width: 8.0),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  IconButton(
                    icon: const Icon(Icons.photo_library),
                    onPressed: _pickImage,
                  ),
                  IconButton(
                    icon: const Icon(Icons.camera_alt),
                    onPressed: _takePicture,
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    color: Theme.of(context).colorScheme.primary,
                    onPressed: _sendMessage,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
  }

  Widget _buildAttachmentImage(MmsAttachment attachment) {
    // Check if it's a content URI
    if (attachment.filePath.startsWith('content://')) {
      return FutureBuilder<Uint8List?>(
        future: _loadImageFromContentUri(attachment.filePath),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Container(
              width: 200,
              height: 150,
              color: Colors.grey[300],
              child: const Center(child: CircularProgressIndicator()),
            );
          }
          
          if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
            return Container(
              width: 200,
              height: 150,
              color: Colors.grey[300],
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.broken_image, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  Text(
                    'Failed to load image',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            );
          }
          
          return Image.memory(
            snapshot.data!,
            width: 200,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: 200,
                height: 150,
                color: Colors.grey[400],
                child: const Icon(
                  Icons.broken_image,
                  color: Colors.grey,
                  size: 50,
                ),
              );
            },
          );
        },
      );
    } else {
      // It's a file path
      return Image.file(
        File(attachment.filePath),
        width: 200,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: 200,
            height: 150,
            color: Colors.grey[400],
            child: const Icon(
              Icons.broken_image,
              color: Colors.grey,
              size: 50,
            ),
          );
        },
      );
    }
  }

  Future<Uint8List?> _loadImageFromContentUri(String contentUri) async {
    try {
      debugPrint('📸 Loading image from: $contentUri');
      const platform = MethodChannel('com.example.sms_advanced/mms_channel');
      final Uint8List? imageBytes = await platform.invokeMethod('readContentUri', {'uri': contentUri});
      if (imageBytes != null) {
        debugPrint('   ✅ Loaded ${imageBytes.length} bytes');
      } else {
        debugPrint('   ⚠️ No bytes returned');
      }
      return imageBytes;
    } catch (e) {
      debugPrint('   ❌ Error loading image from content URI: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _smsService?.removeListener(_onMessagesUpdated);
    _messageController.dispose();
    _addressController.dispose();
    super.dispose();
  }
}

