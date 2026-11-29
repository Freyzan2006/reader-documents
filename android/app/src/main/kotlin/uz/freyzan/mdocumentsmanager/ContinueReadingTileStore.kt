package uz.freyzan.mdocumentsmanager

import android.content.Context

object ContinueReadingTileStore {
    private const val PREFERENCES = "FlutterSharedPreferences"
    private const val PREFIX = "flutter."
    private const val KEY_PATH = "${PREFIX}continue_reading_tile.path"
    private const val KEY_TITLE = "${PREFIX}continue_reading_tile.title"
    private const val KEY_PENDING = "${PREFIX}continue_reading_tile.pending_path"

    fun save(context: Context, path: String?, title: String?) {
        preferences(context).edit().apply {
            if (path.isNullOrBlank()) remove(KEY_PATH) else putString(KEY_PATH, path)
            if (title.isNullOrBlank()) remove(KEY_TITLE) else putString(KEY_TITLE, title)
        }.commit()
    }

    fun path(context: Context): String? =
        preferences(context).getString(KEY_PATH, null)?.takeIf { it.isNotBlank() }

    fun title(context: Context): String? =
        preferences(context).getString(KEY_TITLE, null)?.takeIf { it.isNotBlank() }

    fun savePending(context: Context, path: String) {
        preferences(context).edit().putString(KEY_PENDING, path).commit()
    }

    fun takePending(context: Context): String? {
        val preferences = preferences(context)
        val path = preferences.getString(KEY_PENDING, null)?.takeIf { it.isNotBlank() }
        if (path != null) preferences.edit().remove(KEY_PENDING).commit()
        return path
    }

    private fun preferences(context: Context) =
        context.applicationContext.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
}
