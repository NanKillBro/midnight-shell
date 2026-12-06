import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus
import qs.modules.nexus.navpane

ColumnLayout {
    id: root

    required property NexusState nState

    spacing: Tokens.spacing.large

    SearchBar {
        id: searchField

        z: 3
        Layout.fillWidth: true

        placeholderText: Tr.tr("Search settings")
        font: Tokens.font.body.large

        bg.color: Colours.tPalette.m3surfaceContainerLowest
        bg.border.color: Colours.palette.m3outlineVariant
        searchIcon.fontStyle: Tokens.font.icon.medium
        searchIcon.anchors.leftMargin: Tokens.padding.largeIncreased
        clearIcon.font: Tokens.font.icon.medium
        clearIcon.padding: Tokens.padding.extraSmall

        Keys.onEscapePressed: event => {
            if (searchField.text.length > 0) {
                searchField.clear();
                event.accepted = true;
            } else {
                event.accepted = false;
            }
        }
        Keys.onDownPressed: event => {
            if (root.nState.searchOpen) {
                navSearchResults.moveSelection(1);
                event.accepted = true;
            } else {
                event.accepted = false;
            }
        }
        Keys.onUpPressed: event => {
            if (root.nState.searchOpen) {
                navSearchResults.moveSelection(-1);
                event.accepted = true;
            } else {
                event.accepted = false;
            }
        }
        Keys.onReturnPressed: event => {
            if (root.nState.searchOpen && navSearchResults.activateSelected())
                event.accepted = true;
            else
                event.accepted = false;
        }
        Keys.onEnterPressed: event => {
            if (root.nState.searchOpen && navSearchResults.activateSelected())
                event.accepted = true;
            else
                event.accepted = false;
        }

        Behavior on bg.border.color {
            CAnim {}
        }

        Binding {
            target: root.nState
            property: "searchQuery"
            value: searchField.text
        }

        Binding {
            target: root.nState
            property: "searchOpen"
            value: searchField.text.trim().length > 0
        }
    }

    MonitorTargetSelector {
        z: 2
        Layout.fillWidth: true
        nState: root.nState
    }

    Item {
        id: navStack

        z: 1
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: -Tokens.padding.large
        Layout.bottomMargin: -Tokens.padding.large

        NavLocations {
            anchors.fill: parent
            opacity: root.nState.searchOpen ? 0 : 1
            scale: root.nState.searchOpen ? 0.96 : 1
            enabled: !root.nState.searchOpen
            visible: opacity > 0
            nState: root.nState

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            Behavior on scale {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        NavSearchResults {
            id: navSearchResults

            anchors.fill: parent
            opacity: root.nState.searchOpen ? 1 : 0
            scale: root.nState.searchOpen ? 1 : 0.96
            enabled: root.nState.searchOpen
            visible: opacity > 0
            nState: root.nState

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            Behavior on scale {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }
    }
}
