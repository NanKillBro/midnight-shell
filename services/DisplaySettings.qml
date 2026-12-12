pragma Singleton

import "../utils/scripts/displayhelpers.js" as DisplayHelpers
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Caelestia
import Caelestia.I18n

Singleton {
    id: root

    readonly property string configDir: `${Quickshell.env("HOME")}/.config/caelestia`
    readonly property string managedConfigPath: `${configDir}/hypr-monitors.lua`
    readonly property string userConfigPath: `${configDir}/hypr-user.lua`
    readonly property string userConfigBackupPath: `${configDir}/hypr-user.lua.bak`

    property bool loaded: false
    property bool loading: false
    property bool applying: false
    property int activeListeners: 0
    property string lastError: ""

    property var monitors: []
    property string selectedMonitorName: ""
    property var globalOptions: DisplayHelpers.parseDescriptionsJson("")
    property var userOverrides: ({ monitors: {}, globals: {}, hasMonitorsRequire: false })
    property var managedMonitors: ({})
    property var managedGlobals: ({})

    // 15-second live-test revert state
    property bool confirmPending: false
    property int confirmSecondsLeft: 0
    property string confirmSummary: ""
    property var _pendingPrevRules: []
    property var _pendingNewRules: []
    property var _pendingMonitorUpdates: ({})
    property bool _evalShouldConfirm: false
    property var _evalPrevRulesOnFail: []

    readonly property var selectedMonitor: {
        for (let i = 0; i < monitors.length; i++) {
            if (monitors[i].name === selectedMonitorName)
                return monitors[i];
        }
        return monitors.length > 0 ? monitors[0] : null;
    }

    readonly property int enabledMonitorCount: {
        let count = 0;
        for (let i = 0; i < monitors.length; i++) {
            if (!monitors[i].disabled)
                count++;
        }
        return count;
    }

    readonly property bool hasAnyUserOverrides: {
        const g = userOverrides?.globals ?? {};
        for (const k in g) {
            if (g[k])
                return true;
        }
        for (let i = 0; i < monitors.length; i++) {
            if (DisplayHelpers.getMonitorOverrideInfo(userOverrides, monitors[i]).overridden)
                return true;
        }
        return false;
    }

    readonly property bool hasManagedOverrides: {
        return Object.keys(managedMonitors ?? {}).length > 0 || Object.keys(managedGlobals ?? {}).length > 0;
    }

    function load(): void {
        loaded = true;
        refresh();
    }

    function refresh(): void {
        if (!loaded)
            loaded = true;
        readLuaFiles();
        loading = true;
        if (!monitorsProc.running)
            monitorsProc.running = true;
        if (!descriptionsProc.running)
            descriptionsProc.running = true;
    }

    function scheduleRefresh(): void {
        if (!loaded || confirmPending)
            return;
        refreshDebounce.restart();
    }

    function selectMonitor(name: string): void {
        if (name && selectedMonitorName !== name)
            selectedMonitorName = name;
    }

    function readLuaFiles(): void {
        const userContent = CUtils.fileExists(userConfigPath) ? CUtils.readFile(userConfigPath) : "";
        userOverrides = DisplayHelpers.parseUserLuaOverrides(userContent);

        const managedContent = CUtils.fileExists(managedConfigPath) ? CUtils.readFile(managedConfigPath) : "";
        const parsedManaged = DisplayHelpers.parseManagedMonitorsLua(managedContent);
        managedMonitors = parsedManaged.monitors;
        managedGlobals = parsedManaged.globals;
    }

    function isGlobalOverridden(hyprName: string): bool {
        return DisplayHelpers.isGlobalOverridden(userOverrides, hyprName);
    }

    function monitorOverrideInfo(mon: var): var {
        return DisplayHelpers.getMonitorOverrideInfo(userOverrides, mon);
    }

    function globalValue(hyprName: string): var {
        const entry = globalOptions[hyprName];
        return entry ? entry.value : undefined;
    }

    function _findMonitor(name: string): var {
        for (let i = 0; i < monitors.length; i++) {
            if (monitors[i].name === name)
                return monitors[i];
        }
        return null;
    }

    function _cloneObject(obj: var): var {
        const out = {};
        if (!obj)
            return out;
        for (const k in obj)
            out[k] = obj[k];
        return out;
    }

    function _persistManagedFiles(): bool {
        CUtils.mkdirp(configDir);
        const luaOut = DisplayHelpers.generateManagedMonitorsLua(managedMonitors, managedGlobals, userOverrides);
        if (!CUtils.writeFile(managedConfigPath, luaOut)) {
            lastError = Tr.tr("Failed to write %1").arg(managedConfigPath);
            return false;
        }

        const existingUser = CUtils.fileExists(userConfigPath) ? CUtils.readFile(userConfigPath) : "";
        const updatedUser = DisplayHelpers.ensureRequireInUserLua(existingUser);
        if (updatedUser.changed) {
            if (CUtils.fileExists(userConfigPath) && !CUtils.fileExists(userConfigBackupPath))
                CUtils.writeFile(userConfigBackupPath, existingUser);
            if (!CUtils.writeFile(userConfigPath, updatedUser.content)) {
                lastError = Tr.tr("Failed to update %1").arg(userConfigPath);
                return false;
            }
            userOverrides = DisplayHelpers.parseUserLuaOverrides(updatedUser.content);
        }
        return true;
    }

    function _runEval(luaScript: string, confirmAfter: bool, prevRulesOnFail: var): void {
        if (evalProc.running)
            return;
        lastError = "";
        applying = true;
        _evalShouldConfirm = confirmAfter;
        _evalPrevRulesOnFail = prevRulesOnFail ?? [];
        evalProc.command = ["hyprctl", "eval", luaScript];
        evalProc.running = true;
    }

    function applyMonitorChanges(monitorName: string, patch: var, requireConfirm: bool, summary: string): bool {
        if (confirmPending) {
            lastError = Tr.tr("Please keep or revert the current pending display changes first.");
            return false;
        }
        const mon = _findMonitor(monitorName);
        if (!mon)
            return false;

        if (DisplayHelpers.getMonitorOverrideInfo(userOverrides, mon).overridden) {
            lastError = Tr.tr("Monitor %1 is overridden in hypr-user.lua.").arg(monitorName);
            return false;
        }

        if (patch.disabled === true && !mon.disabled && enabledMonitorCount <= 1) {
            lastError = Tr.tr("Cannot disable the only active display.");
            return false;
        }

        const prevRule = DisplayHelpers.monitorToRuleObject(mon);
        const nextMon = _cloneObject(mon);
        for (const k in patch)
            nextMon[k] = patch[k];

        // If re-enabling a previously disabled monitor without an explicit position, use auto
        const nextRule = DisplayHelpers.monitorToRuleObject(nextMon);
        if (mon.disabled && patch.disabled === false)
            nextRule.position = "auto";

        const evalCode = DisplayHelpers.buildMonitorEvalLua(nextRule);

        if (requireConfirm) {
            _pendingPrevRules = [prevRule];
            _pendingNewRules = [nextRule];
            const updates = {};
            updates[monitorName] = nextRule;
            _pendingMonitorUpdates = updates;
            confirmSummary = summary || Tr.tr("Display settings updated for %1").arg(monitorName);
            _runEval(evalCode, true, [prevRule]);
        } else {
            const nextManaged = _cloneObject(managedMonitors);
            nextManaged[monitorName] = nextRule;
            managedMonitors = nextManaged;
            _persistManagedFiles();
            _runEval(evalCode, false, []);
        }
        return true;
    }

    function applyLayoutPositions(positionsMap: var): bool {
        if (confirmPending) {
            lastError = Tr.tr("Please keep or revert the current pending display changes first.");
            return false;
        }

        const normalized = DisplayHelpers.normalizeMonitorPositions(positionsMap, monitors, userOverrides);
        const prevRules = [];
        const newRules = [];
        const updates = {};
        const cmds = [];

        for (let i = 0; i < monitors.length; i++) {
            const mon = monitors[i];
            if (mon.disabled)
                continue;
            if (DisplayHelpers.getMonitorOverrideInfo(userOverrides, mon).overridden)
                continue;
            const target = normalized[mon.name];
            if (!target)
                continue;
            if (Math.round(mon.x) === target.x && Math.round(mon.y) === target.y)
                continue;

            const prevRule = DisplayHelpers.monitorToRuleObject(mon);
            const nextMon = _cloneObject(mon);
            nextMon.x = target.x;
            nextMon.y = target.y;
            const nextRule = DisplayHelpers.monitorToRuleObject(nextMon);

            prevRules.push(prevRule);
            newRules.push(nextRule);
            updates[mon.name] = nextRule;
            cmds.push(DisplayHelpers.buildMonitorEvalLua(nextRule));
        }

        if (cmds.length === 0)
            return false;

        _pendingPrevRules = prevRules;
        _pendingNewRules = newRules;
        _pendingMonitorUpdates = updates;
        confirmSummary = Tr.tr("Monitor arrangement updated");
        _runEval(cmds.join("; "), true, prevRules);
        return true;
    }

    function keepPendingChanges(): void {
        if (!confirmPending)
            return;
        confirmTimer.stop();
        confirmPending = false;
        confirmSecondsLeft = 0;
        confirmSummary = "";

        const nextManaged = _cloneObject(managedMonitors);
        for (const outName in _pendingMonitorUpdates)
            nextManaged[outName] = _pendingMonitorUpdates[outName];
        managedMonitors = nextManaged;

        _pendingPrevRules = [];
        _pendingNewRules = [];
        _pendingMonitorUpdates = ({});

        _persistManagedFiles();
        postActionRefresh.restart();
    }

    function revertPendingChanges(): void {
        if (!confirmPending && _pendingPrevRules.length === 0)
            return;
        confirmTimer.stop();
        confirmPending = false;
        confirmSecondsLeft = 0;
        confirmSummary = "";

        const cmds = [];
        for (let i = 0; i < _pendingPrevRules.length; i++)
            cmds.push(DisplayHelpers.buildMonitorEvalLua(_pendingPrevRules[i]));

        _pendingPrevRules = [];
        _pendingNewRules = [];
        _pendingMonitorUpdates = ({});

        if (cmds.length > 0)
            _runEval(cmds.join("; "), false, []);
        else
            postActionRefresh.restart();
    }

    function applyGlobalOption(hyprName: string, newValue: var): bool {
        if (isGlobalOverridden(hyprName)) {
            lastError = Tr.tr("%1 is managed in hypr-user.lua.").arg(hyprName);
            return false;
        }
        const entry = globalOptions[hyprName];
        if (!entry)
            return false;

        const nextGlobals = _cloneObject(managedGlobals);
        nextGlobals[hyprName] = newValue;
        managedGlobals = nextGlobals;

        // Optimistically update local live cache
        const nextOpts = _cloneObject(globalOptions);
        const updatedEntry = _cloneObject(entry);
        updatedEntry.value = newValue;
        nextOpts[hyprName] = updatedEntry;
        globalOptions = nextOpts;

        _persistManagedFiles();
        _runEval(DisplayHelpers.buildGlobalEvalLua(entry.section, entry.key, newValue), false, []);
        return true;
    }

    function resetMonitor(monitorName: string): bool {
        if (confirmPending)
            revertPendingChanges();

        const mon = _findMonitor(monitorName);
        if (!mon)
            return false;
        if (DisplayHelpers.getMonitorOverrideInfo(userOverrides, mon).overridden) {
            lastError = Tr.tr("Monitor %1 is overridden in hypr-user.lua.").arg(monitorName);
            return false;
        }

        const nextManaged = _cloneObject(managedMonitors);
        delete nextManaged[monitorName];
        managedMonitors = nextManaged;
        _persistManagedFiles();

        const defaultRule = {
            output: monitorName,
            disabled: false,
            mode: "preferred",
            position: "auto",
            scale: 1,
            transform: 0,
            bitdepth: 8,
            cm: "srgb"
        };
        _runEval(DisplayHelpers.buildMonitorEvalLua(defaultRule), false, []);
        return true;
    }

    function resetAll(): void {
        if (confirmPending) {
            confirmTimer.stop();
            confirmPending = false;
            confirmSecondsLeft = 0;
            confirmSummary = "";
            _pendingPrevRules = [];
            _pendingNewRules = [];
            _pendingMonitorUpdates = ({});
        }

        managedMonitors = ({});
        managedGlobals = ({});
        _persistManagedFiles();

        if (!reloadProc.running)
            reloadProc.running = true;
    }

    function openUserConfig(): void {
        CUtils.mkdirp(configDir);
        if (!CUtils.fileExists(userConfigPath))
            CUtils.writeFile(userConfigPath, "");
        Quickshell.execDetached(["xdg-open", userConfigPath]);
    }

    Timer {
        id: confirmTimer

        interval: 1000
        repeat: true
        onTriggered: {
            if (!root.confirmPending) {
                confirmTimer.stop();
                return;
            }
            root.confirmSecondsLeft = Math.max(0, root.confirmSecondsLeft - 1);
            if (root.confirmSecondsLeft <= 0)
                root.revertPendingChanges();
        }
    }

    Timer {
        id: refreshDebounce

        interval: 250
        repeat: false
        onTriggered: {
            if (root.loaded && !root.confirmPending)
                root.refresh();
        }
    }

    Timer {
        id: postActionRefresh

        interval: 250
        repeat: false
        onTriggered: {
            if (root.loaded)
                root.refresh();
        }
    }

    Connections {
        function onConfigReloaded(): void {
            root.scheduleRefresh();
        }

        target: Hypr
        enabled: root.loaded && root.activeListeners > 0
    }

    Connections {
        function onRawEvent(event: HyprlandEvent): void {
            const n = event.name;
            if (n === "monitoradded" || n === "monitorremoved" || n === "monitoraddedv2" || n === "monitorremovedv2")
                root.scheduleRefresh();
        }

        target: Hyprland
        enabled: root.loaded && root.activeListeners > 0
    }

    Process {
        id: monitorsProc

        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            id: monitorsOut
        }
        stderr: StdioCollector {
            id: monitorsErr
        }
        onExited: code => {
            Qt.callLater(() => {
                if (code === 0) {
                    const effectiveManaged = root._cloneObject(root.managedMonitors);
                    if (root.confirmPending) {
                        for (const k in root._pendingMonitorUpdates)
                            effectiveManaged[k] = root._pendingMonitorUpdates[k];
                    }
                    const list = DisplayHelpers.parseMonitorsJson(monitorsOut.text, effectiveManaged);
                    root.monitors = list;
                    const stillExists = list.some(m => m.name === root.selectedMonitorName);
                    if (!stillExists) {
                        const focused = list.find(m => m.focused && !m.disabled) ?? list.find(m => !m.disabled) ?? list[0];
                        root.selectedMonitorName = focused ? focused.name : "";
                    }
                } else if (monitorsErr.text.trim()) {
                    root.lastError = monitorsErr.text.trim();
                }
                if (!descriptionsProc.running)
                    root.loading = false;
            });
        }
    }

    Process {
        id: descriptionsProc

        command: ["hyprctl", "descriptions", "-j"]
        stdout: StdioCollector {
            id: descriptionsOut
        }
        onExited: code => {
            Qt.callLater(() => {
                if (code === 0)
                    root.globalOptions = DisplayHelpers.parseDescriptionsJson(descriptionsOut.text);
                if (!monitorsProc.running)
                    root.loading = false;
            });
        }
    }

    Process {
        id: evalProc

        stdout: StdioCollector {
            id: evalOut
        }
        stderr: StdioCollector {
            id: evalErr
        }
        onExited: code => {
            Qt.callLater(() => {
                root.applying = false;
                const outTxt = evalOut.text.trim();
                const errTxt = evalErr.text.trim();
                const hasEvalErr = code !== 0 || (outTxt !== "" && outTxt !== "ok" && outTxt.toLowerCase().indexOf("error") !== -1) || errTxt !== "";

                if (hasEvalErr) {
                    root.lastError = errTxt || outTxt || Tr.tr("Hyprland rejected the display change.");
                    root._evalShouldConfirm = false;
                    root._pendingPrevRules = [];
                    root._pendingNewRules = [];
                    root._pendingMonitorUpdates = ({});
                    postActionRefresh.restart();
                    return;
                }

                if (root._evalShouldConfirm) {
                    root._evalShouldConfirm = false;
                    root.confirmPending = true;
                    root.confirmSecondsLeft = 15;
                    confirmTimer.restart();
                }
                postActionRefresh.restart();
            });
        }
    }

    Process {
        id: reloadProc

        command: ["hyprctl", "reload"]
        onExited: () => {
            Qt.callLater(() => {
                postActionRefresh.restart();
            });
        }
    }
}
