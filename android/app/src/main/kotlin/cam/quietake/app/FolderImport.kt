package cam.quietake.app

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/** Lists one chosen folder and copies single files, read-only, into private storage. */
class FolderImport(private val activity: Activity) {
    private val worker = Executors.newSingleThreadExecutor()
    private var pending: MethodChannel.Result? = null
    private var tree: Uri? = null
    /** Also read folders inside the chosen one (decision 032); off unless the person asked. */
    private var subfolders = false
    @Volatile private var closed = false
    @Volatile private var cancelled = false
    val requestCode = 7303

    fun pick(result: MethodChannel.Result, withSubfolders: Boolean = false) {
        if (pending != null) { result.error("busy", "Folder import already open", null); return }
        pending = result
        subfolders = withSubfolders
        cancelled = false
        try {
            activity.startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), requestCode)
        } catch (_: Exception) {
            pending = null
            result.error("picker", "Could not open Files", null)
        }
    }

    fun result(code: Int, data: Intent?) {
        val callback = pending ?: return
        val uri = data?.data
        if (code != Activity.RESULT_OK || uri == null) {
            pending = null
            callback.success(null)
            return
        }
        tree = uri
        worker.execute {
            val entries = try { list(uri) } catch (_: Throwable) { null }
            activity.runOnUiThread {
                if (closed) return@runOnUiThread
                pending = null
                if (entries == null) callback.error("list", "Could not read this folder", null)
                else callback.success(mapOf("identity" to uri.toString(), "entries" to entries))
            }
        }
    }

    /**
     * Direct children that are files of a supported type; folders inside are walked only when the person
     * turned on subfolders, at most [MAX_DEPTH] levels down. Document IDs are unique
     * across the tree, so they stay the entry IDs.
     */
    private fun list(root: Uri): List<Map<String, String>> {
        val entries = mutableListOf<Map<String, String>>()
        var level = listOf(DocumentsContract.getTreeDocumentId(root))
        var depth = 0
        while (level.isNotEmpty() && entries.size <= 10001) {
            val next = mutableListOf<String>()
            for (parent in level) {
                val children = DocumentsContract.buildChildDocumentsUriUsingTree(root, parent)
                activity.contentResolver.query(
                    children,
                    arrayOf(
                        DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                        DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                        DocumentsContract.Document.COLUMN_MIME_TYPE,
                    ),
                    null, null, null,
                )?.use {
                    while (it.moveToNext()) {
                        if (it.getString(2) == DocumentsContract.Document.MIME_TYPE_DIR) {
                            if (subfolders && depth < MAX_DEPTH) next.add(it.getString(0))
                            continue
                        }
                        entry(it.getString(0), it.getString(1))?.let(entries::add)
                        // One more than the Dart limit so it can refuse the folder.
                        if (entries.size > 10001) break
                    }
                }
                check(!closed && !cancelled)
                if (entries.size > 10001) break
            }
            level = next
            depth++
        }
        return entries
    }

    fun copy(id: String, name: String, directory: String, result: MethodChannel.Result) {
        val root = tree
        if (root == null || closed) { result.error("closed", "Choose the folder again", null); return }
        worker.execute {
            var file: File? = null
            try {
                val extension = requireNotNull(supportedType(name))
                // Plaintext copies go only into the app's own cache.
                val dir = File(directory).canonicalFile
                require(dir.path.startsWith(activity.cacheDir.canonicalPath + File.separator))
                dir.mkdirs()
                file = File.createTempFile("item-", ".$extension", dir)
                val limit = if (extension == "mp4") 512L * 1024 * 1024 else 32L * 1024 * 1024
                var count = 0L
                val uri = DocumentsContract.buildDocumentUriUsingTree(root, id)
                activity.contentResolver.openInputStream(uri)!!.use { input ->
                    file.outputStream().use { output ->
                        val buffer = ByteArray(64 * 1024)
                        while (true) {
                            check(!closed && !cancelled && !Thread.currentThread().isInterrupted)
                            val n = input.read(buffer)
                            if (n < 0) break
                            count += n
                            check(count <= limit)
                            output.write(buffer, 0, n)
                        }
                    }
                }
                val path = file.path
                activity.runOnUiThread { result.success(path) }
            } catch (_: Throwable) {
                file?.delete()
                activity.runOnUiThread { result.error("copy", "Could not copy this file", null) }
            }
        }
    }

    companion object {
        const val MAX_DEPTH = 6

        /** The lower case extension of [name] when the import reads that type, else null. */
        fun supportedType(name: String): String? = name.substringAfterLast('.', "").lowercase()
            .takeIf { it in listOf("jpg", "jpeg", "png", "mp4") }

        /**
         * A provider may return no display name; the last part of the document ID stands in.
         * Without an ID nothing can be copied, and a type the import cannot read is left out
         * so it does not count towards the limit on the list.
         */
        fun entry(id: String?, name: String?): Map<String, String>? {
            if (id == null) return null
            val shown = name ?: id.substringAfterLast('/')
            return if (supportedType(shown) == null) null else mapOf("id" to id, "name" to shown)
        }
    }

    fun cancel() { cancelled = true }

    fun release(result: MethodChannel.Result) {
        tree = null
        result.success(null)
    }

    fun close() {
        closed = true
        worker.shutdownNow()
        pending?.error("closed", "Import interrupted. Choose the folder again.", null)
        pending = null
    }
}
