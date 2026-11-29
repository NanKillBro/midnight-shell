pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.services
import qs.utils
import qs.modules.nexus.common

PageBase {
    id: root

    function typeLabel(type: string): string {
        switch (type) {
        case "storage":
            return Tr.tr("Storage");
        case "audio":
            return Tr.tr("Audio device");
        case "camera":
            return Tr.tr("Camera");
        case "printer":
            return Tr.tr("Printer");
        case "network":
            return Tr.tr("Network device");
        case "keyboard":
            return Tr.tr("Keyboard");
        case "mouse":
            return Tr.tr("Mouse");
        case "gamepad":
            return Tr.tr("Game controller");
        case "tablet":
            return Tr.tr("Tablet");
        case "thunderbolt":
            return Tr.tr("Thunderbolt device");
        case "firewire":
            return Tr.tr("FireWire device");
        default:
            return Tr.tr("External device");
        }
    }

    title: Tr.tr("External devices")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.small
            Layout.rightMargin: Tokens.padding.small
            spacing: Tokens.spacing.medium

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Connected hardware")
                font: Tokens.font.body.medium
            }

            StyledRect {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: countContent.implicitWidth + Tokens.padding.medium * 2
                implicitHeight: countContent.implicitHeight + Tokens.padding.small * 2
                radius: Tokens.rounding.full
                color: Colours.palette.m3secondaryContainer

                RowLayout {
                    id: countContent

                    anchors.centerIn: parent
                    spacing: Tokens.spacing.extraSmall

                    MaterialIcon {
                        text: "devices"
                        color: Colours.palette.m3onSecondaryContainer
                        fontStyle: Tokens.font.icon.small
                    }

                    StyledText {
                        text: ExternalDevices.devices.length === 1 ? Tr.tr("1 device connected") : Tr.tr("%1 devices connected").arg(ExternalDevices.devices.length)
                        color: Colours.palette.m3onSecondaryContainer
                        font: Tokens.font.label.small
                    }
                }
            }
        }

        ItemList {
            id: deviceList

            showList: true
            placeholderIcon: "usb"
            placeholderText: Tr.tr("No external devices connected")
            color: deviceList.list.count > 0 ? "transparent" : Colours.tPalette.m3surfaceContainer

            model: ScriptModel {
                values: ExternalDevices.devices
            }

            list.spacing: Tokens.spacing.small

            delegate: StyledRect {
                id: deviceRow

                required property var modelData
                readonly property var volumes: modelData.storageVolumes ?? []
                readonly property string details: {
                    const values = [];
                    const manufacturer = modelData.manufacturer ?? "";
                    const model = modelData.model ?? "";
                    if (manufacturer.length > 0 && manufacturer !== model)
                        values.push(manufacturer);
                    if (model.length > 0 && model !== modelData.name)
                        values.push(model);
                    if (modelData.vendorId && modelData.productId)
                        values.push(`${modelData.vendorId}:${modelData.productId}`);
                    return values.join(" • ");
                }

                anchors.left: deviceList.list.contentItem.left
                anchors.right: deviceList.list.contentItem.right
                anchors.leftMargin: Tokens.spacing.extraSmall
                anchors.rightMargin: Tokens.spacing.extraSmall
                implicitHeight: deviceLayout.implicitHeight + deviceLayout.anchors.margins * 2
                radius: Tokens.rounding.large
                color: Colours.palette.m3surfaceContainerHigh

                RowLayout {
                    id: deviceLayout

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    anchors.leftMargin: Tokens.padding.large
                    anchors.rightMargin: Tokens.padding.large
                    spacing: Tokens.spacing.medium

                    StyledRect {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: implicitHeight
                        implicitHeight: deviceIcon.implicitHeight + Tokens.padding.small * 2
                        radius: Tokens.rounding.full
                        color: Colours.palette.m3secondaryContainer

                        MaterialIcon {
                            id: deviceIcon

                            anchors.centerIn: parent
                            text: deviceRow.modelData.icon || "usb"
                            color: Colours.palette.m3onSecondaryContainer
                            fontStyle: Tokens.font.icon.medium
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: deviceRow.modelData.name || Tr.tr("External device")
                            font: Tokens.font.body.medium
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: `${root.typeLabel(deviceRow.modelData.type)} • ${deviceRow.modelData.bus}`
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            visible: deviceRow.details.length > 0
                            text: deviceRow.details
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }

                        Repeater {
                            model: deviceRow.volumes

                            StyledText {
                                required property var modelData

                                Layout.fillWidth: true
                                text: Tr.trCtx("Mounted at %1 • %2", "external storage details").arg(modelData.mountPoint).arg(Units.formatBytes(modelData.bytesTotal))
                                color: Colours.palette.m3primary
                                font: Tokens.font.label.small
                                elide: Text.ElideRight
                            }
                        }

                        StyledText {
                            Layout.fillWidth: true
                            visible: deviceRow.modelData.type === "storage" && deviceRow.volumes.length === 0 && (deviceRow.modelData.deviceNodes?.length ?? 0) > 0
                            text: deviceRow.modelData.deviceNodes.join(", ")
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
