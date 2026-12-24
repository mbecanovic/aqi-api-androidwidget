package com.aquarius.airquality

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object AquariusWidgetRenderer {
    private const val DEFAULT_STATION_ID = "A377350"
    private const val STALE_THRESHOLD_MS = 2L * 60L * 60L * 1000L

    fun renderWidgets(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
        isCompact: Boolean,
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = buildRemoteViews(
                context = context,
                widgetData = widgetData,
                appWidgetId = appWidgetId,
                isCompact = isCompact,
            )
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    fun deleteWidgetConfigs(widgetData: SharedPreferences, appWidgetIds: IntArray) {
        val editor = widgetData.edit()
        for (id in appWidgetIds) {
            editor.remove("widget_${id}_station_id")
            editor.remove("widget_${id}_theme")
            editor.remove("widget_${id}_show_extra")
        }
        editor.apply()
    }

    fun ensureWidgetBound(
        widgetData: SharedPreferences,
        appWidgetId: Int,
    ): String {
        val key = "widget_${appWidgetId}_station_id"
        val existing = widgetData.getString(key, null)
        if (!existing.isNullOrBlank()) {
            return existing
        }

        val pendingTs = (widgetData.all["pending_widget_timestamp_ms"] as? Number)?.toLong() ?: 0L
        val isPendingFresh = (System.currentTimeMillis() - pendingTs) in 0..120_000L

        val stationId = if (isPendingFresh) {
            widgetData.getString("pending_widget_station_id", null)
        } else {
            null
        } ?: widgetData.getString("default_station_id", DEFAULT_STATION_ID)
            ?: DEFAULT_STATION_ID

        val theme = if (isPendingFresh) {
            widgetData.getString("pending_widget_theme", "system") ?: "system"
        } else {
            "system"
        }

        val showExtra = if (isPendingFresh) {
            widgetData.getBoolean("pending_widget_show_extra", true)
        } else {
            true
        }

        widgetData.edit()
            .putString(key, stationId)
            .putString("widget_${appWidgetId}_theme", theme)
            .putBoolean("widget_${appWidgetId}_show_extra", showExtra)
            .apply()

        return stationId
    }

    private fun buildRemoteViews(
        context: Context,
        widgetData: SharedPreferences,
        appWidgetId: Int,
        isCompact: Boolean,
    ): RemoteViews {
        val stationId = ensureWidgetBound(widgetData, appWidgetId)
        val themeSetting = widgetData.getString("widget_${appWidgetId}_theme", "system") ?: "system"
        val showExtra = widgetData.getBoolean("widget_${appWidgetId}_show_extra", true)
        val isDark = resolveIsDark(context, themeSetting)

        val layoutId = if (isCompact) R.layout.widget_compact_2x2 else R.layout.widget_standard_4x2
        val views = RemoteViews(context.packageName, layoutId)

        // Theme colors
        val bgRes = if (isDark) R.drawable.bg_widget_dark else R.drawable.bg_widget_light
        val primaryText = Color.parseColor(if (isDark) "#F1F5F4" else "#18212B")
        val secondaryText = Color.parseColor(if (isDark) "#9FB0AC" else "#64748B")
        val dividerColor = Color.parseColor(if (isDark) "#2B403B" else "#E6DFD4")
        val neutralPillBg = Color.parseColor(if (isDark) "#21332F" else "#ECE5DA")

        views.setInt(R.id.widget_root, "setBackgroundResource", bgRes)
        views.setInt(R.id.iv_location, "setColorFilter", primaryText)
        views.setInt(R.id.iv_refresh, "setColorFilter", secondaryText)
        views.setTextColor(R.id.tv_city, primaryText)
        views.setTextColor(R.id.tv_aqi_unit, secondaryText)
        views.setTextColor(R.id.tv_time, secondaryText)
        views.setInt(R.id.iv_divider_h, "setBackgroundColor", dividerColor)

        // Parse station snapshot JSON (token-free)
        val rawJson = widgetData.getString("station_${stationId}_json", null)
        val snapshot = rawJson?.let { runCatching { JSONObject(it) }.getOrNull() }

        val city = snapshot?.optString("city")?.takeIf { it.isNotBlank() } ?: "Kragujevac"
        val subtitle = snapshot?.optString("locationName")?.takeIf { it.isNotBlank() } ?: stationId
        val aqi = if (snapshot != null && !snapshot.isNull("aqi")) snapshot.optInt("aqi") else null
        val pm25 = if (snapshot != null && !snapshot.isNull("pm25")) snapshot.optInt("pm25") else null
        val pm10 = if (snapshot != null && !snapshot.isNull("pm10")) snapshot.optInt("pm10") else null
        val isOffline = snapshot?.optBoolean("isOffline", false) ?: false

        val measurementMs = if (snapshot != null && !snapshot.isNull("measurementTimeMs")) {
            snapshot.optLong("measurementTimeMs")
        } else {
            0L
        }
        val isStale = measurementMs > 0L && (System.currentTimeMillis() - measurementMs) > STALE_THRESHOLD_MS

        val timeTextBase = if (measurementMs > 0L) {
            SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(measurementMs))
        } else {
            snapshot?.optString("measurementTimeLabel")?.takeIf { it.isNotBlank() } ?: "—"
        }
        val timeDisplay = if (isOffline || isStale) "⚠ $timeTextBase" else timeTextBase

        val category = AqiCategoryKt.fromAqi(aqi)
        val aqiColor = category?.readableTextColor(isDark) ?: secondaryText
        val pillBgColor = category?.badgeBgColor(isDark) ?: neutralPillBg
        val pillTextColor = category?.badgeTextColor(isDark) ?: secondaryText
        val statusText = category?.label ?: "Nema podataka"

        views.setTextViewText(R.id.tv_city, city)
        views.setTextViewText(R.id.tv_time, timeDisplay)
        views.setTextViewText(R.id.tv_aqi_value, aqi?.toString() ?: "—")
        views.setTextColor(R.id.tv_aqi_value, aqiColor)
        views.setTextViewText(R.id.tv_aqi_status, statusText)
        views.setTextColor(R.id.tv_aqi_status, pillTextColor)
        views.setInt(R.id.iv_pill_bg, "setColorFilter", pillBgColor)

        val density = context.resources.displayMetrics.density
        val scaleWidthPx = ((if (isCompact) 180f else 320f) * density).toInt()
        val scaleHeightPx = ((if (isCompact) 16f else 20f) * density).toInt()
        val barHeightPx = (if (isCompact) 7f else 9f) * density
        val scaleBitmap = AqiScaleRenderer.renderScaleBitmap(
            widthPx = scaleWidthPx,
            heightPx = scaleHeightPx,
            aqi = aqi,
            barHeightPx = barHeightPx,
        )
        views.setImageViewBitmap(R.id.iv_aqi_scale, scaleBitmap)

        views.setViewVisibility(
            R.id.ll_extra_params,
            if (showExtra) View.VISIBLE else View.GONE,
        )

        if (isCompact) {
            val pm25Cat = AqiCategoryKt.fromAqi(pm25)
            val pm10Cat = AqiCategoryKt.fromAqi(pm10)
            views.setTextViewText(R.id.tv_pm25_compact, "PM2.5 ${pm25?.toString() ?: "—"}")
            views.setTextColor(R.id.tv_pm25_compact, pm25Cat?.readableTextColor(isDark) ?: secondaryText)
            views.setTextViewText(R.id.tv_pm10_compact, "PM10 ${pm10?.toString() ?: "—"}")
            views.setTextColor(R.id.tv_pm10_compact, pm10Cat?.readableTextColor(isDark) ?: secondaryText)
        } else {
            views.setTextViewText(R.id.tv_station_subtitle, subtitle)
            views.setTextColor(R.id.tv_station_subtitle, secondaryText)
            views.setInt(R.id.iv_divider_v, "setBackgroundColor", dividerColor)

            views.setTextColor(R.id.tv_pm25_label, primaryText)
            views.setTextColor(R.id.tv_pm25_aqi_tag, secondaryText)
            views.setTextViewText(R.id.tv_pm25_value, pm25?.toString() ?: "—")
            views.setTextColor(
                R.id.tv_pm25_value,
                AqiCategoryKt.fromAqi(pm25)?.readableTextColor(isDark) ?: secondaryText,
            )

            views.setTextColor(R.id.tv_pm10_label, primaryText)
            views.setTextColor(R.id.tv_pm10_aqi_tag, secondaryText)
            views.setTextViewText(R.id.tv_pm10_value, pm10?.toString() ?: "—")
            views.setTextColor(
                R.id.tv_pm10_value,
                AqiCategoryKt.fromAqi(pm10)?.readableTextColor(isDark) ?: secondaryText,
            )
        }

        // Tap main widget body -> open Flutter app directly to this widget's station
        val openUri = Uri.parse("aquarius://open?stationId=${Uri.encode(stationId)}")
        val openIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            openUri,
        )
        views.setOnClickPendingIntent(R.id.widget_root, openIntent)

        // Tap refresh button -> trigger Dart background callback to fetch fresh WAQI data
        val refreshUri = Uri.parse(
            "aquarius://refresh?stationId=${Uri.encode(stationId)}&appWidgetId=$appWidgetId",
        )
        val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(context, refreshUri)
        views.setOnClickPendingIntent(R.id.btn_refresh, refreshIntent)

        return views
    }

    private fun resolveIsDark(context: Context, setting: String): Boolean {
        return when (setting) {
            "dark" -> true
            "light" -> false
            else -> {
                val nightModeFlags =
                    context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
                nightModeFlags == Configuration.UI_MODE_NIGHT_YES
            }
        }
    }
}
