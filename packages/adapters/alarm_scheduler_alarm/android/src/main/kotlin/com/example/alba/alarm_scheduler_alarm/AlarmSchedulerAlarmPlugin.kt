package com.example.alba.alarm_scheduler_alarm

import android.app.Activity
import android.app.Application
import android.os.Bundle
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

/**
 * Dice a [ForegroundAlarmNotification] cuándo está la app a la vista. No habla
 * con Dart: funciona solo, también con la alarma sonando antes de que Flutter
 * arranque.
 */
class AlarmSchedulerAlarmPlugin : FlutterPlugin, ActivityAware, Application.ActivityLifecycleCallbacks {
    private var notification: ForegroundAlarmNotification? = null
    private var activity: Activity? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        notification = ForegroundAlarmNotification(binding.applicationContext).also { it.attach() }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        notification?.detach()
        notification = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        binding.activity.application.registerActivityLifecycleCallbacks(this)
    }

    override fun onDetachedFromActivity() {
        activity?.application?.unregisterActivityLifecycleCallbacks(this)
        activity = null
        notification?.setAppVisible(false)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    // Empezada y parada, no reanudada y pausada: el botón de inicio con Alba
    // delante la pausa un instante sin taparla.
    override fun onActivityStarted(activity: Activity) {
        if (activity === this.activity) {
            notification?.setAppVisible(true)
        }
    }

    override fun onActivityStopped(activity: Activity) {
        if (activity === this.activity) {
            notification?.setAppVisible(false)
        }
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit

    override fun onActivityResumed(activity: Activity) = Unit

    override fun onActivityPaused(activity: Activity) = Unit

    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit

    override fun onActivityDestroyed(activity: Activity) = Unit
}
