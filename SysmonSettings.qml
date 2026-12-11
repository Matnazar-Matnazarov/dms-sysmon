import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Widgets

PluginSettings {
    id: root
    pluginId: "dmsSysmon"

    StyledText { text: "Shown in the bar"; font.pixelSize: Theme.fontSizeLarge; font.weight: Font.Medium; color: Theme.surfaceText }
    ToggleSetting { settingKey: "showCpu"; label: "CPU usage"; defaultValue: true }
    ToggleSetting { settingKey: "showTemp"; label: "CPU temperature"; defaultValue: true }
    ToggleSetting { settingKey: "showRam"; label: "Memory usage"; defaultValue: true }
    ToggleSetting { settingKey: "showGpu"; label: "GPU temperature"; defaultValue: true }
    ToggleSetting { settingKey: "showDisk"; label: "Disk usage (/)"; defaultValue: false }
    ToggleSetting { settingKey: "showIcons"; label: "Icons"; defaultValue: true }
    SelectionSetting {
        settingKey: "look"
        label: "Look"
        description: "Text only, or text with a thin fill line under each value"
        options: [
            { label: "Text", value: "text" },
            { label: "Bar", value: "bar" }
        ]
        defaultValue: "text"
    }
    ToggleSetting { settingKey: "colorByLevel"; label: "Amber and red colours"; description: "Off keeps one fixed colour"; defaultValue: true }

    StyledText { text: "Warning colors"; font.pixelSize: Theme.fontSizeLarge; font.weight: Font.Medium; color: Theme.surfaceText }
    SliderSetting { settingKey: "cpuWarn"; label: "CPU amber at"; minimum: 30; maximum: 100; defaultValue: 70; unit: "%" }
    SliderSetting { settingKey: "cpuCrit"; label: "CPU red at"; minimum: 30; maximum: 100; defaultValue: 90; unit: "%" }
    SliderSetting { settingKey: "tempWarn"; label: "Temperature amber at"; minimum: 40; maximum: 105; defaultValue: 75; unit: "°" }
    SliderSetting { settingKey: "tempCrit"; label: "Temperature red at"; minimum: 40; maximum: 105; defaultValue: 90; unit: "°" }
    SliderSetting { settingKey: "ramWarn"; label: "Memory amber at"; minimum: 30; maximum: 100; defaultValue: 75; unit: "%" }
    SliderSetting { settingKey: "diskWarn"; label: "Disk amber at"; minimum: 50; maximum: 100; defaultValue: 85; unit: "%" }
    SliderSetting { settingKey: "diskCrit"; label: "Disk red at"; minimum: 50; maximum: 100; defaultValue: 95; unit: "%" }
    SliderSetting { settingKey: "ramCrit"; label: "Memory red at"; minimum: 30; maximum: 100; defaultValue: 90; unit: "%" }
}
