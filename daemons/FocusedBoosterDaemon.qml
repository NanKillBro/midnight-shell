import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.Services
import qs.services

Scope {
    id: root

    Binding {
        target: FocusedBooster
        property: "running"
        value: GlobalConfig.utilities.vramBooster.enabled
    }

    Binding {
        target: FocusedBooster
        property: "percentage"
        value: GlobalConfig.utilities.vramBooster.percentage
    }

    Binding {
        target: FocusedBooster
        property: "focusedPid"
        value: Hypr.activeToplevel?.lastIpcObject?.pid ?? 0
    }

    IpcHandler {
        target: "vramBooster"

        function isRunning(): bool {
            return FocusedBooster.running;
        }

        function isAvailable(): bool {
            return FocusedBooster.available;
        }

        function devices(): string {
            return FocusedBooster.devices.join(", ");
        }

        function activeCgroup(): string {
            return FocusedBooster.activeCgroup;
        }

        function lastError(): string {
            return FocusedBooster.lastError;
        }
    }
}
