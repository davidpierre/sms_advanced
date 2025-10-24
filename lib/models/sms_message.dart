class SmsMessage {
  final int id;
  final String address;
  final String body;
  final DateTime date;
  final bool isRead;
  final int type; // 1 = received, 2 = sent
  final int threadId;
  final List<MmsAttachment>? attachments; // For MMS attachments
  final bool isMms; // Explicitly track if this is an MMS message

  SmsMessage({
    required this.id,
    required this.address,
    required this.body,
    required this.date,
    required this.isRead,
    required this.type,
    required this.threadId,
    this.attachments,
    this.isMms = false, // Default to SMS
  });

  bool get isSent => type == 2;
  bool get isReceived => type == 1;
  bool get hasMmsAttachments => attachments != null && attachments!.isNotEmpty;
}

class MmsAttachment {
  final int id;
  final String contentType;
  final String filePath; // Can be file:// or content:// URI

  MmsAttachment({
    required this.id,
    required this.contentType,
    required this.filePath,
  });

  bool get isImage => contentType.startsWith('image/');
  bool get isVideo => contentType.startsWith('video/');
  bool get isAudio => contentType.startsWith('audio/');
}

