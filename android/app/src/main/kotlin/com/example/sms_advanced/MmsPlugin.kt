package com.example.sms_advanced

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MmsPlugin: FlutterPlugin {
    private lateinit var mmsEventChannel: EventChannel
    
    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        val context = flutterPluginBinding.applicationContext
        
        // Set up event channel for incoming MMS messages
        mmsEventChannel = EventChannel(
            flutterPluginBinding.binaryMessenger,
            "sms_advanced/mms_receiver"
        )
        
        mmsEventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                MmsReceiver.mmsEventSink = events
            }
            
            override fun onCancel(arguments: Any?) {
                MmsReceiver.mmsEventSink = null
            }
        })
    }
    
    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        mmsEventChannel.setStreamHandler(null)
    }
}

