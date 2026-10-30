package com.watchbridge.notification

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.RectF
import android.util.Log
import android.util.LruCache
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.IOException
import java.util.Locale

/**
 * Resolves iOS bundle identifiers to the app's real icon, offline only.
 *
 * ANCS only tells us the bundle ID ("net.whatsapp.WhatsApp"), never the icon. Popular apps
 * have their icon shipped in the APK (assets/app_icons, from scripts/fetch_app_icons.py,
 * run on the PC). Any other app gets the category icon: this build has no internet
 * permission, so nothing about which apps notify you ever leaves the watch.
 */
class AppIconResolver(private val context: Context) {

    companion object {
        private const val TAG = "AppIconResolver"

        /** Icons shipped in the APK, under assets/. */
        private const val BUNDLED_ICON_DIR = "app_icons"

        private const val ICON_SIZE_PX = 128

        /**
         * Log tag read by scripts/relogio.ps1 ("icones"): it collects the bundle IDs logged here,
         * downloads their App Store icons on the PC and bundles them into the next build.
         */
        const val MISSING_ICONS_TAG = "AppIcons"
    }

    private val memoryCache = LruCache<String, Bitmap>(40)

    /** Icons shipped in the APK, keyed by lowercase bundle ID → asset file name. */
    private val bundledIcons: Map<String, String> by lazy {
        context.assets.list(BUNDLED_ICON_DIR).orEmpty()
            .associateBy { it.substringBeforeLast('.').lowercase(Locale.ROOT) }
    }

    fun hasBundledIcon(bundleId: String): Boolean =
        bundledIcons.containsKey(bundleId.lowercase(Locale.ROOT))

    /** Log the apps that have notified so far but have no bundled icon (see [MISSING_ICONS_TAG]). */
    fun logMissing(bundleIds: Collection<String>) {
        val missing = bundleIds.filterNot(::hasBundledIcon)
        if (missing.isNotEmpty()) Log.i(MISSING_ICONS_TAG, "Sem ícone: ${missing.joinToString(",")}")
    }

    /** Get the bundled icon for a bundle identifier, or null if the APK doesn't ship one. */
    suspend fun getIcon(bundleId: String): Bitmap? {
        memoryCache.get(bundleId)?.let { return it }
        return withContext(Dispatchers.IO) { readBundled(bundleId) }
    }

    private fun readBundled(bundleId: String): Bitmap? {
        val asset = bundledIcons[bundleId.lowercase(Locale.ROOT)] ?: return null
        val raw = try {
            context.assets.open("$BUNDLED_ICON_DIR/$asset").use { BitmapFactory.decodeStream(it) }
        } catch (e: IOException) {
            Log.w(TAG, "Can't read bundled icon $asset", e)
            null
        }
        if (raw == null) return null

        val icon = roundCorners(scaleToIconSize(raw))
        memoryCache.put(bundleId, icon)
        return icon
    }

    private fun scaleToIconSize(bitmap: Bitmap): Bitmap {
        if (bitmap.width == ICON_SIZE_PX && bitmap.height == ICON_SIZE_PX) return bitmap
        return Bitmap.createScaledBitmap(bitmap, ICON_SIZE_PX, ICON_SIZE_PX, true)
    }

    /** App Store artwork is a full-bleed square; mask it to the iOS rounded-square shape. */
    private fun roundCorners(source: Bitmap): Bitmap {
        val size = ICON_SIZE_PX.toFloat()
        val output = Bitmap.createBitmap(ICON_SIZE_PX, ICON_SIZE_PX, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(output)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val radius = size * 0.225f

        canvas.drawRoundRect(RectF(0f, 0f, size, size), radius, radius, paint)
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        canvas.drawBitmap(source, 0f, 0f, paint)
        return output
    }
}
