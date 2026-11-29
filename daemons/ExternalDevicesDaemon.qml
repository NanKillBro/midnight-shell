import QtQuick
import Quickshell
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services

Scope {
    Binding {
        target: ExternalDevices
        property: "running"
        value: true
    }

    Connections {
        function onDeviceAdded(device: var): void {
            if (!GlobalConfig.utilities.toasts.externalDeviceChanged)
                return;
            Toaster.toast(Tr.tr("Device connected"), device.name || Tr.tr("External device"), device.icon || "usb");
        }

        function onDeviceRemoved(device: var): void {
            if (!GlobalConfig.utilities.toasts.externalDeviceChanged)
                return;
            Toaster.toast(Tr.tr("Device disconnected"), device.name || Tr.tr("External device"), device.icon || "usb");
        }

        target: ExternalDevices
    }
}
