import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Panels")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        NavRow {
            first: true
            icon: "dashboard"
            text: Tr.tr("Dashboard")
            subtext: Config.dashboard.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(1)
        }

        NavRow {
            icon: "dock_to_bottom"
            text: Tr.tr("Taskbar")
            subtext: Config.bar.persistent ? Tr.tr("Always visible") : Config.bar.showOnHover ? Tr.tr("Reveal on hover") : Tr.tr("Reveal on drag")
            onClicked: root.nState.openSubPage(2)
        }

        NavRow {
            icon: "apps"
            text: Tr.tr("Launcher")
            subtext: Config.launcher.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(3)
        }

        NavRow {
            icon: "dock_to_right"
            text: Tr.tr("Sidebar")
            subtext: Config.sidebar.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(4)
        }

        NavRow {
            last: true
            icon: "construction"
            text: Tr.tr("Utilities")
            subtext: Config.utilities.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(5)
        }

        SectionHeader {
            text: Tr.tr("Fullscreen")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Show over fullscreen")
            subtext: Tr.tr("Show notifications, toasts, and OSD above fullscreen apps (disables direct scanout while fullscreen)")
            configNode: root.targetConfig.general
            propertyName: "showOverFullscreen"
            checked: root.targetConfig.general.showOverFullscreen
            onToggled: {
                root.targetConfig.general.showOverFullscreen = checked;
                root.targetConfig.save();
            }
        }

        ToggleRow {
            last: true
            text: Tr.tr("Show over fullscreen without direct scanout")
            subtext: Tr.tr("Temporarily show notifications, toasts, and OSD over fullscreen apps only when direct scanout is inactive (zero polling; disable \"Allow new top layers over fullscreen\" in Display → Advanced on Hyprland 0.57+)")
            configNode: root.targetConfig.general
            propertyName: "showOverFullscreenWithoutScanout"
            disabled: root.targetConfig.general.showOverFullscreen
            checked: root.targetConfig.general.showOverFullscreenWithoutScanout
            onToggled: {
                root.targetConfig.general.showOverFullscreenWithoutScanout = checked;
                root.targetConfig.save();
            }
        }
    }
}
