package com.example.sms_advanced

import android.app.Service
import android.content.Intent
import android.os.IBinder

/**
 * Headless SMS send service
 * Required for being the default SMS app on Android
 */
class HeadlessSmsSendService : Service() {
    
    override fun onBind(intent: Intent?): IBinder? {
        return null
    }
}
