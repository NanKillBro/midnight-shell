import QtQuick
import Quickshell
import Quickshell.Bluetooth

QtObject {
    property ShellScreen screen
    property bool isWindow
    property bool animatingContainer
    property int currentPageIdx
    property list<int> subPageIdxStack
    property string searchQuery: ""
    property bool searchOpen
    property bool justUnlockedDevMode: false
    property string targetScreen: ""
    property bool _suppressSubPageClear: false

    property string selectedWallpaperCategory
    property string wallpaperFilterType: "all"
    property BluetoothDevice selectedBtDevice
    property DesktopEntry selectedApp
    property int editingVpnIndex: -1
    property string selectedNetworkSsid
    property string selectedEthernetInterface
    property bool networkDetailsFromSaved

    signal close
    signal subPageOpened(idx: int)
    signal subPageClosed
    signal subPageStackReset(stack: list<int>)

    function openSubPage(idx: int): void {
        subPageIdxStack.push(idx);
        subPageOpened(idx);
    }

    function closeSubPage(): void {
        subPageClosed();
        subPageIdxStack.pop();
    }

    function navigateTo(pageIdx: int, subPages: var): void {
        const target = [];
        if (subPages && subPages.length) {
            for (let i = 0; i < subPages.length; i++)
                target.push(subPages[i]);
        }

        if (currentPageIdx !== pageIdx) {
            _suppressSubPageClear = true;
            subPageIdxStack = target;
            currentPageIdx = pageIdx;
            _suppressSubPageClear = false;
            return;
        }

        let same = subPageIdxStack.length === target.length;
        for (let j = 0; same && j < target.length; j++) {
            if (subPageIdxStack[j] !== target[j])
                same = false;
        }
        if (!same) {
            subPageIdxStack = target;
            subPageStackReset(target);
        }
    }

    onCurrentPageIdxChanged: {
        if (!_suppressSubPageClear)
            subPageIdxStack = [];
    }
}
