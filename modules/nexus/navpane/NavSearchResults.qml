pragma ComponentBehavior: Bound

import "../../../utils/scripts/nexussearch.js" as NexusSearch
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.services
import qs.modules.nexus

VerticalFadeListView {
    id: root

    required property NexusState nState
    property int selectedIndex: 0
    readonly property var results: NexusSearch.searchEntries(SearchRegistry.entries, root.nState.searchQuery, GlobalConfig.general.developerMode, 40)

    function syncModel(): void {
        const next = root.results;
        const nextIds = Object.create(null);
        for (let i = 0; i < next.length; i++)
            nextIds[next[i].id] = true;

        for (let i = resultsModel.count - 1; i >= 0; i--) {
            if (!nextIds[resultsModel.get(i).entryId])
                resultsModel.remove(i);
        }

        for (let targetIdx = 0; targetIdx < next.length; targetIdx++) {
            const id = next[targetIdx].id;
            let curIdx = -1;
            for (let j = targetIdx; j < resultsModel.count; j++) {
                if (resultsModel.get(j).entryId === id) {
                    curIdx = j;
                    break;
                }
            }
            if (curIdx === -1)
                resultsModel.insert(targetIdx, {
                    entryId: id
                });
            else if (curIdx !== targetIdx)
                resultsModel.move(curIdx, targetIdx, 1);
        }

        selectedIndex = 0;
        if (resultsModel.count > 0)
            positionViewAtBeginning();
    }

    function moveSelection(delta: int): void {
        if (!results.length)
            return;
        selectedIndex = Math.max(0, Math.min(results.length - 1, selectedIndex + delta));
        positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    function activateEntry(entry: var): void {
        if (!entry)
            return;
        root.nState.navigateTo(entry.pageIdx, entry.subPages);
    }

    function activateSelected(): bool {
        if (!results.length)
            return false;
        const idx = selectedIndex >= 0 && selectedIndex < results.length ? selectedIndex : 0;
        activateEntry(results[idx]);
        return true;
    }

    spacing: Tokens.spacing.extraSmall
    topMargin: Tokens.padding.large
    bottomMargin: Tokens.padding.large
    currentIndex: selectedIndex
    highlightFollowsCurrentItem: false

    onResultsChanged: syncModel()
    Component.onCompleted: syncModel()

    model: ListModel {
        id: resultsModel
    }

    highlight: StyledRect {
        readonly property Item activeItem: root.currentItem

        visible: root.count > 0 && activeItem !== null
        z: 2
        radius: Tokens.rounding.extraLargeIncreased
        color: "transparent"
        border.width: 1
        border.color: Colours.palette.m3outlineVariant

        y: activeItem?.y ?? 0
        width: root.width
        height: activeItem?.height ?? 0

        Behavior on y {
            Anim {}
        }

        Behavior on height {
            Anim {}
        }
    }

    add: Transition {
        ParallelAnimation {
            Anim {
                type: Anim.DefaultEffects
                property: "opacity"
                from: 0
                to: 1
            }
            Anim {
                type: Anim.StandardSmall
                property: "scale"
                from: 0.94
                to: 1
            }
        }
    }

    remove: Transition {
        ParallelAnimation {
            Anim {
                type: Anim.DefaultEffects
                property: "opacity"
                from: 1
                to: 0
            }
            Anim {
                type: Anim.StandardSmall
                property: "scale"
                from: 1
                to: 0.94
            }
        }
    }

    move: Transition {
        Anim {
            property: "y"
        }
        Anim {
            type: Anim.DefaultEffects
            property: "opacity"
            to: 1
        }
        Anim {
            type: Anim.StandardSmall
            property: "scale"
            to: 1
        }
    }

    addDisplaced: Transition {
        Anim {
            property: "y"
            type: Anim.StandardSmall
        }
        Anim {
            type: Anim.DefaultEffects
            property: "opacity"
            to: 1
        }
        Anim {
            type: Anim.StandardSmall
            property: "scale"
            to: 1
        }
    }

    removeDisplaced: Transition {
        Anim {
            property: "y"
        }
        Anim {
            type: Anim.DefaultEffects
            property: "opacity"
            to: 1
        }
        Anim {
            type: Anim.StandardSmall
            property: "scale"
            to: 1
        }
    }

    displaced: Transition {
        Anim {
            property: "y"
        }
        Anim {
            type: Anim.DefaultEffects
            property: "opacity"
            to: 1
        }
        Anim {
            type: Anim.StandardSmall
            property: "scale"
            to: 1
        }
    }

    delegate: StyledRect {
        id: item

        required property string entryId
        required property int index

        readonly property var entry: SearchRegistry.entryById[entryId] ?? null
        readonly property bool isCurrentTarget: NexusSearch.isActiveEntry(entry, root.nState.currentPageIdx, root.nState.subPageIdxStack)
        readonly property bool isSelected: index === root.selectedIndex
        readonly property bool isFirst: index === 0
        readonly property bool isLast: index === root.count - 1
        readonly property string subtitle: {
            if (!entry)
                return "";
            const crumb = entry.breadcrumb ?? "";
            const desc = entry.description ?? "";
            if (crumb && desc)
                return `${crumb} • ${desc}`;
            return crumb || desc;
        }

        clip: true
        width: root.width
        implicitHeight: {
            const h = layout.implicitHeight + layout.anchors.margins * 2;
            return h % 2 === 0 ? h : h + 1;
        }
        height: implicitHeight

        color: isCurrentTarget ? Colours.palette.m3secondaryContainer : isSelected ? Colours.layer(Colours.palette.m3surfaceContainerHighest, 2) : Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)

        topLeftRadius: stateLayer.pressed ? Tokens.rounding.medium : isCurrentTarget ? Tokens.rounding.extraLargeIncreased : isFirst ? Tokens.rounding.extraLarge : Tokens.rounding.extraSmall
        topRightRadius: stateLayer.pressed ? Tokens.rounding.medium : isCurrentTarget ? Tokens.rounding.extraLargeIncreased : isFirst ? Tokens.rounding.extraLarge : Tokens.rounding.extraSmall
        bottomLeftRadius: stateLayer.pressed ? Tokens.rounding.medium : isCurrentTarget ? Tokens.rounding.extraLargeIncreased : isLast ? Tokens.rounding.extraLarge : Tokens.rounding.extraSmall
        bottomRightRadius: stateLayer.pressed ? Tokens.rounding.medium : isCurrentTarget ? Tokens.rounding.extraLargeIncreased : isLast ? Tokens.rounding.extraLarge : Tokens.rounding.extraSmall

        RadiusBehavior on topLeftRadius {}
        RadiusBehavior on topRightRadius {}
        RadiusBehavior on bottomLeftRadius {}
        RadiusBehavior on bottomRightRadius {}

        Behavior on color {
            CAnim {}
        }

        StateLayer {
            id: stateLayer

            anchors.fill: parent
            topLeftRadius: parent.topLeftRadius
            topRightRadius: parent.topRightRadius
            bottomLeftRadius: parent.bottomLeftRadius
            bottomRightRadius: parent.bottomRightRadius

            onClicked: {
                root.selectedIndex = item.index;
                root.activateEntry(item.entry);
            }
        }

        RowLayout {
            id: layout

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Tokens.padding.large
            spacing: Tokens.spacing.medium

            StyledRect {
                Layout.fillHeight: true
                Layout.topMargin: -1
                Layout.bottomMargin: -1
                implicitWidth: height

                radius: Tokens.rounding.full
                color: item.isCurrentTarget ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                MaterialIcon {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1

                    text: item.entry?.icon ?? "settings"
                    color: item.isCurrentTarget ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
                    fontStyle: Tokens.font.icon.builders.medium.weight(Font.Medium).build()
                    grade: 25
                    fill: item.entry?.noFill ? 0 : 1
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: item.entry?.label ?? ""
                    font: Tokens.font.body.medium
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: item.subtitle
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }
        }
    }

    TapHandler {
        onTapped: root.focus = true
    }

    ColumnLayout {
        id: emptyState

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Tokens.padding.extraLarge
        y: Math.max(Tokens.padding.extraLarge, (root.height - implicitHeight) / 3)
        spacing: Tokens.spacing.small
        opacity: root.results.length === 0 && root.nState.searchOpen ? 1 : 0
        scale: root.results.length === 0 && root.nState.searchOpen ? 1 : 0.7
        visible: opacity > 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Behavior on scale {
            Anim {}
        }

        MaterialIcon {
            Layout.alignment: Qt.AlignHCenter
            text: "search_off"
            color: Colours.palette.m3onSurfaceVariant
            fontStyle: Tokens.font.icon.large
        }

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Tr.tr("No settings found")
            font: Tokens.font.body.large
            color: Colours.palette.m3onSurfaceVariant
        }

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Tr.tr("Try a different search term")
            font: Tokens.font.label.medium
            color: Colours.palette.m3outline
            wrapMode: Text.WordWrap
        }
    }

    component RadiusBehavior: Behavior {
        Anim {
            type: Anim.DefaultEffects
        }
    }
}
