pragma ComponentBehavior: Bound

import "../../../utils/scripts/displayhelpers.js" as DisplayHelpers
import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.pages.display

PageBase {
    id: root

    property bool advancedExpanded: false

    readonly property var mon: DisplaySettings.selectedMonitor
    readonly property var monOverride: DisplaySettings.monitorOverrideInfo(mon)
    readonly property bool monitorOverridden: monOverride.overridden
    readonly property bool busyOrPending: DisplaySettings.confirmPending || DisplaySettings.applying
    readonly property bool monitorLocked: !mon || monitorOverridden || busyOrPending
    readonly property bool monitorDisabled: !mon || mon.disabled

    readonly property bool showEnableToggle: (DisplaySettings.monitors?.length ?? 0) > 1
    readonly property bool showMirrorRow: (DisplaySettings.monitors?.length ?? 0) > 1 && !monitorDisabled
    readonly property bool showVrrRow: !!mon && !monitorDisabled && mon.vrrCapable
    readonly property bool showHdrRow: !!mon && !monitorDisabled && mon.hdrCapable
    readonly property bool showSdrSliders: showHdrRow && DisplayHelpers.isHdrPreset(mon.cm)

    readonly property var modeGroups: mon ? (mon.modeGroups ?? []) : []
    readonly property string currentResKey: mon ? `${Math.round(mon.width)}x${Math.round(mon.height)}` : ""
    readonly property var currentResGroup: {
        for (let i = 0; i < modeGroups.length; i++) {
            if (modeGroups[i].resKey === currentResKey)
                return modeGroups[i];
        }
        return modeGroups.length > 0 ? modeGroups[0] : null;
    }
    readonly property var currentRates: currentResGroup ? (currentResGroup.rates ?? []) : []

    readonly property var scaleModel: {
        const list = [];
        for (let i = 0; i < DisplayHelpers.MONITOR_SCALES.length; i++)
            list.push(DisplayHelpers.MONITOR_SCALES[i]);
        if (mon && !mon.scaleAuto) {
            const cur = Math.round(mon.scale * 100) / 100;
            const exists = list.some(s => typeof s.value === "number" && Math.abs(s.value - cur) < 0.01);
            if (!exists) {
                list.push({
                    label: `${Math.round(cur * 100)}%`,
                    value: cur
                });
            }
        }
        return list;
    }

    readonly property var mirrorTargets: {
        const list = [{ label: Tr.tr("None"), value: "" }];
        const all = DisplaySettings.monitors ?? [];
        for (let i = 0; i < all.length; i++) {
            const other = all[i];
            if (!other || !mon || other.name === mon.name || other.disabled)
                continue;
            list.push({
                label: other.description ? `${other.name} (${other.description})` : other.name,
                value: other.name
            });
        }
        return list;
    }

    readonly property var colorSpaceModel: {
        const list = [
            { label: Tr.tr("sRGB (default)"), value: "srgb" },
            { label: Tr.tr("Auto"), value: "auto" },
            { label: Tr.tr("Wide gamut (BT.2020)"), value: "wide" },
            { label: Tr.tr("EDID primaries"), value: "edid" },
            { label: Tr.tr("DCI-P3"), value: "dcip3" },
            { label: Tr.tr("Display P3"), value: "dp3" },
            { label: Tr.tr("Adobe RGB"), value: "adobe" }
        ];
        if (mon && mon.hdrCapable) {
            list.push({ label: Tr.tr("HDR (PQ)"), value: "hdr" });
            list.push({ label: Tr.tr("HDR (EDID)"), value: "hdredid" });
        }
        return list;
    }

    readonly property list<MenuItem> transformItems: [
        MenuItem {
            text: Tr.tr("Landscape (0°)")
            value: 0
        },
        MenuItem {
            text: Tr.tr("Portrait (90°)")
            value: 1
        },
        MenuItem {
            text: Tr.tr("Landscape flipped (180°)")
            value: 2
        },
        MenuItem {
            text: Tr.tr("Portrait flipped (270°)")
            value: 3
        }
    ]

    readonly property list<MenuItem> perMonitorVrrItems: [
        MenuItem {
            text: Tr.tr("Use global default")
            value: -1
        },
        MenuItem {
            text: Tr.tr("Off")
            value: 0
        },
        MenuItem {
            text: Tr.tr("Always on")
            value: 1
        },
        MenuItem {
            text: Tr.tr("Fullscreen only")
            value: 2
        },
        MenuItem {
            text: Tr.tr("Fullscreen games & video")
            value: 3
        }
    ]

    readonly property list<MenuItem> globalVrrItems: [
        MenuItem {
            text: Tr.tr("Off")
            value: 0
        },
        MenuItem {
            text: Tr.tr("Always on")
            value: 1
        },
        MenuItem {
            text: Tr.tr("Fullscreen only")
            value: 2
        },
        MenuItem {
            text: Tr.tr("Fullscreen games & video")
            value: 3
        }
    ]

    readonly property list<MenuItem> directScanoutItems: [
        MenuItem {
            text: Tr.tr("Disabled")
            value: 0
        },
        MenuItem {
            text: Tr.tr("Enabled")
            value: 1
        },
        MenuItem {
            text: Tr.tr("Auto")
            value: 2
        }
    ]

    readonly property list<MenuItem> autoHdrItems: [
        MenuItem {
            text: Tr.tr("Disabled")
            value: 0
        },
        MenuItem {
            text: Tr.tr("HDR")
            value: 1
        },
        MenuItem {
            text: Tr.tr("HDR (EDID)")
            value: 2
        }
    ]

    readonly property list<MenuItem> hwCursorItems: [
        MenuItem {
            text: Tr.tr("Auto")
            value: 2
        },
        MenuItem {
            text: Tr.tr("Enabled")
            value: 0
        },
        MenuItem {
            text: Tr.tr("Disabled (software cursor)")
            value: 1
        }
    ]

    readonly property list<MenuItem> noBreakVrrItems: [
        MenuItem {
            text: Tr.tr("Auto")
            value: 2
        },
        MenuItem {
            text: Tr.tr("Enabled")
            value: 1
        },
        MenuItem {
            text: Tr.tr("Disabled")
            value: 0
        }
    ]

    readonly property list<MenuItem> sdrEotfItems: [
        MenuItem {
            text: Tr.tr("Default")
            value: "default"
        },
        MenuItem {
            text: Tr.tr("Auto")
            value: "auto"
        },
        MenuItem {
            text: Tr.tr("sRGB")
            value: "srgb"
        },
        MenuItem {
            text: Tr.tr("Gamma 2.2")
            value: "gamma22"
        },
        MenuItem {
            text: Tr.tr("Forced Gamma 2.2")
            value: "forced_gamma22"
        }
    ]

    function globalSubtext(hyprName: string, normalText: string): string {
        if (DisplaySettings.isGlobalOverridden(hyprName))
            return Tr.tr("Managed in hypr-user.lua • %1").arg(normalText);
        return normalText;
    }

    function monitorSubtext(normalText: string): string {
        if (monitorOverridden)
            return Tr.tr("Managed in hypr-user.lua (%1)").arg(monOverride.matchedOutput);
        return normalText;
    }

    title: Tr.tr("Display")

    Component.onCompleted: {
        DisplaySettings.activeListeners += 1;
        DisplaySettings.load();
    }

    Component.onDestruction: {
        DisplaySettings.activeListeners = Math.max(0, DisplaySettings.activeListeners - 1);
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // 15-second live confirmation banner
        ConfirmChangesBanner {
            pending: DisplaySettings.confirmPending
            secondsLeft: DisplaySettings.confirmSecondsLeft
            summary: DisplaySettings.confirmSummary
            Layout.bottomMargin: visible ? Tokens.spacing.medium : 0
            onKeepClicked: DisplaySettings.keepPendingChanges()
            onRevertClicked: DisplaySettings.revertPendingChanges()
        }

        // Error banner
        StyledRect {
            Layout.fillWidth: true
            Layout.bottomMargin: visible ? Tokens.spacing.medium : 0
            visible: DisplaySettings.lastError !== ""
            implicitHeight: errRow.implicitHeight + Tokens.padding.medium * 2
            radius: Tokens.rounding.extraLarge
            color: Colours.palette.m3errorContainer

            RowLayout {
                id: errRow

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Tokens.padding.medium
                spacing: Tokens.spacing.medium

                MaterialIcon {
                    text: "error"
                    color: Colours.palette.m3onErrorContainer
                    fontStyle: Tokens.font.icon.medium
                }

                StyledText {
                    Layout.fillWidth: true
                    text: DisplaySettings.lastError
                    color: Colours.palette.m3onErrorContainer
                    font: Tokens.font.body.small
                    wrapMode: Text.WordWrap
                }

                IconButton {
                    icon: "close"
                    type: IconButton.Text
                    inactiveOnColour: Colours.palette.m3onErrorContainer
                    onClicked: DisplaySettings.lastError = ""
                }
            }
        }

        // Option A override info banner
        StyledRect {
            Layout.fillWidth: true
            Layout.bottomMargin: visible ? Tokens.spacing.medium : 0
            visible: DisplaySettings.hasAnyUserOverrides
            implicitHeight: overrideRow.implicitHeight + Tokens.padding.medium * 2
            radius: Tokens.rounding.extraLarge
            color: Colours.tPalette.m3surfaceContainerHigh

            RowLayout {
                id: overrideRow

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Tokens.padding.medium
                anchors.leftMargin: Tokens.padding.large
                anchors.rightMargin: Tokens.padding.large
                spacing: Tokens.spacing.medium

                MaterialIcon {
                    text: "lock"
                    color: Colours.palette.m3tertiary
                    fontStyle: Tokens.font.icon.medium
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.tr("Some settings are overridden in hypr-user.lua")
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.tr("Locked controls show your active Hyprland values. Remove them from hypr-user.lua to manage them here.")
                        color: Colours.palette.m3outline
                        font: Tokens.font.label.small
                        wrapMode: Text.WordWrap
                    }
                }

                TextButton {
                    text: Tr.tr("Open file")
                    type: TextButton.Tonal
                    onClicked: DisplaySettings.openUserConfig()
                }
            }
        }

        // Visual arrangement canvas
        MonitorCanvas {
            monitors: DisplaySettings.monitors
            selectedMonitorName: DisplaySettings.selectedMonitorName
            userOverrides: DisplaySettings.userOverrides
            interactionDisabled: root.busyOrPending
            Layout.bottomMargin: Tokens.spacing.medium
            onMonitorSelected: name => DisplaySettings.selectMonitor(name)
            onApplyPositions: positionsMap => DisplaySettings.applyLayoutPositions(positionsMap)
        }

        // Selected monitor info card
        StyledRect {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.small
            visible: !!root.mon
            implicitHeight: infoRow.implicitHeight + Tokens.padding.medium * 2
            radius: Tokens.rounding.extraLarge
            color: Colours.tPalette.m3surfaceContainer

            RowLayout {
                id: infoRow

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Tokens.padding.medium
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.medium

                StyledRect {
                    implicitWidth: 40
                    implicitHeight: 40
                    radius: Tokens.rounding.full
                    color: Colours.palette.m3secondaryContainer

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: root.monitorDisabled ? "desktop_access_disabled" : "monitor"
                        color: Colours.palette.m3onSecondaryContainer
                        fontStyle: Tokens.font.icon.medium
                        fill: 1
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: root.mon ? (root.mon.description ? `${root.mon.name} — ${root.mon.description}` : root.mon.name) : ""
                        font: Tokens.font.body.medium
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: {
                            if (!root.mon)
                                return "";
                            if (root.mon.disabled)
                                return Tr.tr("Display is currently disabled");
                            const parts = [
                                `${root.mon.width}×${root.mon.height} @ ${DisplayHelpers.formatRefreshLabel(root.mon.refreshRate)}`,
                                `${Math.round(root.mon.scale * 100)}%`
                            ];
                            if (root.mon.vrrCapable)
                                parts.push(root.mon.vrrActive ? Tr.tr("VRR active") : Tr.tr("VRR ready"));
                            if (root.mon.hdrCapable)
                                parts.push(DisplayHelpers.isHdrPreset(root.mon.cm) ? Tr.tr("HDR on") : Tr.tr("HDR ready"));
                            if (root.mon.bitdepth === 10)
                                parts.push(Tr.tr("10-bit"));
                            return parts.join(" • ");
                        }
                        color: Colours.palette.m3outline
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }
                }

                IconButton {
                    icon: "refresh"
                    type: IconButton.Text
                    disabled: DisplaySettings.loading
                    onClicked: DisplaySettings.refresh()
                }
            }
        }

        // Basic per-monitor settings
        SectionHeader {
            visible: !!root.mon
            text: root.mon
                ? (root.monitorOverridden
                    ? Tr.tr("%1 settings (managed in hypr-user.lua)").arg(root.mon.name)
                    : Tr.tr("%1 settings").arg(root.mon.name))
                : ""
        }

        ToggleRow {
            id: enableRow

            visible: root.showEnableToggle && !!root.mon
            first: true
            last: root.monitorDisabled
            text: Tr.tr("Use this display")
            subtext: {
                if (root.monitorOverridden)
                    return root.monitorSubtext("");
                if (!root.monitorDisabled && DisplaySettings.enabledMonitorCount <= 1)
                    return Tr.tr("At least one display must remain enabled");
                return Tr.tr("Turn this output on or off");
            }
            disabled: root.monitorLocked || (!root.monitorDisabled && DisplaySettings.enabledMonitorCount <= 1)
            onToggled: {
                if (!root.mon)
                    return;
                const wantDisabled = !checked;
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    { disabled: wantDisabled },
                    true,
                    wantDisabled ? Tr.tr("Disabled %1").arg(root.mon.name) : Tr.tr("Enabled %1").arg(root.mon.name)
                );
            }

            Binding {
                target: enableRow
                property: "checked"
                value: !!root.mon && !root.mon.disabled
            }
        }

        SelectRow {
            id: resRow

            visible: !!root.mon && !root.monitorDisabled
            first: !root.showEnableToggle
            label: Tr.tr("Resolution")
            subtext: root.monitorSubtext(Tr.tr("Display pixel dimensions"))
            disabled: root.monitorLocked || root.modeGroups.length <= 1
            menuItems: [...resVariants.instances]
            fallbackText: root.currentResKey || Tr.tr("Auto")
            onSelected: item => {
                if (!root.mon || !item)
                    return;
                const group = root.modeGroups.find(g => g.resKey === item.value);
                if (!group)
                    return;
                const bestRate = DisplayHelpers.findMatchingRate(group.rates, root.mon.refreshRate);
                const nextHz = bestRate ? bestRate.refresh : root.mon.refreshRate;
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    { width: group.width, height: group.height, refreshRate: nextHz },
                    true,
                    `${group.width}×${group.height} @ ${DisplayHelpers.formatRefreshLabel(nextHz)}`
                );
            }

            Binding {
                target: resRow
                property: "active"
                value: resRow.menuItems.find(i => i.value === root.currentResKey) ?? null
            }

            Variants {
                id: resVariants

                model: root.modeGroups

                MenuItem {
                    required property var modelData

                    text: `${modelData.width} × ${modelData.height}`
                    value: modelData.resKey
                }
            }
        }

        SelectRow {
            id: rateRow

            visible: !!root.mon && !root.monitorDisabled
            label: Tr.tr("Refresh rate")
            subtext: root.monitorSubtext(Tr.tr("Available rates for the selected resolution"))
            disabled: root.monitorLocked || root.currentRates.length <= 1
            menuItems: [...rateVariants.instances]
            fallbackText: root.mon ? DisplayHelpers.formatRefreshLabel(root.mon.refreshRate) : ""
            onSelected: item => {
                if (!root.mon || !item)
                    return;
                const nextHz = Number(item.value);
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    { refreshRate: nextHz },
                    true,
                    `${root.mon.name} @ ${DisplayHelpers.formatRefreshLabel(nextHz)}`
                );
            }

            Binding {
                target: rateRow
                property: "active"
                value: {
                    if (!root.mon)
                        return null;
                    let best = null;
                    let bestDiff = 9999;
                    for (let i = 0; i < rateRow.menuItems.length; i++) {
                        const it = rateRow.menuItems[i];
                        const diff = Math.abs(Number(it.value) - root.mon.refreshRate);
                        if (diff < bestDiff) {
                            best = it;
                            bestDiff = diff;
                        }
                    }
                    return best;
                }
            }

            Variants {
                id: rateVariants

                model: root.currentRates

                MenuItem {
                    required property var modelData

                    text: DisplayHelpers.formatRefreshLabel(modelData.refresh)
                    value: modelData.refresh
                }
            }
        }

        SelectRow {
            id: scaleRow

            visible: !!root.mon && !root.monitorDisabled
            label: Tr.tr("Scale")
            subtext: root.monitorSubtext(Tr.tr("UI and window scaling factor"))
            disabled: root.monitorLocked
            menuItems: [...scaleVariants.instances]
            fallbackText: root.mon ? (root.mon.scaleAuto ? Tr.tr("Auto") : `${Math.round(root.mon.scale * 100)}%`) : ""
            onSelected: item => {
                if (!root.mon || !item)
                    return;
                const isAuto = item.value === "auto";
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    isAuto ? { scaleAuto: true } : { scaleAuto: false, scale: Number(item.value) },
                    true,
                    Tr.tr("Scale set to %1").arg(item.text)
                );
            }

            Binding {
                target: scaleRow
                property: "active"
                value: {
                    if (!root.mon)
                        return null;
                    if (root.mon.scaleAuto)
                        return scaleRow.menuItems.find(i => i.value === "auto") ?? null;
                    return scaleRow.menuItems.find(i => typeof i.value === "number" && Math.abs(i.value - root.mon.scale) < 0.01) ?? null;
                }
            }

            Variants {
                id: scaleVariants

                model: root.scaleModel

                MenuItem {
                    required property var modelData

                    text: modelData.label
                    value: modelData.value
                }
            }
        }

        SelectRow {
            id: transformRow

            visible: !!root.mon && !root.monitorDisabled
            last: !root.showMirrorRow && !root.showVrrRow && !root.showHdrRow
            label: Tr.tr("Orientation")
            subtext: root.monitorSubtext(Tr.tr("Screen rotation"))
            disabled: root.monitorLocked
            menuItems: root.transformItems
            fallbackText: Tr.tr("Landscape (0°)")
            onSelected: item => {
                if (!root.mon || !item)
                    return;
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    { transform: Number(item.value) },
                    true,
                    Tr.tr("Orientation set to %1").arg(item.text)
                );
            }

            Binding {
                target: transformRow
                property: "active"
                value: root.transformItems.find(i => i.value === (root.mon ? (root.mon.transform % 4) : 0)) ?? root.transformItems[0]
            }
        }

        SelectRow {
            id: mirrorRow

            visible: root.showMirrorRow
            last: !root.showVrrRow && !root.showHdrRow
            label: Tr.tr("Mirror display")
            subtext: root.monitorSubtext(Tr.tr("Duplicate another connected display"))
            disabled: root.monitorLocked
            menuItems: [...mirrorVariants.instances]
            fallbackText: Tr.tr("None")
            onSelected: item => {
                if (!root.mon || !item)
                    return;
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    { mirrorOf: String(item.value ?? "") },
                    true,
                    item.value ? Tr.tr("Mirroring %1").arg(item.value) : Tr.tr("Stopped mirroring")
                );
            }

            Binding {
                target: mirrorRow
                property: "active"
                value: mirrorRow.menuItems.find(i => i.value === (root.mon?.mirrorOf ?? "")) ?? mirrorRow.menuItems[0] ?? null
            }

            Variants {
                id: mirrorVariants

                model: root.mirrorTargets

                MenuItem {
                    required property var modelData

                    text: modelData.label
                    value: modelData.value
                }
            }
        }

        SelectRow {
            id: vrrRow

            visible: root.showVrrRow
            last: !root.showHdrRow
            label: Tr.tr("Adaptive Sync (VRR)")
            subtext: root.monitorSubtext(Tr.tr("Per-monitor variable refresh rate (overrides global misc.vrr)"))
            disabled: root.monitorLocked
            menuItems: root.perMonitorVrrItems
            fallbackText: Tr.tr("Use global default")
            onSelected: item => {
                if (!root.mon || !item)
                    return;
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    { vrrMode: Number(item.value) },
                    true,
                    Tr.tr("VRR set to %1").arg(item.text)
                );
            }

            Binding {
                target: vrrRow
                property: "active"
                value: root.perMonitorVrrItems.find(i => i.value === (root.mon ? root.mon.vrrMode : -1)) ?? root.perMonitorVrrItems[0]
            }
        }

        ToggleRow {
            id: hdrToggle

            visible: root.showHdrRow
            last: !root.showSdrSliders
            text: Tr.tr("High Dynamic Range (HDR)")
            subtext: root.monitorSubtext(Tr.tr("Enable HDR PQ output on this display"))
            disabled: root.monitorLocked
            onToggled: {
                if (!root.mon)
                    return;
                const enableHdr = checked;
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    { cm: enableHdr ? "hdr" : "srgb", bitdepth: enableHdr ? 10 : root.mon.bitdepth },
                    true,
                    enableHdr ? Tr.tr("Enabled HDR on %1").arg(root.mon.name) : Tr.tr("Disabled HDR on %1").arg(root.mon.name)
                );
            }

            Binding {
                target: hdrToggle
                property: "checked"
                value: !!root.mon && DisplayHelpers.isHdrPreset(root.mon.cm)
            }
        }

        SliderRow {
            id: sdrBrightnessSlider

            visible: root.showSdrSliders
            icon: "brightness_6"
            label: Tr.tr("SDR content brightness")
            valueLabel: `${Math.round((root.mon?.sdrBrightness ?? 1.0) * 100)}%`
            value: Math.max(0, Math.min(1, ((root.mon?.sdrBrightness ?? 1.0) - 0.5) / 1.5))
            enabled: !root.monitorLocked
            onReleased: v => {
                if (!root.mon)
                    return;
                const nextVal = Math.round((0.5 + v * 1.5) * 20) / 20;
                DisplaySettings.applyMonitorChanges(root.mon.name, { sdrBrightness: nextVal }, false, "");
            }
        }

        SliderRow {
            id: sdrSaturationSlider

            visible: root.showSdrSliders
            last: true
            icon: "contrast"
            label: Tr.tr("SDR content saturation")
            valueLabel: `${Math.round((root.mon?.sdrSaturation ?? 1.0) * 100)}%`
            value: Math.max(0, Math.min(1, (root.mon?.sdrSaturation ?? 1.0) / 1.5))
            enabled: !root.monitorLocked
            onReleased: v => {
                if (!root.mon)
                    return;
                const nextVal = Math.round((v * 1.5) * 20) / 20;
                DisplaySettings.applyMonitorChanges(root.mon.name, { sdrSaturation: nextVal }, false, "");
            }
        }

        // Per-monitor reset action
        RowButton {
            visible: !!root.mon
            Layout.topMargin: Tokens.spacing.small
            first: true
            last: true
            icon: "restart_alt"
            text: root.mon ? Tr.tr("Reset %1 to defaults").arg(root.mon.name) : Tr.tr("Reset display")
            subtext: root.monitorSubtext(Tr.tr("Restore preferred resolution, auto layout, 100% scale and sRGB"))
            disabled: root.monitorLocked
            onClicked: {
                if (root.mon)
                    DisplaySettings.resetMonitor(root.mon.name);
            }
        }

        // Collapsible Advanced section
        SectionHeader {
            text: Tr.tr("Advanced")
        }

        RowButton {
            first: true
            last: !root.advancedExpanded
            icon: "tune"
            text: Tr.tr("Advanced display & rendering settings")
            subtext: Tr.tr("10-bit colour, colour spaces, direct scanout, tearing, XWayland scaling")
            trailingIcon: root.advancedExpanded ? "expand_less" : "expand_more"
            onClicked: root.advancedExpanded = !root.advancedExpanded
        }

        // Advanced per-monitor controls
        ToggleRow {
            id: tenBitToggle

            visible: root.advancedExpanded && !!root.mon && !root.monitorDisabled
            text: Tr.tr("10-bit colour depth")
            subtext: root.monitorSubtext(Tr.tr("Use 10-bit output on %1 (auto-reverts if unsupported)").arg(root.mon?.name ?? ""))
            disabled: root.monitorLocked
            onToggled: {
                if (!root.mon)
                    return;
                const nextDepth = checked ? 10 : 8;
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    { bitdepth: nextDepth },
                    true,
                    Tr.tr("%1-bit colour on %2").arg(nextDepth).arg(root.mon.name)
                );
            }

            Binding {
                target: tenBitToggle
                property: "checked"
                value: !!root.mon && root.mon.bitdepth === 10
            }
        }

        SelectRow {
            id: cmRow

            visible: root.advancedExpanded && !!root.mon && !root.monitorDisabled
            label: Tr.tr("Colour space")
            subtext: root.monitorSubtext(Tr.tr("Color management preset for %1").arg(root.mon?.name ?? ""))
            disabled: root.monitorLocked
            menuItems: [...cmVariants.instances]
            fallbackText: root.mon?.cm ?? "srgb"
            onSelected: item => {
                if (!root.mon || !item)
                    return;
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    { cm: String(item.value) },
                    true,
                    Tr.tr("Colour space set to %1").arg(item.text)
                );
            }

            Binding {
                target: cmRow
                property: "active"
                value: cmRow.menuItems.find(i => i.value === (root.mon?.cm ?? "srgb")) ?? cmRow.menuItems[0] ?? null
            }

            Variants {
                id: cmVariants

                model: root.colorSpaceModel

                MenuItem {
                    required property var modelData

                    text: modelData.label
                    value: modelData.value
                }
            }
        }

        SelectRow {
            id: eotfRow

            visible: root.advancedExpanded && !!root.mon && !root.monitorDisabled
            label: Tr.tr("SDR transfer function (EOTF)")
            subtext: root.monitorSubtext(Tr.tr("Gamma curve used for SDR content on %1").arg(root.mon?.name ?? ""))
            disabled: root.monitorLocked
            menuItems: root.sdrEotfItems
            fallbackText: Tr.tr("Default")
            onSelected: item => {
                if (!root.mon || !item)
                    return;
                DisplaySettings.applyMonitorChanges(
                    root.mon.name,
                    { sdrEotf: String(item.value) },
                    false,
                    ""
                );
            }

            Binding {
                target: eotfRow
                property: "active"
                value: root.sdrEotfItems.find(i => i.value === (root.mon?.sdrEotf ?? "default")) ?? root.sdrEotfItems[0]
            }
        }

        // Advanced global Hyprland rendering options (each individually obeys Option A!)
        SelectRow {
            id: directScanoutRow

            visible: root.advancedExpanded
            label: Tr.tr("Direct scanout")
            subtext: root.globalSubtext("render:direct_scanout", Tr.tr("Bypass compositor for fullscreen apps to reduce latency"))
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("render:direct_scanout")
            menuItems: root.directScanoutItems
            fallbackText: Tr.tr("Disabled")
            onSelected: item => {
                if (item)
                    DisplaySettings.applyGlobalOption("render:direct_scanout", Number(item.value));
            }

            Binding {
                target: directScanoutRow
                property: "active"
                value: root.directScanoutItems.find(i => i.value === Number(DisplaySettings.globalValue("render:direct_scanout") ?? 0)) ?? root.directScanoutItems[0]
            }
        }

        SelectRow {
            id: globalVrrRow

            visible: root.advancedExpanded
            label: Tr.tr("Global VRR default")
            subtext: root.globalSubtext("misc:vrr", Tr.tr("Default VRR policy for monitors without a per-display override"))
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("misc:vrr")
            menuItems: root.globalVrrItems
            fallbackText: Tr.tr("Off")
            onSelected: item => {
                if (item)
                    DisplaySettings.applyGlobalOption("misc:vrr", Number(item.value));
            }

            Binding {
                target: globalVrrRow
                property: "active"
                value: root.globalVrrItems.find(i => i.value === Number(DisplaySettings.globalValue("misc:vrr") ?? 0)) ?? root.globalVrrItems[0]
            }
        }

        ToggleRow {
            visible: root.advancedExpanded
            text: Tr.tr("Allow screen tearing")
            subtext: root.globalSubtext("general:allow_tearing", Tr.tr("Master switch for immediate presentation in tearing-enabled apps"))
            checked: !!DisplaySettings.globalValue("general:allow_tearing")
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("general:allow_tearing")
            onToggled: DisplaySettings.applyGlobalOption("general:allow_tearing", checked)
        }

        SelectRow {
            id: autoHdrRow

            visible: root.advancedExpanded
            label: Tr.tr("Auto-HDR in fullscreen")
            subtext: root.globalSubtext("render:cm_auto_hdr", Tr.tr("Automatically switch HDR-capable displays when a fullscreen app outputs HDR"))
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("render:cm_auto_hdr")
            menuItems: root.autoHdrItems
            fallbackText: Tr.tr("HDR")
            onSelected: item => {
                if (item)
                    DisplaySettings.applyGlobalOption("render:cm_auto_hdr", Number(item.value));
            }

            Binding {
                target: autoHdrRow
                property: "active"
                value: root.autoHdrItems.find(i => i.value === Number(DisplaySettings.globalValue("render:cm_auto_hdr") ?? 1)) ?? root.autoHdrItems[1]
            }
        }

        ToggleRow {
            visible: root.advancedExpanded
            text: Tr.tr("XWayland force zero scaling")
            subtext: root.globalSubtext("xwayland:force_zero_scaling", Tr.tr("Keep XWayland apps sharp at 1× on fractionally scaled displays"))
            checked: !!DisplaySettings.globalValue("xwayland:force_zero_scaling")
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("xwayland:force_zero_scaling")
            onToggled: DisplaySettings.applyGlobalOption("xwayland:force_zero_scaling", checked)
        }

        SelectRow {
            id: hwCursorRow

            visible: root.advancedExpanded
            label: Tr.tr("Hardware cursors")
            subtext: root.globalSubtext("cursor:no_hardware_cursors", Tr.tr("Use GPU cursor planes when supported"))
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("cursor:no_hardware_cursors")
            menuItems: root.hwCursorItems
            fallbackText: Tr.tr("Auto")
            onSelected: item => {
                if (item)
                    DisplaySettings.applyGlobalOption("cursor:no_hardware_cursors", Number(item.value));
            }

            Binding {
                target: hwCursorRow
                property: "active"
                value: root.hwCursorItems.find(i => i.value === Number(DisplaySettings.globalValue("cursor:no_hardware_cursors") ?? 2)) ?? root.hwCursorItems[0]
            }
        }

        SelectRow {
            id: noBreakVrrRow

            visible: root.advancedExpanded
            label: Tr.tr("Keep fullscreen VRR steady on cursor move")
            subtext: root.globalSubtext("cursor:no_break_fs_vrr", Tr.tr("Avoid scheduling extra frames on cursor movement during fullscreen VRR"))
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("cursor:no_break_fs_vrr")
            menuItems: root.noBreakVrrItems
            fallbackText: Tr.tr("Auto")
            onSelected: item => {
                if (item)
                    DisplaySettings.applyGlobalOption("cursor:no_break_fs_vrr", Number(item.value));
            }

            Binding {
                target: noBreakVrrRow
                property: "active"
                value: root.noBreakVrrItems.find(i => i.value === Number(DisplaySettings.globalValue("cursor:no_break_fs_vrr") ?? 2)) ?? root.noBreakVrrItems[0]
            }
        }

        ToggleRow {
            visible: root.advancedExpanded
            text: Tr.tr("Wake display on mouse movement")
            subtext: root.globalSubtext("misc:mouse_move_enables_dpms", Tr.tr("Turn monitors back on when moving the pointer"))
            checked: !!DisplaySettings.globalValue("misc:mouse_move_enables_dpms")
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("misc:mouse_move_enables_dpms")
            onToggled: DisplaySettings.applyGlobalOption("misc:mouse_move_enables_dpms", checked)
        }

        ToggleRow {
            visible: root.advancedExpanded
            text: Tr.tr("Wake display on key press")
            subtext: root.globalSubtext("misc:key_press_enables_dpms", Tr.tr("Turn monitors back on when pressing a key"))
            checked: !!DisplaySettings.globalValue("misc:key_press_enables_dpms")
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("misc:key_press_enables_dpms")
            onToggled: DisplaySettings.applyGlobalOption("misc:key_press_enables_dpms", checked)
        }

        ToggleRow {
            visible: root.advancedExpanded
            text: Tr.tr("Report content type to displays")
            subtext: root.globalSubtext("render:send_content_type", Tr.tr("Allow monitors and TVs to auto-switch game or movie picture modes"))
            checked: !!DisplaySettings.globalValue("render:send_content_type")
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("render:send_content_type")
            onToggled: DisplaySettings.applyGlobalOption("render:send_content_type", checked)
        }

        ToggleRow {
            visible: root.advancedExpanded
            text: Tr.tr("Allow new top layers over fullscreen")
            subtext: root.globalSubtext("layers:allow_new_top_layers_over_existing_fullscreen", Tr.tr("Allow layers entering the top layer to render above an active fullscreen app (disable so overlays hide cleanly after closing special workspaces)"))
            checked: !!DisplaySettings.globalValue("layers:allow_new_top_layers_over_existing_fullscreen")
            disabled: root.busyOrPending || DisplaySettings.isGlobalOverridden("layers:allow_new_top_layers_over_existing_fullscreen")
            onToggled: DisplaySettings.applyGlobalOption("layers:allow_new_top_layers_over_existing_fullscreen", checked)
        }

        RowButton {
            visible: root.advancedExpanded
            last: true
            icon: "delete_sweep"
            text: Tr.tr("Clear all Nexus display overrides")
            subtext: Tr.tr("Reset hypr-monitors.lua and reload Hyprland (keeps your hypr-user.lua intact)")
            disabled: root.busyOrPending || !DisplaySettings.hasManagedOverrides
            onClicked: DisplaySettings.resetAll()
        }
    }
}
