pragma ComponentBehavior: Bound

import "../../../utils/scripts/systemupdates.js" as UpdateData
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    property string sourceFilter: ""
    property string searchQuery: ""
    readonly property var visiblePackages: UpdateData.filterRows(SystemUpdates.packages, searchQuery, sourceFilter)
    readonly property bool staleCache: SystemUpdates.timestamp > 0 && Date.now() / 1000 - SystemUpdates.timestamp > 86400
    readonly property string cacheStatus: {
        if (!SystemUpdates.loaded)
            return Tr.tr("Loading saved updates…");
        if (SystemUpdates.checking)
            return Tr.tr("Checking repositories, AUR and Flatpak…");
        if (!SystemUpdates.backend)
            return Tr.tr("Install Cachy-Update or Arch-Update to check and apply updates.");
        if (!SystemUpdates.hasCache)
            return Tr.tr("Check for updates to load the available packages.");
        if (SystemUpdates.timestamp <= 0)
            return Tr.tr("Saved update list • Check again for the latest updates");
        const date = Qt.formatDateTime(new Date(SystemUpdates.timestamp * 1000), "ddd, d MMM yyyy hh:mm");
        return root.staleCache ? Tr.tr("Saved list from %1 • Check again for the latest updates").arg(date) : Tr.tr("Last check: %1 • Saved update list").arg(date);
    }

    function sourceLabel(source: string): string {
        switch (source) {
        case "packages":
            return Tr.tr("System");
        case "aur":
            return "AUR";
        case "flatpak":
            return "Flatpak";
        default:
            return Tr.tr("All");
        }
    }

    title: Tr.tr("Updates")
    scrollable: false

    Component.onCompleted: SystemUpdates.load()

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Math.max(0, (parent.width - root.cappedWidth) / 2)
        anchors.rightMargin: anchors.leftMargin
        spacing: Tokens.spacing.medium

        ConnectedRect {
            Layout.fillWidth: true
            implicitHeight: summary.implicitHeight + Tokens.padding.large * 2
            first: true
            last: true

            ColumnLayout {
                id: summary

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.large

                    StyledRect {
                        implicitWidth: implicitHeight
                        implicitHeight: summaryIcon.implicitHeight + Tokens.padding.medium * 2
                        radius: Tokens.rounding.full
                        color: Colours.palette.m3secondaryContainer

                        MaterialIcon {
                            id: summaryIcon

                            anchors.centerIn: parent
                            text: SystemUpdates.busy ? "sync" : "update"
                            color: Colours.palette.m3onSecondaryContainer
                            fontStyle: Tokens.font.icon.large

                            RotationAnimator on rotation {
                                running: root.visible && SystemUpdates.busy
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
                            Layout.fillWidth: true
                            text: !SystemUpdates.loaded ? Tr.tr("System updates") : SystemUpdates.packages.length > 0 ? Tr.tr("%1 updates available").arg(SystemUpdates.packages.length) : Tr.tr("No updates listed")
                            font: Tokens.font.title.large
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.cacheStatus
                            font: Tokens.font.body.small
                            color: root.staleCache ? Colours.palette.m3tertiary : Colours.palette.m3onSurfaceVariant
                            wrapMode: Text.Wrap
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    TextButton {
                        objectName: "checkUpdatesButton"
                        text: SystemUpdates.checking ? Tr.tr("Checking…") : Tr.tr("Check for updates")
                        type: TextButton.Tonal
                        disabled: SystemUpdates.busy || !SystemUpdates.backend
                        onClicked: SystemUpdates.refresh()
                    }

                    TextButton {
                        objectName: "installUpdatesButton"
                        text: Tr.tr("Install updates")
                        disabled: SystemUpdates.busy || !SystemUpdates.backend || GlobalConfig.general.apps.terminal.length === 0
                        onClicked: SystemUpdates.openUpdater()
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    text: SystemUpdates.upgradeOpened ? Tr.tr("Finish the update in your terminal, then check again to refresh this list.") : Tr.tr("Updates open in your terminal so you can review and confirm the full system upgrade.")
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.label.small
                    wrapMode: Text.Wrap
                }
            }
        }

        StyledRect {
            Layout.fillWidth: true
            visible: SystemUpdates.error.length > 0
            implicitHeight: errorText.implicitHeight + Tokens.padding.medium * 2
            color: Colours.palette.m3errorContainer
            radius: Tokens.rounding.medium

            StyledText {
                id: errorText

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                text: SystemUpdates.error
                color: Colours.palette.m3onErrorContainer
                font: Tokens.font.label.small
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
            }
        }

        StyledTextField {
            id: search

            objectName: "updateSearch"
            Layout.fillWidth: true
            visible: SystemUpdates.packages.length > 0
            placeholderText: Tr.tr("Search packages")
            leadingIcon: "search"
            verticalPadding: Tokens.padding.medium
            onTextChanged: searchDelay.restart()

            Timer {
                id: searchDelay

                interval: 120
                onTriggered: root.searchQuery = search.text
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: SystemUpdates.packages.length > 0
            spacing: Tokens.spacing.small

            Repeater {
                model: ["", "packages", "aur", "flatpak"]

                TextButton {
                    required property string modelData

                    text: root.sourceLabel(modelData)
                    font: Tokens.font.label.medium
                    type: TextButton.Tonal
                    checked: root.sourceFilter === modelData
                    onClicked: root.sourceFilter = modelData
                }
            }

            Item {
                Layout.fillWidth: true
            }

            StyledText {
                text: Tr.tr("%1 packages").arg(root.visiblePackages.length)
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.small
            }
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 100
            color: Colours.tPalette.m3surfaceContainer
            radius: Tokens.rounding.large

            ListView {
                id: packageList

                objectName: "updatePackageList"
                anchors.fill: parent
                anchors.margins: Tokens.padding.small
                clip: true
                reuseItems: true
                cacheBuffer: 0
                boundsBehavior: Flickable.StopAtBounds
                spacing: Tokens.spacing.extraSmall
                model: root.visiblePackages
                currentIndex: -1

                ScrollBar.vertical: ScrollBar {}

                delegate: StyledRect {
                    id: packageRow

                    required property var modelData

                    objectName: "updatePackageRow"
                    width: packageList.width
                    height: Math.ceil(Tokens.font.body.medium.pointSize * 1.5 + Tokens.font.label.small.pointSize * 1.5 + Tokens.padding.medium * 2)
                    radius: Tokens.rounding.medium
                    color: Colours.palette.m3surfaceContainerHigh

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Tokens.padding.medium
                        spacing: Tokens.spacing.medium

                        MaterialIcon {
                            text: packageRow.modelData.source === "flatpak" ? "apps" : "deployed_code"
                            color: Colours.palette.m3onSurfaceVariant
                            fontStyle: Tokens.font.icon.medium
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                text: packageRow.modelData.name
                                font: Tokens.font.body.medium
                                elide: Text.ElideRight
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: packageRow.modelData.previousVersion ? `${packageRow.modelData.previousVersion} → ${packageRow.modelData.nextVersion}` : packageRow.modelData.nextVersion || Tr.tr("Version details unavailable")
                                color: Colours.palette.m3onSurfaceVariant
                                font: Tokens.font.label.small
                                elide: Text.ElideRight
                            }
                        }

                        StyledText {
                            text: root.sourceLabel(packageRow.modelData.source)
                            color: Colours.palette.m3primary
                            font: Tokens.font.label.small
                        }
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - Tokens.padding.large * 2
                visible: root.visiblePackages.length === 0
                spacing: Tokens.spacing.small

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: SystemUpdates.busy ? "hourglass_top" : SystemUpdates.packages.length > 0 ? "search_off" : "update"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.extraLarge
                }

                StyledText {
                    Layout.fillWidth: true
                    text: SystemUpdates.busy ? Tr.tr("Loading updates…") : SystemUpdates.packages.length > 0 ? Tr.tr("No matching packages") : !SystemUpdates.backend ? Tr.tr("Update helper unavailable") : SystemUpdates.hasCache ? Tr.tr("No pending updates in the saved list") : Tr.tr("Ready to check for updates")
                    font: Tokens.font.body.medium
                    color: Colours.palette.m3onSurfaceVariant
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
