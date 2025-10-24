package com.example.sms_advanced

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.provider.Telephony
import android.util.Log
import io.flutter.plugin.common.EventChannel
import org.json.JSONArray
import org.json.JSONObject

class MmsReceiver : BroadcastReceiver() {
    
    companion object {
        var mmsEventSink: EventChannel.EventSink? = null
        private val processedMmsIds = mutableSetOf<Long>()
    }
    
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Telephony.Sms.Intents.WAP_PUSH_DELIVER_ACTION) {
            Log.d("MmsReceiver", "📱 MMS WAP_PUSH_DELIVER received")
            
            // Wait a moment for the system to write the MMS to the database
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                try {
                    val mmsData = getNewMms(context)
                    if (mmsData != null) {
                        val mmsId = mmsData["id"] as? Long ?: -1L
                        
                        // Only send if we haven't processed this MMS before
                        if (mmsId > 0 && !processedMmsIds.contains(mmsId)) {
                            processedMmsIds.add(mmsId)
                            Log.d("MmsReceiver", "✅ NEW MMS extracted (ID: $mmsId): $mmsData")
                            mmsEventSink?.success(mmsData)
                        } else {
                            Log.d("MmsReceiver", "⚠️ MMS already processed (ID: $mmsId), skipping")
                        }
                    } else {
                        Log.d("MmsReceiver", "❌ No new MMS found")
                    }
                } catch (e: Exception) {
                    Log.e("MmsReceiver", "❌ Error processing MMS: ${e.message}", e)
                }
            }, 1500) // Wait 1.5 seconds for system to write to database
        }
    }
    
    private fun getNewMms(context: Context): Map<String, Any?>? {
        try {
            // Query the MMS content provider for the most recent INBOX message
            val uri = Uri.parse("content://mms")
            val cursor = context.contentResolver.query(
                uri,
                arrayOf("_id", "date", "m_type", "msg_box"),
                "msg_box=1", // Only inbox (received) messages
                null,
                "date DESC LIMIT 1"
            )
            
            cursor?.use {
                if (it.moveToFirst()) {
                    val mmsId = it.getLong(it.getColumnIndexOrThrow("_id"))
                    val date = it.getLong(it.getColumnIndexOrThrow("date")) * 1000 // Convert to milliseconds
                    val msgBox = it.getInt(it.getColumnIndexOrThrow("msg_box"))
                    
                    Log.d("MmsReceiver", "📬 Found MMS: ID=$mmsId, date=$date, msgBox=$msgBox")
                    
                    val address = getMmsAddress(context, mmsId)
                    val parts = getMmsParts(context, mmsId)
                    
                    return mapOf(
                        "id" to mmsId,
                        "address" to address,
                        "date" to date,
                        "parts" to parts
                    )
                }
            }
        } catch (e: Exception) {
            Log.e("MmsReceiver", "❌ Error reading MMS: ${e.message}", e)
        }
        
        return null
    }
    
    private fun getMmsAddress(context: Context, mmsId: Long): String {
        try {
            val uri = Uri.parse("content://mms/$mmsId/addr")
            val cursor = context.contentResolver.query(
                uri,
                arrayOf("address", "type"),
                null,
                null,
                null
            )
            
            cursor?.use {
                while (it.moveToNext()) {
                    val type = it.getInt(it.getColumnIndexOrThrow("type"))
                    // Type 137 = sender
                    if (type == 137) {
                        return it.getString(it.getColumnIndexOrThrow("address")) ?: ""
                    }
                }
            }
        } catch (e: Exception) {
            Log.e("MmsReceiver", "Error reading MMS address: ${e.message}", e)
        }
        
        return ""
    }
    
    private fun getMmsParts(context: Context, mmsId: Long): List<Map<String, Any?>> {
        val parts = mutableListOf<Map<String, Any?>>()
        
        try {
            val uri = Uri.parse("content://mms/part")
            val cursor = context.contentResolver.query(
                uri,
                arrayOf("_id", "ct", "text", "_data"),
                "mid=?",
                arrayOf(mmsId.toString()),
                null
            )
            
            cursor?.use {
                while (it.moveToNext()) {
                    val partId = it.getLong(it.getColumnIndexOrThrow("_id"))
                    val contentType = it.getString(it.getColumnIndexOrThrow("ct")) ?: ""
                    val text = it.getString(it.getColumnIndex("text"))
                    val data = it.getString(it.getColumnIndex("_data"))
                    
                    Log.d("MmsReceiver", "  📄 Part: ID=$partId, type=$contentType, text=$text, data=$data")
                    
                    val part = mutableMapOf<String, Any?>(
                        "id" to partId,
                        "contentType" to contentType
                    )
                    
                    // Handle text parts
                    if (contentType.startsWith("text/") && text != null) {
                        part["text"] = text
                        Log.d("MmsReceiver", "    ✅ Text part: $text")
                    }
                    
                    // Handle media parts (image, video, audio)
                    if (contentType.startsWith("image/") || 
                        contentType.startsWith("video/") || 
                        contentType.startsWith("audio/")) {
                        
                        if (data != null) {
                            part["filePath"] = data
                            Log.d("MmsReceiver", "    ✅ Media part with file path: $data")
                        } else {
                            // Try to get the content URI for the part
                            val partUri = Uri.parse("content://mms/part/$partId")
                            part["contentUri"] = partUri.toString()
                            Log.d("MmsReceiver", "    ✅ Media part with content URI: $partUri")
                        }
                    }
                    
                    parts.add(part)
                }
            }
            
            Log.d("MmsReceiver", "  📦 Total parts extracted: ${parts.size}")
        } catch (e: Exception) {
            Log.e("MmsReceiver", "❌ Error reading MMS parts: ${e.message}", e)
        }
        
        return parts
    }
}

