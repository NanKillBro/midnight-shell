pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    required property bool pending
    required property int secondsLeft
    required property string summary

    signal keepClicked
    signal revertClicked

    Layout.fillWidth: true
    visible: pending
    implicitHeight: layout.implicitHeight + Tokens.padding.large * 2
    radius: Tokens.rounding.extraLarge
    color: Colours.palette.m3tertiaryContainer

    Shortcut {
        sequence: "Escape"
        enabled: root.pending
        onActivated: root.revertClicked()
    }

    RowLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        StyledRect {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 40
            implicitHeight: 40
            radius: Tokens.rounding.full
            color: Colours.palette.m3tertiary

            MaterialIcon {
                anchors.centerIn: parent
                text: "restart_alt"
                color: Colours.palette.m3onTertiary
                fontStyle: Tokens.font.icon.medium
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Keep these display settings?")
                color: Colours.palette.m3onTertiaryContainer
                font: Tokens.font.title.small
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                text: root.summary
                    ? Tr.tr("%1 • Reverting automatically in %2s").arg(root.summary).arg(root.secondsLeft)
                    : Tr.tr("Reverting automatically in %1s").arg(root.secondsLeft)
                color: Colours.palette.m3onTertiaryContainer
                opacity: 0.85
                font: Tokens.font.body.small
                wrapMode: Text.WordWrap
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: Tokens.spacing.small

            TextButton {
                text: Tr.tr("Revert")
                type: TextButton.Tonal
                inactiveColour: Colours.tPalette.m3surfaceContainerHigh
                inactiveOnColour: Colours.palette.m3onSurface
                onClicked: root.revertClicked()
            }

            TextButton {
                text: Tr.tr("Keep")
                type: TextButton.Filled
                inactiveColour: Colours.palette.m3tertiary
                inactiveOnColour: Colours.palette.m3onTertiary
                onClicked: root.keepClicked()
            }
        }
    }
}
