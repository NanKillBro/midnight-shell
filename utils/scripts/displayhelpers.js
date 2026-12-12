.pragma library

var MANAGED_HEADER = "-- Managed by Nexus Display settings. Do not edit manually.";
var REQUIRE_LINE = 'pcall(require, "hypr-monitors")';

var GLOBAL_OPTION_SPECS = [
    { section: "render", key: "direct_scanout", hyprName: "render:direct_scanout", type: "int", defaultVal: 0 },
    { section: "misc", key: "vrr", hyprName: "misc:vrr", type: "int", defaultVal: 0 },
    { section: "general", key: "allow_tearing", hyprName: "general:allow_tearing", type: "bool", defaultVal: false },
    { section: "render", key: "cm_auto_hdr", hyprName: "render:cm_auto_hdr", type: "int", defaultVal: 1 },
    { section: "xwayland", key: "force_zero_scaling", hyprName: "xwayland:force_zero_scaling", type: "bool", defaultVal: false },
    { section: "cursor", key: "no_hardware_cursors", hyprName: "cursor:no_hardware_cursors", type: "int", defaultVal: 2 },
    { section: "cursor", key: "no_break_fs_vrr", hyprName: "cursor:no_break_fs_vrr", type: "int", defaultVal: 2 },
    { section: "misc", key: "mouse_move_enables_dpms", hyprName: "misc:mouse_move_enables_dpms", type: "bool", defaultVal: false },
    { section: "misc", key: "key_press_enables_dpms", hyprName: "misc:key_press_enables_dpms", type: "bool", defaultVal: false },
    { section: "render", key: "send_content_type", hyprName: "render:send_content_type", type: "bool", defaultVal: true },
    { section: "layers", key: "allow_new_top_layers_over_existing_fullscreen", hyprName: "layers:allow_new_top_layers_over_existing_fullscreen", type: "bool", defaultVal: true }
];

var MONITOR_SCALES = [
    { label: "Auto", value: "auto" },
    { label: "100%", value: 1 },
    { label: "125%", value: 1.25 },
    { label: "150%", value: 1.5 },
    { label: "175%", value: 1.75 },
    { label: "200%", value: 2 },
    { label: "250%", value: 2.5 },
    { label: "300%", value: 3 }
];

function luaQuote(str) {
    var s = String(str === undefined || str === null ? "" : str);
    var out = '"';
    for (var i = 0; i < s.length; i++) {
        var code = s.charCodeAt(i);
        var ch = s.charAt(i);
        if (ch === "\\" || ch === '"') {
            out += "\\" + ch;
        } else if (code < 32) {
            var dec = String(code);
            while (dec.length < 3)
                dec = "0" + dec;
            out += "\\" + dec;
        } else {
            out += ch;
        }
    }
    return out + '"';
}

function parseModeString(raw) {
    if (!raw || typeof raw !== "string")
        return null;
    var m = raw.trim().match(/^(\d+)x(\d+)@([\d.]+)(?:Hz)?$/i);
    if (!m)
        return null;
    var w = parseInt(m[1], 10);
    var h = parseInt(m[2], 10);
    var hz = parseFloat(m[3]);
    if (!isFinite(w) || !isFinite(h) || !isFinite(hz) || w <= 0 || h <= 0 || hz <= 0)
        return null;
    return {
        width: w,
        height: h,
        refresh: hz,
        resKey: w + "x" + h,
        modeStr: w + "x" + h + "@" + hz.toFixed(2)
    };
}

function formatRefreshLabel(hz) {
    var n = Number(hz);
    if (!isFinite(n) || n <= 0)
        return "60 Hz";
    var rounded = Math.round(n * 100) / 100;
    if (Math.abs(rounded - Math.round(rounded)) < 0.05)
        return Math.round(rounded) + " Hz";
    return rounded.toFixed(2) + " Hz";
}

function is10BitFormat(fmt) {
    if (!fmt || typeof fmt !== "string")
        return false;
    var upper = fmt.toUpperCase();
    return upper.indexOf("2101010") !== -1 || upper.indexOf("16161616") !== -1 || upper.indexOf("10BIT") !== -1;
}

function isHdrPreset(cm) {
    var v = String(cm || "srgb").toLowerCase();
    return v === "hdr" || v === "hdredid";
}

function effectiveLogicalSize(mon) {
    var scale = Number(mon.scale);
    if (!isFinite(scale) || scale <= 0)
        scale = 1;
    var w = Math.max(1, Math.round((Number(mon.width) || 1920) / scale));
    var h = Math.max(1, Math.round((Number(mon.height) || 1080) / scale));
    var t = Number(mon.transform) || 0;
    if (t % 2 === 1)
        return { width: h, height: w };
    return { width: w, height: h };
}

function groupModesByResolution(availableModes, curW, curH, curHz) {
    var map = {};
    var order = [];

    function addMode(parsed) {
        if (!parsed)
            return;
        if (!map[parsed.resKey]) {
            map[parsed.resKey] = {
                resKey: parsed.resKey,
                width: parsed.width,
                height: parsed.height,
                rates: []
            };
            order.push(parsed.resKey);
        }
        var rates = map[parsed.resKey].rates;
        for (var j = 0; j < rates.length; j++) {
            if (Math.abs(rates[j].refresh - parsed.refresh) < 0.05)
                return;
        }
        rates.push(parsed);
    }

    if (Array.isArray(availableModes)) {
        for (var i = 0; i < availableModes.length; i++)
            addMode(parseModeString(availableModes[i]));
    }

    if (curW > 0 && curH > 0 && curHz > 0) {
        addMode({
            width: Math.round(curW),
            height: Math.round(curH),
            refresh: Number(curHz),
            resKey: Math.round(curW) + "x" + Math.round(curH),
            modeStr: Math.round(curW) + "x" + Math.round(curH) + "@" + Number(curHz).toFixed(2)
        });
    }

    order.sort(function (a, b) {
        var ma = map[a];
        var mb = map[b];
        var areaDiff = (mb.width * mb.height) - (ma.width * ma.height);
        if (areaDiff !== 0)
            return areaDiff;
        return mb.width - ma.width;
    });

    var result = [];
    for (var k = 0; k < order.length; k++) {
        var entry = map[order[k]];
        entry.rates.sort(function (a, b) {
            return b.refresh - a.refresh;
        });
        result.push(entry);
    }
    return result;
}

function findMatchingRate(rates, targetHz) {
    if (!Array.isArray(rates) || rates.length === 0)
        return null;
    var best = rates[0];
    var bestDiff = Math.abs(rates[0].refresh - targetHz);
    for (var i = 1; i < rates.length; i++) {
        var diff = Math.abs(rates[i].refresh - targetHz);
        if (diff < bestDiff) {
            best = rates[i];
            bestDiff = diff;
        }
    }
    return best;
}

function parseMonitorsJson(text, managedMonitors) {
    if (!text || !String(text).trim())
        return [];
    var parsed;
    try {
        parsed = JSON.parse(text);
    } catch (e) {
        return [];
    }
    if (!Array.isArray(parsed))
        return [];

    var managedMap = managedMonitors || {};
    var out = [];

    for (var i = 0; i < parsed.length; i++) {
        var m = parsed[i];
        if (!m || !m.name)
            continue;

        var hw = m.hardwareDetails || {};
        var name = String(m.name);
        var desc = String(m.description || "");
        var saved = managedMap[name] || (desc ? managedMap["desc:" + desc] : null) || null;

        var width = Number(m.width) || 1920;
        var height = Number(m.height) || 1080;
        var refreshRate = Number(m.refreshRate) || 60;
        var scale = Number(m.scale);
        if (!isFinite(scale) || scale <= 0)
            scale = 1;
        var transform = Number(m.transform) || 0;
        var mirrorOf = (m.mirrorOf && m.mirrorOf !== "none") ? String(m.mirrorOf) : "";
        var cm = String(m.colorManagementPreset || "srgb").toLowerCase();
        var modes = groupModesByResolution(m.availableModes, width, height, refreshRate);

        var vrrMode = -1; // -1 = inherit global misc.vrr
        if (saved && saved.vrr !== undefined && saved.vrr !== null)
            vrrMode = Number(saved.vrr);

        var scaleAuto = saved && saved.scale === "auto";
        var sdrEotf = (saved && saved.sdr_eotf) ? String(saved.sdr_eotf) : "default";

        out.push({
            id: Number(m.id) || 0,
            name: name,
            description: desc,
            make: String(m.make || ""),
            model: String(m.model || ""),
            serial: String(m.serial || ""),
            width: width,
            height: height,
            physicalWidth: Number(m.physicalWidth) || 0,
            physicalHeight: Number(m.physicalHeight) || 0,
            refreshRate: refreshRate,
            x: Math.round(Number(m.x) || 0),
            y: Math.round(Number(m.y) || 0),
            scale: scale,
            scaleAuto: scaleAuto,
            transform: transform,
            focused: !!m.focused,
            disabled: !!m.disabled,
            vrrActive: !!m.vrr,
            vrrMode: vrrMode,
            mirrorOf: mirrorOf,
            currentFormat: String(m.currentFormat || "XRGB8888"),
            bitdepth: is10BitFormat(m.currentFormat) ? 10 : 8,
            cm: cm,
            sdrBrightness: isFinite(Number(m.sdrBrightness)) ? Number(m.sdrBrightness) : 1.0,
            sdrSaturation: isFinite(Number(m.sdrSaturation)) ? Number(m.sdrSaturation) : 1.0,
            sdrEotf: sdrEotf,
            vrrCapable: !!hw.vrrCapable,
            hdrCapable: !!hw.hdr,
            bt2020Capable: !!hw.bt2020,
            availableModes: Array.isArray(m.availableModes) ? m.availableModes : [],
            modeGroups: modes
        });
    }

    out.sort(function (a, b) {
        if (a.disabled !== b.disabled)
            return a.disabled ? 1 : -1;
        if (a.x !== b.x)
            return a.x - b.x;
        if (a.y !== b.y)
            return a.y - b.y;
        return a.name.localeCompare(b.name);
    });

    return out;
}

function parseDescriptionsJson(text) {
    var result = {};
    for (var i = 0; i < GLOBAL_OPTION_SPECS.length; i++) {
        var spec = GLOBAL_OPTION_SPECS[i];
        result[spec.hyprName] = {
            section: spec.section,
            key: spec.key,
            hyprName: spec.hyprName,
            type: spec.type,
            value: spec.defaultVal,
            defaultValue: spec.defaultVal
        };
    }

    if (!text || !String(text).trim())
        return result;

    var parsed;
    try {
        parsed = JSON.parse(text);
    } catch (e) {
        return result;
    }
    if (!Array.isArray(parsed))
        return result;

    for (var j = 0; j < parsed.length; j++) {
        var item = parsed[j];
        if (!item || !item.name || !result[item.name])
            continue;
        var entry = result[item.name];
        if (item.current !== undefined)
            entry.value = entry.type === "bool" ? !!item.current : Number(item.current);
        if (item["default"] !== undefined)
            entry.defaultValue = entry.type === "bool" ? !!item["default"] : Number(item["default"]);
    }

    return result;
}

// Strip Lua single-line (--) and block (--[[ ... ]]) comments while preserving strings.
function stripLuaComments(src) {
    if (!src || typeof src !== "string")
        return "";
    var out = "";
    var i = 0;
    var n = src.length;
    while (i < n) {
        var c = src.charAt(i);
        // Quoted strings
        if (c === '"' || c === "'") {
            var q = c;
            out += c;
            i++;
            while (i < n) {
                var sc = src.charAt(i);
                out += sc;
                i++;
                if (sc === "\\" && i < n) {
                    out += src.charAt(i);
                    i++;
                } else if (sc === q) {
                    break;
                }
            }
            continue;
        }
        // Long bracket string [[...]]
        if (c === "[" && (src.charAt(i + 1) === "[" || src.charAt(i + 1) === "=")) {
            var eq = 0;
            var k = i + 1;
            while (k < n && src.charAt(k) === "=") {
                eq++;
                k++;
            }
            if (k < n && src.charAt(k) === "[") {
                var closer = "]" + new Array(eq + 1).join("=") + "]";
                var endIdx = src.indexOf(closer, k + 1);
                if (endIdx === -1) {
                    out += src.slice(i);
                    break;
                }
                out += src.slice(i, endIdx + closer.length);
                i = endIdx + closer.length;
                continue;
            }
        }
        // Comments
        if (c === "-" && src.charAt(i + 1) === "-") {
            i += 2;
            if (src.charAt(i) === "[") {
                var ceq = 0;
                var ck = i + 1;
                while (ck < n && src.charAt(ck) === "=") {
                    ceq++;
                    ck++;
                }
                if (ck < n && src.charAt(ck) === "[") {
                    var cCloser = "]" + new Array(ceq + 1).join("=") + "]";
                    var cEnd = src.indexOf(cCloser, ck + 1);
                    if (cEnd === -1)
                        break;
                    out += " ";
                    i = cEnd + cCloser.length;
                    continue;
                }
            }
            while (i < n && src.charAt(i) !== "\n")
                i++;
            continue;
        }
        out += c;
        i++;
    }
    return out;
}

// Extract top-level balanced {...} bodies for calls matching prefixRegex (e.g. /\bhl\.monitor\s*\(\s*\{/g)
function extractTableCalls(cleanLua, prefixRegex) {
    var bodies = [];
    var m;
    prefixRegex.lastIndex = 0;
    while ((m = prefixRegex.exec(cleanLua)) !== null) {
        var openPos = m.index + m[0].length - 1; // points at '{'
        var depth = 0;
        var inStr = "";
        var i = openPos;
        for (; i < cleanLua.length; i++) {
            var c = cleanLua.charAt(i);
            if (inStr) {
                if (c === "\\") {
                    i++;
                } else if (c === inStr) {
                    inStr = "";
                }
                continue;
            }
            if (c === '"' || c === "'") {
                inStr = c;
            } else if (c === "{") {
                depth++;
            } else if (c === "}") {
                depth--;
                if (depth === 0) {
                    bodies.push(cleanLua.slice(openPos + 1, i));
                    prefixRegex.lastIndex = i + 1;
                    break;
                }
            }
        }
    }
    return bodies;
}

function parseFlatLuaTable(body) {
    var fields = {};
    if (!body)
        return fields;
    var i = 0;
    var n = body.length;
    while (i < n) {
        while (i < n && /[\s,;]/.test(body.charAt(i)))
            i++;
        if (i >= n)
            break;
        var keyMatch = body.slice(i).match(/^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*/);
        if (!keyMatch) {
            i++;
            continue;
        }
        var key = keyMatch[1];
        i += keyMatch[0].length;
        if (i >= n)
            break;
        var c = body.charAt(i);
        if (c === '"' || c === "'") {
            var q = c;
            i++;
            var sval = "";
            while (i < n) {
                var sc = body.charAt(i);
                i++;
                if (sc === "\\" && i < n) {
                    sval += body.charAt(i);
                    i++;
                } else if (sc === q) {
                    break;
                } else {
                    sval += sc;
                }
            }
            fields[key] = sval;
        } else if (c === "{") {
            var depth = 0;
            var inStr = "";
            var start = i + 1;
            for (; i < n; i++) {
                var tc = body.charAt(i);
                if (inStr) {
                    if (tc === "\\")
                        i++;
                    else if (tc === inStr)
                        inStr = "";
                    continue;
                }
                if (tc === '"' || tc === "'")
                    inStr = tc;
                else if (tc === "{")
                    depth++;
                else if (tc === "}") {
                    depth--;
                    if (depth === 0) {
                        fields[key] = parseFlatLuaTable(body.slice(start, i));
                        i++;
                        break;
                    }
                }
            }
        } else {
            var vStart = i;
            while (i < n && !/[,;\n}]/.test(body.charAt(i)))
                i++;
            var raw = body.slice(vStart, i).trim();
            if (raw === "true")
                fields[key] = true;
            else if (raw === "false")
                fields[key] = false;
            else if (/^-?\d+(?:\.\d+)?$/.test(raw))
                fields[key] = Number(raw);
            else
                fields[key] = raw;
        }
    }
    return fields;
}

function parseUserLuaOverrides(content) {
    var clean = stripLuaComments(content || "");
    var monitors = {}; // output -> { fields: {...} }
    var globals = {};  // "section:key" -> true

    var monBodies = extractTableCalls(clean, /\bhl\.monitor\s*\(\s*\{/g);
    for (var i = 0; i < monBodies.length; i++) {
        var tbl = parseFlatLuaTable(monBodies[i]);
        var output = tbl.output !== undefined ? String(tbl.output) : "";
        if (!monitors[output])
            monitors[output] = {};
        for (var k in tbl) {
            if (k !== "output")
                monitors[output][k] = tbl[k];
        }
    }

    var cfgBodies = extractTableCalls(clean, /\bhl\.config\s*\(\s*\{/g);
    for (var j = 0; j < cfgBodies.length; j++) {
        var cfg = parseFlatLuaTable(cfgBodies[j]);
        for (var section in cfg) {
            var secVal = cfg[section];
            if (secVal && typeof secVal === "object") {
                for (var optKey in secVal)
                    globals[section + ":" + optKey] = true;
            }
        }
    }

    var hasMonitorsRequire = /\b(?:pcall\s*\(\s*require\s*,\s*|require\s*\(\s*)["']hypr-monitors["']\s*\)/.test(clean);

    return {
        monitors: monitors,
        globals: globals,
        hasMonitorsRequire: hasMonitorsRequire
    };
}

function isGlobalOverridden(overrides, hyprName) {
    if (!overrides || !overrides.globals)
        return false;
    return !!overrides.globals[hyprName];
}

function getMonitorOverrideInfo(overrides, monitor) {
    if (!overrides || !overrides.monitors || !monitor)
        return { overridden: false, matchedOutput: "" };
    if (overrides.monitors[monitor.name])
        return { overridden: true, matchedOutput: monitor.name };
    if (monitor.description && overrides.monitors["desc:" + monitor.description])
        return { overridden: true, matchedOutput: "desc:" + monitor.description };
    return { overridden: false, matchedOutput: "" };
}

function parseManagedMonitorsLua(content) {
    var clean = stripLuaComments(content || "");
    var monitors = {};
    var globals = {};

    var monBodies = extractTableCalls(clean, /\bhl\.monitor\s*\(\s*\{/g);
    for (var i = 0; i < monBodies.length; i++) {
        var tbl = parseFlatLuaTable(monBodies[i]);
        if (tbl.output !== undefined && String(tbl.output) !== "")
            monitors[String(tbl.output)] = tbl;
    }

    var cfgBodies = extractTableCalls(clean, /\bhl\.config\s*\(\s*\{/g);
    for (var j = 0; j < cfgBodies.length; j++) {
        var cfg = parseFlatLuaTable(cfgBodies[j]);
        for (var section in cfg) {
            var secVal = cfg[section];
            if (secVal && typeof secVal === "object") {
                for (var optKey in secVal)
                    globals[section + ":" + optKey] = secVal[optKey];
            }
        }
    }

    return {
        monitors: monitors,
        globals: globals
    };
}

function monitorToRuleObject(mon) {
    if (!mon)
        return null;
    if (mon.disabled) {
        return {
            output: mon.name,
            disabled: true
        };
    }

    var rule = {
        output: mon.name,
        mode: Math.round(mon.width) + "x" + Math.round(mon.height) + "@" + Number(mon.refreshRate).toFixed(2),
        position: Math.round(mon.x) + "x" + Math.round(mon.y),
        scale: mon.scaleAuto ? "auto" : Number(mon.scale)
    };

    if (mon.transform && Number(mon.transform) !== 0)
        rule.transform = Number(mon.transform);
    if (mon.mirrorOf && mon.mirrorOf !== "" && mon.mirrorOf !== "none")
        rule.mirror = String(mon.mirrorOf);
    if (mon.vrrMode !== undefined && mon.vrrMode !== null && Number(mon.vrrMode) >= 0)
        rule.vrr = Number(mon.vrrMode);
    if (Number(mon.bitdepth) === 10)
        rule.bitdepth = 10;
    if (mon.cm && mon.cm !== "srgb" && mon.cm !== "auto")
        rule.cm = String(mon.cm);
    else if (mon.cm === "auto")
        rule.cm = "auto";

    if (isHdrPreset(mon.cm)) {
        if (isFinite(Number(mon.sdrBrightness)) && Math.abs(Number(mon.sdrBrightness) - 1.0) > 0.005)
            rule.sdrbrightness = Math.round(Number(mon.sdrBrightness) * 100) / 100;
        if (isFinite(Number(mon.sdrSaturation)) && Math.abs(Number(mon.sdrSaturation) - 1.0) > 0.005)
            rule.sdrsaturation = Math.round(Number(mon.sdrSaturation) * 100) / 100;
    }

    if (mon.sdrEotf && mon.sdrEotf !== "default")
        rule.sdr_eotf = String(mon.sdrEotf);

    return rule;
}

function serializeMonitorLua(rule, indent) {
    var pad = indent || "    ";
    var lines = ["hl.monitor({"];
    var orderedKeys = [
        "output", "disabled", "mode", "position", "scale",
        "transform", "mirror", "vrr", "bitdepth", "cm",
        "sdrbrightness", "sdrsaturation", "sdr_eotf"
    ];

    for (var i = 0; i < orderedKeys.length; i++) {
        var k = orderedKeys[i];
        if (rule[k] === undefined || rule[k] === null)
            continue;
        var v = rule[k];
        var formatted;
        if (typeof v === "boolean")
            formatted = v ? "true" : "false";
        else if (typeof v === "number")
            formatted = String(Math.round(v * 1000) / 1000);
        else
            formatted = luaQuote(v);
        lines.push(pad + k + " = " + formatted + ",");
    }
    lines.push("})");
    return lines.join("\n");
}

function buildMonitorEvalLua(rule) {
    var parts = [];
    var orderedKeys = [
        "output", "disabled", "mode", "position", "scale",
        "transform", "mirror", "vrr", "bitdepth", "cm",
        "sdrbrightness", "sdrsaturation", "sdr_eotf"
    ];

    for (var i = 0; i < orderedKeys.length; i++) {
        var k = orderedKeys[i];
        if (rule[k] === undefined || rule[k] === null)
            continue;
        var v = rule[k];
        var formatted;
        if (typeof v === "boolean")
            formatted = v ? "true" : "false";
        else if (typeof v === "number")
            formatted = String(Math.round(v * 1000) / 1000);
        else
            formatted = luaQuote(v);
        parts.push(k + " = " + formatted);
    }
    return "hl.monitor({ " + parts.join(", ") + " })";
}

function buildGlobalEvalLua(section, key, value) {
    var formatted;
    if (typeof value === "boolean")
        formatted = value ? "true" : "false";
    else if (typeof value === "number")
        formatted = String(value);
    else
        formatted = luaQuote(value);
    return "hl.config({ " + section + " = { " + key + " = " + formatted + " } })";
}

function generateManagedMonitorsLua(managedMonitorsMap, managedGlobalsMap, overrides) {
    var blocks = [MANAGED_HEADER];

    var outputs = Object.keys(managedMonitorsMap || {}).sort();
    for (var i = 0; i < outputs.length; i++) {
        var outName = outputs[i];
        var rule = managedMonitorsMap[outName];
        if (!rule || !rule.output)
            continue;
        if (overrides && overrides.monitors && overrides.monitors[outName])
            continue;
        blocks.push(serializeMonitorLua(rule, "    "));
    }

    var sections = {};
    var sectionOrder = [];
    for (var j = 0; j < GLOBAL_OPTION_SPECS.length; j++) {
        var spec = GLOBAL_OPTION_SPECS[j];
        if (!managedGlobalsMap || managedGlobalsMap[spec.hyprName] === undefined)
            continue;
        if (isGlobalOverridden(overrides, spec.hyprName))
            continue;
        if (!sections[spec.section]) {
            sections[spec.section] = [];
            sectionOrder.push(spec.section);
        }
        var val = managedGlobalsMap[spec.hyprName];
        var fval = typeof val === "boolean" ? (val ? "true" : "false") : (typeof val === "number" ? String(val) : luaQuote(val));
        sections[spec.section].push("        " + spec.key + " = " + fval + ",");
    }

    if (sectionOrder.length > 0) {
        var cfgLines = ["hl.config({"];
        for (var s = 0; s < sectionOrder.length; s++) {
            var secName = sectionOrder[s];
            cfgLines.push("    " + secName + " = {");
            for (var lineIdx = 0; lineIdx < sections[secName].length; lineIdx++)
                cfgLines.push(sections[secName][lineIdx]);
            cfgLines.push("    },");
        }
        cfgLines.push("})");
        blocks.push(cfgLines.join("\n"));
    }

    return blocks.join("\n\n") + "\n";
}

function ensureRequireInUserLua(userContent) {
    var content = userContent || "";
    var clean = stripLuaComments(content);
    if (/\b(?:pcall\s*\(\s*require\s*,\s*|require\s*\(\s*)["']hypr-monitors["']\s*\)/.test(clean))
        return { changed: false, content: content };

    var prefix = "-- Load Nexus Display settings first so manual overrides below take priority\n" + REQUIRE_LINE + "\n";
    if (content.trim().length === 0)
        return { changed: true, content: prefix };
    return { changed: true, content: prefix + "\n" + content };
}

// Layout arrangement canvas helpers
function _buildCanvasItems(monitors) {
    var active = [];
    var minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
    var enabledCount = 0;
    var maxMonW = 0;
    var maxMonH = 0;

    for (var i = 0; i < monitors.length; i++) {
        var m = monitors[i];
        var sz = effectiveLogicalSize(m);
        var entry = {
            name: m.name,
            x: Number(m.x) || 0,
            y: Number(m.y) || 0,
            w: sz.width,
            h: sz.height,
            disabled: !!m.disabled
        };
        active.push(entry);
        if (!entry.disabled) {
            enabledCount++;
            minX = Math.min(minX, entry.x);
            minY = Math.min(minY, entry.y);
            maxX = Math.max(maxX, entry.x + entry.w);
            maxY = Math.max(maxY, entry.y + entry.h);
            maxMonW = Math.max(maxMonW, entry.w);
            maxMonH = Math.max(maxMonH, entry.h);
        }
    }

    // Place disabled monitors neatly to the right of enabled ones for preview
    var disabledCursorX = isFinite(maxX) ? maxX + 160 : 0;
    var disabledY = isFinite(minY) ? minY : 0;
    for (var d = 0; d < active.length; d++) {
        if (active[d].disabled) {
            active[d].x = disabledCursorX;
            active[d].y = disabledY;
            minX = Math.min(minX, active[d].x);
            minY = Math.min(minY, active[d].y);
            maxX = Math.max(maxX, active[d].x + active[d].w);
            maxY = Math.max(maxY, active[d].y + active[d].h);
            disabledCursorX += active[d].w + 120;
        }
    }

    return {
        items: active,
        enabledCount: enabledCount,
        minX: minX,
        minY: minY,
        maxX: maxX,
        maxY: maxY,
        maxMonW: maxMonW,
        maxMonH: maxMonH
    };
}

function projectMonitorsToCanvas(monitors, scale, offsetX, offsetY) {
    var built = _buildCanvasItems(monitors || []);
    var rects = {};
    for (var r = 0; r < built.items.length; r++) {
        var item = built.items[r];
        rects[item.name] = {
            x: offsetX + item.x * scale,
            y: offsetY + item.y * scale,
            width: Math.max(44, item.w * scale),
            height: Math.max(30, item.h * scale),
            logicalX: item.x,
            logicalY: item.y,
            logicalW: item.w,
            logicalH: item.h
        };
    }
    return {
        scale: scale,
        offsetX: offsetX,
        offsetY: offsetY,
        rects: rects
    };
}

function computeCanvasLayout(monitors, canvasW, canvasH, padding) {
    var pad = padding !== undefined ? padding : 24;
    if (!monitors || monitors.length === 0 || canvasW <= 0 || canvasH <= 0)
        return { scale: 1, offsetX: 0, offsetY: 0, rects: {} };

    var built = _buildCanvasItems(monitors);
    if (built.items.length === 0)
        return { scale: 1, offsetX: 0, offsetY: 0, rects: {} };

    var totalW = Math.max(1, built.maxX - built.minX);
    var totalH = Math.max(1, built.maxY - built.minY);
    var availW = Math.max(1, canvasW - pad * 2);
    var availH = Math.max(1, canvasH - pad * 2);

    // Reserve breathing room around multi-monitor layouts so users can drag any
    // display above, below, or beside the others without hitting the canvas edge.
    var spanW = totalW;
    var spanH = totalH;
    if (built.enabledCount > 1) {
        spanW = totalW + Math.max(totalW * 0.25, built.maxMonW * 0.9);
        spanH = totalH + Math.max(totalH * 0.2, built.maxMonH * 1.15);
    }

    var scale = Math.min(availW / spanW, availH / spanH);
    // Avoid giant single-monitor fill
    scale = Math.min(scale, 0.14);

    var drawW = totalW * scale;
    var drawH = totalH * scale;
    var offsetX = (canvasW - drawW) / 2 - built.minX * scale;
    var offsetY = (canvasH - drawH) / 2 - built.minY * scale;

    return projectMonitorsToCanvas(monitors, scale, offsetX, offsetY);
}

function _rectsOverlap(ax, ay, aw, ah, bx, by, bw, bh) {
    return ax < bx + bw && ax + aw > bx && ay < by + bh && ay + ah > by;
}

function _overlapsAny(ax, ay, aw, ah, others) {
    for (var i = 0; i < others.length; i++) {
        var o = others[i];
        if (_rectsOverlap(ax, ay, aw, ah, o.x, o.y, o.w, o.h))
            return true;
    }
    return false;
}

function _minEdgeOverlap(sizeA, sizeB) {
    return Math.min(80, Math.floor(Math.min(sizeA, sizeB) * 0.25));
}

function _touchesAny(ax, ay, aw, ah, others) {
    for (var i = 0; i < others.length; i++) {
        var o = others[i];
        var minY = _minEdgeOverlap(ah, o.h);
        var minX = _minEdgeOverlap(aw, o.w);
        var touchH = (ax + aw === o.x || ax === o.x + o.w) && (Math.min(ay + ah, o.y + o.h) - Math.max(ay, o.y) >= minY);
        var touchV = (ay + ah === o.y || ay === o.y + o.h) && (Math.min(ax + aw, o.x + o.w) - Math.max(ax, o.x) >= minX);
        if (touchH || touchV)
            return true;
    }
    return false;
}

function _extractDragPeers(draggedName, monitors) {
    var dragged = null;
    var others = [];
    for (var i = 0; i < monitors.length; i++) {
        var m = monitors[i];
        var sz = effectiveLogicalSize(m);
        var entry = { name: m.name, x: Math.round(m.x), y: Math.round(m.y), w: sz.width, h: sz.height, disabled: !!m.disabled };
        if (m.name === draggedName)
            dragged = entry;
        else if (!m.disabled)
            others.push(entry);
    }
    return { dragged: dragged, others: others };
}

function _snapAxisValue(val, candidates, threshold) {
    var best = val;
    var bestDist = threshold + 1;
    for (var i = 0; i < candidates.length; i++) {
        var d = Math.abs(val - candidates[i]);
        if (d < bestDist) {
            bestDist = d;
            best = candidates[i];
        }
    }
    return best;
}

function hasMonitorOverlap(draggedName, x, y, monitors) {
    var peers = _extractDragPeers(draggedName, monitors || []);
    if (!peers.dragged || peers.others.length === 0)
        return false;
    return _overlapsAny(Math.round(x), Math.round(y), peers.dragged.w, peers.dragged.h, peers.others);
}

function snapMonitorPosition(draggedName, rawX, rawY, monitors, threshold) {
    var snapDist = threshold !== undefined ? threshold : 120;
    var peers = _extractDragPeers(draggedName, monitors || []);
    var dragged = peers.dragged;
    var others = peers.others;

    var x = Math.round(rawX);
    var y = Math.round(rawY);
    if (!dragged || others.length === 0)
        return { x: x, y: y };

    var bestX = x;
    var bestXDist = snapDist + 1;
    var bestY = y;
    var bestYDist = snapDist + 1;

    // Pass 1: snap to adjacent (touching) edges first so monitors never stick on top of each other.
    for (var j = 0; j < others.length; j++) {
        var o = others[j];
        var nearVertBand = y + dragged.h >= o.y - snapDist && y <= o.y + o.h + snapDist;
        var nearHorizBand = x + dragged.w >= o.x - snapDist && x <= o.x + o.w + snapDist;

        if (nearVertBand) {
            var xEdgeCandidates = [o.x + o.w, o.x - dragged.w];
            for (var xe = 0; xe < xEdgeCandidates.length; xe++) {
                var dxEdge = Math.abs(x - xEdgeCandidates[xe]);
                if (dxEdge < bestXDist) {
                    bestXDist = dxEdge;
                    bestX = xEdgeCandidates[xe];
                }
            }
        }

        if (nearHorizBand) {
            var yEdgeCandidates = [o.y + o.h, o.y - dragged.h];
            for (var ye = 0; ye < yEdgeCandidates.length; ye++) {
                var dyEdge = Math.abs(y - yEdgeCandidates[ye]);
                if (dyEdge < bestYDist) {
                    bestYDist = dyEdge;
                    bestY = yEdgeCandidates[ye];
                }
            }
        }
    }

    // Pass 2: snap orthogonal edge alignments only along non-overlapping axes.
    for (var k = 0; k < others.length; k++) {
        var p = others[k];
        var horizClear = bestX + dragged.w <= p.x || bestX >= p.x + p.w;
        var vertClear = bestY + dragged.h <= p.y || bestY >= p.y + p.h;

        if (horizClear) {
            var yAlignCandidates = [
                p.y,
                p.y + p.h - dragged.h,
                Math.round(p.y + (p.h - dragged.h) / 2)
            ];
            for (var ya = 0; ya < yAlignCandidates.length; ya++) {
                var dyAlign = Math.abs(y - yAlignCandidates[ya]);
                if (dyAlign < bestYDist) {
                    bestYDist = dyAlign;
                    bestY = yAlignCandidates[ya];
                }
            }
        }

        if (vertClear) {
            var xAlignCandidates = [
                p.x,
                p.x + p.w - dragged.w,
                Math.round(p.x + (p.w - dragged.w) / 2)
            ];
            for (var xa = 0; xa < xAlignCandidates.length; xa++) {
                var dxAlign = Math.abs(x - xAlignCandidates[xa]);
                if (dxAlign < bestXDist) {
                    bestXDist = dxAlign;
                    bestX = xAlignCandidates[xa];
                }
            }
        }
    }

    if (_overlapsAny(bestX, bestY, dragged.w, dragged.h, others))
        return { x: x, y: y };

    return { x: bestX, y: bestY };
}

function resolveMonitorDropPosition(draggedName, rawX, rawY, monitors, threshold) {
    var snapDist = threshold !== undefined ? threshold : 120;
    var peers = _extractDragPeers(draggedName, monitors || []);
    var dragged = peers.dragged;
    var others = peers.others;

    var rx = Math.round(rawX);
    var ry = Math.round(rawY);
    if (!dragged || others.length === 0)
        return { x: rx, y: ry };

    if (!_overlapsAny(rx, ry, dragged.w, dragged.h, others) && _touchesAny(rx, ry, dragged.w, dragged.h, others))
        return { x: rx, y: ry };

    var best = null;
    var bestDistSq = Infinity;

    function consider(cx, cy) {
        if (_overlapsAny(cx, cy, dragged.w, dragged.h, others))
            return false;
        if (!_touchesAny(cx, cy, dragged.w, dragged.h, others))
            return false;
        var dx = cx - rx;
        var dy = cy - ry;
        var d2 = dx * dx + dy * dy;
        if (d2 < bestDistSq) {
            bestDistSq = d2;
            best = { x: cx, y: cy };
        }
        return true;
    }

    for (var i = 0; i < others.length; i++) {
        var o = others[i];
        var minYOv = _minEdgeOverlap(dragged.h, o.h);
        var yMin = o.y - dragged.h + minYOv;
        var yMax = o.y + o.h - minYOv;
        var clampedY = Math.max(yMin, Math.min(yMax, ry));
        var yAligns = [o.y, o.y + o.h - dragged.h, Math.round(o.y + (o.h - dragged.h) / 2)];
        var snappedY = Math.max(yMin, Math.min(yMax, _snapAxisValue(clampedY, yAligns, snapDist)));

        var sideXs = [o.x + o.w, o.x - dragged.w];
        for (var sx = 0; sx < sideXs.length; sx++) {
            var cx = sideXs[sx];
            if (!consider(cx, snappedY)) {
                var fallbacksY = [clampedY, o.y, o.y + o.h - dragged.h, Math.round(o.y + (o.h - dragged.h) / 2), yMin, yMax];
                for (var bi = 0; bi < others.length; bi++) {
                    if (bi === i)
                        continue;
                    fallbacksY.push(others[bi].y - dragged.h);
                    fallbacksY.push(others[bi].y + others[bi].h);
                }
                for (var fy = 0; fy < fallbacksY.length; fy++) {
                    var candY = fallbacksY[fy];
                    if (candY >= yMin && candY <= yMax)
                        consider(cx, candY);
                }
            }
        }

        var minXOv = _minEdgeOverlap(dragged.w, o.w);
        var xMin = o.x - dragged.w + minXOv;
        var xMax = o.x + o.w - minXOv;
        var clampedX = Math.max(xMin, Math.min(xMax, rx));
        var xAligns = [o.x, o.x + o.w - dragged.w, Math.round(o.x + (o.w - dragged.w) / 2)];
        var snappedX = Math.max(xMin, Math.min(xMax, _snapAxisValue(clampedX, xAligns, snapDist)));

        var sideYs = [o.y + o.h, o.y - dragged.h];
        for (var sy = 0; sy < sideYs.length; sy++) {
            var cy = sideYs[sy];
            if (!consider(snappedX, cy)) {
                var fallbacksX = [clampedX, o.x, o.x + o.w - dragged.w, Math.round(o.x + (o.w - dragged.w) / 2), xMin, xMax];
                for (var bj = 0; bj < others.length; bj++) {
                    if (bj === i)
                        continue;
                    fallbacksX.push(others[bj].x - dragged.w);
                    fallbacksX.push(others[bj].x + others[bj].w);
                }
                for (var fx = 0; fx < fallbacksX.length; fx++) {
                    var candX = fallbacksX[fx];
                    if (candX >= xMin && candX <= xMax)
                        consider(candX, cy);
                }
            }
        }
    }

    return best || { x: dragged.x, y: dragged.y };
}

function normalizeMonitorPositions(positionsMap, monitors, overrides) {
    var hasLockedEnabled = false;
    var minX = Infinity;
    var minY = Infinity;
    for (var i = 0; i < monitors.length; i++) {
        var m = monitors[i];
        if (m.disabled)
            continue;
        if (overrides && getMonitorOverrideInfo(overrides, m).overridden)
            hasLockedEnabled = true;
        var pos = positionsMap[m.name] || { x: m.x, y: m.y };
        minX = Math.min(minX, Math.round(pos.x));
        minY = Math.min(minY, Math.round(pos.y));
    }
    if (!isFinite(minX) || hasLockedEnabled)
        minX = 0;
    if (!isFinite(minY) || hasLockedEnabled)
        minY = 0;

    var out = {};
    for (var j = 0; j < monitors.length; j++) {
        var mon = monitors[j];
        if (mon.disabled)
            continue;
        var p = positionsMap[mon.name] || { x: mon.x, y: mon.y };
        out[mon.name] = {
            x: Math.round(p.x) - minX,
            y: Math.round(p.y) - minY
        };
    }
    return out;
}

function hasLayoutChanges(draftPositions, monitors, overrides) {
    if (!monitors || monitors.length === 0)
        return false;
    var origMap = {};
    var nextMap = {};
    for (var i = 0; i < monitors.length; i++) {
        var m = monitors[i];
        if (m.disabled)
            continue;
        origMap[m.name] = { x: Math.round(m.x), y: Math.round(m.y) };
        var d = draftPositions && draftPositions[m.name];
        nextMap[m.name] = d ? { x: Math.round(d.x), y: Math.round(d.y) } : { x: Math.round(m.x), y: Math.round(m.y) };
    }
    var normOrig = normalizeMonitorPositions(origMap, monitors, overrides);
    var normNext = normalizeMonitorPositions(nextMap, monitors, overrides);
    for (var j = 0; j < monitors.length; j++) {
        var mon = monitors[j];
        if (mon.disabled)
            continue;
        var a = normOrig[mon.name];
        var b = normNext[mon.name];
        if (!a || !b)
            continue;
        if (a.x !== b.x || a.y !== b.y)
            return true;
    }
    return false;
}
