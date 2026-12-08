package com.example.alba.photo_source_local_folder

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Environment
import android.provider.DocumentsContract
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Abre la carpeta de las fotos en el gestor de archivos del aparato. */
class PhotoSourceLocalFolderPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var context: Context
    private lateinit var methods: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        methods = MethodChannel(binding.binaryMessenger, "alba/photo_folder")
        methods.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methods.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        if (call.method != "open" || path == null) {
            result.notImplemented()
            return
        }
        result.success(open(path))
    }

    /**
     * Prueba, en orden: la carpeta en un gestor que entienda documentos (el
     * de Android), la raíz del almacenamiento y, por último, el gestor de
     * Huawei, que no recibe una carpeta y abre donde se quedó.
     */
    private fun open(path: String): Boolean {
        File(path).mkdirs()
        val storage = Environment.getExternalStorageDirectory().path
        val relative = path.removePrefix(storage).trim('/')
        val folder = DocumentsContract.buildDocumentUri(AUTHORITY, "primary:$relative")
        val root = DocumentsContract.buildRootUri(AUTHORITY, "primary")
        val candidates = listOfNotNull(
            view(folder, DocumentsContract.Document.MIME_TYPE_DIR),
            view(root, ROOT_MIME_TYPE),
            context.packageManager.getLaunchIntentForPackage(HUAWEI_FILES),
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

    private fun view(uri: Uri, type: String) = Intent(Intent.ACTION_VIEW).setDataAndType(uri, type)

    private companion object {
        const val AUTHORITY = "com.android.externalstorage.documents"
        const val ROOT_MIME_TYPE = "vnd.android.document/root"
        const val HUAWEI_FILES = "com.huawei.hidisk"
    }
}
