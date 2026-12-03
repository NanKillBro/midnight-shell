pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root

    readonly property bool running: props.recording || props.replaying
    readonly property alias recording: props.recording
    readonly property alias replaying: props.replaying
    readonly property alias paused: props.paused
    readonly property alias elapsed: props.elapsed
    readonly property alias replayDuration: props.replayDuration
    readonly property alias replayElapsed: props.replayElapsed
    property bool replaySaved: false
    property int refCount: 0
    property bool needsStart
    property list<string> startArgs
    property bool needsStop
    property bool needsPause
    property bool needsSaveReplay

    function start(extraArgs = []): void {
        needsStart = true;
        startArgs = extraArgs;
        checkProc.running = true;
    }

    function stop(): void {
        needsStop = true;
        checkProc.running = true;
    }

    function togglePause(): void {
        needsPause = true;
        checkProc.running = true;
    }

    function saveReplay(): void {
        needsSaveReplay = true;
        checkProc.running = true;
    }

    function syncReplayState(hasReplay: bool, replayPid: int, replayDuration: int, replayRestartOnSave: bool, replayEtimes: int): void {
        if (!hasReplay) {
            props.replaying = false;
            props.replayPid = 0;
            props.replayDuration = 0;
            props.replayElapsed = 0;
            props.replayRestartOnSave = false;
            root.replaySaved = false;
            return;
        }

        const isNewProcess = !props.replaying || replayPid !== props.replayPid;
        props.replaying = true;
        props.replayPid = replayPid;
        props.replayDuration = replayDuration;
        props.replayRestartOnSave = replayRestartOnSave;
        if (isNewProcess) {
            props.replayElapsed = Math.min(replayEtimes, replayDuration);
        } else if (props.replayElapsed > replayDuration) {
            props.replayElapsed = replayDuration;
        }
    }

    function handleProbeOutput(output: string): void {
        let hasRecord = false;
        let recordPid = 0;
        let caelestiaManaged = false;
        let recordEtimes = 0;

        let hasReplay = false;
        let replayPid = 0;
        let replayDuration = 0;
        let replayRestartOnSave = false;
        let replayEtimes = 0;

        const lines = output.trim().split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line)
                continue;
            const parts = line.split(" ");
            if (parts[0] === "replay" && parts.length >= 5) {
                hasReplay = true;
                replayPid = parseInt(parts[1], 10) || 0;
                replayDuration = parseInt(parts[2], 10) || 0;
                replayRestartOnSave = parts[3] === "1";
                replayEtimes = parseInt(parts[4], 10) || 0;
            } else if (parts[0] === "record" && parts.length >= 4) {
                hasRecord = true;
                recordPid = parseInt(parts[1], 10) || 0;
                caelestiaManaged = parts[2] === "1";
                recordEtimes = parseInt(parts[3], 10) || 0;
            }
        }

        // All CLI invocations are detached: an attached child inherits the
        // shell's stdin pipe (which made slurp hang invisibly forever) and
        // `caelestia record` blocks on its toasts / region selection, which
        // would serialize every later command behind it.
        if (hasReplay && root.needsSaveReplay && replayPid > 0) {
            Quickshell.execDetached(["kill", "-USR1", String(replayPid)]);
            syncReplayState(true, replayPid, replayDuration, replayRestartOnSave, replayEtimes);
            if (replayRestartOnSave)
                props.replayElapsed = 0;
            root.replaySaved = true;
            replaySavedTimer.restart();
        } else if (hasRecord && root.needsStop) {
            if (caelestiaManaged)
                Quickshell.execDetached(["caelestia", "record"]);
            else if (recordPid > 0)
                Quickshell.execDetached(["kill", "-INT", String(recordPid)]);
            props.recording = false;
            props.paused = false;
            props.recordPid = 0;
            props.caelestiaManaged = false;
            Audio.playVideoStop();
            syncReplayState(hasReplay, replayPid, replayDuration, replayRestartOnSave, replayEtimes);
        } else if (!hasRecord && hasReplay && root.needsStop && replayPid > 0) {
            Quickshell.execDetached(["kill", "-INT", String(replayPid)]);
            syncReplayState(false, 0, 0, false, 0);
            Audio.playVideoStop();
        } else if (hasRecord && root.needsPause) {
            if (recordPid > 0)
                Quickshell.execDetached(["kill", "-USR2", String(recordPid)]);
            else
                Quickshell.execDetached(["caelestia", "record", "-p"]);
            props.paused = !props.paused;
            syncReplayState(hasReplay, replayPid, replayDuration, replayRestartOnSave, replayEtimes);
        } else if (!hasRecord && !hasReplay && root.needsStart) {
            Quickshell.execDetached(["caelestia", "record", ...root.startArgs]);
            props.recording = true;
            props.paused = false;
            props.elapsed = 0;
            props.recordPid = 0;
            props.caelestiaManaged = true;
            Audio.playVideoRecord();
        } else {
            // The recording was started/stopped outside the shell (e.g. via
            // keybind or gpu-screen-recorder-ui), or a region selection is pending/cancelled
            if (hasRecord !== props.recording || (hasRecord && recordPid !== props.recordPid)) {
                props.recording = hasRecord;
                props.paused = false;
                props.recordPid = recordPid;
                props.caelestiaManaged = caelestiaManaged;
                props.elapsed = hasRecord ? recordEtimes : 0;
            } else if (hasRecord) {
                props.recordPid = recordPid;
                props.caelestiaManaged = caelestiaManaged;
            }

            syncReplayState(hasReplay, replayPid, replayDuration, replayRestartOnSave, replayEtimes);
        }

        root.needsStart = false;
        root.needsStop = false;
        root.needsPause = false;
        root.needsSaveReplay = false;
    }

    PersistentProperties {
        id: props

        property bool recording: false
        property bool replaying: false
        property bool paused: false
        property real elapsed: 0 // Might get too large for int
        property int replayDuration: 0
        property int replayElapsed: 0
        property int replayPid: 0
        property bool replayRestartOnSave: false
        property int recordPid: 0
        property bool caelestiaManaged: false

        reloadableId: "recorder"
    }

    Process {
        id: checkProc

        running: true
        command: [
            "sh",
            "-c",
            "pids=$(pidof gpu-screen-recorder 2>/dev/null) || exit 0\n" +
            "for pid in $pids; do\n" +
            "    [ -r \"/proc/$pid/cmdline\" ] || continue\n" +
            "    etimes=$(ps -o etimes= -p \"$pid\" 2>/dev/null | tr -d ' ')\n" +
            "    [ -n \"$etimes\" ] || etimes=0\n" +
            "    tr '\\0' '\\n' < \"/proc/$pid/cmdline\" 2>/dev/null | awk -v pid=\"$pid\" -v etimes=\"$etimes\" '\n" +
            "        NR == 1 { next }\n" +
            "        expect == \"r\" { if ($0 ~ /^[0-9]+$/) replay = $0 + 0; expect = \"\"; next }\n" +
            "        expect == \"restart\" { restart = ($0 == \"yes\" ? 1 : 0); expect = \"\"; next }\n" +
            "        expect == \"o\" { out = $0; expect = \"\"; next }\n" +
            "        $0 == \"-r\" { expect = \"r\"; next }\n" +
            "        $0 == \"-restart-replay-on-save\" { expect = \"restart\"; next }\n" +
            "        $0 == \"-o\" { expect = \"o\"; next }\n" +
            "        END {\n" +
            "            if (NR == 0) exit\n" +
            "            if (replay > 0)\n" +
            "                printf \"replay %s %d %d %s\\n\", pid, replay, restart + 0, etimes\n" +
            "            else\n" +
            "                printf \"record %s %d %s\\n\", pid, (out ~ /\\/record\\/recording\\.mp4$/ ? 1 : 0), etimes\n" +
            "        }\n" +
            "    '\n" +
            "done"
        ]
        stdout: StdioCollector {
            onStreamFinished: root.handleProbeOutput(text)
        }
    }

    Timer {
        id: replaySavedTimer

        interval: 2000
        onTriggered: root.replaySaved = false
    }

    // Only poll while something is showing the state, i.e. the utilities drawer is open
    Timer {
        interval: 1000
        running: root.refCount > 0
        repeat: true
        triggeredOnStart: true

        onTriggered: checkProc.running = true
    }

    Connections {
        function onSecondsChanged(): void {
            if (props.recording && !props.paused)
                props.elapsed++;
            if (props.replaying && props.replayElapsed < props.replayDuration)
                props.replayElapsed++;
        }

        enabled: (props.recording && !props.paused) || (props.replaying && props.replayElapsed < props.replayDuration)
        target: Time // qmllint disable incompatible-type
    }
}
