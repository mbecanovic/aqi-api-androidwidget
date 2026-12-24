package com.aquarius.airquality

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF

enum class AqiCategoryKt(
    val label: String,
    val rawColor: Int,
    val lightTextColor: Int,
    val darkTextColor: Int,
    val lightBadgeBg: Int,
    val lightBadgeText: Int,
    val darkBadgeBg: Int,
    val darkBadgeText: Int,
) {
    GOOD(
        label = "Dobar",
        rawColor = Color.parseColor("#009966"),
        lightTextColor = Color.parseColor("#007A52"),
        darkTextColor = Color.parseColor("#34D399"),
        lightBadgeBg = Color.parseColor("#D9F3E8"),
        lightBadgeText = Color.parseColor("#005C3D"),
        darkBadgeBg = Color.parseColor("#0E3B2C"),
        darkBadgeText = Color.parseColor("#6EE7B7"),
    ),
    MODERATE(
        label = "Umeren",
        rawColor = Color.parseColor("#FFDE33"),
        lightTextColor = Color.parseColor("#946800"),
        darkTextColor = Color.parseColor("#FFDE33"),
        lightBadgeBg = Color.parseColor("#FFF3BF"),
        lightBadgeText = Color.parseColor("#5C4300"),
        darkBadgeBg = Color.parseColor("#3E3510"),
        darkBadgeText = Color.parseColor("#FFEA70"),
    ),
    UNHEALTHY_FOR_SENSITIVE(
        label = "Nezdrav za osetljive grupe",
        rawColor = Color.parseColor("#FF9933"),
        lightTextColor = Color.parseColor("#C25700"),
        darkTextColor = Color.parseColor("#FFA94D"),
        lightBadgeBg = Color.parseColor("#FFE4CC"),
        lightBadgeText = Color.parseColor("#7A3500"),
        darkBadgeBg = Color.parseColor("#42270E"),
        darkBadgeText = Color.parseColor("#FFBA73"),
    ),
    UNHEALTHY(
        label = "Nezdrav",
        rawColor = Color.parseColor("#CC0033"),
        lightTextColor = Color.parseColor("#B8002E"),
        darkTextColor = Color.parseColor("#FF6B8B"),
        lightBadgeBg = Color.parseColor("#FCD9E2"),
        lightBadgeText = Color.parseColor("#7A001E"),
        darkBadgeBg = Color.parseColor("#471220"),
        darkBadgeText = Color.parseColor("#FF8FA6"),
    ),
    VERY_UNHEALTHY(
        label = "Veoma nezdrav",
        rawColor = Color.parseColor("#660099"),
        lightTextColor = Color.parseColor("#660099"),
        darkTextColor = Color.parseColor("#D28EFF"),
        lightBadgeBg = Color.parseColor("#EDD9F7"),
        lightBadgeText = Color.parseColor("#4A0070"),
        darkBadgeBg = Color.parseColor("#331447"),
        darkBadgeText = Color.parseColor("#E0B0FF"),
    ),
    HAZARDOUS(
        label = "Opasan",
        rawColor = Color.parseColor("#7E0023"),
        lightTextColor = Color.parseColor("#7E0023"),
        darkTextColor = Color.parseColor("#FF7A97"),
        lightBadgeBg = Color.parseColor("#F5D6DF"),
        lightBadgeText = Color.parseColor("#5C0019"),
        darkBadgeBg = Color.parseColor("#45101F"),
        darkBadgeText = Color.parseColor("#FF9DB2"),
    );

    fun readableTextColor(isDark: Boolean): Int = if (isDark) darkTextColor else lightTextColor

    fun badgeBgColor(isDark: Boolean): Int = if (isDark) darkBadgeBg else lightBadgeBg

    fun badgeTextColor(isDark: Boolean): Int = if (isDark) darkBadgeText else lightBadgeText

    companion object {
        fun fromAqi(aqi: Int?): AqiCategoryKt? {
            if (aqi == null) return null
            return when {
                aqi <= 50 -> GOOD
                aqi <= 100 -> MODERATE
                aqi <= 150 -> UNHEALTHY_FOR_SENSITIVE
                aqi <= 200 -> UNHEALTHY
                aqi <= 300 -> VERY_UNHEALTHY
                else -> HAZARDOUS
            }
        }
    }
}

object AqiScaleRenderer {
    private const val SEGMENT_COUNT = 6
    private const val SEGMENT_WIDTH = 1f / SEGMENT_COUNT

    /**
     * Exact piecewise AQI mapping matching Dart `AqiScaleMath.normalizedPosition`.
     */
    fun normalizedPosition(aqi: Int): Float {
        if (aqi <= 0) return 0f
        val v = aqi.toFloat()
        return when {
            v <= 50f -> (v / 50f) * SEGMENT_WIDTH
            v <= 100f -> SEGMENT_WIDTH + ((v - 50f) / 50f) * SEGMENT_WIDTH
            v <= 150f -> 2f * SEGMENT_WIDTH + ((v - 100f) / 50f) * SEGMENT_WIDTH
            v <= 200f -> 3f * SEGMENT_WIDTH + ((v - 150f) / 50f) * SEGMENT_WIDTH
            v <= 300f -> 4f * SEGMENT_WIDTH + ((v - 200f) / 100f) * SEGMENT_WIDTH
            else -> {
                val frac = ((v - 300f) / 200f).coerceIn(0f, 1f)
                (5f * SEGMENT_WIDTH + frac * SEGMENT_WIDTH).coerceIn(0f, 1f)
            }
        }
    }

    fun renderScaleBitmap(
        widthPx: Int,
        heightPx: Int,
        aqi: Int?,
        barHeightPx: Float,
    ): Bitmap {
        val safeW = widthPx.coerceAtLeast(120)
        val safeH = heightPx.coerceAtLeast(24)
        val bitmap = Bitmap.createBitmap(safeW, safeH, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val markerRadius = (safeH * 0.44f).coerceAtLeast(barHeightPx * 0.72f)
        val horizontalPadding = markerRadius + 2f
        val trackLeft = horizontalPadding
        val trackRight = safeW - horizontalPadding
        val trackWidth = (trackRight - trackLeft).coerceAtLeast(20f)
        val centerY = safeH / 2f
        val barTop = centerY - barHeightPx / 2f
        val barBottom = centerY + barHeightPx / 2f
        val cornerRadius = barHeightPx / 2f

        val categories = AqiCategoryKt.values()
        val segW = trackWidth / categories.size

        for (i in categories.indices) {
            paint.color = categories[i].rawColor
            val left = trackLeft + i * segW
            val right = trackLeft + (i + 1) * segW
            when (i) {
                0 -> {
                    canvas.drawRoundRect(
                        RectF(left, barTop, right + cornerRadius, barBottom),
                        cornerRadius,
                        cornerRadius,
                        paint,
                    )
                    canvas.drawRect(left + cornerRadius, barTop, right, barBottom, paint)
                }
                categories.lastIndex -> {
                    canvas.drawRoundRect(
                        RectF(left - cornerRadius, barTop, right, barBottom),
                        cornerRadius,
                        cornerRadius,
                        paint,
                    )
                    canvas.drawRect(left, barTop, right - cornerRadius, barBottom, paint)
                }
                else -> {
                    canvas.drawRect(left, barTop, right, barBottom, paint)
                }
            }
        }

        val cat = AqiCategoryKt.fromAqi(aqi)
        if (aqi != null && cat != null) {
            val pos = normalizedPosition(aqi)
            val markerX = trackLeft + pos * trackWidth

            val shadowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.argb(64, 0, 0, 0)
            }
            canvas.drawCircle(markerX, centerY + 1.5f, markerRadius, shadowPaint)

            paint.color = Color.WHITE
            canvas.drawCircle(markerX, centerY, markerRadius, paint)

            paint.color = cat.rawColor
            canvas.drawCircle(markerX, centerY, markerRadius * 0.48f, paint)
        }

        return bitmap
    }
}
