#pragma once

#include <qobject.h>
#include <qqmlintegration.h>
#include <qstring.h>
#include <qvariantlist.h>
#include <qvariantmap.h>

#include <memory>

namespace caelestia::shell::services {

class ExternalDevices : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool running READ running WRITE setRunning NOTIFY runningChanged)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY devicesChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    explicit ExternalDevices(QObject* parent = nullptr);
    ~ExternalDevices() override;

    [[nodiscard]] bool running() const;
    void setRunning(bool running);
    [[nodiscard]] QVariantList devices() const;
    [[nodiscard]] QString lastError() const;

signals:
    void runningChanged();
    void devicesChanged();
    void lastErrorChanged();
    void deviceAdded(const QVariantMap& device);
    void deviceRemoved(const QVariantMap& device);

private:
    class Private;
    std::unique_ptr<Private> d;
};

}
