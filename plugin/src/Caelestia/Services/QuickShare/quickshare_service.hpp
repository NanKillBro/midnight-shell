#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QTcpServer>
#include <qqmlintegration.h>
#include "QuickShareDiscovery.hpp"
#include "QuickShareConnection.hpp"
#include "QuickShareBle.hpp"

namespace caelestia::shell::services {

class QuickShareService : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    
    Q_PROPERTY(bool isEnabled READ isEnabled WRITE setEnabled NOTIFY isEnabledChanged)
    Q_PROPERTY(bool isVisible READ isVisible WRITE setVisible NOTIFY isVisibleChanged)
    Q_PROPERTY(int preferredPort READ preferredPort WRITE setPreferredPort NOTIFY preferredPortChanged)
    Q_PROPERTY(int serverPort READ serverPort NOTIFY serverPortChanged)
    Q_PROPERTY(QVariantList nearbyDevices READ nearbyDevices NOTIFY nearbyDevicesChanged)
    Q_PROPERTY(QVariantList transferHistory READ transferHistory NOTIFY transferHistoryChanged)

public:
    explicit QuickShareService(QObject* parent = nullptr);
    ~QuickShareService() override;

    bool isEnabled() const;
    void setEnabled(bool enabled);

    bool isVisible() const;
    void setVisible(bool visible);

    int preferredPort() const;
    void setPreferredPort(int port);

    int serverPort() const;

    QVariantList nearbyDevices() const;
    QVariantList transferHistory() const;

    Q_INVOKABLE void sendFile(const QString& deviceId, const QString& filePath);
    Q_INVOKABLE void acceptIncomingTransfer();
    Q_INVOKABLE void rejectIncomingTransfer();
    Q_INVOKABLE void clearHistory();
    Q_INVOKABLE void removeHistoryEntry(int index);

    Q_INVOKABLE void startBleWakeupBroadcast();
    Q_INVOKABLE void stopBleWakeupBroadcast();

signals:
    void isEnabledChanged();
    void isVisibleChanged();
    void preferredPortChanged();
    void serverPortChanged();
    void nearbyDevicesChanged();
    void transferHistoryChanged();
    
    void errorOccurred(const QString& message);

    // UI notifications
    void incomingTransferRequested(const QString& deviceName, const QString& fileName, qint64 fileSize);
    void incomingTransferPinReady(const QString& pinCode);
    void transferProgress(const QString& deviceId, qint64 bytesSent, qint64 bytesTotal);
    void transferFinished(const QString& deviceId, bool success);

private slots:
    void onDeviceFound(const QuickShareDevice& device);
    void onDeviceLost(const QString& deviceId);
    void onNewConnection();
    void loadHistory();
    void saveHistory();

private:
    bool startServer();

    bool m_isEnabled = false;
    bool m_isVisible = false;
    int m_preferredPort = 42580;

    QuickShareDiscovery* m_discovery;
    QuickShareBleAdvertiser* m_bleAdvertiser;
    QuickShareBleScanner* m_bleScanner;
    QTcpServer* m_server;
    
    QList<QuickShareDevice> m_devices;
    QVariantList m_transferHistory;
    
    // Active connections
    QMap<QString, QuickShareConnection*> m_activeConnections;
    QuickShareConnection* m_pendingIncomingConnection = nullptr;
};

} // namespace caelestia::shell::services
