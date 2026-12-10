package com.voidnest.wateera

import android.content.ContentValues
import android.content.Context
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * عقد wateera/backup: بيحفظ ملف النسخة الاحتياطية في مجلد التنزيلات،
 * ويرجع المسار اللي المستخدم يقدر يلاقيه.
 */
class BackupBridge(private val context: Context) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "wateera/backup"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "save" -> {
                val name = call.argument<String>("filename") ?: "wateera-backup.json"
                val content = call.argument<String>("content") ?: ""
                val path = save(name, content)
                if (path == null) {
                    result.error("save_failed", "مش قادر أحفظ الملف", null)
                } else {
                    result.success(path)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun save(name: String, content: String): String? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                saveViaMediaStore(name, content)
            } else {
                saveLegacy(name, content)
            }
        } catch (_: Exception) {
            null
        }
    }

    /**
     * أندرويد ١٠+ : MediaStore، ونفس الاسم بيتمسح قبله عشان مانعملش
     * «wateera-backup (1).json» كل مرة.
     */
    private fun saveViaMediaStore(name: String, content: String): String? {
        val resolver = context.contentResolver
        val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI

        val existing = resolver.query(
            collection,
            arrayOf(MediaStore.Downloads._ID),
            "${MediaStore.Downloads.DISPLAY_NAME} = ?",
            arrayOf(name),
            null
        )?.use { cursor ->
            if (cursor.moveToFirst()) cursor.getLong(0) else null
        }
        if (existing != null) {
            resolver.delete(
                android.content.ContentUris.withAppendedId(collection, existing),
                null,
                null
            )
        }

        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, "application/json")
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = resolver.insert(collection, values) ?: return null
        resolver.openOutputStream(uri)?.use { stream ->
            stream.write(content.toByteArray(Charsets.UTF_8))
        }
        values.clear()
        values.put(MediaStore.Downloads.IS_PENDING, 0)
        resolver.update(uri, values, null, null)
        return "Downloads/$name"
    }

    /**
     * أندرويد ٩ وأقدم: مجلد التنزيلات العام محتاج إذن WRITE_EXTERNAL_STORAGE،
     * ومفيش إذن في المانيفست عن قصد. فبنكتب في مجلد التطبيق نفسه (مفيش إذن،
     * والملف بيفضل موجود وبيتقرا من نفس المكان).
     */
    private fun saveLegacy(name: String, content: String): String? {
        val dir = context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
            ?: context.filesDir
        if (!dir.exists()) dir.mkdirs()
        val file = File(dir, name)
        file.writeText(content, Charsets.UTF_8)
        return file.absolutePath
    }
}
