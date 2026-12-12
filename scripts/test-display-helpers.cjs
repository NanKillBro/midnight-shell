const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { test } = require("node:test");
const vm = require("node:vm");

const root = path.resolve(__dirname, "..");
const scriptPath = path.join(root, "utils/scripts/displayhelpers.js");
const rawSrc = fs.readFileSync(scriptPath, "utf8").replace(/^\s*\.pragma\s+library\s*/m, "");
const ctx = vm.createContext(Object.create(null));
vm.runInContext(rawSrc, ctx, { filename: scriptPath, timeout: 1000 });

function native(v) {
    return JSON.parse(JSON.stringify(v));
}

test("parseMonitorsJson extracts hardware capabilities, modes, 10-bit format and managed overlays", () => {
    const sampleJson = JSON.stringify([
        {
            id: 1,
            name: "DP-1",
            description: "LG UltraGear 27GP850",
            make: "LG",
            model: "27GP850",
            serial: "123",
            width: 2560,
            height: 1440,
            refreshRate: 165.0,
            x: 1920,
            y: 0,
            scale: 1.25,
            transform: 0,
            focused: false,
            disabled: false,
            vrr: true,
            mirrorOf: "none",
            currentFormat: "XRGB2101010",
            availableModes: ["2560x1440@165.00Hz", "2560x1440@144.00Hz", "2560x1440@60.00Hz", "1920x1080@120.00Hz"],
            colorManagementPreset: "hdr",
            sdrBrightness: 1.2,
            sdrSaturation: 1.05,
            hardwareDetails: { backend: "drm", hdr: true, chroma: true, bt2020: true, vrrCapable: true }
        },
        {
            id: 0,
            name: "eDP-1",
            description: "AU Optronics 0xD1ED",
            width: 1920,
            height: 1080,
            refreshRate: 120.213,
            x: 0,
            y: 0,
            scale: 1,
            transform: 0,
            focused: true,
            disabled: false,
            vrr: false,
            mirrorOf: "none",
            currentFormat: "XRGB8888",
            availableModes: ["1920x1080@120.21Hz"],
            colorManagementPreset: "srgb",
            sdrBrightness: 1,
            sdrSaturation: 1,
            hardwareDetails: { backend: "drm", hdr: false, chroma: true, bt2020: false, vrrCapable: true }
        }
    ]);

    const managed = {
        "DP-1": { output: "DP-1", vrr: 2, scale: "auto", sdr_eotf: "gamma22" }
    };

    const mons = native(ctx.parseMonitorsJson(sampleJson, managed));
    assert.equal(mons.length, 2);
    // Sorted by x ascending
    assert.equal(mons[0].name, "eDP-1");
    assert.equal(mons[1].name, "DP-1");

    assert.equal(mons[0].vrrCapable, true);
    assert.equal(mons[0].hdrCapable, false);
    assert.equal(mons[0].bitdepth, 8);
    assert.equal(mons[0].vrrMode, -1); // inherit global default
    assert.equal(mons[0].modeGroups.length, 1);
    assert.equal(mons[0].modeGroups[0].rates.length, 1);

    assert.equal(mons[1].hdrCapable, true);
    assert.equal(mons[1].bitdepth, 10);
    assert.equal(mons[1].vrrMode, 2);
    assert.equal(mons[1].scaleAuto, true);
    assert.equal(mons[1].sdrEotf, "gamma22");
    assert.equal(mons[1].modeGroups.length, 2);
    assert.equal(mons[1].modeGroups[0].resKey, "2560x1440");
    assert.equal(mons[1].modeGroups[0].rates.length, 3);
    assert.equal(mons[1].modeGroups[0].rates[0].refresh, 165);
});

test("parseUserLuaOverrides detects Option A global & monitor overrides and ignores comments", () => {
    const userLua = `
-- Commented out options must NOT trigger overrides:
-- hl.config({ general = { allow_tearing = true } })
--[[
hl.monitor({
  output = "HDMI-A-1",
  mode = "1920x1080@60",
})
]]
hl.window_rule({
  match = { class = "zen--nightly" },
  opacity = "1.0 override",
})
hl.config({
  render = {
    direct_scanout = 2,
  },
  misc = {
    vrr = 2,
  },
})
hl.monitor({
  output = "desc:AU Optronics 0xD1ED",
  mode = "1920x1080@120",
})
`;
    const ov = native(ctx.parseUserLuaOverrides(userLua));
    assert.equal(ov.hasMonitorsRequire, false);
    assert.equal(ctx.isGlobalOverridden(ov, "render:direct_scanout"), true);
    assert.equal(ctx.isGlobalOverridden(ov, "misc:vrr"), true);
    assert.equal(ctx.isGlobalOverridden(ov, "general:allow_tearing"), false);
    assert.equal(ctx.isGlobalOverridden(ov, "xwayland:force_zero_scaling"), false);

    const edpInfo = native(ctx.getMonitorOverrideInfo(ov, { name: "eDP-1", description: "AU Optronics 0xD1ED" }));
    assert.equal(edpInfo.overridden, true);
    assert.equal(edpInfo.matchedOutput, "desc:AU Optronics 0xD1ED");

    const hdmiInfo = native(ctx.getMonitorOverrideInfo(ov, { name: "HDMI-A-1", description: "Dell U2723QE" }));
    assert.equal(hdmiInfo.overridden, false);
});

test("ensureRequireInUserLua prepends pcall(require) before manual rules and is idempotent", () => {
    const orig = 'hl.config({\n  misc = { vrr = 2 },\n})\n';
    const first = native(ctx.ensureRequireInUserLua(orig));
    assert.equal(first.changed, true);
    assert.ok(first.content.indexOf('pcall(require, "hypr-monitors")') < first.content.indexOf("hl.config"));

    const second = native(ctx.ensureRequireInUserLua(first.content));
    assert.equal(second.changed, false);
    assert.equal(second.content, first.content);
});

test("generateManagedMonitorsLua skips user-overridden entries and round-trips cleanly", () => {
    const managedMons = {
        "DP-1": {
            output: "DP-1",
            mode: "2560x1440@165.00",
            position: "1920x0",
            scale: 1.25,
            vrr: 2,
            bitdepth: 10,
            cm: "hdr",
            sdrbrightness: 1.25
        },
        "eDP-1": {
            output: "eDP-1",
            mode: "1920x1080@120.21",
            position: "0x0",
            scale: 1
        }
    };
    const managedGlobals = {
        "render:direct_scanout": 1,
        "general:allow_tearing": true,
        "xwayland:force_zero_scaling": true
    };
    const overrides = native(ctx.parseUserLuaOverrides(`
hl.config({ render = { direct_scanout = 2 } })
hl.monitor({ output = "eDP-1", mode = "preferred" })
`));

    const lua = ctx.generateManagedMonitorsLua(managedMons, managedGlobals, overrides);
    assert.ok(lua.includes('output = "DP-1"'));
    assert.ok(!lua.includes('output = "eDP-1"'));
    assert.ok(!lua.includes("direct_scanout"));
    assert.ok(lua.includes("allow_tearing = true"));
    assert.ok(lua.includes("force_zero_scaling = true"));

    const reparsed = native(ctx.parseManagedMonitorsLua(lua));
    assert.equal(reparsed.monitors["DP-1"].vrr, 2);
    assert.equal(reparsed.monitors["DP-1"].bitdepth, 10);
    assert.equal(reparsed.monitors["DP-1"].cm, "hdr");
    assert.equal(reparsed.globals["general:allow_tearing"], true);
    assert.equal(reparsed.globals["xwayland:force_zero_scaling"], true);
});

test("effectiveLogicalSize, snapMonitorPosition and normalizeMonitorPositions handle scale and rotation", () => {
    const mons = [
        { name: "eDP-1", width: 1920, height: 1080, scale: 1, transform: 0, x: 0, y: 0, disabled: false },
        { name: "DP-1", width: 2560, height: 1440, scale: 1.25, transform: 1, x: 1920, y: 0, disabled: false }
    ];

    // Portrait 90 deg at 1.25x: 1440/1.25 = 1152 wide, 2560/1.25 = 2048 tall
    const sz = native(ctx.effectiveLogicalSize(mons[1]));
    assert.deepEqual(sz, { width: 1152, height: 2048 });

    // Drag DP-1 close to left edge of eDP-1 (x = -1120 vs exact -1152, y = 30 vs exact 0)
    const snapped = native(ctx.snapMonitorPosition("DP-1", -1120, 30, mons, 120));
    assert.deepEqual(snapped, { x: -1152, y: 0 });

    // Normalize shifts leftmost monitor back to x = 0
    const norm = native(ctx.normalizeMonitorPositions({ "eDP-1": { x: 0, y: 0 }, "DP-1": snapped }, mons));
    assert.deepEqual(norm, {
        "eDP-1": { x: 1152, y: 0 },
        "DP-1": { x: 0, y: 0 }
    });
});

test("snapMonitorPosition avoids sticking on top of another monitor and snaps cleanly to all 4 edges", () => {
    const mons = [
        { name: "eDP-1", width: 1920, height: 1080, scale: 1, transform: 0, x: 0, y: 0, disabled: false },
        { name: "DP-1", width: 1920, height: 1080, scale: 1, transform: 0, x: 1920, y: 0, disabled: false }
    ];

    // Dragging across the center of eDP-1 must NOT glue DP-1 to (0, 0)
    const crossing = native(ctx.snapMonitorPosition("DP-1", 40, 25, mons, 120));
    assert.deepEqual(crossing, { x: 40, y: 25 });
    assert.equal(ctx.hasMonitorOverlap("DP-1", crossing.x, crossing.y, mons), true);

    // Dragging near top edge of eDP-1 snaps flush above and aligns X
    const above = native(ctx.snapMonitorPosition("DP-1", 35, -1040, mons, 120));
    assert.deepEqual(above, { x: 0, y: -1080 });
    assert.equal(ctx.hasMonitorOverlap("DP-1", above.x, above.y, mons), false);

    // Dragging near bottom edge of eDP-1 snaps flush below and aligns X
    const below = native(ctx.snapMonitorPosition("DP-1", -40, 1020, mons, 120));
    assert.deepEqual(below, { x: 0, y: 1080 });
});

test("resolveMonitorDropPosition eliminates overlap and floating gaps while preserving valid offsets", () => {
    const mons = [
        { name: "eDP-1", width: 1920, height: 1080, scale: 1, transform: 0, x: 0, y: 0, disabled: false },
        { name: "DP-1", width: 1920, height: 1080, scale: 1, transform: 0, x: 1920, y: 0, disabled: false }
    ];

    // Dropped partially overlapping left side of eDP-1 -> resolves flush to left edge, Y aligned
    const leftResolved = native(ctx.resolveMonitorDropPosition("DP-1", -1500, 35, mons, 120));
    assert.deepEqual(leftResolved, { x: -1920, y: 0 });

    // Dropped with a 180px gap on the right and intentional 300px vertical offset -> closes gap, keeps Y offset
    const rightResolved = native(ctx.resolveMonitorDropPosition("DP-1", 2100, 300, mons, 120));
    assert.deepEqual(rightResolved, { x: 1920, y: 300 });

    // Already touching and non-overlapping -> kept unchanged
    const valid = native(ctx.resolveMonitorDropPosition("DP-1", 1920, 240, mons, 120));
    assert.deepEqual(valid, { x: 1920, y: 240 });

    // 3-monitor layout: dropping DP-2 over DP-1 resolves without overlapping eDP-1 or DP-1
    const three = [
        { name: "eDP-1", width: 1920, height: 1080, scale: 1, transform: 0, x: 0, y: 0, disabled: false },
        { name: "DP-1", width: 1920, height: 1080, scale: 1, transform: 0, x: 1920, y: 0, disabled: false },
        { name: "DP-2", width: 1920, height: 1080, scale: 1, transform: 0, x: 3840, y: 0, disabled: false }
    ];
    const thirdResolved = native(ctx.resolveMonitorDropPosition("DP-2", 1800, -500, three, 120));
    assert.equal(ctx.hasMonitorOverlap("DP-2", thirdResolved.x, thirdResolved.y, three), false);
});

test("computeCanvasLayout reserves drag room for multi-monitor setups and projectMonitorsToCanvas freezes camera", () => {
    const two = [
        { name: "eDP-1", width: 1920, height: 1080, scale: 1, transform: 0, x: 0, y: 0, disabled: false },
        { name: "DP-1", width: 1920, height: 1080, scale: 1, transform: 0, x: 1920, y: 0, disabled: false }
    ];
    const layout = native(ctx.computeCanvasLayout(two, 640, 280, 24));
    // Vertical margin above and below tiles should be at least 70% of tile height for easy vertical dragging
    assert.ok(layout.rects["eDP-1"].y >= layout.rects["eDP-1"].height * 0.65);

    // Moving DP-1 with frozen camera leaves eDP-1 rect completely unchanged
    const moved = [
        two[0],
        Object.assign({}, two[1], { x: 1920, y: 1080 })
    ];
    const frozen = native(ctx.projectMonitorsToCanvas(moved, layout.scale, layout.offsetX, layout.offsetY));
    assert.deepEqual(frozen.rects["eDP-1"], layout.rects["eDP-1"]);
    assert.ok(frozen.rects["DP-1"].y > layout.rects["DP-1"].y);
});

test("normalizeMonitorPositions preserves locked monitor coordinates and hasLayoutChanges detects no-op drags", () => {
    const mons = [
        { name: "eDP-1", description: "Laptop", width: 1920, height: 1080, scale: 1, transform: 0, x: 0, y: 0, disabled: false },
        { name: "DP-1", description: "External", width: 1920, height: 1080, scale: 1, transform: 0, x: 1920, y: 0, disabled: false }
    ];
    const overrides = native(ctx.parseUserLuaOverrides('hl.monitor({ output = "eDP-1", mode = "1920x1080@120" })'));

    // With eDP-1 locked at (0, 0), dragging DP-1 to (-1920, 0) keeps negative coordinate instead of shifting locked eDP-1
    const normLocked = native(ctx.normalizeMonitorPositions({ "eDP-1": { x: 0, y: 0 }, "DP-1": { x: -1920, y: 0 } }, mons, overrides));
    assert.deepEqual(normLocked, {
        "eDP-1": { x: 0, y: 0 },
        "DP-1": { x: -1920, y: 0 }
    });

    // Dragging DP-1 back to its original position reports no layout changes
    assert.equal(ctx.hasLayoutChanges({ "DP-1": { x: 1920, y: 0 } }, mons, null), false);
    assert.equal(ctx.hasLayoutChanges({ "DP-1": { x: -1920, y: 0 } }, mons, null), true);
});

test("parseDescriptionsJson reads live global options and preserves defaults", () => {
    const sample = JSON.stringify([
        { name: "render:direct_scanout", current: 2, default: 0 },
        { name: "misc:vrr", current: 2, default: 0 },
        { name: "xwayland:force_zero_scaling", current: true, default: false }
    ]);
    const parsed = native(ctx.parseDescriptionsJson(sample));
    assert.equal(parsed["render:direct_scanout"].value, 2);
    assert.equal(parsed["misc:vrr"].value, 2);
    assert.equal(parsed["xwayland:force_zero_scaling"].value, true);
    assert.equal(parsed["general:allow_tearing"].value, false);
});
