pragma ComponentBehavior: Bound

import "../../../../utils/scripts/quicksharefirewall.js" as QuickShareFirewall
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    property bool checking: false
    property string checkError: ""
    property string lastRawReport: ""
    property string copiedCommand: ""
    property var report: null

    readonly property bool hasCommands: !!(report && report.commands && report.commands.length > 0)

    function recomputeReport(): void {
        if (!lastRawReport)
            return;
        report = QuickShareFirewall.parseReport(
            lastRawReport,
            root.targetConfig.services.quickSharePort,
            QuickShare.serverPort
        );
    }

    function runFirewallCheck(): void {
        if (checking)
            return;
        checkError = "";
        checking = true;
        firewallProc.running = true;
    }

    function copyCommand(cmd: string): void {
        Quickshell.clipboardText = cmd;
        copiedCommand = cmd;
        copyResetTimer.restart();
    }

    function portStateLabel(state: string): string {
        switch (state) {
        case "allowed":
            return Tr.tr("Allowed");
        case "blocked":
            return Tr.tr("Blocked");
        case "random":
            return Tr.tr("Random port");
        default:
            return Tr.tr("Unable to verify");
        }
    }

    function avahiStateLabel(status: string): string {
        switch (status) {
        case "active":
            return Tr.tr("Active");
        case "missing":
            return Tr.tr("Not installed");
        default:
            return Tr.tr("Inactive");
        }
    }

    function firewallLabel(rep: var): string {
        if (!rep)
            return Tr.tr("Checking…");
        if (!rep.firewallActive)
            return Tr.tr("None active");
        if (rep.zone)
            return Tr.tr("%1 (%2)").arg(rep.backendLabel).arg(rep.zone);
        return Tr.tr("%1 (active)").arg(rep.backendLabel);
    }

    function statusIcon(): string {
        if (checking || !report)
            return "sync";
        if (checkError)
            return "error";
        switch (report.status) {
        case "ok":
            return "verified_user";
        case "action_required":
            return "gpp_bad";
        default:
            return "gpp_maybe";
        }
    }

    function statusContainerColour(): color {
        if (checking || !report)
            return Colours.palette.m3surfaceContainerHigh;
        if (checkError || report.status === "action_required")
            return Colours.palette.m3errorContainer;
        if (report.status === "ok")
            return Colours.palette.m3secondaryContainer;
        return Colours.palette.m3tertiaryContainer;
    }

    function statusIconColour(): color {
        if (checking || !report)
            return Colours.palette.m3onSurfaceVariant;
        if (checkError || report.status === "action_required")
            return Colours.palette.m3onErrorContainer;
        if (report.status === "ok")
            return Colours.palette.m3onSecondaryContainer;
        return Colours.palette.m3onTertiaryContainer;
    }

    title: Tr.tr("Quick Share")

    Component.onCompleted: runFirewallCheck()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Connections {
            function onServerPortChanged(): void {
                root.recomputeReport();
            }

            target: QuickShare
        }

        Connections {
            function onQuickSharePortChanged(): void {
                root.recomputeReport();
            }

            target: root.targetConfig.services
        }

        Timer {
            id: copyResetTimer

            interval: 2000
            onTriggered: root.copiedCommand = ""
        }

        Process {
            id: firewallProc

            command: ["bash", `${Quickshell.shellDir}/assets/quickshare_firewall.sh`]
            stdout: StdioCollector {
                id: firewallOut
            }
            stderr: StdioCollector {
                id: firewallErr
            }
            onExited: code => {
                Qt.callLater(() => {
                    if (code === 0 && firewallOut.text.length > 0) {
                        root.lastRawReport = firewallOut.text;
                        root.recomputeReport();
                    } else {
                        const errText = firewallErr.text.trim();
                        root.checkError = errText || Tr.tr("Firewall check failed (exit code %1).").arg(code);
                    }
                    root.checking = false;
                });
            }
        }

        SectionHeader {
            first: true
            text: Tr.tr("Startup")
        }

        ToggleRow {
            first: true
            last: true
            text: Tr.tr("Auto-start on launch")
            subtext: Tr.tr("Enable Quick Share when the shell starts")
            configNode: root.targetConfig.services
            propertyName: "quickShareAutoStart"
            checked: root.targetConfig.services.quickShareAutoStart
            onToggled: {
                root.targetConfig.services.quickShareAutoStart = checked;
                root.targetConfig.save();
            }
        }

        SectionHeader {
            text: Tr.tr("Status")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Enable Quick Share")
            subtext: QuickShare.isEnabled ? Tr.tr("Discoverable by nearby devices") : Tr.tr("Disabled")
            checked: QuickShare.isEnabled
            onToggled: {
                QuickShare.setEnabled(checked);
                QuickShare.setVisible(checked);
            }
        }

        TextFieldRow {
            id: portRow

            objectName: "quickSharePortRow"
            last: true
            smallField: true
            label: Tr.tr("TCP port")
            subtext: {
                const cfg = root.targetConfig.services.quickSharePort;
                const live = QuickShare.serverPort;
                if (QuickShare.isEnabled && live > 0 && cfg > 0 && live !== cfg)
                    return Tr.tr("Configured: %1 • Listening on fallback port %2").arg(cfg).arg(live);
                if (QuickShare.isEnabled && live > 0)
                    return Tr.tr("Fixed port for incoming transfers • Listening on %1").arg(live);
                return Tr.tr("Fixed port for incoming transfers (0 for random)");
            }
            configNode: root.targetConfig.services
            propertyName: "quickSharePort"
            value: String(root.targetConfig.services.quickSharePort)
            placeholderText: String(QuickShareFirewall.DEFAULT_PORT)
            maximumLength: 5
            validator: IntValidator {
                bottom: 0
                top: 65535
            }
            errorText: Tr.tr("Enter 0 or a port between 1024 and 65535")
            validate: text => {
                if (!text || text.trim().length === 0)
                    return false;
                const n = Number(text.trim());
                return Number.isInteger(n) && (n === 0 || (n >= 1024 && n <= 65535));
            }
            Component.onCompleted: field.emptyIsValid = false
            onEditingFinished: text => {
                if (!field.valid)
                    return;
                const parsed = parseInt(text.trim(), 10);
                if (!isNaN(parsed) && parsed !== root.targetConfig.services.quickSharePort) {
                    root.targetConfig.services.quickSharePort = parsed;
                    root.targetConfig.save();
                    root.recomputeReport();
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Firewall & network")
        }

        ConnectedRect {
            objectName: "firewallSummaryCard"
            Layout.fillWidth: true
            implicitHeight: summaryLayout.implicitHeight + Tokens.padding.large * 2
            first: true
            last: !root.report && !root.hasCommands

            ColumnLayout {
                id: summaryLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.large

                    StyledRect {
                        implicitWidth: implicitHeight
                        implicitHeight: statusBadgeIcon.implicitHeight + Tokens.padding.medium * 2
                        radius: Tokens.rounding.full
                        color: root.statusContainerColour()

                        MaterialIcon {
                            id: statusBadgeIcon

                            anchors.centerIn: parent
                            text: root.statusIcon()
                            color: root.statusIconColour()
                            fontStyle: Tokens.font.icon.large

                            RotationAnimator on rotation {
                                running: root.visible && root.checking
                                from: 0
                                to: 360
                                duration: 1400
                                loops: Animation.Infinite
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        StyledText {
                            objectName: "firewallSummaryText"
                            Layout.fillWidth: true
                            text: root.checking ? Tr.tr("Checking firewall and Avahi…") : root.checkError ? Tr.tr("Firewall check failed") : root.report ? root.report.summary : Tr.tr("Firewall status unavailable")
                            font: Tokens.font.title.medium
                            wrapMode: Text.Wrap
                        }

                        StyledText {
                            objectName: "firewallDetailText"
                            Layout.fillWidth: true
                            text: root.checking ? Tr.tr("Inspecting Avahi daemon and local firewall rules.") : root.checkError ? root.checkError : root.report ? root.report.detail : ""
                            font: Tokens.font.body.small
                            color: Colours.palette.m3onSurfaceVariant
                            wrapMode: Text.Wrap
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    TextButton {
                        objectName: "checkFirewallButton"
                        text: root.checking ? Tr.tr("Checking…") : Tr.tr("Check again")
                        type: TextButton.Tonal
                        disabled: root.checking
                        onClicked: root.runFirewallCheck()
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }
            }
        }

        InfoRow {
            visible: !!root.report
            icon: "dns"
            iconColour: root.report && root.report.avahiActive ? Colours.palette.m3primary : Colours.palette.m3error
            label: Tr.tr("Avahi (mDNS daemon)")
            subtext: Tr.tr("Required for discovering and advertising on LAN")
            value: root.report ? root.avahiStateLabel(root.report.avahiStatus) : ""
        }

        InfoRow {
            visible: !!root.report
            icon: "shield"
            label: Tr.tr("Firewall")
            subtext: root.report && root.report.firewallActive && root.report.defaultPolicy !== "UNKNOWN" ? Tr.tr("Default incoming policy: %1").arg(root.report.defaultPolicy) : ""
            value: root.firewallLabel(root.report)
        }

        InfoRow {
            visible: !!root.report
            icon: "wifi_tethering"
            iconColour: root.report && root.report.mdnsAllowed === "blocked" ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
            label: Tr.tr("mDNS discovery (UDP 5353)")
            value: root.report ? root.portStateLabel(root.report.mdnsAllowed) : ""
        }

        InfoRow {
            visible: !!root.report
            last: !root.hasCommands
            icon: "swap_horiz"
            iconColour: root.report && root.report.tcpAllowed === "blocked" ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
            label: root.report && root.report.effectivePort > 0 ? Tr.tr("Transfer port (TCP %1)").arg(root.report.effectivePort) : Tr.tr("Transfer port (TCP)")
            subtext: root.report && root.report.portFallback ? Tr.tr("Fallback port in use (configured %1 was busy)").arg(root.report.configuredPort) : ""
            value: root.report ? root.portStateLabel(root.report.tcpAllowed) : ""
        }

        ConnectedRect {
            objectName: "firewallCommandsCard"
            Layout.fillWidth: true
            visible: root.hasCommands
            last: true
            implicitHeight: commandsLayout.implicitHeight + Tokens.padding.large * 2

            ColumnLayout {
                id: commandsLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Run in a terminal to allow Quick Share")
                    font: Tokens.font.label.medium
                    color: Colours.palette.m3onSurfaceVariant
                }

                Repeater {
                    model: root.report ? root.report.commands : []

                    ColumnLayout {
                        id: cmdItem

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        StyledText {
                            Layout.fillWidth: true
                            text: cmdItem.modelData.label
                            font: Tokens.font.label.small
                            color: Colours.palette.m3outline
                        }

                        StyledRect {
                            Layout.fillWidth: true
                            implicitHeight: cmdRow.implicitHeight + Tokens.padding.small * 2
                            radius: Tokens.rounding.medium
                            color: Colours.tPalette.m3surfaceContainerHigh

                            RowLayout {
                                id: cmdRow

                                anchors.fill: parent
                                anchors.margins: Tokens.padding.small
                                anchors.leftMargin: Tokens.padding.medium
                                spacing: Tokens.spacing.small

                                StyledText {
                                    objectName: "firewallCommandText"
                                    Layout.fillWidth: true
                                    text: cmdItem.modelData.command
                                    font: Tokens.font.mono.small
                                    wrapMode: Text.WrapAnywhere
                                }

                                IconButton {
                                    objectName: "copyFirewallCommandButton"
                                    icon: root.copiedCommand === cmdItem.modelData.command ? "check" : "content_copy"
                                    type: IconButton.Text
                                    font: Tokens.font.icon.small
                                    onClicked: root.copyCommand(cmdItem.modelData.command)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
