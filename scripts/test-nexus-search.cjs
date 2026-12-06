const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { test } = require("node:test");
const vm = require("node:vm");

const root = path.resolve(__dirname, "..");
const scriptPath = path.join(root, "utils/scripts/nexussearch.js");
const searchCtx = vm.createContext(Object.create(null));
vm.runInContext(fs.readFileSync(scriptPath, "utf8"), searchCtx, { filename: scriptPath, timeout: 1000 });

function native(value) {
    return JSON.parse(JSON.stringify(value));
}

function search(entries, query, devMode = false, limit = 40) {
    return native(searchCtx.searchEntries(entries, query, devMode, limit));
}

const sampleEntries = [
    {
        pageIdx: 0,
        subPages: [],
        kind: "page",
        label: "Wallpaper & style",
        description: "Wallpaper, fonts, colours",
        breadcrumb: "",
        developerOnly: false,
        keywords: "wallpaper style theme dark light transparency"
    },
    {
        pageIdx: 2,
        subPages: [],
        kind: "page",
        label: "Shell Tokens",
        description: "Modify interface spacing, rounding, and sizing",
        breadcrumb: "",
        developerOnly: true,
        keywords: "tokens rounding spacing padding font sizes"
    },
    {
        pageIdx: 2,
        subPages: [1],
        kind: "subpage",
        label: "Rounding & Spacing",
        description: "Adjust outer margins, paddings, and corner rounding",
        breadcrumb: "Shell Tokens",
        developerOnly: true,
        keywords: "corner radius margin padding"
    },
    {
        pageIdx: 9,
        subPages: [2, 11],
        kind: "subpage",
        label: "Clock",
        description: "Bar clock date, icon, seconds and calendar hover popout",
        breadcrumb: "Panels › Taskbar",
        developerOnly: false,
        keywords: "bar clock date seconds calendar"
    },
    {
        pageIdx: 1,
        subPages: [1],
        kind: "subpage",
        label: "Desktop clock",
        description: "Enable desktop clock, invert colors, background, blur, shadow",
        breadcrumb: "Background elements",
        developerOnly: false,
        keywords: "clock time desktop widget blur shadow"
    },
    {
        pageIdx: 12,
        subPages: [2],
        kind: "subpage",
        label: "Game mode",
        description: "Auto-enable, Hyprland overrides, controller wake and VRAM boost",
        breadcrumb: "Services",
        developerOnly: false,
        keywords: "game mode gaming animations blur joywake"
    },
    {
        pageIdx: 12,
        subPages: [2],
        kind: "setting",
        label: "Focused VRAM boost",
        description: "Prioritize focused window VRAM on discrete GPU",
        breadcrumb: "Services › Game mode",
        developerOnly: false,
        keywords: "vram boost dmem gpu gaming performance"
    }
];

test("empty or whitespace query returns no results", () => {
    assert.deepEqual(search(sampleEntries, ""), []);
    assert.deepEqual(search(sampleEntries, "   \t\n  "), []);
    assert.deepEqual(search(sampleEntries, null), []);
});

test("exact label match ranks above prefix and description matches", () => {
    const res = search(sampleEntries, "clock");
    assert.equal(res[0].label, "Clock");
    assert.equal(res[1].label, "Desktop clock");
});

test("case-insensitive multi-word query matches across label, breadcrumb and keywords", () => {
    const res = search(sampleEntries, "BAR CLOCK");
    assert.equal(res.length, 1);
    assert.equal(res[0].label, "Clock");
    assert.deepEqual(res[0].subPages, [2, 11]);

    const vramRes = search(sampleEntries, "vram gpu");
    assert.equal(vramRes[0].label, "Focused VRAM boost");
    assert.equal(vramRes[0].pageIdx, 12);
    assert.deepEqual(vramRes[0].subPages, [2]);
});

test("developerOnly entries are hidden unless developerMode is enabled", () => {
    const hidden = search(sampleEntries, "rounding", false);
    assert.equal(hidden.length, 0);

    const visible = search(sampleEntries, "rounding", true);
    assert.ok(visible.length >= 2);
    assert.equal(visible[0].label, "Rounding & Spacing");
    assert.deepEqual(visible[0].subPages, [1]);
});

test("fuzzy matching handles compact abbreviations without matching nonsense", () => {
    const res = search(sampleEntries, "wlpp");
    assert.ok(res.some(e => e.label === "Wallpaper & style"));

    const none = search(sampleEntries, "zzzznotasetting");
    assert.deepEqual(none, []);
});

test("result limit caps returned array cleanly", () => {
    const res = search(sampleEntries, "o", true, 2);
    assert.equal(res.length, 2);
});

test("stacksEqual and isActiveEntry accurately match page and sub-page paths", () => {
    assert.equal(searchCtx.stacksEqual([], []), true);
    assert.equal(searchCtx.stacksEqual([2, 11], [2, 11]), true);
    assert.equal(searchCtx.stacksEqual([2, 11], [2, 12]), false);
    assert.equal(searchCtx.stacksEqual([2], [2, 11]), false);

    assert.equal(searchCtx.isActiveEntry({ pageIdx: 9, subPages: [2, 11] }, 9, [2, 11]), true);
    assert.equal(searchCtx.isActiveEntry({ pageIdx: 9, subPages: [2, 11] }, 9, [2]), false);
    assert.equal(searchCtx.isActiveEntry({ pageIdx: 9, subPages: [2, 11] }, 12, [2, 11]), false);
});

test("SearchRegistry targets are valid against PageRegistry and PageCompRegistry", () => {
    const pageRegSrc = fs.readFileSync(path.join(root, "modules/nexus/PageRegistry.qml"), "utf8");
    const compRegSrc = fs.readFileSync(path.join(root, "modules/nexus/PageCompRegistry.qml"), "utf8");
    const searchRegSrc = fs.readFileSync(path.join(root, "modules/nexus/SearchRegistry.qml"), "utf8");

    // Count active (uncommented) page entries in PageRegistry.qml
    const cleanedPageReg = pageRegSrc.replace(/\/\/.*$/gm, "");
    const pageCount = (cleanedPageReg.match(/category:\s*"[^"]+"/g) || []).length;
    assert.ok(pageCount > 0, "Expected pages in PageRegistry.qml");

    // Parse Component entries inside pageComps in PageCompRegistry.qml
    const pageCompsStart = compRegSrc.indexOf("readonly property list<Component> pageComps:");
    const pageCompsEnd = compRegSrc.indexOf("readonly property Component placeholderComp:");
    assert.ok(pageCompsStart >= 0 && pageCompsEnd > pageCompsStart);
    const pageCompsBody = compRegSrc.slice(pageCompsStart, pageCompsEnd);

    // Split top-level Component blocks in pageComps
    const lines = pageCompsBody.split("\n");
    const subPageCounts = [];
    let inTopComp = false;
    let depth = 0;
    let nestedComps = 0;
    for (const line of lines) {
        const trimmed = line.trim();
        if (!inTopComp && trimmed === "Component {") {
            inTopComp = true;
            depth = 1;
            nestedComps = 0;
            continue;
        }
        if (inTopComp) {
            if (trimmed === "Component {")
                nestedComps++;
            for (const ch of trimmed) {
                if (ch === "{") depth++;
                else if (ch === "}") depth--;
            }
            if (depth === 0) {
                subPageCounts.push(nestedComps);
                inTopComp = false;
            }
        }
    }

    assert.equal(subPageCounts.length, pageCount, "PageRegistry and PageCompRegistry page counts must match");

    // Verify every extraEntry in SearchRegistry.qml has valid pageIdx and subPages indices
    const entryMatches = [...searchRegSrc.matchAll(/pageIdx:\s*(\d+),\s*\n\s*subPages:\s*\[([^\]]*)\]/g)];
    assert.ok(entryMatches.length >= 40, `Expected comprehensive extraEntries, got ${entryMatches.length}`);

    for (const m of entryMatches) {
        const pageIdx = Number(m[1]);
        const subPages = m[2].trim() ? m[2].split(",").map(s => Number(s.trim())) : [];
        assert.ok(pageIdx >= 0 && pageIdx < pageCount, `Out-of-bounds pageIdx ${pageIdx}`);
        for (const sub of subPages) {
            assert.ok(
                sub >= 1 && sub < subPageCounts[pageIdx],
                `Invalid subPage index ${sub} for pageIdx ${pageIdx} (max ${subPageCounts[pageIdx] - 1})`
            );
        }
    }
});
