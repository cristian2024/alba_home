package com.example.alba.battery_reader_android

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Lee la batería con ACTION_BATTERY_CHANGED, que no necesita permisos. */
class BatteryReaderAndroidPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private lateinit var context: Context
    private lateinit var methods: MethodChannel
    private lateinit var events: EventChannel
    private var receiver: BroadcastReceiver? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        methods = MethodChannel(binding.binaryMessenger, "alba/battery_reader")
        methods.setMethodCallHandler(this)
        events = EventChannel(binding.binaryMessenger, "alba/battery_reader/status")
        events.setStreamHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
        stopListening()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "current") {
            result.notImplemented()
            return
        }
        // Emisión fija: registrar sin receptor devuelve la última.
        val intent = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        result.success(toMap(intent))
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        stopListening()
        val listener = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                sink.success(toMap(intent))
            }
        }
        receiver = listener
        context.registerReceiver(listener, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
    }

    override fun onCancel(arguments: Any?) = stopListening()

    private fun stopListening() {
        receiver?.let { context.unregisterReceiver(it) }
        receiver = null
    }

    private fun toMap(intent: Intent?): Map<String, Any> {
        val map = HashMap<String, Any>()
        if (intent == null) {
            map["status"] = BatteryManager.BATTERY_STATUS_UNKNOWN
            return map
        }
        val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
        val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
        if (level >= 0 && scale > 0) {
            map["level"] = level * 100 / scale
        }
        map["status"] = intent.getIntExtra(BatteryManager.EXTRA_STATUS, BatteryManager.BATTERY_STATUS_UNKNOWN)
        map["plugged"] = intent.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0)
        if (intent.hasExtra(BatteryManager.EXTRA_TEMPERATURE)) {
            map["temperature"] = intent.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0)
        }
        return map
    }
}
