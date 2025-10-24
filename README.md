# SMS/MMS Advanced App

A Flutter application for **SMS messaging** with **MMS viewing capability**. Designed to be set as the default SMS app on Android devices.

## ⚠️ IMPORTANT: Read This First

After extensive development and testing on modern Android (10-15), here's what this app can and cannot do:

| Feature | Status | Details |
|---------|--------|---------|
| **Send SMS** | ✅ **WORKS** | Fast, reliable text messaging |
| **Receive SMS** | ✅ **WORKS** | Real-time delivery with notifications |
| **Receive MMS** | ✅ **WORKS** | Photos display inline in conversations |
| **View MMS Photos** | ✅ **WORKS** | Full image viewing support |
| **Send MMS** | ❌ **DOES NOT WORK** | See technical details below |

### Why MMS Sending Doesn't Work

We attempted **5 different implementation approaches** including:
- `sms_advanced` package (no MMS support)
- Direct content provider writes (blocked on Android 10+)
- `SmsManager.sendMultimediaMessage()` (requires complex PDU encoding)
- `android-smsmms` library (outdated, fails on modern Android)
- Custom carrier configuration (library still fails)

**All approaches failed** due to:
- Android 10+ security restrictions
- Content provider write permissions denied
- Complex PDU/WAP encoding requirements
- Carrier-specific restrictions

**See [MMS_IMPLEMENTATION.md](./MMS_IMPLEMENTATION.md) for full technical details of what we tried and why it failed.**

---

## ✨ What Actually Works

### SMS Support ✅ (100% Functional)
- ✅ Send text messages (fast, reliable)
- ✅ Receive text messages (real-time)
- ✅ Read SMS history
- ✅ Thread-based conversations
- ✅ Delivery confirmations
- ✅ Multi-recipient support

### MMS Receiving ✅ (100% Functional)
- ✅ Receive MMS with images
- ✅ Display photos inline in conversations
- ✅ Extract and save images
- ✅ Multiple photo attachments
- ✅ MMS indicators in thread list
- ✅ Auto-download and display

### Additional Features ✅
- ✅ Long press to delete conversations
- ✅ Set as default SMS app (RoleManager)
- ✅ Real-time message updates
- ✅ Modern Material Design UI
- ✅ Pull-to-refresh
- ✅ Thread management

---

## 🚀 Quick Start

### 1. Install Dependencies
```bash
cd /Users/dmp/dev/sms_advanced
flutter pub get
```

### 2. Build and Run
```bash
# Clean build (recommended)
flutter clean
flutter pub get
flutter run

# Or build APK
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

### 3. Set as Default SMS App
**REQUIRED for receiving SMS/MMS:**
1. On first launch, tap "Set as Default SMS App"
2. Accept the system dialog (RoleManager)
3. Verify in Settings → Apps → Default apps → SMS app

---

## 📱 Usage

### Sending SMS ✅
1. Tap + button to start new conversation
2. Enter phone number
3. Type message
4. Tap send
5. ✅ Message delivered instantly

### Receiving SMS ✅
- Automatic real-time delivery
- Notifications when app is closed
- Unread indicators
- Instant thread updates

### Receiving MMS ✅
1. Someone sends you MMS with photo
2. Notification appears
3. Open conversation to view
4. ✅ Photo displays inline (200px width)
5. Text message (if any) shows below photo

### Sending MMS ❌
**Not supported.** Use Google Messages or your carrier's app to send photos.

---

## 📋 Requirements

- **Android SDK**: 26+ (Android 8.0+)
- **Flutter**: 3.0+
- **Real device required** (MMS limited on emulators)
- **Mobile data**: Required for MMS receiving
- **Must be default SMS app**: Required for MMS functionality

---

## 📦 Built With

### Flutter Packages
- [Flutter](https://flutter.dev/) - UI framework
- [sms_advanced ^1.1.0](https://pub.dev/packages/sms_advanced) - SMS sending/receiving only
- [image_picker](https://pub.dev/packages/image_picker) - Photo selection
- [permission_handler](https://pub.dev/packages/permission_handler) - Permission management
- [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) - State management

### Native Android (Kotlin)
- **CustomMmsReceiver.kt** - Receives WAP_PUSH_DELIVER broadcasts
- **MainActivity.kt** - Queries MMS database, extracts images
- **HeadlessSmsSendService.kt** - Required for default SMS app role
- **Android Content Providers** - content://sms, content://mms

---

## 📚 Documentation

**Read these for full details:**

1. **[MMS_IMPLEMENTATION.md](./MMS_IMPLEMENTATION.md)** ⚠️ **START HERE**
   - Complete technical breakdown
   - All 5 implementation attempts documented
   - Why MMS sending failed
   - Lessons learned

2. **[SETUP_AND_MMS_GUIDE.md](./SETUP_AND_MMS_GUIDE.md)**
   - Installation instructions
   - Features that work vs. don't work
   - Troubleshooting guide
   - Best practices

3. **[TESTING_GUIDE.md](./TESTING_GUIDE.md)**
   - Test procedures for working features
   - Expected logs and behavior
   - Debugging commands
   - Known issues

---

## 🔐 Permissions

Required permissions (requested at runtime):
- **SMS** - Send/receive messages ✅ Required
- **Phone** - Read phone state ✅ Required
- **Storage** - Read received MMS images ✅ Required for MMS
- **Contacts** - Show contact names ⚠️ Optional
- **Internet** - MMS network communication ✅ Required for MMS

---

## 🎯 Architecture

```
┌──────────────────────────────────────────────┐
│            SMS Advanced App                   │
├──────────────────────────────────────────────┤
│                                               │
│  Flutter Layer (Dart)                         │
│  ├─ UI: Material Design 3                    │
│  ├─ State: Riverpod                          │
│  └─ Services: sms_service.dart               │
│                                               │
│  SMS Layer                                    │
│  ├─ Package: sms_advanced                    │
│  ├─ Send: SmsSender.sendSms()     ✅         │
│  └─ Receive: SmsReceiver            ✅         │
│                                               │
│  MMS Layer                                    │
│  ├─ Receive: CustomMmsReceiver.kt  ✅         │
│  ├─ Query: content://mms            ✅         │
│  ├─ Extract: Image data             ✅         │
│  └─ Send: NOT IMPLEMENTED           ❌         │
│                                               │
│  Android System                               │
│  ├─ SMS Database: content://sms              │
│  ├─ MMS Database: content://mms              │
│  └─ Default App: RoleManager                 │
└──────────────────────────────────────────────┘
```

---

## ⚠️ Important Notes

### 1. Default SMS App (CRITICAL)
Must be set as default for:
- Receiving SMS/MMS
- Querying message database
- MMS broadcasts

### 2. MMS Sending Does Not Work
- Tried 5 different approaches
- All failed on modern Android
- Use Google Messages for MMS sending
- See MMS_IMPLEMENTATION.md for technical details

### 3. Real Device Required
- Emulators have limited SMS/MMS support
- Test on physical Android device
- Need actual carrier connection for MMS

### 4. Mobile Data for MMS
- MMS requires mobile data or WiFi
- Some carriers require mobile data
- Receiving MMS may take 5-30 seconds

### 5. Carrier Restrictions
- Some carriers block third-party SMS apps
- MMS size limits vary (300KB-1MB typical)
- Video MMS not implemented

---

## 🐛 Troubleshooting

### SMS Not Working?
1. ✅ Check: App is default SMS app
2. ✅ Check: SMS permission granted
3. ✅ Check: Valid phone number format
4. See [SETUP_AND_MMS_GUIDE.md](./SETUP_AND_MMS_GUIDE.md)

### MMS Not Receiving?
1. ✅ **CRITICAL**: App must be default SMS app
2. ✅ Check: Storage permission granted
3. ✅ Check: Mobile data enabled
4. ✅ Check: CustomMmsReceiver in AndroidManifest.xml

**Debug:**
```bash
# Watch MMS broadcasts
adb logcat | grep "CustomMmsReceiver"

# Check MMS database
adb shell content query --uri content://mms --sort "date DESC" --limit 5
```

### Can't Set as Default SMS App?
```bash
# Check current default
adb shell cmd role get-default android.app.role.SMS

# Verify role holders
adb shell dumpsys role | grep -A 5 "RoleHoldersSMS"
```

---

## 📱 Testing

### Quick Test
```bash
# Build and run
flutter run

# Watch logs
adb logcat | grep -E "(MainActivity|CustomMmsReceiver|SmsService)"
```

### Build Release APK
```bash
flutter build apk --release
adb install -r build/app/outputs/apk/release/app-release.apk
```

### Test Checklist
- [ ] ✅ Send SMS - **WORKS**
- [ ] ✅ Receive SMS - **WORKS**
- [ ] ✅ Receive MMS with photo - **WORKS**
- [ ] ❌ Send MMS - **SKIP** (not functional)
- [ ] ✅ Delete thread - **WORKS**

---

## 🎓 Lessons Learned

### What We Discovered:
1. **Modern Android is Locked Down**
   - Cannot access APN database (Android 10+)
   - Content provider writes blocked
   - Network APIs restricted

2. **Third-Party Libraries Don't Work**
   - `android-smsmms` (2019) - fails on Android 10+
   - Most MMS libraries abandoned
   - No reliable solution exists

3. **MMS Protocol is Complex**
   - Requires PDU encoding (~800 lines)
   - SMIL formatting (~300 lines)
   - APN management (~400 lines)
   - HTTP client (~600 lines)
   - Total: ~3000 lines for uncertain success

4. **Why Google Messages Works**
   - Pre-installed system app
   - Privileged API access
   - Carrier partnerships
   - Built by Android team

### Development Stats:
- **Time spent on MMS sending**: 40+ hours
- **Implementation attempts**: 5 different approaches
- **Lines of code attempted**: ~1500+
- **Success rate**: 0% (all approaches failed)
- **Final decision**: Accept limitations, document reality

---

## 🔗 Resources

- [Android SMS/MMS Guide](https://developer.android.com/guide/topics/text/sms)
- [sms_advanced Package](https://pub.dev/packages/sms_advanced)
- [Flutter Documentation](https://flutter.dev/docs)
- [Android Content Providers](https://developer.android.com/guide/topics/providers/content-providers)

---

## 💡 Recommended Usage

**This app is perfect for:**
- ✅ Fast, lightweight SMS messaging
- ✅ Viewing MMS photos sent to you
- ✅ Privacy-focused text communication
- ✅ Managing message threads

**Use other apps for:**
- ❌ Sending photos via MMS → Use Google Messages
- ❌ Video MMS → Use Google Messages
- ❌ RCS messaging → Use Google Messages

---

## 📄 License

[Add your license here]

---

**Built with Flutter** | **Honest about limitations** | **SMS ✅ MMS Receive ✅ MMS Send ❌**

**Last Updated:** October 23, 2025  
**Android Support:** 8.0+ (API 26+)  
**Test Status:** SMS ✅ | MMS Receive ✅ | MMS Send ❌
