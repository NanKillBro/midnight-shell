#include "focusedbooster.hpp"

#include <qbytearray.h>
#include <qcoreapplication.h>
#include <qfile.h>
#include <qloggingcategory.h>
#include <qtimer.h>

#include <fcntl.h>
#include <unistd.h>

#include <algorithm>
#include <cerrno>
#include <cstring>
#include <vector>

namespace {

Q_LOGGING_CATEGORY(lcFocusedBooster, "caelestia.services.focusedbooster", QtInfoMsg)

constexpr int k_percentageMin = 0;
constexpr int k_percentageMax = 100;
constexpr int k_retryLimit = 5;
constexpr int k_retryIntervalMs = 500;
constexpr int k_clearDebounceMs = 100;

bool isRetryableError(int err) {
    return err == ENOENT || err == EACCES || err == EPERM;
}

int writeDmemPayloads(const QString& dmemLowPath, const std::vector<QByteArray>& payloads) {
    const QByteArray encodedPath = QFile::encodeName(dmemLowPath);

    for (const auto& payload : payloads) {
        const int fd = ::open(encodedPath.constData(), O_WRONLY | O_TRUNC | O_CLOEXEC);
        if (fd < 0) {
            return errno;
        }

        const char* data = payload.constData();
        qsizetype remaining = payload.size();
        int writeErr = 0;

        while (remaining > 0) {
            const ssize_t written = ::write(fd, data, static_cast<size_t>(remaining));
            if (written < 0) {
                if (errno == EINTR) {
                    continue;
                }
                writeErr = errno;
                break;
            }
            if (written == 0) {
                writeErr = EIO;
                break;
            }
            data += written;
            remaining -= written;
        }

        ::close(fd);
        if (writeErr != 0) {
            return writeErr;
        }
    }

    return 0;
}

} // namespace

namespace caelestia::shell::services {

using Qt::StringLiterals::operator""_s;

class FocusedBooster::Private {
public:
    struct DmemRegion {
        QString name;
        quint64 capacity = 0;
    };

    explicit Private(FocusedBooster* owner)
        : q(owner)
        , cgroupRoot(qEnvironmentVariable("CAELESTIA_CGROUP_ROOT", u"/sys/fs/cgroup"_s))
        , procRoot(qEnvironmentVariable("CAELESTIA_PROC_ROOT", u"/proc"_s)) {
        while (cgroupRoot.size() > 1 && cgroupRoot.endsWith(u'/')) {
            cgroupRoot.chop(1);
        }
        while (procRoot.size() > 1 && procRoot.endsWith(u'/')) {
            procRoot.chop(1);
        }
    }

    FocusedBooster* q = nullptr;
    QString cgroupRoot;
    QString procRoot;
    QTimer* retryTimer = nullptr;
    QTimer* clearDebounceTimer = nullptr;

    std::vector<DmemRegion> regions;
    std::vector<QByteArray> boostPayloads;
    std::vector<QByteArray> revertPayloads;
    QStringList deviceNames;

    // Ordered top-down (intermediate slices under app.slice first, leaf cgroup last).
    QStringList boostedPaths;
    QStringList pendingPaths;
    QString targetLeaf;
    QString activeCgroup;
    QString lastError;

    qint64 focusedPid = 0;
    int percentage = k_percentageMax;
    int retryCount = 0;
    bool running = false;

    void setLastError(const QString& err) {
        if (lastError == err) {
            return;
        }
        lastError = err;
        emit q->lastErrorChanged();
    }

    void setActiveCgroup(const QString& path) {
        if (activeCgroup == path) {
            return;
        }
        activeCgroup = path;
        emit q->activeCgroupChanged();
    }

    void rebuildPayloads() {
        boostPayloads.clear();
        revertPayloads.clear();
        boostPayloads.reserve(regions.size());
        revertPayloads.reserve(regions.size());

        for (const auto& region : regions) {
            quint64 boostBytes = 0;
            if (percentage >= k_percentageMax) {
                boostBytes = region.capacity;
            } else if (percentage > k_percentageMin) {
                boostBytes = static_cast<quint64>(
                    static_cast<double>(region.capacity) * (static_cast<double>(percentage) / 100.0));
            }

            const QByteArray nameBytes = region.name.toUtf8();
            boostPayloads.push_back(nameBytes + ' ' + QByteArray::number(boostBytes) + '\n');
            revertPayloads.push_back(nameBytes + " 0\n");
        }
    }

    bool loadRegions() {
        const QString capacityPath = cgroupRoot + u"/dmem.capacity"_s;
        QFile file(capacityPath);
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            setLastError(u"Cannot read %1: %2"_s.arg(capacityPath, file.errorString()));
            return false;
        }

        std::vector<DmemRegion> parsed;
        QStringList names;
        const QString content = QString::fromUtf8(file.readAll());
        const QStringList lines = content.split(u'\n', Qt::SkipEmptyParts);

        for (const QString& rawLine : lines) {
            const QString line = rawLine.trimmed();
            if (!line.contains(u"vram"_s, Qt::CaseInsensitive) && !line.contains(u"vidmem"_s, Qt::CaseInsensitive)) {
                continue;
            }

            const QStringList parts = line.split(u' ', Qt::SkipEmptyParts);
            if (parts.size() != 2) {
                continue;
            }

            bool ok = false;
            const quint64 capacity = parts[1].toULongLong(&ok);
            if (!ok || capacity == 0) {
                qCWarning(lcFocusedBooster) << "Invalid dmem capacity for region" << parts[0];
                continue;
            }

            parsed.push_back(DmemRegion{ parts[0], capacity });
            names.push_back(parts[0]);
        }

        if (parsed.empty()) {
            setLastError(u"No discrete GPU VRAM region found in %1"_s.arg(capacityPath));
            return false;
        }

        const bool wasAvailable = !regions.empty();
        const bool namesChanged = (deviceNames != names);

        regions = std::move(parsed);
        deviceNames = std::move(names);
        rebuildPayloads();
        setLastError({});

        if (!wasAvailable) {
            emit q->availableChanged();
        }
        if (namesChanged) {
            emit q->devicesChanged();
        }

        qCInfo(lcFocusedBooster) << "Detected VRAM dmem regions:" << deviceNames;
        return true;
    }

    bool ensureRegionsLoaded() {
        if (!regions.empty()) {
            return true;
        }
        return loadRegions();
    }

    [[nodiscard]] QString readCgroupForPid(qint64 pid) const {
        if (pid <= 0) {
            return {};
        }

        QFile file(u"%1/%2/cgroup"_s.arg(procRoot).arg(pid));
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            return {};
        }

        const QByteArray content = file.readAll();
        const QList<QByteArray> lines = content.split('\n');
        for (const QByteArray& rawLine : lines) {
            if (rawLine.startsWith("0::")) {
                QString path = QString::fromUtf8(rawLine.mid(3)).trimmed();
                if (!path.startsWith(u'/') || path.contains(u".."_s)) {
                    return {};
                }
                while (path.size() > 1 && path.endsWith(u'/')) {
                    path.chop(1);
                }
                return path;
            }
        }

        return {};
    }

    // Returns every cgroup path strictly beneath app.slice (top-down), so intermediate
    // slices such as app-graphical.slice also receive dmem.low protection.
    [[nodiscard]] static QStringList buildAppSliceChain(const QString& cgroupPath) {
        const QString marker = u"/app.slice/"_s;
        const qsizetype idx = cgroupPath.indexOf(marker);
        if (idx < 0) {
            return {};
        }

        const QString appSlicePrefix = cgroupPath.left(idx + marker.size() - 1);
        const QString suffix = cgroupPath.mid(idx + marker.size());
        const QStringList segments = suffix.split(u'/', Qt::SkipEmptyParts);
        if (segments.isEmpty()) {
            return {};
        }

        QStringList chain;
        chain.reserve(segments.size());
        QString current = appSlicePrefix;
        for (const QString& segment : segments) {
            current += u'/' + segment;
            chain.push_back(current);
        }
        return chain;
    }

    [[nodiscard]] QString dmemLowPathFor(const QString& relativeCgroup) const {
        return cgroupRoot + relativeCgroup + u"/dmem.low"_s;
    }

    void cancelPending() {
        if (retryTimer) {
            retryTimer->stop();
        }
        pendingPaths.clear();
        targetLeaf.clear();
        retryCount = 0;
    }

    void revertPaths(const QStringList& pathsBottomUp) {
        if (revertPayloads.empty()) {
            return;
        }

        for (const QString& relPath : pathsBottomUp) {
            const QString filePath = dmemLowPathFor(relPath);
            const int err = writeDmemPayloads(filePath, revertPayloads);
            if (err != 0 && !isRetryableError(err)) {
                qCWarning(lcFocusedBooster) << "Failed reverting VRAM boost for" << filePath << ":"
                                            << QString::fromLocal8Bit(std::strerror(err));
            }
        }
    }

    void revertAll() {
        cancelPending();
        if (clearDebounceTimer) {
            clearDebounceTimer->stop();
        }

        if (!boostedPaths.isEmpty()) {
            QStringList bottomUp = boostedPaths;
            std::reverse(bottomUp.begin(), bottomUp.end());
            revertPaths(bottomUp);
            boostedPaths.clear();
        }

        setActiveCgroup({});
    }

    void reapplyBoostedPaths() {
        if (!running || boostedPaths.isEmpty() || boostPayloads.empty()) {
            return;
        }

        for (const QString& relPath : std::as_const(boostedPaths)) {
            const QString filePath = dmemLowPathFor(relPath);
            const int err = writeDmemPayloads(filePath, boostPayloads);
            if (err != 0) {
                const QString msg = u"Failed updating VRAM boost for %1: %2"_s.arg(
                    filePath, QString::fromLocal8Bit(std::strerror(err)));
                qCWarning(lcFocusedBooster) << msg;
                setLastError(msg);
            }
        }
    }

    void applyForPid(qint64 pid) {
        if (!running) {
            return;
        }
        if (!ensureRegionsLoaded()) {
            return;
        }

        const QString cgroupPath = readCgroupForPid(pid);
        const QStringList newChain = buildAppSliceChain(cgroupPath);

        if (newChain.isEmpty()) {
            revertAll();
            return;
        }

        if (newChain == boostedPaths && pendingPaths.isEmpty()) {
            return;
        }

        cancelPending();

        // Revert paths no longer in the active chain, bottom-up.
        QStringList toRevert;
        for (qsizetype i = boostedPaths.size() - 1; i >= 0; --i) {
            if (!newChain.contains(boostedPaths[i])) {
                toRevert.push_back(boostedPaths[i]);
            }
        }
        if (!toRevert.isEmpty()) {
            revertPaths(toRevert);
            for (const QString& removed : std::as_const(toRevert)) {
                boostedPaths.removeAll(removed);
            }
        }

        // Boost newly entered paths, top-down, keeping shared ancestors untouched.
        QStringList updatedBoosted;
        updatedBoosted.reserve(newChain.size());

        for (const QString& relPath : newChain) {
            if (boostedPaths.contains(relPath)) {
                updatedBoosted.push_back(relPath);
                continue;
            }

            const QString filePath = dmemLowPathFor(relPath);
            const int err = writeDmemPayloads(filePath, boostPayloads);
            if (err == 0) {
                updatedBoosted.push_back(relPath);
                setLastError({});
            } else if (isRetryableError(err)) {
                pendingPaths.push_back(relPath);
            } else {
                const QString msg =
                    u"Failed boosting VRAM for %1: %2"_s.arg(filePath, QString::fromLocal8Bit(std::strerror(err)));
                qCWarning(lcFocusedBooster) << msg;
                setLastError(msg);
            }
        }

        boostedPaths = std::move(updatedBoosted);

        if (!pendingPaths.isEmpty()) {
            targetLeaf = newChain.last();
            retryCount = 0;
            retryTimer->start(k_retryIntervalMs);
        }

        setActiveCgroup(boostedPaths.contains(newChain.last()) ? newChain.last() : QString{});
    }

    void retryPending() {
        if (!running || pendingPaths.isEmpty()) {
            cancelPending();
            return;
        }

        ++retryCount;
        QStringList stillPending;

        for (const QString& relPath : std::as_const(pendingPaths)) {
            const QString filePath = dmemLowPathFor(relPath);
            const int err = writeDmemPayloads(filePath, boostPayloads);
            if (err == 0) {
                if (!boostedPaths.contains(relPath)) {
                    const auto it = std::lower_bound(
                        boostedPaths.begin(), boostedPaths.end(), relPath, [](const QString& a, const QString& b) {
                            return a.size() < b.size();
                        });
                    boostedPaths.insert(it, relPath);
                }
                setLastError({});
            } else if (isRetryableError(err)) {
                stillPending.push_back(relPath);
            } else {
                const QString msg =
                    u"Failed boosting VRAM for %1: %2"_s.arg(filePath, QString::fromLocal8Bit(std::strerror(err)));
                qCWarning(lcFocusedBooster) << msg;
                setLastError(msg);
            }
        }

        pendingPaths = std::move(stillPending);

        if (pendingPaths.isEmpty()) {
            if (!targetLeaf.isEmpty() && boostedPaths.contains(targetLeaf)) {
                setActiveCgroup(targetLeaf);
            }
            targetLeaf.clear();
            retryCount = 0;
            return;
        }

        if (retryCount < k_retryLimit) {
            retryTimer->start(k_retryIntervalMs);
        } else {
            const QString msg =
                u"Timed out waiting for writable dmem.low at %1"_s.arg(dmemLowPathFor(pendingPaths.first()));
            qCWarning(lcFocusedBooster) << msg;
            setLastError(msg);
            cancelPending();
        }
    }
};

FocusedBooster::FocusedBooster(QObject* parent)
    : QObject(parent)
    , d(std::make_unique<Private>(this)) {
    d->retryTimer = new QTimer(this);
    d->retryTimer->setSingleShot(true);
    connect(d->retryTimer, &QTimer::timeout, this, [this]() {
        d->retryPending();
    });

    d->clearDebounceTimer = new QTimer(this);
    d->clearDebounceTimer->setSingleShot(true);
    connect(d->clearDebounceTimer, &QTimer::timeout, this, [this]() {
        if (d->running && d->focusedPid <= 0) {
            d->revertAll();
        }
    });

    if (auto* app = QCoreApplication::instance()) {
        connect(app, &QCoreApplication::aboutToQuit, this, [this]() {
            d->revertAll();
        });
    }

    d->loadRegions();
}

FocusedBooster::~FocusedBooster() {
    d->revertAll();
}

bool FocusedBooster::running() const {
    return d->running;
}

void FocusedBooster::setRunning(bool running) {
    if (d->running == running) {
        return;
    }

    d->running = running;
    emit runningChanged();

    if (running) {
        d->ensureRegionsLoaded();
        if (d->focusedPid > 0) {
            d->applyForPid(d->focusedPid);
        }
    } else {
        d->revertAll();
    }
}

int FocusedBooster::percentage() const {
    return d->percentage;
}

void FocusedBooster::setPercentage(int percentage) {
    const int clamped = std::clamp(percentage, k_percentageMin, k_percentageMax);
    if (d->percentage == clamped) {
        return;
    }

    d->percentage = clamped;
    emit percentageChanged();

    d->rebuildPayloads();
    d->reapplyBoostedPaths();
}

qint64 FocusedBooster::focusedPid() const {
    return d->focusedPid;
}

void FocusedBooster::setFocusedPid(qint64 pid) {
    const qint64 normalized = pid > 0 ? pid : 0;
    if (d->focusedPid == normalized) {
        return;
    }

    d->focusedPid = normalized;
    emit focusedPidChanged();

    if (!d->running) {
        return;
    }

    d->clearDebounceTimer->stop();
    if (normalized <= 0) {
        d->cancelPending();
        if (!d->boostedPaths.isEmpty()) {
            d->clearDebounceTimer->start(k_clearDebounceMs);
        }
    } else {
        d->applyForPid(normalized);
    }
}

bool FocusedBooster::available() const {
    return !d->regions.empty();
}

QStringList FocusedBooster::devices() const {
    return d->deviceNames;
}

QString FocusedBooster::activeCgroup() const {
    return d->activeCgroup;
}

QString FocusedBooster::lastError() const {
    return d->lastError;
}

} // namespace caelestia::shell::services
