class SmsThread {
  final int threadId;
  final String address;
  final String snippet;
  final DateTime date;
  final int messageCount;
  final bool hasUnread;
  final bool hasMms;

  SmsThread({
    required this.threadId,
    required this.address,
    required this.snippet,
    required this.date,
    required this.messageCount,
    required this.hasUnread,
    this.hasMms = false,
  });
}

