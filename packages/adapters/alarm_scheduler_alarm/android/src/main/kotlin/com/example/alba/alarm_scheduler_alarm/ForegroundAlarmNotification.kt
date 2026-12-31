package com.example.alba.alarm_scheduler_alarm

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.service.notification.StatusBarNotification
import androidx.annotation.RequiresApi
import androidx.lifecycle.Observer
import com.gdelataillade.alarm.alarm.AlarmService
import com.gdelataillade.alarm.services.AlarmRingingLiveData

/**
 * Con la app a la vista, la notificación de la alarma sobra: la pantalla ya
 * tiene sus botones y el aviso flotante la tapa. Android obliga a que exista
 * mientras suena (el sonido va en un servicio en primer plano), así que se pasa
 * a un canal discreto, que no flota ni suena. Al dejar de verse la app
 * (otra delante, o el teléfono bloqueado), vuelve al canal de `alarm`.
 *
 * Todo pasa en el hilo principal, el mismo en que `alarm` empieza y termina de
 * sonar: comprobar que un id suena y volver a publicarlo no se cruza con su
 * final.
 */
class ForegroundAlarmNotification(private val context: Context) {
    private companion object {
        /** El canal de `alarm` 5.15.0 (`NotificationHandler.CHANNEL_ID`, privado). */
        const val ALARM_CHANNEL = "alarm_plugin_channel"
        const val QUIET_CHANNEL = "alarm_scheduler_alarm_quiet"

        /** `alarm` vuelve a publicar la suya al deslizarla o al sonar otra. */
        const val CHECK_INTERVAL_MILLIS = 250L
    }

    private val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    private val handler = Handler(Looper.getMainLooper())
    private val onRinging = Observer<Boolean> { value ->
        ringing = value
        update()
    }
    private val check = Runnable { update() }

    private var ringing = false
    private var appVisible = false

    fun attach() {
        // Los canales llegan con Android 8. Antes se queda como la da `alarm`.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val name = context.getString(R.string.alarm_scheduler_alarm_quiet_channel)
        manager.createNotificationChannel(
            NotificationChannel(QUIET_CHANNEL, name, NotificationManager.IMPORTANCE_LOW),
        )
        AlarmRingingLiveData.instance.observeForever(onRinging)
    }

    fun detach() {
        AlarmRingingLiveData.instance.removeObserver(onRinging)
        handler.removeCallbacks(check)
    }

    fun setAppVisible(visible: Boolean) {
        appVisible = visible
        update()
    }

    private fun update() {
        handler.removeCallbacks(check)
        if (!ringing || Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        if (appVisible) {
            move(from = ALARM_CHANNEL, to = QUIET_CHANNEL)
            handler.postDelayed(check, CHECK_INTERVAL_MILLIS)
        } else {
            move(from = QUIET_CHANNEL, to = ALARM_CHANNEL)
        }
    }

    /**
     * Publica con el mismo id: sigue siendo la del servicio, que la quita al
     * terminar. Va sin la pantalla completa, que ya cumplió al empezar a sonar:
     * si no, apagar la pantalla con el botón lateral la volvería a encender.
     */
    @RequiresApi(Build.VERSION_CODES.O)
    private fun move(from: String, to: String) {
        val sounding = AlarmService.ringingAlarmIds
        manager.activeNotifications
            .filter { active: StatusBarNotification -> active.id in sounding && active.notification.channelId == from }
            .forEach { active: StatusBarNotification ->
                val moved = Notification.Builder.recoverBuilder(context, active.notification)
                    .setChannelId(to)
                    .setFullScreenIntent(null, false)
                    .build()
                manager.notify(active.id, moved)
            }
    }
}
