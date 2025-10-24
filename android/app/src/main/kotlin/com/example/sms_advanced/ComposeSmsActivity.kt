package com.example.sms_advanced

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

/**
 * Required Activity for Default SMS App eligibility.
 * Handles SEND/SENDTO intents for composing new SMS/MMS messages.
 * Redirects to MainActivity (Flutter) to handle the actual composition.
 */
class ComposeSmsActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Extract recipient and message from intent
        val intent = intent
        val recipient = extractRecipient(intent)
        val messageText = intent.getStringExtra(Intent.EXTRA_TEXT)
        
        // Redirect to MainActivity (Flutter app) with the data
        val mainIntent = Intent(this, MainActivity::class.java).apply {
            action = Intent.ACTION_MAIN
            addCategory(Intent.CATEGORY_LAUNCHER)
            putExtra("recipient", recipient)
            putExtra("message", messageText)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        
        startActivity(mainIntent)
        finish()
    }
    
    private fun extractRecipient(intent: Intent): String? {
        val uri = intent.data
        if (uri != null) {
            val scheme = uri.scheme
            if (scheme == "sms" || scheme == "smsto" || scheme == "mms" || scheme == "mmsto") {
                return uri.schemeSpecificPart
            }
        }
        return null
    }
}

