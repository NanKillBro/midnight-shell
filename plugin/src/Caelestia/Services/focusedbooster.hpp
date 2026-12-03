#pragma once

#include <qobject.h>
#include <qqmlintegration.h>
#include <qstring.h>
#include <qstringlist.h>
#include <qtypes.h>

#include <memory>

namespace caelestia::shell::services {

class FocusedBooster : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool running READ running WRITE setRunning NOTIFY runningChanged)
    Q_PROPERTY(int percentage READ percentage WRITE setPercentage NOTIFY percentageChanged)
    Q_PROPERTY(qint64 focusedPid READ focusedPid WRITE setFocusedPid NOTIFY focusedPidChanged)
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    Q_PROPERTY(QStringList devices READ devices NOTIFY devicesChanged)
    Q_PROPERTY(QString activeCgroup READ activeCgroup NOTIFY activeCgroupChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    explicit FocusedBooster(QObject* parent = nullptr);
    ~FocusedBooster() override;

    [[nodiscard]] bool running() const;
    void setRunning(bool running);
    [[nodiscard]] int percentage() const;
    void setPercentage(int percentage);
    [[nodiscard]] qint64 focusedPid() const;
    void setFocusedPid(qint64 pid);
    [[nodiscard]] bool available() const;
    [[nodiscard]] QStringList devices() const;
    [[nodiscard]] QString activeCgroup() const;
    [[nodiscard]] QString lastError() const;

signals:
    void runningChanged();
    void percentageChanged();
    void focusedPidChanged();
    void availableChanged();
    void devicesChanged();
    void activeCgroupChanged();
    void lastErrorChanged();

private:
    class Private;

    std::unique_ptr<Private> d;
};

} // namespace caelestia::shell::services
