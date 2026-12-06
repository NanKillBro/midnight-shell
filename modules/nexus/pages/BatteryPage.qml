pragma ComponentBehavior: Bound

import "../../../utils/scripts/batteryhelpers.js" as BatteryHelpers
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property UPowerDevice displayDevice: UPower.displayDevice
    readonly property UPowerDevice laptopBattery: {
        const devices = UPower.devices.values;
        for (let i = 0; i < devices.length; i++) {
            if (devices[i] && devices[i].isLaptopBattery && devices[i].isPresent)
                return devices[i];
        }
        return null;
    }
    readonly property bool hasBattery: displayDevice && displayDevice.isLaptopBattery
    readonly property real percentage: hasBattery ? displayDevice.percentage : 0
    readonly property int batteryState: hasBattery ? displayDevice.state : UPowerDeviceState.Unknown
    readonly property bool isCharging: hasBattery && [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(batteryState)
    readonly property bool isActivelyCharging: hasBattery && batteryState === UPowerDeviceState.Charging
    readonly property bool isLowBattery: hasBattery && UPower.onBattery && percentage <= 0.2

    readonly property string batteryStatusLabel: {
        if (!hasBattery)
            return Tr.tr("AC Power");
        switch (batteryState) {
        case UPowerDeviceState.Charging:
            return Tr.trCtx("Charging", "battery state");
        case UPowerDeviceState.Discharging:
            return Tr.trCtx("Discharging", "battery state");
        case UPowerDeviceState.FullyCharged:
            return Tr.trCtx("Fully charged", "battery state");
        case UPowerDeviceState.PendingCharge:
            return Tr.trCtx("Plugged in", "battery state");
        case UPowerDeviceState.PendingDischarge:
            return Tr.trCtx("On battery", "battery state");
        case UPowerDeviceState.Empty:
            return Tr.trCtx("Empty", "battery state");
        default:
            return UPower.onBattery ? Tr.trCtx("On battery", "battery state") : Tr.trCtx("Plugged in", "battery state");
        }
    }

    readonly property string batteryDetailText: {
        if (!hasBattery)
            return Tr.tr("No laptop battery detected • Power profile: %1").arg(profileLabel(PowerProfiles.profile));

        if (batteryState === UPowerDeviceState.FullyCharged || (!UPower.onBattery && Math.round(percentage * 100) === 100))
            return Tr.tr("Battery is fully charged");

        if (UPower.onBattery) {
            const rem = formatDuration(displayDevice.timeToEmpty);
            return rem ? Tr.tr("Estimated time remaining: %1").arg(rem) : Tr.tr("Calculating remaining battery life…");
        }

        if (batteryState === UPowerDeviceState.PendingCharge)
            return Tr.tr("Plugged in, not charging");

        const toFull = formatDuration(displayDevice.timeToFull);
        return toFull ? Tr.tr("Time until fully charged: %1").arg(toFull) : Tr.tr("Calculating time until charged…");
    }

    readonly property string batteryMetricsText: {
        if (!hasBattery)
            return "";
        const parts = [];
        const src = laptopBattery ?? displayDevice;
        const rate = Math.abs(displayDevice.changeRate || (src ? src.changeRate : 0));
        if (rate >= 0.05) {
            const rateStr = `${rate.toFixed(1)} W`;
            parts.push(isActivelyCharging ? Tr.tr("Charging at %1").arg(rateStr) : Tr.tr("Drawing %1").arg(rateStr));
        }
        const cap = displayDevice.energyCapacity || (src ? src.energyCapacity : 0);
        const energy = displayDevice.energy || (src ? src.energy : 0);
        if (cap > 0)
            parts.push(`${energy.toFixed(1)} / ${cap.toFixed(1)} Wh`);
        if (src && src.healthSupported && src.healthPercentage > 0)
            parts.push(Tr.tr("Health %1%").arg(Math.round(src.healthPercentage)));
        return parts.join(" • ");
    }

    readonly property bool hasPerformanceProfile: PowerProfiles.hasPerformanceProfile
    readonly property int currentProfile: PowerProfiles.profile
    readonly property real profileSliderValue: BatteryHelpers.profileToSliderValue(currentProfile, hasPerformanceProfile)
    readonly property bool isDegraded: PowerProfiles.degradationReason !== PerformanceDegradationReason.None

    readonly property var accessories: {
        const btRaw = Bluetooth.devices.values;
        const btMapped = [];
        for (let i = 0; i < btRaw.length; i++) {
            const d = btRaw[i];
            if (!d)
                continue;
            btMapped.push({
                name: d.name,
                address: d.address,
                icon: Icons.getBluetoothIcon(d.icon ?? ""),
                connected: d.state === BluetoothDeviceState.Connected || d.connected,
                batteryAvailable: d.batteryAvailable,
                battery: d.battery
            });
        }

        const upRaw = UPower.devices.values;
        const upMapped = [];
        for (let j = 0; j < upRaw.length; j++) {
            const u = upRaw[j];
            if (!u)
                continue;
            upMapped.push({
                model: u.model,
                nativePath: u.nativePath,
                icon: upowerDeviceIcon(u.type),
                isLaptopBattery: u.isLaptopBattery,
                isLinePower: u.type === UPowerDeviceType.LinePower,
                isPresent: u.isPresent,
                percentage: u.percentage,
                charging: u.state === UPowerDeviceState.Charging || u.state === UPowerDeviceState.PendingCharge,
                fullyCharged: u.state === UPowerDeviceState.FullyCharged
            });
        }

        return BatteryHelpers.mergeAccessories(btMapped, upMapped, GlobalConfig.bar.peripheralBatteryExcluded);
    }

    readonly property var idleSnapshots: {
        const vals = GlobalConfig.general.idle.timeouts.values;
        const out = [];
        for (let i = 0; i < vals.length; i++) {
            const t = vals[i];
            if (!t)
                continue;
            out.push({
                enabled: t.enabled,
                timeout: t.timeout,
                idleAction: t.idleAction,
                returnAction: t.returnAction
            });
        }
        return out;
    }

    readonly property var dpmsState: BatteryHelpers.getTimeoutState(idleSnapshots, "dpms")
    readonly property var sleepState: BatteryHelpers.getTimeoutState(idleSnapshots, "sleep")
    readonly property var lockState: BatteryHelpers.getTimeoutState(idleSnapshots, "lock")

    readonly property list<MenuItem> timeoutItems: [
        MenuItem {
            text: Tr.tr("1 min")
            value: 60
        },
        MenuItem {
            text: Tr.tr("2 min")
            value: 120
        },
        MenuItem {
            text: Tr.tr("3 min")
            value: 180
        },
        MenuItem {
            text: Tr.tr("5 min")
            value: 300
        },
        MenuItem {
            text: Tr.tr("10 min")
            value: 600
        },
        MenuItem {
            text: Tr.tr("15 min")
            value: 900
        },
        MenuItem {
            text: Tr.tr("30 min")
            value: 1800
        },
        MenuItem {
            text: Tr.tr("1 hour")
            value: 3600
        },
        MenuItem {
            text: Tr.tr("Never")
            value: 0
        }
    ]

    readonly property list<string> suspendThenHibernateCmd: ["suspendThenHibernate"]
    readonly property list<string> suspendCmd: ["suspend"]
    readonly property list<string> hibernateCmd: ["hibernate"]

    readonly property list<MenuItem> sleepActionItems: [
        MenuItem {
            text: Tr.tr("Suspend then hibernate")
            value: "suspendThenHibernate"
        },
        MenuItem {
            text: Tr.tr("Suspend")
            value: "suspend"
        },
        MenuItem {
            text: Tr.tr("Hibernate")
            value: "hibernate"
        }
    ]

    function formatDuration(seconds: real): string {
        const p = BatteryHelpers.formatDurationParts(seconds);
        const comps = [];
        if (p.days > 0)
            comps.push(Tr.trN("%n day", "%n days", p.days));
        if (p.hours > 0)
            comps.push(Tr.trN("%n hour", "%n hours", p.hours));
        if (p.minutes > 0)
            comps.push(Tr.trN("%n min", "%n mins", p.minutes));
        if (comps.length === 0 && p.seconds > 0)
            comps.push(Tr.trN("%n sec", "%n secs", p.seconds));
        return comps.join(Tr.trCtx(", ", "duration component separator"));
    }

    function profileLabel(profile: int): string {
        if (profile === PowerProfile.PowerSaver)
            return Tr.tr("Power Saver");
        if (profile === PowerProfile.Performance)
            return Tr.tr("Performance");
        return Tr.tr("Balanced");
    }

    function profileDescription(profile: int): string {
        if (profile === PowerProfile.PowerSaver)
            return Tr.tr("Reduces performance and power draw to extend battery life");
        if (profile === PowerProfile.Performance)
            return Tr.tr("Maximizes CPU and system performance at higher power draw");
        return Tr.tr("Balances performance and battery efficiency for everyday use");
    }

    function profileIcon(profile: int): string {
        if (profile === PowerProfile.PowerSaver)
            return "energy_savings_leaf";
        if (profile === PowerProfile.Performance)
            return "rocket_launch";
        return "balance";
    }

    function degradationText(reason: int): string {
        if (reason === PerformanceDegradationReason.LapDetected)
            return Tr.tr("Performance reduced because the device is on a lap");
        if (reason === PerformanceDegradationReason.HighTemperature)
            return Tr.tr("Performance reduced due to high temperature");
        return Tr.tr("Performance is currently degraded");
    }

    function upowerDeviceIcon(type: int): string {
        if (type === UPowerDeviceType.Mouse || type === UPowerDeviceType.Touchpad)
            return "mouse";
        if (type === UPowerDeviceType.Keyboard)
            return "keyboard";
        if (type === UPowerDeviceType.Headset || type === UPowerDeviceType.Headphones)
            return "headphones";
        if (type === UPowerDeviceType.GamingInput)
            return "sports_esports";
        if (type === UPowerDeviceType.Pen)
            return "stylus";
        if (type === UPowerDeviceType.Speakers || type === UPowerDeviceType.OtherAudio)
            return "speaker";
        if (type === UPowerDeviceType.Phone)
            return "smartphone";
        if (type === UPowerDeviceType.Tablet)
            return "tablet";
        if (type === UPowerDeviceType.Wearable)
            return "watch";
        return "devices_other";
    }

    function applyPowerProfile(profile: int): void {
        if (profile === PowerProfile.Performance && !hasPerformanceProfile)
            profile = PowerProfile.Balanced;
        if (PowerProfiles.profile !== profile)
            PowerProfiles.profile = profile;
    }

    function sleepActionCommand(actionKey: string): list<string> {
        if (actionKey === "suspend")
            return suspendCmd;
        if (actionKey === "hibernate")
            return hibernateCmd;
        return suspendThenHibernateCmd;
    }

    function setIdleTimeout(kind: string, seconds: int): void {
        const list = GlobalConfig.general.idle.timeouts;
        const idx = BatteryHelpers.findTimeoutIndex(idleSnapshots, kind);

        if (idx >= 0) {
            const entry = list.at(idx);
            if (!entry)
                return;
            if (seconds <= 0) {
                entry.enabled = false;
            } else {
                entry.timeout = seconds;
                entry.enabled = true;
            }
            GlobalConfig.save();
            return;
        }

        if (seconds <= 0)
            return;

        if (kind === "dpms") {
            list.insert({
                enabled: true,
                timeout: seconds,
                idleAction: "dpms off",
                returnAction: "dpms on"
            });
        } else if (kind === "sleep") {
            list.insert({
                enabled: true,
                timeout: seconds,
                idleAction: suspendThenHibernateCmd
            });
        } else if (kind === "lock") {
            list.insert({
                enabled: true,
                timeout: seconds,
                idleAction: "lock"
            });
        }
        GlobalConfig.save();
    }

    function setSleepAction(actionKey: string): void {
        const cmd = sleepActionCommand(actionKey);
        const list = GlobalConfig.general.idle.timeouts;
        const idx = BatteryHelpers.findTimeoutIndex(idleSnapshots, "sleep");
        if (idx >= 0) {
            const entry = list.at(idx);
            if (entry) {
                entry.idleAction = cmd;
                GlobalConfig.save();
            }
            return;
        }

        list.insert({
            enabled: false,
            timeout: 600,
            idleAction: cmd
        });
        GlobalConfig.save();
    }

    function activeTimeoutItem(state: var): MenuItem {
        const target = state.enabled ? state.timeout : 0;
        for (let i = 0; i < timeoutItems.length; i++) {
            if (timeoutItems[i].value === target)
                return timeoutItems[i];
        }
        return null;
    }

    function timeoutFallbackText(state: var): string {
        if (!state.enabled || state.timeout <= 0)
            return Tr.tr("Never");
        return formatDuration(state.timeout);
    }

    title: Tr.tr("Battery")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        ConnectedRect {
            Layout.fillWidth: true
            implicitHeight: heroLayout.implicitHeight + Tokens.padding.large * 2
            first: true
            last: true

            ColumnLayout {
                id: heroLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.large

                    StyledRect {
                        implicitWidth: implicitHeight
                        implicitHeight: heroIcon.implicitHeight + Tokens.padding.medium * 2
                        radius: Tokens.rounding.full
                        color: root.isLowBattery ? Colours.palette.m3errorContainer : root.isCharging ? Colours.palette.m3primaryContainer : Colours.palette.m3secondaryContainer

                        MaterialIcon {
                            id: heroIcon

                            anchors.centerIn: parent
                            animate: true
                            text: root.hasBattery ? Icons.getBatteryIcon(root.percentage, root.isCharging) : root.profileIcon(root.currentProfile)
                            color: root.isLowBattery ? Colours.palette.m3onErrorContainer : root.isCharging ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSecondaryContainer
                            fontStyle: Tokens.font.icon.extraLarge
                            fill: 1
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Tokens.spacing.small

                            StyledText {
                                text: root.hasBattery ? Strings.percentOne(root.percentage) : Tr.tr("No battery")
                                font: Tokens.font.headline.medium
                            }

                            StyledRect {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: statusChipText.implicitWidth + Tokens.padding.medium * 2
                                implicitHeight: statusChipText.implicitHeight + Tokens.padding.extraSmall * 2
                                radius: Tokens.rounding.full
                                color: root.isLowBattery ? Colours.palette.m3errorContainer : root.isCharging ? Colours.palette.m3primaryContainer : Colours.palette.m3secondaryContainer

                                StyledText {
                                    id: statusChipText

                                    anchors.centerIn: parent
                                    text: root.batteryStatusLabel
                                    color: root.isLowBattery ? Colours.palette.m3onErrorContainer : root.isCharging ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSecondaryContainer
                                    font: Tokens.font.label.small
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                            }
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.batteryDetailText
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.body.small
                            wrapMode: Text.Wrap
                        }

                        StyledText {
                            Layout.fillWidth: true
                            visible: root.batteryMetricsText.length > 0
                            text: root.batteryMetricsText
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                            wrapMode: Text.Wrap
                        }
                    }
                }

                StyledProgressBar {
                    Layout.fillWidth: true
                    visible: root.hasBattery
                    implicitHeight: Tokens.padding.small + 2
                    value: root.percentage
                    wavy: root.isActivelyCharging
                    fgColour: root.isLowBattery ? Colours.palette.m3error : Colours.palette.m3primary
                }

                StyledRect {
                    Layout.fillWidth: true
                    visible: root.isDegraded
                    implicitHeight: degRow.implicitHeight + Tokens.padding.medium * 2
                    radius: Tokens.rounding.medium
                    color: Colours.palette.m3errorContainer

                    RowLayout {
                        id: degRow

                        anchors.fill: parent
                        anchors.margins: Tokens.padding.medium
                        spacing: Tokens.spacing.small

                        MaterialIcon {
                            text: "warning"
                            color: Colours.palette.m3onErrorContainer
                            fontStyle: Tokens.font.icon.medium
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.degradationText(PowerProfiles.degradationReason)
                            color: Colours.palette.m3onErrorContainer
                            font: Tokens.font.body.small
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Power profile")
        }

        ConnectedRect {
            Layout.fillWidth: true
            implicitHeight: profileLayout.implicitHeight + Tokens.padding.large * 2
            first: true
            last: true

            ColumnLayout {
                id: profileLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        StyledText {
                            Layout.fillWidth: true
                            text: Tr.tr("Power mode")
                            font: Tokens.font.body.medium
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.profileDescription(root.currentProfile)
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                            wrapMode: Text.Wrap
                        }
                    }

                    StyledRect {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: activeProfileText.implicitWidth + Tokens.padding.medium * 2
                        implicitHeight: activeProfileText.implicitHeight + Tokens.padding.extraSmall * 2
                        radius: Tokens.rounding.full
                        color: Colours.palette.m3primaryContainer

                        StyledText {
                            id: activeProfileText

                            anchors.centerIn: parent
                            text: root.profileLabel(root.currentProfile)
                            color: Colours.palette.m3onPrimaryContainer
                            font: Tokens.font.label.small
                        }
                    }
                }

                CustomMouseArea {
                    function onWheel(event: WheelEvent): void {
                        const order = root.hasPerformanceProfile ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance] : [PowerProfile.PowerSaver, PowerProfile.Balanced];
                        const curIdx = Math.max(0, order.indexOf(root.currentProfile));
                        const nextIdx = event.angleDelta.y > 0 ? Math.min(order.length - 1, curIdx + 1) : Math.max(0, curIdx - 1);
                        root.applyPowerProfile(order[nextIdx]);
                    }

                    Layout.fillWidth: true
                    implicitHeight: Tokens.padding.medium * 2

                    StyledSlider {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        implicitHeight: parent.implicitHeight

                        radius: Tokens.rounding.small
                        value: root.profileSliderValue
                        onInteraction: v => root.applyPowerProfile(BatteryHelpers.sliderValueToProfile(v, root.hasPerformanceProfile))
                        onReleased: v => root.applyPowerProfile(BatteryHelpers.sliderValueToProfile(v, root.hasPerformanceProfile))
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    ProfileStop {
                        Layout.alignment: Qt.AlignLeft
                        profile: PowerProfile.PowerSaver
                        icon: "energy_savings_leaf"
                        label: Tr.tr("Power Saver")
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    ProfileStop {
                        Layout.alignment: root.hasPerformanceProfile ? Qt.AlignHCenter : Qt.AlignRight
                        profile: PowerProfile.Balanced
                        icon: "balance"
                        label: Tr.tr("Balanced")
                    }

                    Item {
                        Layout.fillWidth: true
                        visible: root.hasPerformanceProfile
                    }

                    ProfileStop {
                        Layout.alignment: Qt.AlignRight
                        visible: root.hasPerformanceProfile
                        profile: PowerProfile.Performance
                        icon: "rocket_launch"
                        label: Tr.tr("Performance")
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: PowerProfiles.holds.length > 0
                    text: {
                        const holds = PowerProfiles.holds;
                        if (!holds || holds.length === 0)
                            return "";
                        const names = [];
                        for (let i = 0; i < holds.length; i++) {
                            const h = holds[i];
                            if (h && h.applicationId)
                                names.push(h.applicationId);
                        }
                        return names.length > 0 ? Tr.tr("Profile hold active: %1").arg(names.join(", ")) : Tr.tr("An application is holding a power profile");
                    }
                    color: Colours.palette.m3outline
                    font: Tokens.font.label.small
                    wrapMode: Text.Wrap
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Accessory batteries")
        }

        ConnectedRect {
            Layout.fillWidth: true
            visible: root.accessories.length === 0
            implicitHeight: emptyAccessories.implicitHeight + Tokens.padding.large * 2
            first: true
            last: true

            RowLayout {
                id: emptyAccessories

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                StyledRect {
                    implicitWidth: implicitHeight
                    implicitHeight: emptyIcon.implicitHeight + Tokens.padding.small * 2
                    radius: Tokens.rounding.full
                    color: Colours.palette.m3secondaryContainer

                    MaterialIcon {
                        id: emptyIcon

                        anchors.centerIn: parent
                        text: "bluetooth_connected"
                        color: Colours.palette.m3onSecondaryContainer
                        fontStyle: Tokens.font.icon.medium
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.tr("No accessory batteries detected")
                        font: Tokens.font.body.small
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.tr("Connected Bluetooth and wireless peripherals that report battery levels appear here")
                        color: Colours.palette.m3outline
                        font: Tokens.font.label.small
                        wrapMode: Text.Wrap
                    }
                }
            }
        }

        Repeater {
            model: root.accessories

            delegate: ConnectedRect {
                id: accRow

                required property var modelData
                required property int index
                readonly property bool isLow: !modelData.charging && !modelData.fullyCharged && modelData.percentage <= 0.2
                readonly property string stateText: {
                    const sourceLabel = modelData.source === "bluetooth" ? Tr.tr("Bluetooth") : Tr.tr("Wireless");
                    if (modelData.charging)
                        return `${sourceLabel} • ${Tr.trCtx("Charging", "battery state")}`;
                    if (modelData.fullyCharged)
                        return `${sourceLabel} • ${Tr.trCtx("Full", "battery state")}`;
                    return sourceLabel;
                }

                Layout.fillWidth: true
                implicitHeight: accLayout.implicitHeight + Tokens.padding.medium * 2
                first: index === 0
                last: index === root.accessories.length - 1

                RowLayout {
                    id: accLayout

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    anchors.leftMargin: Tokens.padding.largeIncreased
                    anchors.rightMargin: Tokens.padding.largeIncreased
                    spacing: Tokens.spacing.medium

                    StyledRect {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: implicitHeight
                        implicitHeight: accIcon.implicitHeight + Tokens.padding.small * 2
                        radius: Tokens.rounding.full
                        color: accRow.isLow ? Colours.palette.m3errorContainer : Colours.palette.m3secondaryContainer

                        MaterialIcon {
                            id: accIcon

                            anchors.centerIn: parent
                            text: accRow.modelData.icon || "devices_other"
                            color: accRow.isLow ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSecondaryContainer
                            fontStyle: Tokens.font.icon.medium
                            fill: 1
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Tokens.spacing.small

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    text: accRow.modelData.name
                                    font: Tokens.font.body.small
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: accRow.stateText
                                    color: Colours.palette.m3outline
                                    font: Tokens.font.label.small
                                    elide: Text.ElideRight
                                }
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignVCenter
                                spacing: Tokens.spacing.extraSmall

                                MaterialIcon {
                                    text: Icons.getBatteryIcon(accRow.modelData.percentage, accRow.modelData.charging || accRow.modelData.fullyCharged)
                                    color: accRow.isLow ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                                    fontStyle: Tokens.font.icon.medium
                                    fill: 1
                                }

                                StyledText {
                                    text: Strings.percentOne(accRow.modelData.percentage)
                                    color: accRow.isLow ? Colours.palette.m3error : Colours.palette.m3onSurface
                                    font: Tokens.font.body.small
                                }
                            }
                        }

                        StyledProgressBar {
                            Layout.fillWidth: true
                            implicitHeight: 4
                            value: accRow.modelData.percentage
                            fgColour: accRow.isLow ? Colours.palette.m3error : Colours.palette.m3primary
                        }
                    }
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Screen & sleep")
        }

        SelectRow {
            first: true
            label: Tr.tr("Turn off display")
            subtext: Tr.tr("Turn off the screen after inactivity")
            menuItems: root.timeoutItems
            active: root.activeTimeoutItem(root.dpmsState)
            fallbackText: root.timeoutFallbackText(root.dpmsState)
            onSelected: item => root.setIdleTimeout("dpms", item.value)
        }

        SelectRow {
            label: Tr.tr("Sleep")
            subtext: Tr.tr("Put the system to sleep after inactivity")
            menuItems: root.timeoutItems
            active: root.activeTimeoutItem(root.sleepState)
            fallbackText: root.timeoutFallbackText(root.sleepState)
            onSelected: item => root.setIdleTimeout("sleep", item.value)
        }

        SelectRow {
            label: Tr.tr("Sleep action")
            subtext: Tr.tr("Power state used when the sleep timer triggers")
            menuItems: root.sleepActionItems
            active: root.sleepActionItems.find(i => i.value === root.sleepState.sleepAction) ?? root.sleepActionItems[0]
            onSelected: item => root.setSleepAction(item.value)
        }

        SelectRow {
            label: Tr.tr("Lock screen")
            subtext: Tr.tr("Lock the session after inactivity")
            menuItems: root.timeoutItems
            active: root.activeTimeoutItem(root.lockState)
            fallbackText: root.timeoutFallbackText(root.lockState)
            onSelected: item => root.setIdleTimeout("lock", item.value)
        }

        ToggleRow {
            text: Tr.tr("Lock before sleep")
            subtext: Tr.tr("Automatically lock the screen when the system goes to sleep")
            checked: GlobalConfig.general.idle.lockBeforeSleep
            onToggled: {
                GlobalConfig.general.idle.lockBeforeSleep = checked;
                GlobalConfig.save();
            }
        }

        ToggleRow {
            text: Tr.tr("Keep awake while playing audio")
            subtext: Tr.tr("Prevent screen off and sleep during active media playback")
            checked: GlobalConfig.general.idle.inhibitWhenAudio
            onToggled: {
                GlobalConfig.general.idle.inhibitWhenAudio = checked;
                GlobalConfig.save();
            }
        }

        ToggleRow {
            text: Tr.tr("Keep awake while charging")
            subtext: Tr.tr("Disable idle lock, display off and sleep when plugged in")
            checked: GlobalConfig.general.idle.inhibitWhenCharging
            onToggled: {
                GlobalConfig.general.idle.inhibitWhenCharging = checked;
                GlobalConfig.save();
            }
        }

        ToggleRow {
            text: Tr.tr("Controller keeps awake")
            subtext: Tr.tr("Inhibit lock, screen off and suspend while a controller or joystick is in use")
            checked: GlobalConfig.general.idle.inhibitWhenJoystick
            onToggled: {
                GlobalConfig.general.idle.inhibitWhenJoystick = checked;
                GlobalConfig.save();
            }
        }

        StepperRow {
            last: true
            label: Tr.tr("Controller hold time")
            subtext: Tr.tr("Seconds to stay awake after the last controller input")
            value: GlobalConfig.general.idle.joystickTimeout
            from: 5
            to: 120
            stepSize: 5
            onMoved: v => {
                GlobalConfig.general.idle.joystickTimeout = v;
                GlobalConfig.save();
            }
        }
    }

    component ProfileStop: StyledRect {
        id: stop

        required property int profile
        required property string icon
        required property string label
        readonly property bool active: root.currentProfile === profile

        implicitWidth: stopRow.implicitWidth + Tokens.padding.medium * 2
        implicitHeight: stopRow.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.full
        color: active ? Colours.palette.m3secondaryContainer : "transparent"

        StateLayer {
            radius: parent.radius
            color: stop.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
            onClicked: root.applyPowerProfile(stop.profile)
        }

        RowLayout {
            id: stopRow

            anchors.centerIn: parent
            spacing: Tokens.spacing.extraSmall

            MaterialIcon {
                text: stop.icon
                color: stop.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.small
                fill: stop.active ? 1 : 0
            }

            StyledText {
                text: stop.label
                color: stop.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.small
            }
        }
    }
}
