function normalizeName(name) {
    if (name === null || name === undefined)
        return "";
    return String(name).toLowerCase().trim().replace(/\s+/g, " ");
}

function extractMac(text) {
    if (text === null || text === undefined)
        return "";
    var str = String(text);
    var match = str.match(/([0-9a-fA-F]{2}[:_-]){5}[0-9a-fA-F]{2}/);
    if (!match)
        return "";
    return match[0].replace(/[_-]/g, ":").toUpperCase();
}

function isBluezNativePath(nativePath) {
    if (!nativePath)
        return false;
    var lower = String(nativePath).toLowerCase();
    return lower.indexOf("bluez") !== -1 || lower.indexOf("bluetooth") !== -1;
}

function clampPercentage(value) {
    var num = Number(value);
    if (!isFinite(num) || isNaN(num))
        return 0;
    if (num < 0)
        return 0;
    if (num > 1)
        return 1;
    return num;
}

function mergeAccessories(btDevices, upowerDevices, excluded) {
    var excludedList = Array.isArray(excluded) ? excluded : [];
    var upowerEntries = [];
    var upowerByMac = Object.create(null);
    var upowerByName = Object.create(null);

    if (upowerDevices && upowerDevices.length) {
        for (var i = 0; i < upowerDevices.length; i++) {
            var u = upowerDevices[i];
            if (!u || u.isLaptopBattery || u.isLinePower || !u.isPresent)
                continue;

            var model = u.model ? String(u.model).trim() : "";
            var nativePath = u.nativePath ? String(u.nativePath).trim() : "";
            var isExcluded = false;
            for (var e = 0; e < excludedList.length; e++) {
                if (excludedList[e] === model || excludedList[e] === nativePath) {
                    isExcluded = true;
                    break;
                }
            }
            if (isExcluded)
                continue;

            var pct = Number(u.percentage);
            if (!isFinite(pct) || isNaN(pct) || pct < 0)
                continue;

            var mac = extractMac(nativePath);
            var normModel = normalizeName(model);
            var entry = {
                key: nativePath || ("upower:" + normModel + ":" + i),
                name: model || "Accessory",
                icon: u.icon || "battery_full",
                percentage: clampPercentage(pct),
                charging: Boolean(u.charging),
                fullyCharged: Boolean(u.fullyCharged),
                source: isBluezNativePath(nativePath) ? "bluetooth" : "peripheral",
                mac: mac,
                normName: normModel,
                matched: false
            };

            var idx = upowerEntries.length;
            upowerEntries.push(entry);
            if (mac && upowerByMac[mac] === undefined)
                upowerByMac[mac] = idx;
            if (normModel && upowerByName[normModel] === undefined)
                upowerByName[normModel] = idx;
        }
    }

    var results = [];
    var seenKeys = Object.create(null);

    if (btDevices && btDevices.length) {
        for (var j = 0; j < btDevices.length; j++) {
            var bt = btDevices[j];
            if (!bt || !bt.connected || !bt.batteryAvailable)
                continue;

            var btName = bt.name ? String(bt.name).trim() : "";
            var btNormName = normalizeName(btName);
            var btMac = extractMac(bt.address);
            var matchedUpower = null;

            if (btMac && upowerByMac[btMac] !== undefined) {
                matchedUpower = upowerEntries[upowerByMac[btMac]];
            } else if (btNormName && upowerByName[btNormName] !== undefined) {
                matchedUpower = upowerEntries[upowerByName[btNormName]];
            }

            if (matchedUpower)
                matchedUpower.matched = true;

            var btPct = Number(bt.battery);
            var finalPct = (isFinite(btPct) && !isNaN(btPct))
                ? clampPercentage(btPct)
                : (matchedUpower ? matchedUpower.percentage : 0);

            var btIcon = bt.icon ? String(bt.icon) : "";
            var finalIcon = (btIcon && btIcon !== "bluetooth")
                ? btIcon
                : (matchedUpower && matchedUpower.icon ? matchedUpower.icon : (btIcon || "bluetooth"));

            var btKey = btMac ? ("bt:" + btMac) : ("bt:" + (btNormName || j));
            if (seenKeys[btKey])
                continue;
            seenKeys[btKey] = true;

            results.push({
                key: btKey,
                name: btName || (matchedUpower ? matchedUpower.name : "Bluetooth device"),
                icon: finalIcon,
                percentage: finalPct,
                charging: matchedUpower ? matchedUpower.charging : false,
                fullyCharged: matchedUpower ? matchedUpower.fullyCharged : false,
                source: "bluetooth"
            });
        }
    }

    for (var k = 0; k < upowerEntries.length; k++) {
        var rem = upowerEntries[k];
        if (rem.matched)
            continue;
        if (seenKeys[rem.key])
            continue;
        seenKeys[rem.key] = true;

        results.push({
            key: rem.key,
            name: rem.name,
            icon: rem.icon,
            percentage: rem.percentage,
            charging: rem.charging,
            fullyCharged: rem.fullyCharged,
            source: rem.source
        });
    }

    results.sort(function (a, b) {
        return a.name.toLowerCase().localeCompare(b.name.toLowerCase());
    });

    return results;
}

function normalizeActionCommand(action) {
    if (action === null || action === undefined)
        return "";

    if (typeof action === "string")
        return action.trim().toLowerCase();

    if (action && typeof action.length === "number" && action.length > 0) {
        var cmd = String(action[0] || "").trim();
        if ((cmd === "systemctl" || cmd === "loginctl") && action.length === 2)
            cmd = String(action[1] || "").trim();
        return cmd.replace(/[-_]/g, "").toLowerCase();
    }

    return "";
}

function classifyIdleAction(action) {
    if (typeof action === "string") {
        var s = action.trim().toLowerCase();
        if (s === "lock")
            return "lock";
        if (s === "dpms off" || s.indexOf("dpms") !== -1 && s.indexOf("disable") !== -1)
            return "dpms";
    }

    var norm = normalizeActionCommand(action);
    if (norm === "suspendthenhibernate" || norm === "suspend" || norm === "hibernate")
        return "sleep";

    return "";
}

function sleepActionKey(action) {
    var norm = normalizeActionCommand(action);
    if (norm === "suspend")
        return "suspend";
    if (norm === "hibernate")
        return "hibernate";
    if (norm === "suspendthenhibernate")
        return "suspendThenHibernate";
    return "";
}

function findTimeoutIndex(timeouts, kind) {
    if (!timeouts || !timeouts.length)
        return -1;
    for (var i = 0; i < timeouts.length; i++) {
        var entry = timeouts[i];
        if (entry && classifyIdleAction(entry.idleAction) === kind)
            return i;
    }
    return -1;
}

function getTimeoutState(timeouts, kind) {
    var idx = findTimeoutIndex(timeouts, kind);
    if (idx < 0) {
        return {
            index: -1,
            found: false,
            enabled: false,
            timeout: 0,
            sleepAction: "suspendThenHibernate"
        };
    }

    var entry = timeouts[idx];
    var enabled = entry.enabled !== false;
    var seconds = Math.max(0, Math.round(Number(entry.timeout) || 0));
    var actionKey = kind === "sleep" ? (sleepActionKey(entry.idleAction) || "suspendThenHibernate") : "";

    return {
        index: idx,
        found: true,
        enabled: enabled && seconds > 0,
        timeout: enabled ? seconds : 0,
        rawTimeout: seconds,
        sleepAction: actionKey
    };
}

function profileToSliderValue(profile, hasPerformance) {
    if (!hasPerformance)
        return profile === 0 ? 0 : 1;
    if (profile === 0)
        return 0;
    if (profile === 2)
        return 1;
    return 0.5;
}

function sliderValueToProfile(value, hasPerformance) {
    var v = Number(value);
    if (!isFinite(v) || isNaN(v))
        return 1;
    if (!hasPerformance)
        return v < 0.5 ? 0 : 1;
    if (v < 0.25)
        return 0;
    if (v >= 0.75)
        return 2;
    return 1;
}

function formatDurationParts(totalSeconds) {
    var s = Math.max(0, Math.floor(Number(totalSeconds) || 0));
    var days = Math.floor(s / 86400);
    var hours = Math.floor((s % 86400) / 3600);
    var minutes = Math.floor((s % 3600) / 60);
    var seconds = s % 60;
    return {
        days: days,
        hours: hours,
        minutes: minutes,
        seconds: seconds
    };
}
