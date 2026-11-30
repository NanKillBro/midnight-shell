pragma Singleton

import "../utils/scripts/systemupdates.js" as UpdateData
import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n

Singleton {
    id: root

    property bool loaded: false
    property bool busy: false
    property bool checking: false
    property bool hasCache: false
    property string backend: ""
    property double timestamp: 0
    property var packages: []
    property string error: ""
    property bool upgradeOpened: false

    function load(): void {
        if (busy)
            return;
        error = "";
        busy = true;
        cacheProc.running = true;
    }

    function refresh(): void {
        if (busy || !backend)
            return;
        error = "";
        busy = true;
        checking = true;
        checkProc.running = true;
    }

    function openUpdater(): void {
        if (busy || !backend || GlobalConfig.general.apps.terminal.length === 0)
            return;
        Quickshell.execDetached(UpdateData.terminalCommand(Array.from(GlobalConfig.general.apps.terminal), Quickshell.shellDir, backend));
        upgradeOpened = true;
    }

    Process {
        id: cacheProc

        command: ["bash", `${Quickshell.shellDir}/assets/system_updates.sh`, "read"]
        stdout: StdioCollector {
            id: cacheOutput
        }
        stderr: StdioCollector {
            id: cacheError
        }
        onExited: code => {
            Qt.callLater(() => {
                const snapshot = UpdateData.parseSnapshot(cacheOutput.text);
                root.backend = snapshot.backend;
                if (code === 0) {
                    root.timestamp = snapshot.timestamp;
                    root.hasCache = snapshot.hasCache;
                    root.packages = snapshot.rows;
                    if (snapshot.malformed > 0)
                        root.error = Tr.tr("Some cached entries could not be read. Check again to refresh the list.");
                } else {
                    root.error = Tr.tr("Could not read the update cache.") + "\n" + UpdateData.plainText(cacheError.text).trim().slice(0, 1200);
                }
                root.loaded = true;
                root.busy = false;
                root.checking = false;
            });
        }
    }

    Process {
        id: checkProc

        command: ["bash", `${Quickshell.shellDir}/assets/system_updates.sh`, "check"]
        stdout: StdioCollector {
            id: checkOutput
        }
        stderr: StdioCollector {
            id: checkError
        }
        onExited: code => {
            Qt.callLater(() => {
                const failure = UpdateData.checkError(code, checkOutput.text, checkError.text);
                if (failure) {
                    const detail = failure === "timeout" ? Tr.tr("The update check timed out. Try again when the connection is available.") : failure.startsWith("exit:") ? Tr.tr("The update check failed (exit code %1).").arg(code) : failure;
                    root.error = Tr.tr("Could not refresh updates. The previous list is still shown.") + "\n" + detail;
                    root.busy = false;
                    root.checking = false;
                } else {
                    root.upgradeOpened = false;
                    cacheProc.running = true;
                }
            });
        }
    }
}
