const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { test } = require("node:test");
const vm = require("node:vm");

const root = path.resolve(__dirname, "..");
const scriptPath = path.join(root, "utils/scripts/batteryhelpers.js");
const ctx = vm.createContext(Object.create(null));
vm.runInContext(fs.readFileSync(scriptPath, "utf8"), ctx, { filename: scriptPath, timeout: 1000 });

function native(v) {
    return JSON.parse(JSON.stringify(v));
}

test("extractMac parses colon, underscore and dash MAC addresses", () => {
    assert.equal(ctx.extractMac("AA:bb:CC:11:22:33"), "AA:BB:CC:11:22:33");
    assert.equal(ctx.extractMac("/org/bluez/hci0/dev_aa_bb_cc_11_22_33"), "AA:BB:CC:11:22:33");
    assert.equal(ctx.extractMac("hid-12-34-56-78-9a-bc-battery"), "12:34:56:78:9A:BC");
    assert.equal(ctx.extractMac("/sys/devices/pci0000/BAT1"), "");
});

test("mergeAccessories combines Bluetooth and UPower without duplicates", () => {
    const bt = [
        {
            name: "WH-1000XM5",
            address: "AA:BB:CC:11:22:33",
            icon: "headphones",
            connected: true,
            batteryAvailable: true,
            battery: 0.72
        },
        {
            name: "Disconnected Buds",
            address: "11:22:33:44:55:66",
            icon: "headphones",
            connected: false,
            batteryAvailable: true,
            battery: 0.9
        },
        {
            name: "Keychron K2",
            address: "DE:AD:BE:EF:00:01",
            icon: "keyboard",
            connected: true,
            batteryAvailable: true,
            battery: 0.45
        }
    ];

    const upower = [
        {
            model: "L21C4PC0",
            nativePath: "BAT1",
            icon: "devices_other",
            isLaptopBattery: true,
            isLinePower: false,
            isPresent: true,
            percentage: 0.8,
            charging: false,
            fullyCharged: false
        },
        {
            model: "ACAD",
            nativePath: "ACAD",
            icon: "devices_other",
            isLaptopBattery: false,
            isLinePower: true,
            isPresent: true,
            percentage: 1,
            charging: false,
            fullyCharged: false
        },
        // Duplicate of WH-1000XM5 via BlueZ MAC — should merge charging=true into BT item
        {
            model: "WH-1000XM5",
            nativePath: "/org/bluez/hci0/dev_AA_BB_CC_11_22_33",
            icon: "headphones",
            isLaptopBattery: false,
            isLinePower: false,
            isPresent: true,
            percentage: 0.7,
            charging: true,
            fullyCharged: false
        },
        // Duplicate of Keychron K2 via model name
        {
            model: "Keychron K2",
            nativePath: "hidpp_battery_0",
            icon: "keyboard",
            isLaptopBattery: false,
            isLinePower: false,
            isPresent: true,
            percentage: 0.45,
            charging: false,
            fullyCharged: true
        },
        // Non-BT wireless mouse
        {
            model: "Logitech G Pro",
            nativePath: "hidpp_battery_1",
            icon: "mouse",
            isLaptopBattery: false,
            isLinePower: false,
            isPresent: true,
            percentage: 0.15,
            charging: false,
            fullyCharged: false
        },
        // Excluded peripheral
        {
            model: "Ignored Device",
            nativePath: "hidpp_battery_2",
            icon: "mouse",
            isLaptopBattery: false,
            isLinePower: false,
            isPresent: true,
            percentage: 0.5,
            charging: false,
            fullyCharged: false
        }
    ];

    const merged = native(ctx.mergeAccessories(bt, upower, ["Ignored Device"]));
    assert.equal(merged.length, 3);
    assert.deepEqual(
        merged.map(d => d.name),
        ["Keychron K2", "Logitech G Pro", "WH-1000XM5"]
    );

    const k2 = merged[0];
    assert.equal(k2.source, "bluetooth");
    assert.equal(k2.fullyCharged, true);
    assert.equal(k2.percentage, 0.45);

    const mouse = merged[1];
    assert.equal(mouse.source, "peripheral");
    assert.equal(mouse.icon, "mouse");
    assert.equal(mouse.percentage, 0.15);

    const xm5 = merged[2];
    assert.equal(xm5.source, "bluetooth");
    assert.equal(xm5.charging, true);
    assert.equal(xm5.percentage, 0.72);
});

test("idle action classification and timeout lookup match shell schema", () => {
    const timeouts = [
        { enabled: true, timeout: 180, idleAction: "lock" },
        { enabled: true, timeout: 300, idleAction: "dpms off", returnAction: "dpms on" },
        { enabled: true, timeout: 600, idleAction: ["suspendThenHibernate"] }
    ];

    assert.equal(ctx.findTimeoutIndex(timeouts, "lock"), 0);
    assert.equal(ctx.findTimeoutIndex(timeouts, "dpms"), 1);
    assert.equal(ctx.findTimeoutIndex(timeouts, "sleep"), 2);

    assert.deepEqual(native(ctx.getTimeoutState(timeouts, "dpms")), {
        index: 1,
        found: true,
        enabled: true,
        timeout: 300,
        rawTimeout: 300,
        sleepAction: ""
    });

    assert.deepEqual(native(ctx.getTimeoutState(timeouts, "sleep")), {
        index: 2,
        found: true,
        enabled: true,
        timeout: 600,
        rawTimeout: 600,
        sleepAction: "suspendThenHibernate"
    });

    const disabledSleep = [
        { enabled: false, timeout: 900, idleAction: ["systemctl", "suspend"] }
    ];
    const st = native(ctx.getTimeoutState(disabledSleep, "sleep"));
    assert.equal(st.found, true);
    assert.equal(st.enabled, false);
    assert.equal(st.timeout, 0);
    assert.equal(st.sleepAction, "suspend");
});

test("power profile slider mapping handles 3-stop and 2-stop devices", () => {
    assert.equal(ctx.profileToSliderValue(0, true), 0);
    assert.equal(ctx.profileToSliderValue(1, true), 0.5);
    assert.equal(ctx.profileToSliderValue(2, true), 1);

    assert.equal(ctx.sliderValueToProfile(0.0, true), 0);
    assert.equal(ctx.sliderValueToProfile(0.24, true), 0);
    assert.equal(ctx.sliderValueToProfile(0.5, true), 1);
    assert.equal(ctx.sliderValueToProfile(0.75, true), 2);
    assert.equal(ctx.sliderValueToProfile(1.0, true), 2);

    assert.equal(ctx.profileToSliderValue(0, false), 0);
    assert.equal(ctx.profileToSliderValue(1, false), 1);
    assert.equal(ctx.sliderValueToProfile(0.3, false), 0);
    assert.equal(ctx.sliderValueToProfile(0.6, false), 1);
});

test("formatDurationParts splits seconds cleanly", () => {
    assert.deepEqual(native(ctx.formatDurationParts(90061)), { days: 1, hours: 1, minutes: 1, seconds: 1 });
    assert.deepEqual(native(ctx.formatDurationParts(300)), { days: 0, hours: 0, minutes: 5, seconds: 0 });
    assert.deepEqual(native(ctx.formatDurationParts(0)), { days: 0, hours: 0, minutes: 0, seconds: 0 });
});
