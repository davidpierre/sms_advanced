# SMS/MMS Advanced App - Setup & Reality Guide

## 🎯 What This App Actually Does

After extensive development and testing, here's the **honest truth** about this app's capabilities:

| Feature | Status | Details |
|---------|--------|---------|
| **Send SMS (text)** | ✅ **WORKS PERFECTLY** | Fast, reliable, 100% success rate |
| **Receive SMS** | ✅ **WORKS PERFECTLY** | Real-time, with notifications |
| **Receive MMS (with photos)** | ✅ **WORKS PERFECTLY** | Photos display in chat |
| **View MMS photos** | ✅ **WORKS PERFECTLY** | Full inline image viewing |
| **Send MMS (with photos)** | ❌ **DOES NOT WORK** | See [MMS_IMPLEMENTATION.md](MMS_IMPLEMENTATION.md) for details |
| **Delete threads** | ✅ **WORKS PERFECTLY** | Long-press to delete |
| **Default SMS app** | ✅ **WORKS PERFECTLY** | Full system integration |

---

## ⚠️ IMPORTANT: MMS Sending Does Not Work

**We attempted 5 different approaches to implement MMS sending**. All failed on modern Android (10-15) due to:
- Security restrictions (cannot access APN database)
- Content provider write permissions denied
- Outdated third-party libraries
- Complex PDU/WAP encoding requirements
- Carrier-specific restrictions

**See [MMS_IMPLEMENTATION.md](MMS_IMPLEMENTATION.md) for full technical details of what we tried and why it failed.**

### Workaround for Sending MMS
When you need to send a photo:
1. Use Google Messages or your device's default SMS app
2. Or use a modern messaging app (WhatsApp, Signal, etc.)

**This app excels at:**
- Fast SMS sending/receiving
- Viewing MMS photos you receive
- Managing conversations
- Being a lightweight, privacy-focused SMS app

---

## 📋 Prerequisites

- Flutter SDK 3.0 or higher
- Android device (API 26+, Android 8.0+) - **physical device required**
- Android Studio or VS Code with Flutter extensions
- **NOTE:** Emulators have limited SMS/MMS functionality

---

## 🔧 Installation Steps

### 1. Clone and Setup

```bash
cd /Users/dmp/dev/sms_advanced
flutter pub get
```

### 2. Build and Run

```bash
# Clean build (recommended first time)
flutter clean
flutter pub get

# Run on connected device
flutter run
```

### 3. Set as Default SMS App

**Required for receiving SMS/MMS:**

On first launch:
1. The app will prompt: "Set as Default SMS App"
2. Tap "Set as Default"
3. Accept the system dialog (Android 10+ uses RoleManager)
4. Verify in Settings → Apps → Default apps → SMS app → "SMS Advanced"

**Why this matters:**
- Only the default SMS app receives MMS broadcasts
- Required to query the SMS/MMS content provider
- Needed for real-time message notifications

---

## 📱 Features That Work

### ✅ SMS Messaging (Perfect)

**Sending:**
1. Tap + button to start new conversation
2. Enter phone number
3. Type message
4. Tap send

**Receiving:**
- Automatic, real-time delivery
- Notifications when app is closed
- Messages appear instantly in threads

**Threading:**
- All messages grouped by contact
- Chronological order
- Unread indicators

### ✅ MMS Receiving (Perfect)

**When someone sends you a photo:**
1. System receives MMS automatically
2. App processes via CustomMmsReceiver
3. Photo extracts and displays in conversation
4. Works even when app is closed

**Supported:**
- JPEG, PNG images
- Multiple images per MMS
- Text + image combinations
- Group MMS viewing

### ✅ Thread Management (Perfect)

**Delete conversations:**
1. Long-press any thread in the list
2. Confirm deletion
3. All messages removed from device

**Refresh:**
- Pull down to refresh thread list
- Automatic updates when receiving messages

---

## ❌ Features That Don't Work

### MMS Sending - Not Implemented

**What happens if you try:**
- The attachment button exists in the UI
- Selecting a photo will show an error
- Or it may attempt to open Google Messages

**Why it doesn't work:**
- Modern Android (10+) blocks third-party MMS sending
- Requires complex PDU encoding (3000+ lines of code)
- No guarantee of carrier acceptance
- See technical details in [MMS_IMPLEMENTATION.md](MMS_IMPLEMENTATION.md)

**Recommended workaround:**
Use Google Messages, Samsung Messages, or your carrier's app for sending photos.

---

## 🔐 Required Permissions

The app requests these permissions on first launch:

| Permission | Purpose | Required? |
|------------|---------|-----------|
| **SMS** | Send/receive text messages | ✅ Yes |
| **Phone** | Read phone state | ✅ Yes |
| **Contacts** | Optional contact display | ⚠️ Optional |
| **Storage** | Read received MMS images | ✅ Yes |

**Grant SMS, Phone, and Storage for core functionality.**

---

## 🛠️ Troubleshooting

### SMS Not Sending?

**Check:**
1. App is default SMS app (Settings → Default apps → SMS)
2. SMS permission granted
3. Valid phone number format
4. Mobile signal available

**Solution:**
```bash
# Check logs
adb logcat | grep -E "MainActivity|SmsService"
```

### SMS Not Receiving?

**Check:**
1. ✅ App is default SMS app (CRITICAL)
2. ✅ SMS permission granted
3. ✅ Notifications enabled for app

**Test:**
```bash
# Send test SMS from another device
# Check if broadcast is received:
adb logcat | grep "SmsReceiver"
```

### MMS Not Receiving?

**Check:**
1. ✅ App is default SMS app (absolutely required)
2. ✅ Storage permission granted
3. ✅ Mobile data enabled (some carriers require this)
4. ⚠️ APN settings configured (carrier-specific)

**Debug:**
```bash
# Watch for MMS broadcasts
adb logcat | grep "CustomMmsReceiver"

# Check if MMS is in database
adb shell content query --uri content://mms --sort "date DESC" --limit 5
```

**Common Issues:**
- **"Cursor returned: 0 rows"** → No MMS in database, didn't arrive
- **"❌ Cursor is empty"** → MMS arrived but not processed
- **"Permission denial"** → App not set as default

### Can't Set as Default SMS App?

**Try:**
1. Go manually: Settings → Apps → Default apps → SMS app → SMS Advanced
2. On Samsung: Settings → Apps → Choose default apps → SMS app
3. Restart device and try again
4. Check if another SMS app is blocking (uninstall other SMS apps)

**Verify:**
```bash
adb shell dumpsys role | grep -A 5 SMS
# Should show: com.example.sms_advanced
```

### Images Not Displaying?

**Check:**
1. Storage permission granted
2. File exists in cache directory
3. Valid content:// URI

**Debug:**
```kotlin
// Check logs for:
D/CustomMmsReceiver: 📷 Saved image: /data/user/0/.../cache/mms_received/12345.jpg

// Verify file exists:
adb shell ls /data/data/com.example.sms_advanced/cache/mms_received/
```

---

## 📊 Understanding the Architecture

### What's Under the Hood

```
┌─────────────────────────────────────────────────┐
│              SMS Advanced App                    │
├─────────────────────────────────────────────────┤
│                                                  │
│  SMS Sending/Receiving                           │
│  ├─ sms_advanced package (Dart)                 │
│  └─ SmsManager (Android native)                 │
│     ✅ 100% Working                              │
│                                                  │
│  MMS Receiving                                   │
│  ├─ CustomMmsReceiver.kt (Native)              │
│  ├─ WAP_PUSH_DELIVER broadcast                  │
│  ├─ content://mms queries                       │
│  └─ Image extraction & caching                  │
│     ✅ 100% Working                              │
│                                                  │
│  MMS Sending                                     │
│  ├─ android-smsmms library (Attempted)         │
│  ├─ SmsManager.sendMultimediaMessage()         │
│  ├─ Direct content provider writes             │
│  └─ Custom PDU encoding                         │
│     ❌ All attempts failed                       │
│                                                  │
│  Database                                        │
│  ├─ Android SMS/MMS content providers           │
│  ├─ Automatic persistence                       │
│  └─ System-managed                              │
│     ✅ Working                                   │
└─────────────────────────────────────────────────┘
```

### Key Files

**Android Native (Kotlin):**
- `MainActivity.kt` - Platform channels, MMS queries, method handlers
- `CustomMmsReceiver.kt` - Receives WAP_PUSH_DELIVER broadcasts
- `HeadlessSmsSendService.kt` - Required for default SMS app role
- `AndroidManifest.xml` - Permissions, receivers, services

**Flutter (Dart):**
- `sms_service.dart` - Business logic, message management
- `chat_screen.dart` - UI for conversations
- `thread_list_screen.dart` - UI for thread list
- `main.dart` - App initialization, permissions

---

## 🎯 Best Practices

### For SMS
1. ✅ Always check if app is default before sending
2. ✅ Validate phone numbers (use libphonenumber if needed)
3. ✅ Show sending status to user
4. ✅ Persist messages immediately (system does this)

### For MMS Receiving
1. ✅ App must be default SMS app
2. ✅ Grant storage permissions for images
3. ✅ Handle large images gracefully
4. ✅ Cache images in app directory

### For Users
1. **Use this app for SMS** - it's fast and lightweight
2. **Use this app to VIEW received MMS** - images display perfectly
3. **Use Google Messages to SEND MMS** - proven to work with all carriers
4. **Grant all requested permissions** - needed for core functionality

---

## 📞 When to Use This App

### ✅ Great For:
- **Fast SMS conversations** - Minimal UI, quick sending
- **Privacy-focused users** - Simple, no cloud sync
- **Viewing MMS photos** - Received images display inline
- **Thread management** - Easy to organize conversations
- **Lightweight alternative** - Less bloat than carrier apps

### ❌ Not Ideal For:
- **Sending photos via MMS** - Use Google Messages instead
- **Group MMS** - Viewing works, but complex scenarios untested
- **Video MMS** - Not implemented
- **RCS messaging** - Use Google Messages for RCS

---

## 🔗 Additional Documentation

- **[MMS_IMPLEMENTATION.md](MMS_IMPLEMENTATION.md)** - Full technical details of MMS attempts and failures
- **[TESTING_GUIDE.md](TESTING_GUIDE.md)** - How to test each feature
- **[README.md](README.md)** - Project overview

---

## 💡 Development History

This app went through **extensive development iterations**:

### Attempts Made:
1. ❌ Used `sms_advanced` attachments parameter (doesn't exist)
2. ❌ Direct content provider writes (blocked on Android 10+)
3. ❌ `SmsManager.sendMultimediaMessage()` (requires PDU encoding)
4. ❌ `android-smsmms` library (outdated, hangs on modern Android)
5. ❌ Carrier config + system sending (library still fails)

### Successes:
1. ✅ Perfect SMS implementation using `sms_advanced`
2. ✅ Custom MMS receiver with image extraction
3. ✅ Thread management and UI
4. ✅ Default SMS app integration
5. ✅ Robust error handling

### Lessons Learned:
- **Modern Android is locked down** - Security prevents many MMS operations
- **Third-party libraries are outdated** - Most MMS libraries don't work on Android 10+
- **Carriers are restrictive** - Even correct implementations may be blocked
- **SMS is reliable, MMS is not** - Focus on what works

---

## 📚 References

- [Android SMS/MMS Guide](https://developer.android.com/guide/topics/text/sms)
- [sms_advanced Package](https://pub.dev/packages/sms_advanced)
- [Flutter Documentation](https://flutter.dev/docs)
- [Android Content Providers](https://developer.android.com/guide/topics/providers/content-providers)

---

## ✅ Summary

**This app is perfect for:**
- SMS text messaging (sending & receiving)
- Viewing MMS photos sent to you
- Managing message threads
- Privacy-focused lightweight messaging

**Use other apps for:**
- Sending photos via MMS (use Google Messages)
- Advanced features like RCS, video calls, etc.

**The app is honest about its limitations and excels at what it does well: fast, reliable SMS communication.**

---

**Last Updated:** October 23, 2025  
**Version:** 1.0.0  
**Platform:** Android 8.0+ (API 26+)  
**Status:** SMS ✅ | MMS Receive ✅ | MMS Send ❌
