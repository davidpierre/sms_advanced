package com.example.sms_advanced

import android.content.BroadcastReceiver
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.net.Uri
import android.provider.Telephony
import android.util.Log
import java.io.File
import java.io.FileOutputStream

/**
 * Custom MMS Receiver - Simple BroadcastReceiver
 * Handles incoming MMS messages (Android saves them automatically to the database)
 */
class CustomMmsReceiver : BroadcastReceiver() {
    
    private val TAG = "CustomMmsReceiver"
    
    override fun onReceive(context: Context?, intent: Intent?) {
        if (context == null || intent == null) {
            Log.e(TAG, "❌ Context or intent is null")
            return
        }
        
        try {
            Log.d(TAG, "📱 MMS broadcast received! Action: ${intent.action}")
            
            // Android automatically saves incoming MMS to content://mms
            // We just need to query for the latest MMS and process it
            if (Telephony.Sms.Intents.WAP_PUSH_DELIVER_ACTION == intent.action) {
                Log.d(TAG, "   Processing WAP_PUSH_DELIVER_ACTION")
                
                // Wait a moment for Android to finish saving the MMS
                Thread.sleep(1000)
                
                Log.d(TAG, "   Querying for recent MMS...")
                
                // Query the most recent MMS
                val contentUri = Uri.parse("content://mms")
                val cursor = context.contentResolver.query(
                    contentUri,
                    arrayOf("_id", "date"),
                    null, null,
                    "date DESC"
                )
                
                Log.d(TAG, "   Cursor returned: ${cursor?.count ?: 0} rows")
                
                cursor?.use {
                    if (it.moveToFirst()) {
                        val mmsId = it.getString(it.getColumnIndexOrThrow("_id"))
                        val messageUri = Uri.withAppendedPath(contentUri, mmsId)
                        Log.d(TAG, "   ✅ Found MMS ID: $mmsId")
                        
                        processReceivedMms(context, messageUri)
                    } else {
                        Log.e(TAG, "   ❌ Cursor is empty - no MMS found")
                    }
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error in onReceive: ${e.message}", e)
            e.printStackTrace()
        }
    }
    
    private fun processReceivedMms(context: Context, messageUri: Uri?) {
        Log.d(TAG, "📱 MMS received! URI: $messageUri")
        
        if (messageUri == null) {
            Log.e(TAG, "❌ Message URI is null")
            return
        }
        
        try {
            // Query the MMS message to get the ID
            val cursor = context.contentResolver.query(messageUri, null, null, null, null)
            cursor?.use {
                if (it.moveToFirst()) {
                    val mmsId = it.getString(it.getColumnIndex("_id"))
                    Log.d(TAG, "✅ MMS ID: $mmsId")
                    
                    // Extract message parts (text and images)
                    val messageText = getMessage(mmsId, context)
                    val address = getAddressNumber(mmsId, context)
                    val imagePaths = getImagePaths(mmsId, context)
                    
                    Log.d(TAG, "   📝 From: $address")
                    Log.d(TAG, "   💬 Text: $messageText")
                    Log.d(TAG, "   🖼️ Images: ${imagePaths.size}")
                    
                    // The MMS is now saved to the Android system database
                    // and will be displayed when the app refreshes messages
                    Log.d(TAG, "✅ MMS processed successfully")
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error processing MMS: ${e.message}", e)
            e.printStackTrace()
        }
    }
    
    /**
     * Get the sender's phone number from MMS
     */
    private fun getAddressNumber(id: String, context: Context): String? {
        val uriStr = "content://mms/$id/addr"
        val uriAddress = Uri.parse(uriStr)
        val cursor = context.contentResolver.query(uriAddress, null, null, null, null)
        
        var address: String? = null
        cursor?.use {
            if (it.moveToFirst()) {
                do {
                    val addr = it.getString(it.getColumnIndex("address"))
                    if (addr != null) {
                        address = addr
                        break
                    }
                } while (it.moveToNext())
            }
        }
        return address
    }
    
    /**
     * Get the message text from MMS
     */
    private fun getMessage(mmsId: String, context: Context): String? {
        val uri = Uri.parse("content://mms/part")
        val cursor = context.contentResolver.query(
            uri, null,
            "mid=?", arrayOf(mmsId), null
        )
        
        var body = ""
        cursor?.use {
            while (it.moveToNext()) {
                val type = it.getString(it.getColumnIndex("ct"))
                if ("text/plain" == type) {
                    val data = it.getString(it.getColumnIndexOrThrow("_data"))
                    if (data != null) {
                        // Text is in a file, need to read it
                        val partId = it.getString(it.getColumnIndex("_id"))
                        body = getMmsText(partId, context) ?: ""
                    } else {
                        body = it.getString(it.getColumnIndex("text")) ?: ""
                    }
                }
            }
        }
        return body
    }
    
    /**
     * Read MMS text from content provider
     */
    private fun getMmsText(id: String, context: Context): String? {
        val partURI = Uri.parse("content://mms/part/")
        val uri = ContentUris.withAppendedId(partURI, id.toLong())
        
        return try {
            context.contentResolver.openInputStream(uri)?.use { inputStream ->
                inputStream.bufferedReader().use { it.readText() }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error reading MMS text: ${e.message}")
            null
        }
    }
    
    /**
     * Get image paths from MMS and save them to app directory
     */
    private fun getImagePaths(mmsId: String, context: Context): List<String> {
        val imagePaths = mutableListOf<String>()
        val uri = Uri.parse("content://mms/part")
        val cursor = context.contentResolver.query(
            uri, null,
            "mid=?", arrayOf(mmsId), null
        )
        
        cursor?.use {
            while (it.moveToNext()) {
                val partId = it.getString(it.getColumnIndex("_id"))
                val type = it.getString(it.getColumnIndex("ct"))
                
                if (type?.startsWith("image/") == true) {
                    val imagePath = getMmsImagePath(partId, context)
                    if (imagePath != null && imagePath.isNotEmpty()) {
                        imagePaths.add(imagePath)
                        Log.d(TAG, "      📷 Saved image: $imagePath")
                    }
                }
            }
        }
        return imagePaths
    }
    
    /**
     * Extract and save MMS image to app directory
     */
    private fun getMmsImagePath(partId: String, context: Context): String? {
        val partURI = Uri.parse("content://mms/part/")
        val uri = ContentUris.withAppendedId(partURI, partId.toLong())
        
        // Save to app's cache directory
        val directory = File(context.cacheDir, "mms_received")
        if (!directory.exists()) {
            directory.mkdirs()
        }
        
        val imagePath = File(directory, "${System.currentTimeMillis()}.jpg").absolutePath
        
        return try {
            context.contentResolver.openInputStream(uri)?.use { inputStream ->
                val bitmap = BitmapFactory.decodeStream(inputStream)
                FileOutputStream(imagePath).use { outputStream ->
                    bitmap.compress(android.graphics.Bitmap.CompressFormat.JPEG, 80, outputStream)
                }
            }
            imagePath
        } catch (e: Exception) {
            Log.e(TAG, "Error saving MMS image: ${e.message}")
            null
        }
    }
}

