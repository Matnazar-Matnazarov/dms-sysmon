import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins
import qs.DCommon.Widgets

// System monitor built on DMS's own DgopService (no extra processes).
// The pill shows the chosen metrics; the popout adds 2-minute graphs, per-core load,
// disks and the top processes. Process sampling is subscribed only while the popout
// is open, so the bar costs nothing beyond the metrics it shows.
PluginComponent {
    id: root

    // ── Settings ──
    function opt(key, def) { return pluginData[key] ?? def; }
    readonly property bool showCpu: opt("showCpu", true)
    readonly property bool showTemp: opt("showTemp", true)
    readonly property bool showRam: opt("showRam", true)
    readonly property bool showGpu: opt("showGpu", true)
    readonly property bool showIcons: opt("showIcons", true)
    readonly property bool showDisk: opt("showDisk", false)
    readonly property string look: opt("look", "text")
    readonly property bool colorByLevel: opt("colorByLevel", true)
    readonly property int diskWarn: opt("diskWarn", 85)
    readonly property int diskCrit: opt("diskCrit", 95)
    readonly property int cpuWarn: opt("cpuWarn", 70)
    readonly property int cpuCrit: opt("cpuCrit", 90)
    readonly property int tempWarn: opt("tempWarn", 75)
    readonly property int tempCrit: opt("tempCrit", 90)
    readonly property int ramWarn: opt("ramWarn", 75)
    readonly property int ramCrit: opt("ramCrit", 90)

    // ── Data ──
    readonly property var gpu: (DgopService.availableGpus || [])[0] ?? null
    readonly property real cpu: DgopService.cpuUsage || 0
    readonly property real cpuTemp: DgopService.cpuTemperature || 0
    readonly property real ram: DgopService.memoryUsage || 0
    readonly property real disk: {
        const m = (DgopService.diskMounts || []).find(d => d.mount === "/");
        return m ? parseFloat(String(m.percent).replace("%", "")) || 0 : 0;
    }
    readonly property real gpuTemp: gpu?.temperature || 0

    // 2 minutes of history at the service's 3 s interval.
    readonly property int historyLength: 40
    property var cpuHistory: []
    property var ramHistory: []
    property var tempHistory: []
    function push(arr, v) {
        const a = arr.concat([v]);
        return a.length > historyLength ? a.slice(a.length - historyLength) : a;
    }
    Connections {
        target: DgopService
        function onCpuUsageChanged() {
            root.cpuHistory = root.push(root.cpuHistory, root.cpu);
            root.ramHistory = root.push(root.ramHistory, root.ram);
            root.tempHistory = root.push(root.tempHistory, root.cpuTemp);
        }
    }

    function level(v, warn, crit) { return v >= crit ? 2 : v >= warn ? 1 : 0; }
    function levelColor(l, base) { return !colorByLevel ? base : l === 2 ? Theme.error : l === 1 ? Theme.warning : base; }

    // ── Subscriptions ──
    property bool popoutOpen: false
    readonly property var barModules: {
        const m = ["cpu"];
        if (showRam) m.push("memory");
        if (showGpu) m.push("gpu");
        if (showDisk) m.push("diskmounts");
        return m;
    }
    property var heldModules: []
    property string heldGpu: ""
    function resubscribe() {
        if (heldModules.length) DgopService.removeRef(heldModules);
        if (heldGpu) DgopService.removeGpuPciId(heldGpu);
        const mods = barModules.slice();
        if (popoutOpen) { if (!mods.includes("diskmounts")) mods.push("diskmounts"); mods.push("processes"); }
        DgopService.addRef(mods);
        heldModules = mods;
        heldGpu = showGpu && gpu?.pciId ? gpu.pciId : "";
        if (heldGpu) DgopService.addGpuPciId(heldGpu);
    }
    onBarModulesChanged: resubscribe()
    onPopoutOpenChanged: resubscribe()
    onGpuChanged: if ((gpu?.pciId ?? "") !== heldGpu) resubscribe()
    Component.onCompleted: resubscribe()
    Component.onDestruction: {
        if (heldModules.length) DgopService.removeRef(heldModules);
        if (heldGpu) DgopService.removeGpuPciId(heldGpu);
    }

    // Left click: DMS's process manager (kill, pause/continue, priority…), anchored to the pill.
    // Right click: this plugin's own panel with graphs, cores and disks.
    pillClickAction: () => root.openProcessList()
    pillRightClickAction: () => root.openOwnPopout()

    // Opens this plugin's own popout even when a click action is set
    // (PluginComponent.triggerPopout() runs pillClickAction if there is one).
    function openOwnPopout() {
        const action = pillClickAction;
        pillClickAction = null;
        triggerPopout();
        pillClickAction = action;
    }

    function openProcessList() {
        DgopService.setSortBy("cpu");
        if (!PopoutService.processListPopoutLoader) {
            PopoutService.toggleProcessListModal();
            return;
        }
        PopoutService.processListPopoutLoader.active = true;
        Qt.callLater(() => {
            const popout = PopoutService.processListPopout || PopoutService.processListPopoutLoader.item;
            if (!popout)
                return;
            const screen = root.parentScreen || Screen;
            const edge = root.axis?.edge;
            const barPosition = edge === "left" ? 2 : edge === "right" ? 3 : edge === "top" ? 0 : 1;
            const pos = SettingsData.getPopupTriggerPosition(root.mapToItem(null, 0, 0), screen, root.barThickness, root.width, root.barSpacing, barPosition, root.barConfig);
            if (popout.setBarContext)
                popout.setBarContext(barPosition, root.barConfig?.bottomGap ?? 0);
            if (popout.setTriggerPosition)
                popout.setTriggerPosition(pos.x, pos.y, pos.width, root.section, screen, barPosition, root.barThickness, root.barSpacing, root.barConfig);
            PopoutManager.requestPopout(popout, undefined, "dms-sysmon-processes");
        });
    }
    popoutWidth: 420

    // ── Bar ──
    component Metric: Item {
        property string icon: ""
        property string text: ""
        property string probe: "100%"
        property int lvl: 0
        property real pct: 0
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight
        Row {
            id: row
            spacing: 2
            DIcon {
                visible: root.showIcons
                name: parent.parent.icon
                size: Theme.barIconSize(root.barThickness, -6)
                color: root.levelColor(parent.parent.lvl, Theme.primary)
                anchors.verticalCenter: parent.verticalCenter
            }
            StyledText {
                id: probeText
                visible: false
                text: parent.parent.probe
                font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale)
                font.features: { "tnum": 1 }
            }
            StyledText {
                text: parent.parent.text
                width: probeText.implicitWidth
                horizontalAlignment: Text.AlignRight
                font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale)
                font.features: { "tnum": 1 }
                color: root.levelColor(parent.parent.lvl, Theme.surfaceText)
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        // "Bar" look: a thin fill line under the metric.
        Rectangle {
            visible: root.look === "bar"
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.bottomMargin: -3
            height: 2
            radius: 1
            width: parent.width * Math.min(100, Math.max(0, parent.pct)) / 100
            color: root.levelColor(parent.lvl, Theme.primary)
        }
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingS
            Metric { visible: root.showCpu; icon: "memory"; pct: root.cpu; text: Math.round(root.cpu) + "%"; lvl: root.level(root.cpu, root.cpuWarn, root.cpuCrit) }
            Metric { visible: root.showTemp && root.cpuTemp > 0; icon: "device_thermostat"; probe: "100°"; text: Math.round(root.cpuTemp) + "°"; lvl: root.level(root.cpuTemp, root.tempWarn, root.tempCrit) }
            Metric { visible: root.showRam; icon: "memory_alt"; pct: root.ram; text: Math.round(root.ram) + "%"; lvl: root.level(root.ram, root.ramWarn, root.ramCrit) }
            Metric { visible: root.showDisk; icon: "hard_drive"; pct: root.disk; text: Math.round(root.disk) + "%"; lvl: root.level(root.disk, root.diskWarn, root.diskCrit) }
            Metric { visible: root.showGpu && root.gpuTemp > 0; icon: "developer_board"; probe: "100°"; text: Math.round(root.gpuTemp) + "°"; lvl: root.level(root.gpuTemp, root.tempWarn, root.tempCrit) }
        }
    }
    verticalBarPill: Component {
        Column {
            spacing: 2
            Repeater {
                model: [
                    { on: root.showCpu, v: Math.round(root.cpu) + "", l: root.level(root.cpu, root.cpuWarn, root.cpuCrit) },
                    { on: root.showTemp && root.cpuTemp > 0, v: Math.round(root.cpuTemp) + "°", l: root.level(root.cpuTemp, root.tempWarn, root.tempCrit) },
                    { on: root.showRam, v: Math.round(root.ram) + "", l: root.level(root.ram, root.ramWarn, root.ramCrit) },
                    { on: root.showDisk, v: Math.round(root.disk) + "", l: root.level(root.disk, root.diskWarn, root.diskCrit) },
                    { on: root.showGpu && root.gpuTemp > 0, v: Math.round(root.gpuTemp) + "°", l: root.level(root.gpuTemp, root.tempWarn, root.tempCrit) }
                ].filter(x => x.on)
                delegate: StyledText {
                    required property var modelData
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.v
                    font.pixelSize: Theme.fontSizeSmall
                    font.features: { "tnum": 1 }
                    color: root.levelColor(modelData.l, Theme.surfaceText)
                }
            }
        }
    }

    // ── Popout ──
    function fmtGB(mb) { return (mb / 1024).toFixed(1) + " GB"; }

    component Card: StyledRect {
        default property alias content: body.data
        property string title: ""
        property string value: ""
        property color valueColor: Theme.surfaceText
        width: parent.width
        height: body.implicitHeight + head.height + Theme.spacingM * 2 + Theme.spacingS
        radius: Theme.cornerRadius
        color: Theme.surfaceContainerHigh
        Row {
            id: head
            x: Theme.spacingM; y: Theme.spacingM
            width: parent.width - Theme.spacingM * 2
            StyledText { width: parent.width / 2; text: parent.parent.title; font.pixelSize: Theme.fontSizeSmall; font.weight: Font.Medium; color: Theme.surfaceVariantText }
            StyledText { width: parent.width / 2; horizontalAlignment: Text.AlignRight; text: parent.parent.value; font.pixelSize: Theme.fontSizeMedium; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: parent.parent.valueColor }
        }
        Column {
            id: body
            x: Theme.spacingM
            anchors.top: head.bottom; anchors.topMargin: Theme.spacingS
            width: parent.width - Theme.spacingM * 2
            spacing: Theme.spacingS
        }
    }

    popoutContent: Component {
        PopoutComponent {
            headerText: "System"
            detailsText: (DgopService.cpuModel || "").replace(/\(R\)|\(TM\)|CPU|@.*$/g, "").trim()
            showCloseButton: false
            onVisibleChanged: root.popoutOpen = visible

            Column {
                width: parent.width
                spacing: Theme.spacingS

                Card {
                    title: "Processor" + (root.cpuTemp > 0 ? " · " + Math.round(root.cpuTemp) + "°C" : "")
                    value: root.cpu.toFixed(0) + "%"
                    valueColor: root.levelColor(root.level(root.cpu, root.cpuWarn, root.cpuCrit), Theme.surfaceText)
                    DSparkline {
                        width: parent.width; height: 44
                        values: root.cpuHistory
                        secondaryValues: root.tempHistory
                        minimum: 0; maximum: 100
                        historyLength: root.historyLength
                    }
                    // Per-core load
                    Row {
                        width: parent.width
                        height: 18
                        spacing: 2
                        Repeater {
                            model: DgopService.perCoreCpuUsage || []
                            delegate: Rectangle {
                                required property var modelData
                                width: (parent.width - (DgopService.perCoreCpuUsage.length - 1) * 2) / Math.max(1, DgopService.perCoreCpuUsage.length)
                                height: parent.height
                                radius: 3
                                color: Theme.withAlpha(Theme.surfaceVariantText, 0.15)
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: parent.height * Math.min(1, (Number(modelData) || 0) / 100)
                                    radius: 3
                                    color: root.levelColor(root.level(Number(modelData) || 0, root.cpuWarn, root.cpuCrit), Theme.primary)
                                }
                            }
                        }
                    }
                }

                Card {
                    title: "Memory · " + root.fmtGB(DgopService.usedMemoryMB) + " of " + root.fmtGB(DgopService.totalMemoryMB)
                           + (DgopService.totalSwapKB > 0 ? " · swap " + (DgopService.usedSwapKB / 1048576).toFixed(1) + " GB" : "")
                    value: root.ram.toFixed(0) + "%"
                    valueColor: root.levelColor(root.level(root.ram, root.ramWarn, root.ramCrit), Theme.surfaceText)
                    DSparkline {
                        width: parent.width; height: 36
                        values: root.ramHistory
                        minimum: 0; maximum: 100
                        historyLength: root.historyLength
                    }
                }

                Card {
                    visible: (DgopService.diskMounts || []).length > 0
                    title: "Disks"
                    Repeater {
                        model: (DgopService.diskMounts || []).filter(d => !/^\/(boot|run|efi)/.test(d.mount) && d.mount.indexOf("/snap") !== 0).slice(0, 4)
                        delegate: Column {
                            required property var modelData
                            readonly property real pct: parseFloat(String(modelData.percent).replace("%", "")) || 0
                            width: parent.width
                            spacing: 3
                            Row {
                                width: parent.width
                                StyledText { width: parent.width / 2; text: modelData.mount; font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceText }
                                StyledText { width: parent.width / 2; horizontalAlignment: Text.AlignRight; text: modelData.percent + " · " + (modelData.avail || "") + " free"; font.pixelSize: Theme.fontSizeSmall; font.features: { "tnum": 1 }; color: Theme.surfaceVariantText }
                            }
                            Rectangle {
                                width: parent.width; height: 6; radius: 3
                                color: Theme.withAlpha(Theme.surfaceVariantText, 0.15)
                                Rectangle {
                                    width: parent.width * Math.min(1, pct / 100); height: parent.height; radius: 3
                                    color: root.levelColor(root.level(pct, root.diskWarn, root.diskCrit), Theme.primary)
                                }
                            }
                        }
                    }
                }

                Card {
                    title: "Top processes"
                    Repeater {
                        model: (DgopService.processes || []).slice().sort((a, b) => b.cpu - a.cpu).slice(0, 5)
                        delegate: Row {
                            required property var modelData
                            width: parent.width
                            StyledText { width: parent.width * 0.6; text: modelData.command; elide: Text.ElideRight; font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceText }
                            StyledText { width: parent.width * 0.2; horizontalAlignment: Text.AlignRight; text: modelData.cpu.toFixed(1) + "%"; font.pixelSize: Theme.fontSizeSmall; font.features: { "tnum": 1 }; color: Theme.surfaceText }
                            StyledText { width: parent.width * 0.2; horizontalAlignment: Text.AlignRight; text: (modelData.memoryKB / 1024).toFixed(0) + " MB"; font.pixelSize: Theme.fontSizeSmall; font.features: { "tnum": 1 }; color: Theme.surfaceVariantText }
                        }
                    }
                    DButton {
                        text: "Open task manager"
                        iconName: "open_in_new"
                        variant: "tonal"
                        onClicked: { root.closePopout(); root.openProcessList(); }
                    }
                }
            }
        }
    }
}
