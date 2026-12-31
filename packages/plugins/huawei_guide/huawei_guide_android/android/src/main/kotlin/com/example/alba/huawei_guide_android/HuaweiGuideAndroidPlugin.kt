package com.example.alba.huawei_guide_android

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Abre la pantalla de EMUI que decide qué apps puede cerrar el sistema. */
class HuaweiGuideAndroidPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var context: Context
    private lateinit var methods: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        methods = MethodChannel(binding.binaryMessenger, "alba/huawei_guide")
        methods.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methods.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "openAppLaunch") {
            result.notImplemented()
            return
        }
        result.success(openAppLaunch())
    }

    /**
     * Prueba, en orden: *Inicio de aplicaciones* de EMUI 9 y 10, la de EMUI 8,
     * *Batería* (donde está *Inicio de aplicaciones*) y, por último, el
     * Administrador del teléfono, desde el que se llega a mano.
     *
     * Las dos primeras piden un permiso que solo tienen las apps del sistema
     * en EMUI 10 (`USE_COMPONENT`, `signature|privileged`): en el Mate 20 Lite
     * se abre *Batería*. Sin el Administrador del teléfono no es un Huawei y
     * no se abre nada.
     */
    private fun openAppLaunch(): Boolean {
        val systemManager = context.packageManager.getLaunchIntentForPackage(SYSTEM_MANAGER)
            ?: return false
        val candidates = listOf(
            screen(STARTUP_MANAGER),
            screen(STARTUP_CONTROL),
            Intent(Intent.ACTION_POWER_USAGE_SUMMARY),
            systemManager,
        )
        for (intent in candidates) {
            try {
                context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (error: ActivityNotFoundException) {
                // La siguiente.
            } catch (error: SecurityException) {
                // La siguiente.
            }
        }
        return false
    }

    private fun screen(activity: String) = Intent().setComponent(ComponentName(SYSTEM_MANAGER, activity))

    private companion object {
        const val SYSTEM_MANAGER = "com.huawei.systemmanager"
        const val STARTUP_MANAGER = "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
        const val STARTUP_CONTROL = "com.huawei.systemmanager.appcontrol.activity.StartupAppControlActivity"
    }
}
