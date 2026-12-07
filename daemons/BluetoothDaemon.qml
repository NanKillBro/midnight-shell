pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.utils

Scope {
    id: root

    property var deviceList: Bluetooth.devices.values
    property int settleMs: 400
    property var toastFn: (title, message, icon) => Toaster.toast(title, message, icon)
    property var _trackedDevices: ({})

    function deviceKey(device: var): string {
        if (!device)
            return "";
        return device.dbusPath || device.address || "";
    }

    function deviceName(device: var): string {
        if (!device)
            return Tr.tr("Bluetooth device");
        return device.name || device.deviceName || device.address || Tr.tr("Bluetooth device");
    }

    function deviceIcon(device: var): string {
        return Icons.getBluetoothIcon(device?.icon ?? "");
    }

    function disconnectIcon(icon: string): string {
        return icon === "bluetooth" ? "bluetooth_disabled" : icon;
    }

    function isActiveConnected(device: var): bool {
        return Boolean(device) && Boolean(device.connected) && !device.pairing;
    }

    function hasTrackedDevice(device: var): bool {
        const key = deviceKey(device);
        return key.length > 0 && Boolean(_trackedDevices[key]);
    }

    function seedDevice(device: var): void {
        const key = deviceKey(device);
        if (!key || _trackedDevices[key])
            return;

        const connected = isActiveConnected(device);
        _trackedDevices[key] = {
            connected: connected,
            announced: connected,
            name: deviceName(device),
            icon: deviceIcon(device)
        };
    }

    function syncExistingDevice(device: var, timer: Timer): void {
        const key = deviceKey(device);
        if (!key || !_trackedDevices[key])
            return;

        const entry = _trackedDevices[key];
        const nowConnected = isActiveConnected(device);
        if (nowConnected !== entry.connected) {
            handleConnectionChange(device, timer);
        } else if (nowConnected && !entry.announced && !timer.running) {
            if (settleMs > 0)
                timer.restart();
            else
                emitConnected(device);
        }
    }

    function updateMetadata(device: var): void {
        const key = deviceKey(device);
        if (!key || !_trackedDevices[key])
            return;

        const entry = _trackedDevices[key];
        const name = device.name || device.deviceName || "";
        if (name)
            entry.name = name;
        const icon = deviceIcon(device);
        if (icon && (icon !== "bluetooth" || !entry.icon))
            entry.icon = icon;
    }

    function emitConnected(device: var): void {
        const key = deviceKey(device);
        if (!key)
            return;

        const entry = _trackedDevices[key];
        if (!entry || entry.announced || !isActiveConnected(device))
            return;

        updateMetadata(device);
        entry.announced = true;

        if (!GlobalConfig.utilities.toasts.bluetoothDeviceChanged)
            return;

        const name = entry.name || deviceName(device);
        const icon = entry.icon || deviceIcon(device);
        let message = name;
        if (device.batteryAvailable && isFinite(device.battery))
            // TRANSLATORS: %1 = device name, %2 = battery level already formatted as a percentage
            message = Tr.trCtx("%1 • %2", "bluetooth device toast with battery").arg(name).arg(Strings.percentOne(device.battery));

        toastFn(Tr.tr("Bluetooth connected"), message, icon);
    }

    function handleConnectionChange(device: var, timer: Timer): void {
        const key = deviceKey(device);
        if (!key)
            return;

        if (!_trackedDevices[key]) {
            seedDevice(device);
            return;
        }

        const entry = _trackedDevices[key];
        const nowConnected = isActiveConnected(device);
        if (nowConnected === entry.connected)
            return;

        entry.connected = nowConnected;

        if (nowConnected) {
            updateMetadata(device);
            if (!entry.announced) {
                if (settleMs > 0)
                    timer.restart();
                else
                    emitConnected(device);
            }
        } else {
            timer.stop();
            if (entry.announced) {
                entry.announced = false;
                if (GlobalConfig.utilities.toasts.bluetoothDeviceChanged) {
                    const name = entry.name || deviceName(device);
                    const icon = disconnectIcon(entry.icon || deviceIcon(device));
                    toastFn(Tr.tr("Bluetooth disconnected"), name, icon);
                }
            }
        }
    }

    Variants {
        model: root.deviceList

        Scope {
            id: watcher

            required property var modelData
            readonly property bool activeConnected: Boolean(modelData) && Boolean(modelData.connected) && !modelData.pairing
            property bool ready: false

            Component.onCompleted: {
                if (root.hasTrackedDevice(modelData))
                    root.syncExistingDevice(modelData, connectTimer);
                else
                    root.seedDevice(modelData);
                ready = true;
            }

            onActiveConnectedChanged: {
                if (!ready)
                    return;
                root.handleConnectionChange(modelData, connectTimer);
            }

            Timer {
                id: connectTimer

                interval: root.settleMs
                repeat: false
                onTriggered: root.emitConnected(watcher.modelData)
            }

            Connections {
                function onNameChanged(): void {
                    root.updateMetadata(watcher.modelData);
                }

                function onDeviceNameChanged(): void {
                    root.updateMetadata(watcher.modelData);
                }

                function onIconChanged(): void {
                    root.updateMetadata(watcher.modelData);
                }

                target: watcher.modelData ?? null
                ignoreUnknownSignals: true
            }
        }
    }
}
