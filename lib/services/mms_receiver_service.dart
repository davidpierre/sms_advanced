import 'dart:async';
import 'package:flutter/services.dart';

class MmsReceiverService {
  static const EventChannel _mmsEventChannel = EventChannel('sms_advanced/mms_receiver');
  
  Stream<MmsMessage>? _mmsStream;
  
  /// Get stream of incoming MMS messages
  Stream<MmsMessage> get onMmsReceived {
    _mmsStream ??= _mmsEventChannel.receiveBroadcastStream().map((event) {
      return MmsMessage.fromMap(Map<String, dynamic>.from(event));
    });
    return _mmsStream!;
  }
}

class MmsMessage {
  final int id;
  final String address;
  final DateTime date;
  final List<MmsPart> parts;
  
  MmsMessage({
    required this.id,
    required this.address,
    required this.date,
    required this.parts,
  });
  
  factory MmsMessage.fromMap(Map<String, dynamic> map) {
    List<MmsPart> parts = [];
    if (map['parts'] != null) {
      parts = (map['parts'] as List).map((part) {
        return MmsPart.fromMap(Map<String, dynamic>.from(part));
      }).toList();
    }
    
    return MmsMessage(
      id: map['id'] ?? 0,
      address: map['address'] ?? '',
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] ?? 0),
      parts: parts,
    );
  }
  
  /// Get text content from MMS parts
  String get textContent {
    for (var part in parts) {
      if (part.isText && part.text != null) {
        return part.text!;
      }
    }
    return '';
  }
  
  /// Get all image file paths from MMS parts
  List<String> get imageFilePaths {
    return parts
        .where((part) => part.isImage && part.filePath != null)
        .map((part) => part.filePath!)
        .toList();
  }
  
  /// Check if MMS has any images
  bool get hasImages => imageFilePaths.isNotEmpty;
}

class MmsPart {
  final int id;
  final String contentType;
  final String? text;
  final String? filePath;
  
  MmsPart({
    required this.id,
    required this.contentType,
    this.text,
    this.filePath,
  });
  
  factory MmsPart.fromMap(Map<String, dynamic> map) {
    return MmsPart(
      id: map['id'] ?? 0,
      contentType: map['contentType'] ?? '',
      text: map['text'],
      filePath: map['filePath'],
    );
  }
  
  bool get isText => contentType.startsWith('text/');
  bool get isImage => contentType.startsWith('image/');
  bool get isVideo => contentType.startsWith('video/');
  bool get isAudio => contentType.startsWith('audio/');
}

