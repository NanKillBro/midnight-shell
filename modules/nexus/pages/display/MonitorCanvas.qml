pragma ComponentBehavior: Bound

import "../../../../utils/scripts/displayhelpers.js" as DisplayHelpers
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    required property var monitors
    required property string selectedMonitorName
    required property var userOverrides
    property bool interactionDisabled: false
    property var draftPositions: ({})
    property string activeDragName: ""
    property var dragCamera: null
    property var preDragDraftPositions: ({})

    readonly property bool isDragging: activeDragName !== ""
    readonly property bool hasDraftChanges: DisplayHelpers.hasLayoutChanges(draftPositions, monitors ?? [], userOverrides)

    readonly property int enabledCount: {
        let count = 0;
        for (let i = 0; i < (monitors?.length ?? 0); i++) {
            if (!monitors[i].disabled)
                count++;
        }
        return count;
    }

    readonly property var effectiveMonitors: {
        const list = monitors ?? [];
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const m = list[i];
            const draft = draftPositions[m.name];
            out.push({
                id: m.id,
                name: m.name,
                description: m.description,
                width: m.width,
                height: m.height,
                refreshRate: m.refreshRate,
                x: draft ? draft.x : m.x,
                y: draft ? draft.y : m.y,
                scale: m.scale,
                transform: m.transform,
                focused: m.focused,
                disabled: m.disabled,
                mirrorOf: m.mirrorOf,
                vrrActive: m.vrrActive,
                hdrCapable: m.hdrCapable,
                cm: m.cm
            });
        }
        return out;
    }

    readonly property var layoutData: {
        if (isDragging && dragCamera)
            return DisplayHelpers.projectMonitorsToCanvas(effectiveMonitors, dragCamera.scale, dragCamera.offsetX, dragCamera.offsetY);
        return DisplayHelpers.computeCanvasLayout(effectiveMonitors, canvasArea.width, canvasArea.height, 24);
    }

    signal monitorSelected(string name)
    signal applyPositions(var positionsMap)

    function _cloneDraft(src: var): var {
        const out = {};
        if (!src)
            return out;
        for (const k in src)
            out[k] = src[k];
        return out;
    }

    function discardDraft(): void {
        activeDragName = "";
        dragCamera = null;
        preDragDraftPositions = ({});
        draftPositions = ({});
    }

    onMonitorsChanged: {
        if (hasDraftChanges || isDragging)
            discardDraft();
    }

    Layout.fillWidth: true
    implicitHeight: outerLayout.implicitHeight + Tokens.padding.large * 2
    radius: Tokens.rounding.extraLarge
    color: Colours.tPalette.m3surfaceContainer

    ColumnLayout {
        id: outerLayout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            StyledText {
                Layout.fillWidth: true
                text: root.enabledCount > 1
                    ? Tr.tr("Display arrangement")
                    : Tr.tr("Connected display")
                font: Tokens.font.title.small
                elide: Text.ElideRight
            }

            StyledText {
                visible: root.enabledCount > 1 && (!root.hasDraftChanges || root.isDragging)
                text: {
                    if (root.isDragging) {
                        const d = root.draftPositions[root.activeDragName];
                        if (d)
                            return `${root.activeDragName} • ${Math.round(d.x)}, ${Math.round(d.y)}`;
                    }
                    return Tr.tr("Drag monitors to reposition");
                }
                color: Colours.palette.m3outline
                font: Tokens.font.label.small
            }

            RowLayout {
                visible: root.hasDraftChanges && !root.isDragging
                spacing: Tokens.spacing.small

                TextButton {
                    text: Tr.tr("Discard")
                    type: TextButton.Text
                    onClicked: root.discardDraft()
                }

                TextButton {
                    text: Tr.tr("Apply layout")
                    type: TextButton.Filled
                    disabled: root.interactionDisabled
                    onClicked: {
                        const posMap = {};
                        for (let i = 0; i < root.effectiveMonitors.length; i++) {
                            const em = root.effectiveMonitors[i];
                            posMap[em.name] = { x: em.x, y: em.y };
                        }
                        root.applyPositions(posMap);
                    }
                }
            }
        }

        StyledRect {
            id: canvasArea

            Layout.fillWidth: true
            implicitHeight: root.monitors && root.monitors.length > 1 ? 280 : 165
            radius: Tokens.rounding.large
            color: Colours.layer(Colours.palette.m3surfaceContainerLow, 1)
            border.width: 1
            border.color: Colours.palette.m3outlineVariant
            clip: true

            // Empty state when no monitors reported yet
            StyledText {
                anchors.centerIn: parent
                visible: !root.monitors || root.monitors.length === 0
                text: Tr.tr("No displays detected")
                color: Colours.palette.m3outline
                font: Tokens.font.body.small
            }

            Repeater {
                id: monitorRepeater

                // Keep model bound to root.monitors (not effectiveMonitors) so tiles
                // and their active MouseArea grab are never destroyed mid-drag.
                model: root.monitors ?? []

                delegate: StyledRect {
                    id: tile

                    required property var modelData
                    required property int index

                    property bool pressPending: false
                    property real dragStartX: 0
                    property real dragStartY: 0
                    property real dragOriginLogicalX: 0
                    property real dragOriginLogicalY: 0
                    property real lastDraftX: 0
                    property real lastDraftY: 0

                    readonly property var draftPos: root.draftPositions[modelData.name] ?? null
                    readonly property real effectiveX: draftPos ? draftPos.x : modelData.x
                    readonly property real effectiveY: draftPos ? draftPos.y : modelData.y
                    readonly property var rectInfo: root.layoutData.rects[modelData.name] ?? { x: 24, y: 24, width: 140, height: 80 }
                    readonly property bool isSelected: modelData.name === root.selectedMonitorName
                    readonly property bool isOverridden: DisplayHelpers.getMonitorOverrideInfo(root.userOverrides, modelData).overridden
                    readonly property bool canDrag: !root.interactionDisabled && root.enabledCount > 1 && !modelData.disabled && !isOverridden
                    readonly property bool dragging: root.activeDragName === modelData.name
                    readonly property bool overlapping: dragging && DisplayHelpers.hasMonitorOverlap(modelData.name, effectiveX, effectiveY, root.effectiveMonitors)

                    x: rectInfo.x
                    y: rectInfo.y
                    width: rectInfo.width
                    height: rectInfo.height
                    z: dragging ? 10 : (isSelected ? 2 : 1)

                    radius: Tokens.rounding.medium
                    color: {
                        if (modelData.disabled)
                            return Colours.tPalette.m3surfaceContainerHighest;
                        if (isSelected)
                            return Colours.palette.m3primaryContainer;
                        return Colours.tPalette.m3surfaceContainerHigh;
                    }
                    opacity: modelData.disabled ? 0.55 : (overlapping ? 0.85 : 1.0)
                    border.width: (isSelected || dragging) ? 2 : 1
                    border.color: {
                        if (overlapping)
                            return Colours.palette.m3error;
                        if (isSelected || dragging)
                            return Colours.palette.m3primary;
                        if (isOverridden)
                            return Colours.palette.m3tertiary;
                        return Colours.palette.m3outline;
                    }

                    Behavior on x {
                        enabled: !root.isDragging

                        Anim {
                            duration: Tokens.anim.durations.small
                        }
                    }

                    Behavior on y {
                        enabled: !root.isDragging

                        Anim {
                            duration: Tokens.anim.durations.small
                        }
                    }

                    Behavior on width {
                        enabled: !root.isDragging

                        Anim {
                            duration: Tokens.anim.durations.small
                        }
                    }

                    Behavior on height {
                        enabled: !root.isDragging

                        Anim {
                            duration: Tokens.anim.durations.small
                        }
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: Math.max(20, parent.width - Tokens.padding.small * 2)
                        spacing: 2

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 4

                            StyledRect {
                                implicitWidth: 18
                                implicitHeight: 18
                                radius: Tokens.rounding.full
                                color: tile.isSelected ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                                StyledText {
                                    anchors.centerIn: parent
                                    text: String(tile.index + 1)
                                    color: tile.isSelected ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
                                    font: Tokens.font.label.small
                                }
                            }

                            StyledText {
                                text: tile.modelData.name
                                color: tile.isSelected ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                                font: Tokens.font.label.medium
                                elide: Text.ElideRight
                            }

                            MaterialIcon {
                                visible: tile.isOverridden
                                text: "lock"
                                color: Colours.palette.m3tertiary
                                fontStyle: Tokens.font.icon.small
                            }
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.maximumWidth: parent.width
                            visible: tile.height >= 54
                            text: tile.modelData.disabled
                                ? Tr.tr("Disabled")
                                : (tile.modelData.mirrorOf
                                    ? Tr.tr("Mirror of %1").arg(tile.modelData.mirrorOf)
                                    : `${tile.modelData.width}×${tile.modelData.height} • ${DisplayHelpers.formatRefreshLabel(tile.modelData.refreshRate)}`)
                            color: tile.isSelected ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurfaceVariant
                            opacity: 0.85
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.maximumWidth: parent.width
                            visible: tile.height >= 68 && !tile.modelData.disabled && root.enabledCount > 1
                            text: `${Math.round(tile.effectiveX)}, ${Math.round(tile.effectiveY)}`
                            color: tile.isSelected ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3outline
                            opacity: 0.75
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: dragMouse

                        anchors.fill: parent
                        preventStealing: tile.canDrag
                        cursorShape: tile.canDrag ? (tile.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.PointingHandCursor

                        onPressed: mouse => {
                            root.monitorSelected(tile.modelData.name);
                            if (!tile.canDrag)
                                return;
                            const pt = mapToItem(canvasArea, mouse.x, mouse.y);
                            tile.pressPending = true;
                            tile.dragStartX = pt.x;
                            tile.dragStartY = pt.y;
                            tile.dragOriginLogicalX = tile.effectiveX;
                            tile.dragOriginLogicalY = tile.effectiveY;
                            tile.lastDraftX = tile.effectiveX;
                            tile.lastDraftY = tile.effectiveY;
                            root.dragCamera = {
                                scale: Math.max(0.01, root.layoutData.scale),
                                offsetX: root.layoutData.offsetX,
                                offsetY: root.layoutData.offsetY
                            };
                            root.preDragDraftPositions = root._cloneDraft(root.draftPositions);
                        }

                        onPositionChanged: mouse => {
                            if (!tile.pressPending)
                                return;
                            const pt = mapToItem(canvasArea, mouse.x, mouse.y);
                            const dxCanvas = pt.x - tile.dragStartX;
                            const dyCanvas = pt.y - tile.dragStartY;
                            if (!tile.dragging) {
                                if (dxCanvas * dxCanvas + dyCanvas * dyCanvas < 16)
                                    return;
                                root.activeDragName = tile.modelData.name;
                            }
                            const scale = Math.max(0.01, root.dragCamera ? root.dragCamera.scale : root.layoutData.scale);
                            const rawX = tile.dragOriginLogicalX + dxCanvas / scale;
                            const rawY = tile.dragOriginLogicalY + dyCanvas / scale;
                            const snapped = DisplayHelpers.snapMonitorPosition(tile.modelData.name, rawX, rawY, root.effectiveMonitors, 120);
                            tile.lastDraftX = snapped.x;
                            tile.lastDraftY = snapped.y;

                            const nextDraft = root._cloneDraft(root.draftPositions);
                            nextDraft[tile.modelData.name] = snapped;
                            root.draftPositions = nextDraft;
                        }

                        onReleased: {
                            if (tile.dragging) {
                                const resolved = DisplayHelpers.resolveMonitorDropPosition(
                                    tile.modelData.name,
                                    tile.lastDraftX,
                                    tile.lastDraftY,
                                    root.effectiveMonitors,
                                    120
                                );
                                const nextDraft = root._cloneDraft(root.draftPositions);
                                nextDraft[tile.modelData.name] = resolved;
                                root.draftPositions = nextDraft;
                            }
                            tile.pressPending = false;
                            root.activeDragName = "";
                            root.dragCamera = null;
                        }

                        onCanceled: {
                            if (tile.dragging)
                                root.draftPositions = root._cloneDraft(root.preDragDraftPositions);
                            tile.pressPending = false;
                            root.activeDragName = "";
                            root.dragCamera = null;
                        }
                    }
                }
            }
        }

        // Quick monitor selector pills when 2+ monitors are present
        Flow {
            Layout.fillWidth: true
            visible: (root.monitors?.length ?? 0) > 1
            spacing: Tokens.spacing.small

            Repeater {
                model: root.monitors ?? []

                delegate: StyledRect {
                    id: chip

                    required property var modelData
                    required property int index

                    readonly property bool isSelected: modelData.name === root.selectedMonitorName

                    implicitWidth: chipRow.implicitWidth + Tokens.padding.medium * 2
                    implicitHeight: chipRow.implicitHeight + Tokens.padding.small * 2
                    radius: Tokens.rounding.full
                    color: isSelected ? Colours.palette.m3secondaryContainer : Colours.tPalette.m3surfaceContainerHigh

                    StateLayer {
                        onClicked: root.monitorSelected(chip.modelData.name)
                    }

                    RowLayout {
                        id: chipRow

                        anchors.centerIn: parent
                        spacing: Tokens.spacing.extraSmall

                        MaterialIcon {
                            text: chip.modelData.disabled ? "desktop_access_disabled" : "monitor"
                            color: chip.isSelected ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                            fontStyle: Tokens.font.icon.small
                        }

                        StyledText {
                            text: `${chip.index + 1}. ${chip.modelData.name}`
                            color: chip.isSelected ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
                            font: Tokens.font.label.medium
                        }
                    }
                }
            }
        }
    }
}
