# 🚀 Quick Start Guide

## What You Have

A **COMPLETE SMS & MMS app** with full photo support built using Flutter and `sms_advanced 1.1.0`.

## ✅ MMS Features Implemented

### Sending Photos (MMS)
- ✅ Attach photos from gallery
- ✅ Take photos with camera  
- ✅ Multiple photo attachments
- ✅ Preview before sending
- ✅ Text + photos in one message

### Receiving Photos (MMS)
- ✅ Automatic MMS reception
- ✅ Display images inline in chat
- ✅ Show MMS indicator in thread list
- ✅ Handle text-only or image-only MMS

## 📱 Run the App

```bash
# 1. Get dependencies
flutter pub get

# 2. Run on device (requires real Android device)
flutter run

# 3. When app opens:
#    - Grant ALL permissions
#    - Set as default SMS app (Settings → Default apps)
```

## 🎯 Test MMS

### Send Photo MMS
1. Open conversation
2. Tap 📎 button (bottom left)
3. Choose "Gallery" or "Camera"
4. Select photo
5. Tap send
6. **Photo sent as MMS!** ✅

### Receive Photo MMS
1. Have someone send you an MMS with photo
2. App receives automatically
3. Open conversation
4. **Photo displays inline!** ✅

## 📋 Files Overview

```
sms_advanced/
├── lib/
│   ├── main.dart                    # App entry, SMS receiver
│   ├── models/
│   │   ├── sms_message.dart         # With attachments field
│   │   └── sms_thread.dart          # With MMS indicator
│   ├── services/
│   │   └── sms_service.dart         # SMS/MMS logic
│   ├── screens/
│   │   ├── thread_list_screen.dart  # Conversations list
│   │   └── chat_screen.dart         # Chat with photo attachments
│   └── utils/
│       └── default_sms_helper.dart  # Default app setup
├── android/
│   ├── app/src/main/
│   │   ├── AndroidManifest.xml      # MMS permissions & receivers
│   │   └── kotlin/
│   │       ├── SmsReceiver.kt       # SMS receiver
│   │       ├── MmsReceiver.kt       # MMS receiver ← KEY!
│   │       └── HeadlessSmsSendService.kt
│   └── build.gradle
├── pubspec.yaml                     # Dependencies
├── README.md                        # Overview
├── SETUP_AND_MMS_GUIDE.md          # Detailed guide
├── MMS_FEATURES.md                 # Technical MMS docs
└── QUICK_START.md                  # This file
```

## 🔑 Critical MMS Components

### ⚠️ IMPORTANT: Hybrid MMS Implementation

This app uses **TWO approaches** for complete MMS support:
- **Sending MMS**: `sms_advanced` package (works great!)
- **Receiving MMS**: Custom native Android code (queries content://mms)

### 1. Android Manifest (AndroidManifest.xml)
```xml
<!-- MMS Permissions ✅ -->
<uses-permission android:name="android.permission.RECEIVE_MMS"/>
<uses-permission android:name="android.permission.RECEIVE_WAP_PUSH"/>
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>

<!-- MMS Receiver ✅ -->
<receiver android:name=".MmsReceiver" ...>
    <action android:name="android.provider.Telephony.WAP_PUSH_DELIVER"/>
    <data android:mimeType="application/vnd.wap.mms-message"/>
</receiver>
```

### 2. MMS Receiver (MmsReceiver.kt) - Custom Native Code
```kotlin
class MmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Queries content://mms for MMS message
        // Queries content://mms/part for images
        // Sends to Flutter via EventChannel ✅
    }
}
```

### 3. Sending MMS (sms_service.dart) - sms_advanced Package
```dart
await sender.sendSms(
  message, 
  attachments: imagePaths  // ← Makes it MMS! ✅
);
```

### 4. Receiving MMS (mms_receiver_service.dart) - Custom Flutter Service
```dart
// Listen to custom EventChannel
_mmsReceiver.onMmsReceived.listen((MmsMessage mms) {
  // MMS with image file paths ✅
  List<String> images = mms.imageFilePaths;
});
```

### 5. Display MMS (chat_screen.dart)
```dart
// Show images inline
if (message.hasMmsAttachments) {
  Image.file(File(imagePath))  // ✅
}
```

## ⚠️ Requirements

1. **Android Device** - Real device (emulators limited)
2. **Android 8.0+** - API 26 or higher
3. **Default SMS App** - MUST be set as default
4. **Mobile Data** - Required for MMS
5. **Permissions** - Grant all when prompted

## 🎨 UI Features

- **Thread List**: Shows all conversations, 📷 for MMS
- **Chat Screen**: iMessage-style bubbles, inline images
- **Attachment Button**: 📎 opens gallery/camera picker
- **Image Preview**: Thumbnails shown before sending
- **Long Press**: Delete entire conversation

## 📚 Documentation

- **README.md** - Project overview
- **SETUP_AND_MMS_GUIDE.md** - Complete setup & troubleshooting
- **MMS_FEATURES.md** - Technical MMS implementation details
- **QUICK_START.md** - This file

## ✅ Checklist

Before testing MMS:
- [ ] Run `flutter pub get`
- [ ] Deploy to real Android device
- [ ] Grant SMS permission
- [ ] Grant storage/media permission
- [ ] Grant camera permission
- [ ] Set as default SMS app in Settings
- [ ] Enable mobile data
- [ ] Test sending photo to yourself
- [ ] Test receiving photo from another device

## 💡 Pro Tips

1. **Test locally first** - Send MMS to your own number from another device
2. **Check file size** - Large images auto-compress (carrier limits 300KB-1MB)
3. **Use mobile data** - WiFi alone often doesn't work for MMS
4. **One feature at a time** - Test SMS first, then add MMS
5. **Check logs** - Run `flutter logs` to see errors

## 🐛 Quick Troubleshooting

**MMS not sending?**
→ Check: Default SMS app, mobile data, file size

**MMS not receiving?**  
→ Check: Default SMS app, MmsReceiver in manifest, permissions

**Images not showing?**
→ Check: Storage permission, file paths, app cache

## 🎉 You're Ready!

Your app has **COMPLETE MMS functionality**:
- ✅ Send photos (gallery or camera)
- ✅ Receive photos (automatic)
- ✅ Display photos (inline in chat)
- ✅ Multiple attachments
- ✅ MMS indicators

Just run `flutter pub get` and `flutter run`!

---

**Built with [sms_advanced 1.1.0](https://pub.dev/packages/sms_advanced)**

