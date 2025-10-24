package com.example.sms_advanced

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import android.util.Log

class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Telephony.Sms.Intents.SMS_DELIVER_ACTION) {
            val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
            
            messages?.forEach { message ->
                val sender = message.displayOriginatingAddress
                val body = message.messageBody
                val timestamp = message.timestampMillis
                
                Log.d("SmsReceiver", "Received SMS from $sender: $body")
                
                // The sms_advanced package will handle the message through content resolver queries
                // No need to manually insert into database as the system handles it for default SMS apps
            }
        }
    }
}

