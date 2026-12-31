package com.uranodev.alba

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    /**
     * Alba es la pantalla de inicio: el botón de inicio llega aquí con la app
     * ya abierta. Se pide a Flutter la ruta raíz por el canal de navegación del
     * propio motor, y la app la lleva al reloj, quitando lo que hubiera encima.
     */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.hasCategory(Intent.CATEGORY_HOME)) {
            flutterEngine?.navigationChannel?.pushRouteInformation("/")
        }
    }
}
