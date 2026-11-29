#include "externaldevices.hpp"

#include <qhash.h>
#include <qloggingcategory.h>
#include <qset.h>
#include <qsocketnotifier.h>
#include <qstorageinfo.h>
#include <qtimer.h>

#include <libudev.h>

#include <algorithm>
#include <initializer_list>
#include <memory>

namespace {

Q_LOGGING_CATEGORY(lcExternalDevices, "caelestia.services.externaldevices", QtInfoMsg)

using Qt::StringLiterals::operator""_s;

QString udevProperty(udev_device* device, const char* name) {
    const char* value = udev_device_get_property_value(device, name);
    return value ? QString::fromUtf8(value) : QString();
}

QString sysattr(udev_device* device, const char* name) {
    const char* value = udev_device_get_sysattr_value(device, name);
    return value ? QString::fromUtf8(value) : QString();
}

QString subsystem(udev_device* device) {
    const char* value = udev_device_get_subsystem(device);
    return value ? QString::fromUtf8(value) : QString();
}

QString devtype(udev_device* device) {
    const char* value = udev_device_get_devtype(device);
    return value ? QString::fromUtf8(value) : QString();
}

QString syspath(udev_device* device) {
    const char* value = udev_device_get_syspath(device);
    return value ? QString::fromUtf8(value) : QString();
}

QString firstValue(
    udev_device* device, std::initializer_list<const char*> properties, std::initializer_list<const char*> attrs = {}) {
    for (const char* name : properties) {
        const QString value = udevProperty(device, name);
        if (!value.isEmpty())
            return value;
    }

    for (const char* name : attrs) {
        const QString value = sysattr(device, name);
        if (!value.isEmpty())
            return value;
    }

    return {};
}

bool hasPrefixPath(const QString& path, const QString& parent) {
    return path.startsWith(parent + u"/"_s);
}

QString usbParentPath(udev_device* device) {
    if (subsystem(device) == u"usb"_s && devtype(device) == u"usb_device"_s)
        return syspath(device);

    udev_device* parent = udev_device_get_parent_with_subsystem_devtype(device, "usb", "usb_device");
    return parent ? syspath(parent) : QString();
}

bool isUsbRootHub(udev_device* device) {
    return sysattr(device, "devpath") == u"0"_s || udevProperty(device, "ID_VENDOR_ID") == u"1d6b"_s;
}

bool isPhysicalRoot(udev_device* device) {
    const QString bus = subsystem(device);
    const QString type = devtype(device);

    if (bus == u"usb"_s && type == u"usb_device"_s)
        return !isUsbRootHub(device) && sysattr(device, "removable") != u"fixed"_s;
    if (bus == u"thunderbolt"_s && (type.isEmpty() || type == u"device"_s))
        return true;
    if (bus == u"firewire"_s && (type.isEmpty() || type == u"device"_s))
        return true;
    if (bus == u"block"_s && type == u"disk"_s && sysattr(device, "removable") == u"1"_s &&
        usbParentPath(device).isEmpty())
        return true;

    return false;
}

QString iconForType(const QString& type) {
    if (type == u"storage"_s)
        return u"storage"_s;
    if (type == u"audio"_s)
        return u"headphones"_s;
    if (type == u"camera"_s)
        return u"videocam"_s;
    if (type == u"printer"_s)
        return u"print"_s;
    if (type == u"network"_s)
        return u"router"_s;
    if (type == u"keyboard"_s)
        return u"keyboard"_s;
    if (type == u"mouse"_s)
        return u"mouse"_s;
    if (type == u"gamepad"_s)
        return u"gamepad"_s;
    if (type == u"tablet"_s)
        return u"tablet"_s;
    if (type == u"thunderbolt"_s || type == u"firewire"_s)
        return u"device_hub"_s;
    return u"usb"_s;
}

}

namespace caelestia::shell::services {

using Qt::StringLiterals::operator""_s;

class ExternalDevices::Private {
public:
    explicit Private(ExternalDevices* owner)
        : q(owner) {
        notificationTimer.setSingleShot(true);
        QObject::connect(&notificationTimer, &QTimer::timeout, q, [this] {
            notifyAddedDevices();
        });
        volumeTimer.setInterval(3000);
        QObject::connect(&volumeTimer, &QTimer::timeout, q, [this] {
            refreshStorageVolumes();
        });
    }

    ExternalDevices* q = nullptr;
    udev* context = nullptr;
    udev_monitor* monitor = nullptr;
    QSocketNotifier* monitorNotifier = nullptr;
    QTimer notificationTimer;
    QTimer volumeTimer;
    QHash<QString, QVariantMap> devices;
    QHash<QString, QVariantMap> pendingAdded;
    QHash<QString, QVariantMap> notificationDevices;
    QString lastError;
    bool running = false;

    void start() {
        if (running)
            return;

        context = udev_new();
        if (!context) {
            setLastError(u"Failed to create udev context"_s);
            qCWarning(lcExternalDevices) << "Failed to create udev context";
            return;
        }

        monitor = udev_monitor_new_from_netlink(context, "udev");
        if (!monitor) {
            setLastError(u"Failed to create udev monitor"_s);
            qCWarning(lcExternalDevices) << "Failed to create udev monitor";
            stop();
            return;
        }

        if (udev_monitor_enable_receiving(monitor) < 0) {
            setLastError(u"Failed to start udev monitor"_s);
            qCWarning(lcExternalDevices) << "Failed to start udev monitor";
            stop();
            return;
        }

        const int fd = udev_monitor_get_fd(monitor);
        if (fd < 0) {
            setLastError(u"Failed to get udev monitor fd"_s);
            qCWarning(lcExternalDevices) << "Failed to get udev monitor fd";
            stop();
            return;
        }

        monitorNotifier = new QSocketNotifier(fd, QSocketNotifier::Read, q);
        QObject::connect(monitorNotifier, &QSocketNotifier::activated, q, [this] {
            handleMonitor();
        });

        if (!lastError.isEmpty()) {
            lastError.clear();
            emit q->lastErrorChanged();
        }

        running = true;
        emit q->runningChanged();
        volumeTimer.start();
        refreshDevices();
        qCInfo(lcExternalDevices) << "Watching for external devices";
    }

    void stop() {
        const bool wasRunning = running;
        running = false;
        notificationTimer.stop();
        volumeTimer.stop();
        pendingAdded.clear();
        notificationDevices.clear();

        if (monitorNotifier) {
            monitorNotifier->setEnabled(false);
            delete monitorNotifier;
            monitorNotifier = nullptr;
        }

        if (monitor) {
            udev_monitor_unref(monitor);
            monitor = nullptr;
        }

        if (context) {
            udev_unref(context);
            context = nullptr;
        }

        if (!devices.isEmpty()) {
            devices.clear();
            emit q->devicesChanged();
        }

        if (wasRunning)
            emit q->runningChanged();
    }

    void refreshDevices() {
        udev_enumerate* enumerate = udev_enumerate_new(context);
        if (!enumerate) {
            setLastError(u"Failed to create udev enumerator"_s);
            qCWarning(lcExternalDevices) << "Failed to create udev enumerator";
            return;
        }

        udev_enumerate_scan_devices(enumerate);
        udev_list_entry* entry = nullptr;
        udev_list_entry_foreach(entry, udev_enumerate_get_list_entry(enumerate)) {
            const char* path = udev_list_entry_get_name(entry);
            udev_device* device = udev_device_new_from_syspath(context, path);
            if (!device)
                continue;

            if (isPhysicalRoot(device))
                upsertDevice(device, false);

            udev_device_unref(device);
        }

        udev_enumerate_unref(enumerate);
    }

    void refreshStorageVolumes() {
        bool changed = false;
        for (auto it = devices.begin(); it != devices.end(); ++it) {
            QVariantMap data = it.value();
            if (data.value(u"type"_s).toString() != u"storage"_s)
                continue;

            const QVariantList volumes = storageVolumes(data.value(u"deviceNodes"_s).toStringList());
            if (data.value(u"storageVolumes"_s).toList() != volumes) {
                data.insert(u"storageVolumes"_s, volumes);
                it.value() = data;
                changed = true;
            }
        }

        if (changed)
            emit q->devicesChanged();
    }

    void upsertDevice(udev_device* device, bool notifyAdded) {
        const QString id = syspath(device);
        if (id.isEmpty())
            return;

        const QVariantMap previous = devices.value(id);
        QVariantMap data = buildDevice(device, previous);
        const auto it = devices.constFind(id);
        if (it != devices.constEnd()) {
            if (it.value() != data) {
                devices.insert(id, data);
                emit q->devicesChanged();
            }
            if (pendingAdded.contains(id))
                pendingAdded.insert(id, data);
            return;
        }

        devices.insert(id, data);
        emit q->devicesChanged();
        if (notifyAdded) {
            pendingAdded.insert(id, data);
            notificationTimer.start(250);
        } else {
            notificationDevices.insert(id, data);
        }
    }

    void notifyAddedDevices() {
        QHash<QString, QVariantMap> added;
        added.swap(pendingAdded);
        for (auto it = added.constBegin(); it != added.constEnd(); ++it) {
            if (devices.contains(it.key())) {
                const QVariantMap data = devices.value(it.key());
                notificationDevices.insert(it.key(), data);
                emit q->deviceAdded(data);
            }
        }
    }

    void removeDevice(const QString& id, bool notifyRemoved) {
        auto it = devices.find(id);
        if (it == devices.end())
            return;

        const QVariantMap data = notificationDevices.contains(id) ? notificationDevices.take(id) : it.value();
        const bool wasPending = pendingAdded.remove(id) > 0;
        if (pendingAdded.isEmpty())
            notificationTimer.stop();
        devices.erase(it);
        emit q->devicesChanged();
        if (notifyRemoved && !wasPending)
            emit q->deviceRemoved(data);
    }

    void handleMonitor() {
        udev_device* device = nullptr;
        while ((device = udev_monitor_receive_device(monitor))) {
            handleDeviceEvent(device);
            udev_device_unref(device);
        }
    }

    QString physicalParentPath(udev_device* device) const {
        for (udev_device* parent = udev_device_get_parent(device); parent; parent = udev_device_get_parent(parent)) {
            if (isPhysicalRoot(parent))
                return syspath(parent);
        }
        return {};
    }

    void handleDeviceEvent(udev_device* device) {
        const char* action = udev_device_get_action(device);
        const QString actionName = action ? QString::fromUtf8(action) : QString();
        const QString id = syspath(device);

        if (isPhysicalRoot(device)) {
            if (actionName == u"remove"_s)
                removeDevice(id, true);
            else
                upsertDevice(device, actionName == u"add"_s);
            return;
        }

        const QString parentId = physicalParentPath(device);
        if (parentId.isEmpty())
            return;

        refreshPhysicalDevice(parentId);
    }

    void refreshPhysicalDevice(const QString& id) {
        udev_device* device = udev_device_new_from_syspath(context, id.toUtf8().constData());
        if (device) {
            upsertDevice(device, false);
            udev_device_unref(device);
        }
    }

    QVariantMap buildDevice(udev_device* device, const QVariantMap& previous) {
        const QString id = syspath(device);
        const QString bus = subsystem(device);
        const QString vendor = firstValue(device, { "ID_VENDOR_FROM_DATABASE", "ID_VENDOR" }, { "manufacturer" });
        const QString model = firstValue(device, { "ID_MODEL_FROM_DATABASE", "ID_MODEL" }, { "product" });
        const QString vendorId = firstValue(device, { "ID_VENDOR_ID" }, { "idVendor" }).toUpper();
        const QString productId = firstValue(device, { "ID_MODEL_ID" }, { "idProduct" }).toUpper();
        const QString rawName = firstValue(device, { "ID_MODEL_FROM_DATABASE", "ID_MODEL" }, { "product" });
        QString type = classifyType(device);

        const QStringList nodes = storageNodes(id);
        if (type == u"unknown"_s && !nodes.isEmpty())
            type = u"storage"_s;
        if (type == u"unknown"_s || type == u"input"_s) {
            const QString previousType = previous.value(u"type"_s).toString();
            if (!previousType.isEmpty() && previousType != u"unknown"_s)
                type = previousType;
        }

        QVariantMap data;
        data.insert(u"id"_s, id);
        QString name = rawName;
        if (name.isEmpty())
            name = previous.value(u"name"_s).toString();
        if (name.isEmpty())
            name = u"External device"_s;

        data.insert(u"name"_s, name);
        data.insert(u"manufacturer"_s, vendor);
        data.insert(u"model"_s, model);
        data.insert(u"type"_s, type);
        data.insert(u"icon"_s, iconForType(type));
        QString busName = u"Removable storage"_s;
        if (bus == u"usb"_s)
            busName = u"USB"_s;
        else if (bus == u"thunderbolt"_s)
            busName = u"Thunderbolt"_s;
        else if (bus == u"firewire"_s)
            busName = u"FireWire"_s;

        data.insert(u"bus"_s, busName);
        data.insert(u"vendorId"_s, vendorId);
        data.insert(u"productId"_s, productId);
        data.insert(u"deviceNodes"_s, QVariant::fromValue(nodes));
        data.insert(u"storageVolumes"_s, storageVolumes(nodes));
        return data;
    }

    QString classifyType(udev_device* device) {
        const QString bus = subsystem(device);
        if (bus == u"thunderbolt"_s)
            return u"thunderbolt"_s;
        if (bus == u"firewire"_s)
            return u"firewire"_s;
        if (bus == u"block"_s)
            return u"storage"_s;

        const QString input = inputType(syspath(device));
        if (!input.isEmpty())
            return input;

        const QString interfaces = udevProperty(device, "ID_USB_INTERFACES");
        if (interfaces.contains(u":08"_s))
            return u"storage"_s;
        if (interfaces.contains(u":01"_s))
            return u"audio"_s;
        if (interfaces.contains(u":0e"_s) || interfaces.contains(u":06"_s))
            return u"camera"_s;
        if (interfaces.contains(u":07"_s))
            return u"printer"_s;
        if (interfaces.contains(u":02"_s) || interfaces.contains(u":0a"_s))
            return u"network"_s;
        if (interfaces.contains(u":03"_s))
            return u"input"_s;

        return u"unknown"_s;
    }

    QString inputType(const QString& rootPath) {
        udev_enumerate* enumerate = udev_enumerate_new(context);
        if (!enumerate)
            return {};

        udev_enumerate_add_match_subsystem(enumerate, "input");
        udev_enumerate_scan_devices(enumerate);

        QString result;
        udev_list_entry* entry = nullptr;
        udev_list_entry_foreach(entry, udev_enumerate_get_list_entry(enumerate)) {
            const char* path = udev_list_entry_get_name(entry);
            udev_device* child = udev_device_new_from_syspath(context, path);
            if (!child)
                continue;

            const QString childPath = syspath(child);
            const QString parentPath = usbParentPath(child);
            if (parentPath == rootPath || hasPrefixPath(childPath, rootPath)) {
                if (udevProperty(child, "ID_INPUT_JOYSTICK") == u"1"_s)
                    result = u"gamepad"_s;
                else if (udevProperty(child, "ID_INPUT_KEYBOARD") == u"1"_s && result.isEmpty())
                    result = u"keyboard"_s;
                else if (udevProperty(child, "ID_INPUT_MOUSE") == u"1"_s && result.isEmpty())
                    result = u"mouse"_s;
                else if (udevProperty(child, "ID_INPUT_TABLET") == u"1"_s && result.isEmpty())
                    result = u"tablet"_s;
            }

            udev_device_unref(child);
            if (!result.isEmpty() && result != u"keyboard"_s && result != u"mouse"_s)
                break;
        }

        udev_enumerate_unref(enumerate);
        return result;
    }

    QStringList storageNodes(const QString& rootPath) {
        udev_enumerate* enumerate = udev_enumerate_new(context);
        if (!enumerate)
            return {};

        udev_enumerate_add_match_subsystem(enumerate, "block");
        udev_enumerate_scan_devices(enumerate);

        QStringList result;
        udev_list_entry* entry = nullptr;
        udev_list_entry_foreach(entry, udev_enumerate_get_list_entry(enumerate)) {
            const char* path = udev_list_entry_get_name(entry);
            udev_device* block = udev_device_new_from_syspath(context, path);
            if (!block)
                continue;

            const QString blockPath = syspath(block);
            if (blockPath == rootPath || hasPrefixPath(blockPath, rootPath)) {
                const char* node = udev_device_get_devnode(block);
                if (node)
                    result.append(QString::fromUtf8(node));
            }

            udev_device_unref(block);
        }

        udev_enumerate_unref(enumerate);
        result.removeDuplicates();
        return result;
    }

    QVariantList storageVolumes(const QStringList& nodes) const {
        QSet<QString> nodeSet;
        for (const QString& node : nodes)
            nodeSet.insert(node);

        QVariantList result;
        for (const QStorageInfo& volume : QStorageInfo::mountedVolumes()) {
            if (!volume.isReady() || !volume.isValid() || !nodeSet.contains(QString::fromLocal8Bit(volume.device())))
                continue;

            result.append(QVariantMap{
                { u"device"_s, QString::fromLocal8Bit(volume.device()) },
                { u"mountPoint"_s, volume.rootPath() },
                { u"bytesTotal"_s, volume.bytesTotal() },
                { u"bytesAvailable"_s, volume.bytesAvailable() },
            });
        }
        return result;
    }

    void setLastError(const QString& error) {
        if (lastError == error)
            return;
        lastError = error;
        emit q->lastErrorChanged();
    }
};

ExternalDevices::ExternalDevices(QObject* parent)
    : QObject(parent)
    , d(std::make_unique<Private>(this)) {}

ExternalDevices::~ExternalDevices() {
    blockSignals(true);
    d->stop();
}

bool ExternalDevices::running() const {
    return d->running;
}

void ExternalDevices::setRunning(bool running) {
    if (running == d->running)
        return;
    if (running)
        d->start();
    else
        d->stop();
}

QVariantList ExternalDevices::devices() const {
    QVariantList result;
    result.reserve(d->devices.size());
    for (auto it = d->devices.constBegin(); it != d->devices.constEnd(); ++it)
        result.append(it.value());

    std::sort(result.begin(), result.end(), [](const QVariant& left, const QVariant& right) {
        const QString leftName = left.toMap().value(u"name"_s).toString();
        const QString rightName = right.toMap().value(u"name"_s).toString();
        return leftName.compare(rightName, Qt::CaseInsensitive) < 0;
    });
    return result;
}

QString ExternalDevices::lastError() const {
    return d->lastError;
}

}
