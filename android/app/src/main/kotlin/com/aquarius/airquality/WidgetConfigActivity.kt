package com.aquarius.airquality

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.ArrayAdapter
import android.widget.Button
import android.widget.RadioGroup
import android.widget.Spinner
import android.widget.Switch
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray

class WidgetConfigActivity : Activity() {
    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID

    private data class StationOption(
        val id: String,
        val label: String,
    ) {
        override fun toString(): String = label
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)

        appWidgetId = intent?.extras?.getInt(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID

        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }

        setContentView(R.layout.activity_widget_config)

        val widgetData = HomeWidgetPlugin.getData(this)
        val stations = loadStations(widgetData)

        val spinner = findViewById<Spinner>(R.id.spinner_station)
        val radioGroup = findViewById<RadioGroup>(R.id.rg_theme)
        val extraSwitch = findViewById<Switch>(R.id.switch_extra_params)
        val saveButton = findViewById<Button>(R.id.btn_save_widget)

        val adapter = ArrayAdapter(
            this,
            android.R.layout.simple_spinner_dropdown_item,
            stations,
        )
        spinner.adapter = adapter

        val currentStationId = widgetData.getString("widget_${appWidgetId}_station_id", null)
        val selectedIndex = stations.indexOfFirst { it.id == currentStationId }
        if (selectedIndex >= 0) {
            spinner.setSelection(selectedIndex)
        }

        val currentTheme = widgetData.getString("widget_${appWidgetId}_theme", "system")
        when (currentTheme) {
            "light" -> radioGroup.check(R.id.rb_theme_light)
            "dark" -> radioGroup.check(R.id.rb_theme_dark)
            else -> radioGroup.check(R.id.rb_theme_system)
        }

        extraSwitch.isChecked = widgetData.getBoolean("widget_${appWidgetId}_show_extra", true)

        saveButton.setOnClickListener {
            val chosenStation = stations.getOrNull(spinner.selectedItemPosition)
                ?: StationOption("A377350", "Kragujevac, Nikole Pašića")
            val chosenTheme = when (radioGroup.checkedRadioButtonId) {
                R.id.rb_theme_light -> "light"
                R.id.rb_theme_dark -> "dark"
                else -> "system"
            }

            widgetData.edit()
                .putString("widget_${appWidgetId}_station_id", chosenStation.id)
                .putString("widget_${appWidgetId}_theme", chosenTheme)
                .putBoolean("widget_${appWidgetId}_show_extra", extraSwitch.isChecked)
                .apply()

            val manager = AppWidgetManager.getInstance(this)
            val info = manager.getAppWidgetInfo(appWidgetId)
            val isCompact = info?.provider?.className?.contains("Compact") == true
            AquariusWidgetRenderer.renderWidgets(
                context = this,
                appWidgetManager = manager,
                appWidgetIds = intArrayOf(appWidgetId),
                widgetData = widgetData,
                isCompact = isCompact,
            )

            val resultValue = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            setResult(RESULT_OK, resultValue)
            finish()
        }
    }

    private fun loadStations(widgetData: android.content.SharedPreferences): List<StationOption> {
        val raw = widgetData.getString("saved_stations_summary_json", null)
        val list = mutableListOf<StationOption>()
        if (!raw.isNullOrBlank()) {
            runCatching {
                val arr = JSONArray(raw)
                for (i in 0 until arr.length()) {
                    val obj = arr.getJSONObject(i)
                    val id = obj.optString("id")
                    val title = obj.optString("displayTitle").ifBlank { id }
                    if (id.isNotBlank()) {
                        list.add(StationOption(id, "$title ($id)"))
                    }
                }
            }
        }
        if (list.isEmpty()) {
            list.add(StationOption("A377350", "Kragujevac, Nikole Pašića (A377350)"))
        }
        return list
    }
}
