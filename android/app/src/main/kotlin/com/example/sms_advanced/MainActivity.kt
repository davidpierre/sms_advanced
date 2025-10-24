package com.example.sms_advanced

import android.app.Activity
import android.app.role.RoleManager
import android.content.Intent
import android.os.Build
import android.provider.Telephony
import androidx.annotation.NonNull
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.telephony.SmsManager
import android.net.Uri
import android.util.Log
import java.io.File

class MainActivity: FlutterFragmentActivity() {
    private val CHANNEL = "com.example.sms_advanced/mms_channel"
    private val REQUEST_CODE_SET_DEFAULT = 42
    private var pendingDefaultSmsResult: MethodChannel.Result? = null
    
    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Register MMS plugin for receiving MMS messages
        flutterEngine.plugins.add(MmsPlugin())
        
        // Set up Platform Channel for MMS operations
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestDefaultSmsApp" -> {
                    requestDefaultSmsApp(result)
                }
                "isDefaultSmsApp" -> {
                    val isDefault = isDefaultSmsApp()
                    result.success(isDefault)
                }
                "sendMmsMessage" -> {
                    val recipient = call.argument<String>("recipient")
                    val message = call.argument<String>("message")
                    val filePath = call.argument<String>("filePath")
                    
                    if (recipient != null && filePath != null) {
                        sendMms(recipient, message, filePath, result)
                    } else {
                        result.error("INVALID_ARGS", "Recipient or file path missing.", null)
                    }
                }
                "writeSmsToDatabase" -> {
                    val address = call.argument<String>("address")
                    val body = call.argument<String>("body")
                    val date = call.argument<Long>("date")
                    
                    if (address != null && body != null && date != null) {
                        val messageId = writeSmsToDatabase(address, body, date)
                        result.success(messageId)
                    } else {
                        result.error("INVALID_ARGS", "Missing required parameters", null)
                    }
                }
                "getAllMmsMessages" -> {
                    val limit = call.argument<Int>("limit") ?: 100
                    val mmsMessages = getAllMmsMessages(limit)
                    result.success(mmsMessages)
                }
                "readContentUri" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        val bytes = readBytesFromContentUri(uri)
                        result.success(bytes)
                    } else {
                        result.error("INVALID_URI", "URI is null", null)
                    }
                }
                "deleteMms" -> {
                    val mmsId = call.argument<Int>("mmsId")
                    if (mmsId != null) {
                        val deleted = deleteMmsMessage(mmsId)
                        result.success(deleted)
                    } else {
                        result.error("INVALID_ID", "MMS ID is null", null)
                    }
                }
                "deleteThread" -> {
                    val threadId = call.argument<Int>("threadId")
                    if (threadId != null) {
                        val deleted = deleteThread(threadId.toLong())
                        result.success(deleted)
                    } else {
                        result.error("INVALID_ID", "Thread ID is null", null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
    
    /**
     * Request to set this app as the default SMS app
     */
    private fun requestDefaultSmsApp(result: MethodChannel.Result) {
        // Check if already default
        if (isDefaultSmsApp()) {
            result.success(true)
            return
        }
        
        pendingDefaultSmsResult = result
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            // Use RoleManager for Android 10+
            val roleManager = getSystemService(RoleManager::class.java)
            if (roleManager.isRoleAvailable(RoleManager.ROLE_SMS)) {
                val intent = roleManager.createRequestRoleIntent(RoleManager.ROLE_SMS)
                startActivityForResult(intent, REQUEST_CODE_SET_DEFAULT)
            } else {
                result.error("ROLE_UNAVAILABLE", "SMS role not available on this device.", null)
                pendingDefaultSmsResult = null
            }
        } else {
            // Use legacy intent for Android 8-9
            val intent = Intent(Telephony.Sms.Intents.ACTION_CHANGE_DEFAULT)
            intent.putExtra(Telephony.Sms.Intents.EXTRA_PACKAGE_NAME, packageName)
            startActivityForResult(intent, REQUEST_CODE_SET_DEFAULT)
        }
    }
    
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        
        if (requestCode == REQUEST_CODE_SET_DEFAULT) {
            val isDefault = isDefaultSmsApp()
            pendingDefaultSmsResult?.success(isDefault)
            pendingDefaultSmsResult = null
            
            if (isDefault) {
                Log.d("MainActivity", "✅ App is now the default SMS app")
            } else {
                Log.d("MainActivity", "❌ User declined to set as default SMS app")
            }
        }
    }
    
    /**
     * Check if this app is the default SMS app
     * Uses RoleManager on Android 10+ for accurate detection
     */
    private fun isDefaultSmsApp(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            // Android 10+: Use RoleManager
            val roleManager = getSystemService(RoleManager::class.java)
            roleManager.isRoleHeld(RoleManager.ROLE_SMS)
        } else {
            // Android 9 and below: Use legacy method
            packageName == Telephony.Sms.getDefaultSmsPackage(applicationContext)
        }
    }
    
    /**
     * Send MMS using android-smsmms library
     * CRITICAL: Must be called from MAIN THREAD (library requirement)
     */
    private fun sendMms(recipient: String, message: String?, filePath: String, result: MethodChannel.Result) {
        try {
            Log.d("MainActivity", "📤 Sending MMS to $recipient")
            Log.d("MainActivity", "   Message: $message")
            Log.d("MainActivity", "   Image: $filePath")
            
            // Verify image file
            val imageFile = java.io.File(filePath)
            if (!imageFile.exists()) {
                runOnUiThread {
                    result.error("MMS_ERROR", "Image file not found: $filePath", null)
                }
                return
            }
            
            val bitmap = android.graphics.BitmapFactory.decodeFile(filePath)
            if (bitmap == null) {
                runOnUiThread {
                    result.error("MMS_ERROR", "Failed to decode image", null)
                }
                return
            }
            
            Log.d("MainActivity", "   ✅ Image loaded (${bitmap.width}x${bitmap.height})")
            
            // CRITICAL FIX: On Android 10+, apps cannot read APN database
            // Instead, use SmsManager.getCarrierConfigValues() for APN config
            val settings = com.klinker.android.send_message.Settings()
            
            // Get carrier config from system (Android 7+)
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.N) {
                try {
                    val smsManager = android.telephony.SmsManager.getDefault()
                    val carrierConfig = smsManager.carrierConfigValues
                    
                    if (carrierConfig != null) {
                        // Extract MMS config from carrier bundle
                        val mmscUrl = carrierConfig.getString(android.telephony.SmsManager.MMS_CONFIG_HTTP_PARAMS)
                        Log.d("MainActivity", "   📡 Carrier Config Found:")
                        Log.d("MainActivity", "      Keys: ${carrierConfig.keySet().joinToString()}")
                        
                        // On Android 7+, system handles MMS config automatically via sendMultimediaMessage
                        // No need to manually set MMSC/proxy/port
                        settings.useSystemSending = true
                        Log.d("MainActivity", "   ✅ Using SmsManager.sendMultimediaMessage() (system handles APN)")
                    } else {
                        Log.w("MainActivity", "   ⚠️  Carrier config is null - system will use defaults")
                        settings.useSystemSending = true
                    }
                } catch (e: Exception) {
                    Log.e("MainActivity", "   ❌ Error getting carrier config: ${e.message}")
                    settings.useSystemSending = true
                }
            } else {
                // Android 5-6: Try library's APN loading
                settings.useSystemSending = false
                Log.d("MainActivity", "   ✅ Using library MMS sending (Android 5-6)")
            }
            
            settings.deliveryReports = false
            settings.group = false
            
            // Create MMS message
            val mmsMessage = com.klinker.android.send_message.Message(message ?: "", recipient)
            mmsMessage.setImage(bitmap)
            
            Log.d("MainActivity", "   ✅ Message object created")
            
            // CRITICAL: Transaction.sendNewMessage() must be called from MAIN/UI thread
            // The library internally handles threading and async operations
            runOnUiThread {
                try {
                    Log.d("MainActivity", "   🔄 Creating Transaction on UI thread...")
                    val transaction = com.klinker.android.send_message.Transaction(this, settings)
                    
                    Log.d("MainActivity", "   🚀 Calling sendNewMessage()...")
                    
                    // The library handles:
                    // 1. PDU composition (PduComposer)
                    // 2. Database persistence (PduPersister)
                    // 3. Network management (MmsNetworkManager)
                    // 4. HTTP transmission (MmsHttpClient or SmsManager)
                    // 5. Broadcast notifications (SentReceiver, MmsSentReceiver)
                    transaction.sendNewMessage(
                        mmsMessage, 
                        com.klinker.android.send_message.Transaction.NO_THREAD_ID
                    )
                    
                    Log.d("MainActivity", "   ✅ MMS send operation started")
                    Log.d("MainActivity", "   ⏳ Library will handle transmission in background")
                    
                    result.success(true)
                    
                } catch (e: Exception) {
                    Log.e("MainActivity", "❌ Transaction error: ${e.message}", e)
                    e.printStackTrace()
                    result.error("MMS_ERROR", "Transaction failed: ${e.message}", null)
                }
            }
            
        } catch (e: Exception) {
            Log.e("MainActivity", "❌ MMS setup error: ${e.message}", e)
            e.printStackTrace()
            runOnUiThread {
                result.error("MMS_ERROR", e.message, null)
            }
        }
    }
    
    /**
     * Write MMS to the database
     * As the default SMS app, we must manually write sent MMS to the database
     */
    private fun writeMmsToDatabase(recipient: String, messageText: String?, imageUri: Uri): Long {
        Log.d("MainActivity", "💾💾💾 writeMmsToDatabase CALLED - START")
        Log.d("MainActivity", "   recipient=$recipient, text=$messageText, uri=$imageUri")
        try {
            Log.d("MainActivity", "💾 Writing MMS to database...")
            
            val mmsUri = Uri.parse("content://mms")
            val now = System.currentTimeMillis()
            
            // Insert the MMS message
            val mmsValues = android.content.ContentValues().apply {
                put(Telephony.Mms.MESSAGE_BOX, Telephony.Mms.MESSAGE_BOX_OUTBOX) // Outbox = sending
                put(Telephony.Mms.DATE, now / 1000) // MMS uses seconds
                put(Telephony.Mms.MESSAGE_TYPE, 128) // 128 = send request
                put(Telephony.Mms.MMS_VERSION, 18) // MMS version 1.2
                put(Telephony.Mms.PRIORITY, 129) // Normal priority
                put(Telephony.Mms.READ, 1)
                put(Telephony.Mms.SEEN, 1)
            }
            
            Log.d("MainActivity", "   Inserting MMS to $mmsUri")
            val insertedMmsUri = contentResolver.insert(mmsUri, mmsValues)
            Log.d("MainActivity", "   Inserted MMS URI: $insertedMmsUri")
            val mmsId = insertedMmsUri?.lastPathSegment?.toLongOrNull() ?: -1L
            
            if (mmsId <= 0) {
                Log.e("MainActivity", "❌ Failed to insert MMS - mmsId=$mmsId")
                return -1
            }
            
            Log.d("MainActivity", "   ✅ MMS ID: $mmsId")
            
            // Insert the recipient address
            val addrUri = Uri.parse("content://mms/$mmsId/addr")
            val addrValues = android.content.ContentValues().apply {
                put(Telephony.Mms.Addr.ADDRESS, recipient)
                put(Telephony.Mms.Addr.CHARSET, 106) // UTF-8
                put(Telephony.Mms.Addr.TYPE, 151) // 151 = TO (recipient)
            }
            contentResolver.insert(addrUri, addrValues)
            
            // Insert text part if present
            if (!messageText.isNullOrEmpty()) {
                val textPartValues = android.content.ContentValues().apply {
                    put(Telephony.Mms.Part.MSG_ID, mmsId)
                    put(Telephony.Mms.Part.SEQ, 0)
                    put(Telephony.Mms.Part.CONTENT_TYPE, "text/plain")
                    put(Telephony.Mms.Part.TEXT, messageText)
                    put(Telephony.Mms.Part.CHARSET, 106) // UTF-8
                }
                contentResolver.insert(Uri.parse("content://mms/part"), textPartValues)
                Log.d("MainActivity", "   Added text part")
            }
            
            // Copy image to our app's files directory
            val imageFile = java.io.File(filesDir, "mms_temp_$mmsId.jpg")
            contentResolver.openInputStream(imageUri)?.use { input ->
                imageFile.outputStream().use { output ->
                    input.copyTo(output)
                }
            }
            
            if (!imageFile.exists() || imageFile.length() == 0L) {
                Log.e("MainActivity", "❌ Failed to copy image file")
                return -1
            }
            
            Log.d("MainActivity", "   📸 Image copied: ${imageFile.length()} bytes to ${imageFile.absolutePath}")
            
            // Insert image part - MUST use OutputStream on modern Android, not _DATA
            Log.d("MainActivity", "   📎 Inserting image part for MMS $mmsId")
            val imagePartValues = android.content.ContentValues().apply {
                put(Telephony.Mms.Part.MSG_ID, mmsId)
                put(Telephony.Mms.Part.SEQ, 1)
                put(Telephony.Mms.Part.CONTENT_TYPE, "image/jpeg")
                put(Telephony.Mms.Part.NAME, "image.jpg")
                put(Telephony.Mms.Part.CHARSET, 106) // UTF-8
                put(Telephony.Mms.Part.CONTENT_DISPOSITION, "attachment")
                put(Telephony.Mms.Part.CONTENT_ID, "<image_$mmsId>")
                put(Telephony.Mms.Part.CONTENT_LOCATION, "image.jpg")
                // DON'T set _DATA - it's rejected on modern Android!
            }
            Log.d("MainActivity", "   📎 Image part values: MSG_ID=$mmsId")
            val partUri = contentResolver.insert(Uri.parse("content://mms/part"), imagePartValues)
            Log.d("MainActivity", "   ✅ Image part inserted with URI: $partUri")
            
            // Write image data to the part using OutputStream
            if (partUri != null) {
                try {
                    contentResolver.openOutputStream(partUri)?.use { outputStream ->
                        imageFile.inputStream().use { inputStream ->
                            inputStream.copyTo(outputStream)
                        }
                    }
                    Log.d("MainActivity", "   ✅ Image data written to part")
                } catch (e: Exception) {
                    Log.e("MainActivity", "   ❌ Failed to write image data: ${e.message}")
                }
            } else {
                Log.e("MainActivity", "   ❌ Part URI is null - insertion failed!")
            }
            
            // Verify parts exist immediately after insertion
            val verifyParts = getMmsPartsFromId(mmsId)
            Log.d("MainActivity", "   🔍 Verification: MMS $mmsId now has ${verifyParts.size} parts")
            
            // Trigger MMS sending by broadcasting to the system
            val sendIntent = Intent("android.intent.action.MMS_SEND_OUTBOX_MSG")
            sendBroadcast(sendIntent)
            
            Log.d("MainActivity", "✅ MMS saved to database with ID: $mmsId")
            return mmsId
            
        } catch (e: Exception) {
            Log.e("MainActivity", "❌ Error writing MMS to database: ${e.message}", e)
            return -1
        }
    }
    
    /**
     * Write received SMS to the database
     * As the default SMS app, we MUST save received messages
     */
    private fun writeSmsToDatabase(address: String, body: String, date: Long): Long {
        try {
            val values = android.content.ContentValues().apply {
                put(Telephony.Sms.ADDRESS, address)
                put(Telephony.Sms.BODY, body)
                put(Telephony.Sms.DATE, date)
                put(Telephony.Sms.DATE_SENT, date)
                put(Telephony.Sms.READ, 0) // Mark as unread
                put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_INBOX) // Received message
                put(Telephony.Sms.SEEN, 1)
            }
            
            val uri = contentResolver.insert(Telephony.Sms.CONTENT_URI, values)
            val messageId = uri?.lastPathSegment?.toLongOrNull() ?: -1L
            
            Log.d("MainActivity", "✅ Saved SMS to database with ID: $messageId")
            return messageId
            
        } catch (e: Exception) {
            Log.e("MainActivity", "❌ Error writing SMS to database: ${e.message}", e)
            return -1L
        }
    }

    /**
     * Query all MMS messages from the database
     */
    private fun getAllMmsMessages(limit: Int): List<Map<String, Any?>> {
        val mmsList = mutableListOf<Map<String, Any?>>()
        
        try {
            val uri = Uri.parse("content://mms")
            val cursor = contentResolver.query(
                uri,
                arrayOf("_id", "date", "m_type", "msg_box", "thread_id"),
                null,
                null,
                "date DESC LIMIT $limit"
            )
            
            cursor?.use {
                while (it.moveToNext()) {
                    val mmsId = it.getLong(it.getColumnIndexOrThrow("_id"))
                    val date = it.getLong(it.getColumnIndexOrThrow("date")) * 1000 // Convert to milliseconds
                    val msgBox = it.getInt(it.getColumnIndexOrThrow("msg_box"))
                    val threadId = it.getLong(it.getColumnIndexOrThrow("thread_id"))
                    Log.d("MainActivity", "   🔢 MMS $mmsId has threadId: $threadId")
                    
                    val address = getMmsAddressFromId(mmsId)
                    val parts = getMmsPartsFromId(mmsId)
                    
                    mmsList.add(mapOf(
                        "id" to mmsId,
                        "address" to address,
                        "date" to date,
                        "type" to msgBox, // 1=inbox, 2=sent
                        "threadId" to threadId,
                        "parts" to parts
                    ))
                }
            }
            
            Log.d("MainActivity", "📬 Loaded ${mmsList.size} MMS messages")
        } catch (e: Exception) {
            Log.e("MainActivity", "❌ Error loading MMS: ${e.message}", e)
        }
        
        return mmsList
    }

    private fun getMmsAddressFromId(mmsId: Long): String {
        try {
            val uri = Uri.parse("content://mms/$mmsId/addr")
            val cursor = contentResolver.query(
                uri,
                arrayOf("address", "type"),
                null,
                null,
                null
            )
            
            var foundAddress = ""
            cursor?.use {
                while (it.moveToNext()) {
                    val address = it.getString(it.getColumnIndexOrThrow("address")) ?: ""
                    val type = it.getInt(it.getColumnIndexOrThrow("type"))
                    Log.d("MainActivity", "   📧 MMS $mmsId addr: '$address' type=$type")
                    
                    // Type 137 = sender/from, 151 = receiver/to
                    // We prioritize non-empty addresses
                    if ((type == 137 || type == 151) && address.isNotEmpty()) {
                        Log.d("MainActivity", "   ✅ Using address: '$address' (type=$type)")
                        foundAddress = address
                        if (type == 151) {
                            // Prefer TO address (151) for sent messages
                            return address
                        }
                    }
                }
            }
            
            if (foundAddress.isNotEmpty()) {
                return foundAddress
            }
            
            Log.w("MainActivity", "   ⚠️ MMS $mmsId has NO valid address (no type 137 or 151 with non-empty address)")
        } catch (e: Exception) {
            Log.e("MainActivity", "   ❌ Error reading MMS $mmsId address: ${e.message}", e)
        }
        
        return ""
    }

    private fun getMmsPartsFromId(mmsId: Long): List<Map<String, Any?>> {
        val parts = mutableListOf<Map<String, Any?>>()
        Log.d("MainActivity", "   🔍 Getting parts for MMS $mmsId")
        
        try {
            val uri = Uri.parse("content://mms/part")
            val cursor = contentResolver.query(
                uri,
                arrayOf("_id", "ct", "text", "_data"),
                "mid=?",
                arrayOf(mmsId.toString()),
                null
            )
            
            Log.d("MainActivity", "      Cursor count: ${cursor?.count ?: 0}")
            cursor?.use {
                while (it.moveToNext()) {
                    val partId = it.getLong(it.getColumnIndexOrThrow("_id"))
                    val contentType = it.getString(it.getColumnIndexOrThrow("ct")) ?: ""
                    val text = it.getString(it.getColumnIndex("text"))
                    val data = it.getString(it.getColumnIndex("_data"))
                    
                    val part = mutableMapOf<String, Any?>(
                        "id" to partId,
                        "contentType" to contentType
                    )
                    
                    if (contentType.startsWith("text/") && text != null) {
                        part["text"] = text
                    }
                    
                    if (contentType.startsWith("image/") || 
                        contentType.startsWith("video/") || 
                        contentType.startsWith("audio/")) {
                        // ALWAYS use content URI - file paths are in protected directories!
                        val contentUri = "content://mms/part/$partId"
                        part["contentUri"] = contentUri
                        Log.d("MainActivity", "      🖼️ Media part $partId: $contentType → $contentUri")
                    }
                    
                    parts.add(part)
                }
            }
        } catch (e: Exception) {
            Log.e("MainActivity", "Error reading MMS parts: ${e.message}", e)
        }
        
        Log.d("MainActivity", "      ✅ Returning ${parts.size} parts for MMS $mmsId")
        return parts
    }
    
    /**
     * Read bytes from a content URI
     * Used to load MMS image attachments for display in Flutter
     */
    private fun readBytesFromContentUri(uriString: String): ByteArray? {
        try {
            val uri = Uri.parse(uriString)
            return contentResolver.openInputStream(uri)?.use { it.readBytes() }
        } catch (e: Exception) {
            Log.e("MainActivity", "Error reading content URI $uriString: ${e.message}", e)
            return null
        }
    }
    
    /**
     * Delete an MMS message by ID
     * Returns the number of rows deleted
     */
    private fun deleteMmsMessage(mmsId: Int): Int {
        return try {
            Log.d("MainActivity", "🗑️ Deleting MMS message ID: $mmsId")
            
            // Delete MMS parts first
            val partsDeleted = contentResolver.delete(
                Uri.parse("content://mms/part"),
                "mid=?",
                arrayOf(mmsId.toString())
            )
            Log.d("MainActivity", "   Deleted $partsDeleted MMS parts")
            
            // Delete MMS address entries
            val addrDeleted = contentResolver.delete(
                Uri.parse("content://mms/$mmsId/addr"),
                null,
                null
            )
            Log.d("MainActivity", "   Deleted $addrDeleted MMS addresses")
            
            // Delete the MMS message itself
            val mmsDeleted = contentResolver.delete(
                Uri.parse("content://mms/$mmsId"),
                null,
                null
            )
            Log.d("MainActivity", "   ✅ Deleted MMS message: $mmsDeleted")
            
            mmsDeleted
        } catch (e: Exception) {
            Log.e("MainActivity", "❌ Error deleting MMS $mmsId: ${e.message}", e)
            0
        }
    }
    
    /**
     * Delete empty thread from conversation list
     */
    private fun deleteThread(threadId: Long): Int {
        return try {
            Log.d("MainActivity", "🗑️ Deleting thread ID: $threadId")
            
            val deleted = contentResolver.delete(
                Uri.parse("content://mms-sms/conversations/$threadId"),
                null,
                null
            )
            Log.d("MainActivity", "   ✅ Deleted thread: $deleted")
            deleted
        } catch (e: Exception) {
            Log.e("MainActivity", "❌ Error deleting thread $threadId: ${e.message}", e)
            0
        }
    }
}


