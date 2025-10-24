package com.example.sms_advanced

import android.content.Context
import android.content.Intent
import android.util.Log
import com.klinker.android.send_message.MmsSentReceiver

/**
 * Custom MMS Sent Receiver
 * Tracks the status of sent MMS messages
 */
class CustomMmsSentReceiver : MmsSentReceiver() {
    
    private val TAG = "CustomMmsSentReceiver"
    
    override fun onMessageStatusUpdated(context: Context, intent: Intent, receiverResultCode: Int) {
        Log.d(TAG, "📤 MMS send status updated: $receiverResultCode")
        
        when (receiverResultCode) {
            android.app.Activity.RESULT_OK -> {
                Log.d(TAG, "✅ MMS sent successfully")
            }
            else -> {
                Log.e(TAG, "❌ MMS send failed with code: $receiverResultCode")
            }
        }
    }
}

