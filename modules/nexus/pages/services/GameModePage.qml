import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.components.containers
import qs.components.controls
import qs.components.images
import qs.utils
import qs.services
import qs.modules.nexus.common
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import Caelestia

PageBase {
    id: root

    title: qsTr("Game mode")
    isSubPage: true

    ColumnLayout {
        id: layout
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: qsTr("Auto-enable rules")
        }

        ToggleRow {
            first: true
            text: qsTr("Enable automatically")
            subtext: qsTr("Turn on game mode when a target window is focused or running")
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "autoEnable"
            checked: root.targetConfig.utilities.gameMode.autoEnable
            onToggled: {
                root.targetConfig.utilities.gameMode.autoEnable = checked;
                root.targetConfig.save();
            }
        }

        NavRow {
            last: true
            icon: "ads_click"
            text: qsTr("Target windows")
            subtext: qsTr("Add or remove auto-enable targets")
            onClicked: root.nState.openSubPage(3)
        }

        SectionHeader {
            text: qsTr("Hyprland overrides")
        }

        ToggleRow {
            first: true
            text: qsTr("Disable animations")
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "disableHyprlandAnimations"
            checked: root.targetConfig.utilities.gameMode.disableHyprlandAnimations
            onToggled: {
                root.targetConfig.utilities.gameMode.disableHyprlandAnimations = checked;
                root.targetConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable blur")
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "disableHyprlandBlur"
            checked: root.targetConfig.utilities.gameMode.disableHyprlandBlur
            onToggled: {
                root.targetConfig.utilities.gameMode.disableHyprlandBlur = checked;
                root.targetConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable gaps and rounding")
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "disableHyprlandGaps"
            checked: root.targetConfig.utilities.gameMode.disableHyprlandGaps
            onToggled: {
                root.targetConfig.utilities.gameMode.disableHyprlandGaps = checked;
                root.targetConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable shadows")
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "disableHyprlandShadows"
            checked: root.targetConfig.utilities.gameMode.disableHyprlandShadows
            onToggled: {
                root.targetConfig.utilities.gameMode.disableHyprlandShadows = checked;
                root.targetConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable window transparency")
            last: true
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "disableWindowTransparency"
            checked: root.targetConfig.utilities.gameMode.disableWindowTransparency
            onToggled: {
                root.targetConfig.utilities.gameMode.disableWindowTransparency = checked;
                root.targetConfig.save();
            }
        }

        SectionHeader {
            text: qsTr("MiDnight feature overrides")
        }

        ToggleRow {
            first: true
            text: qsTr("Disable shell transparency")
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "disableShellTransparency"
            checked: root.targetConfig.utilities.gameMode.disableShellTransparency
            onToggled: {
                root.targetConfig.utilities.gameMode.disableShellTransparency = checked;
                root.targetConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable toast notifications transparency")
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "disableToastTransparency"
            checked: root.targetConfig.utilities.gameMode.disableToastTransparency
            onToggled: {
                root.targetConfig.utilities.gameMode.disableToastTransparency = checked;
                root.targetConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable desktop lyrics")
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "disableDesktopLyrics"
            checked: root.targetConfig.utilities.gameMode.disableDesktopLyrics
            onToggled: {
                root.targetConfig.utilities.gameMode.disableDesktopLyrics = checked;
                root.targetConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable visualizer")
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "disableVisualizer"
            checked: root.targetConfig.utilities.gameMode.disableVisualizer
            onToggled: {
                root.targetConfig.utilities.gameMode.disableVisualizer = checked;
                root.targetConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable shimeji pets")
            last: true
            configNode: root.targetConfig.utilities.gameMode
            propertyName: "disableShimeji"
            checked: root.targetConfig.utilities.gameMode.disableShimeji
            onToggled: {
                root.targetConfig.utilities.gameMode.disableShimeji = checked;
                root.targetConfig.save();
            }
        }

        SectionHeader {
            text: qsTr("Controller & idle")
        }

        ToggleRow {
            first: true
            text: qsTr("Controller keeps awake")
            subtext: qsTr("Inhibit lock, screen off and suspend while a controller or joystick is in use")
            configNode: root.targetConfig.general.idle
            propertyName: "inhibitWhenJoystick"
            checked: root.targetConfig.general.idle.inhibitWhenJoystick
            onToggled: {
                root.targetConfig.general.idle.inhibitWhenJoystick = checked;
                root.targetConfig.save();
            }
        }

        StepperRow {
            last: true
            label: qsTr("Controller hold time")
            subtext: qsTr("Seconds to stay awake after the last controller input")
            value: root.targetConfig.general.idle.joystickTimeout
            from: 5
            to: 120
            stepSize: 5
            onMoved: v => {
                root.targetConfig.general.idle.joystickTimeout = v;
                root.targetConfig.save();
            }
        }

        SectionHeader {
            text: qsTr("Focused VRAM boost")
        }

        ToggleRow {
            first: true
            text: qsTr("Prioritize focused window VRAM")
            subtext: FocusedBooster.available ? qsTr("Protect discrete GPU VRAM for the active app via dmem cgroups (independent of Game Mode)") : qsTr("Unavailable: requires a dmem-capable kernel and dmemcg-booster")
            configNode: root.targetConfig.utilities.vramBooster
            propertyName: "enabled"
            checked: root.targetConfig.utilities.vramBooster.enabled
            onToggled: {
                root.targetConfig.utilities.vramBooster.enabled = checked;
                root.targetConfig.save();
            }
        }

        StepperRow {
            last: true
            label: qsTr("VRAM boost percentage")
            subtext: qsTr("Percentage of discrete GPU VRAM to protect for the focused app")
            configNode: root.targetConfig.utilities.vramBooster
            propertyName: "percentage"
            value: root.targetConfig.utilities.vramBooster.percentage
            from: 0
            to: 100
            stepSize: 5
            onMoved: v => {
                root.targetConfig.utilities.vramBooster.percentage = v;
                root.targetConfig.save();
            }
        }
    }
}
