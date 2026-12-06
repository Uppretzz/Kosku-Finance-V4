package com.kosku.finance

import android.app.Activity
import android.content.Intent
import android.net.Uri
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "com.kosku.finance/storage"
    private val folderRequestCode = 7412
    private var pendingFolderResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickBackupFolder" -> {
                        if (pendingFolderResult != null) {
                            result.error("PICKER_BUSY", "Folder picker is already open", null)
                            return@setMethodCallHandler
                        }
                        pendingFolderResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                            addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                        }
                        startActivityForResult(intent, folderRequestCode)
                    }
                    "writeBackupFile" -> {
                        try {
                            val uriString = call.argument<String>("treeUri")
                                ?: throw IllegalArgumentException("Missing folder URI")
                            val fileName = call.argument<String>("fileName")
                                ?: "kosku-backup.json"
                            val bytes = call.argument<ByteArray>("bytes")
                                ?: throw IllegalArgumentException("Missing backup bytes")
                            val treeUri = Uri.parse(uriString)
                            val directory = DocumentFile.fromTreeUri(this, treeUri)
                                ?: throw IllegalStateException("Selected folder is not available")
                            if (!directory.canWrite()) {
                                throw IllegalStateException("No write permission for selected folder")
                            }
                            val safeName = fileName.replace(Regex("[^A-Za-z0-9._-]"), "_")
                            val file = directory.createFile("application/json", safeName)
                                ?: throw IllegalStateException("Could not create backup file")
                            contentResolver.openOutputStream(file.uri, "w")?.use { output ->
                                output.write(bytes)
                                output.flush()
                            } ?: throw IllegalStateException("Could not open backup output stream")
                            result.success(true)
                        } catch (error: Exception) {
                            result.error("BACKUP_WRITE_FAILED", error.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Android, retained for the document tree picker callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != folderRequestCode) return
        val callback = pendingFolderResult
        pendingFolderResult = null
        if (resultCode == Activity.RESULT_OK) {
            val uri = data?.data
            if (uri == null) {
                callback?.error("NO_FOLDER", "No folder was selected", null)
                return
            }
            try {
                val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                contentResolver.takePersistableUriPermission(uri, flags)
                callback?.success(uri.toString())
            } catch (error: Exception) {
                callback?.error("PERMISSION_FAILED", error.message, null)
            }
        } else {
            callback?.success(null)
        }
    }
}
