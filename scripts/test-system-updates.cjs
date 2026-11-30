const assert = require("node:assert/strict");
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { test } = require("node:test");
const vm = require("node:vm");

const root = path.resolve(__dirname, "..");
const script = path.join(root, "utils/scripts/systemupdates.js");
const wrapper = path.join(root, "assets/system_updates.sh");
const updates = vm.createContext(Object.create(null));
vm.runInContext(fs.readFileSync(script, "utf8"), updates, { filename: script, timeout: 1000 });

function native(value) {
    return JSON.parse(JSON.stringify(value));
}

function row(name, previousVersion = "", nextVersion = "", source = "packages") {
    return { name, previousVersion, nextVersion, source };
}

function snapshot(sections) {
    return Object.entries(sections).map(([name, value]) => `\x1e${name}\n${value}\n`).join("");
}

function parseSnapshot(text) {
    return native(updates.parseSnapshot(text));
}

function parsePackages(text, source = "packages") {
    return native(updates.parsePackages(text, source));
}

test("package parser reads repository versions including epochs and release suffixes", () => {
    assert.deepEqual(parsePackages(" linux 6.12.1.arch1-1 -> 6.12.2.arch1-1 \n\tlibfoo 2:1.0+git-3 -> 2:1.1+git-1\n"), {
        rows: [row("linux", "6.12.1.arch1-1", "6.12.2.arch1-1"), row("libfoo", "2:1.0+git-3", "2:1.1+git-1")],
        malformed: 0
    });
});

test("package parser reads AUR version rows with their source", () => {
    assert.deepEqual(parsePackages("example-git r120.abc-1 -> r121.def-1\n", "aur"), {
        rows: [row("example-git", "r120.abc-1", "r121.def-1", "aur")],
        malformed: 0
    });
});

test("AUR parser accepts Cachy-Update age suffixes", () => {
    assert.deepEqual(parsePackages("fcitx5-lotus-runit-bin 6.0.3-1 -> 7.0.2-1 [2d15h]\nhyprland-focused-booster 0.1.7-1 -> 0.2.0-1 [14h3m]\n", "aur"), {
        rows: [row("fcitx5-lotus-runit-bin", "6.0.3-1", "7.0.2-1", "aur"), row("hyprland-focused-booster", "0.1.7-1", "0.2.0-1", "aur")],
        malformed: 0
    });
});

test("ignored packages and ignored names do not become rows or malformed lines", () => {
    assert.deepEqual(parsePackages("linux 1 -> 2 [ignored]\n held-git [ignored] \nkept 3 -> 4\n\n"), {
        rows: [row("kept", "3", "4")],
        malformed: 0
    });
});

test("Cachy NoVersion names are accepted for repository and AUR caches", () => {
    for (const source of ["packages", "aur"]) {
        assert.deepEqual(parsePackages("linux\nlib32-mesa\nexample-git\n", source), {
            rows: [row("linux", "", "", source), row("lib32-mesa", "", "", source), row("example-git", "", "", source)],
            malformed: 0
        });
    }
});

test("Flatpak parser preserves multiword application names and optional versions", () => {
    assert.deepEqual(parsePackages("Mozilla Firefox 133.0\nGNOME Application Platform version 47 47.0\nVisual Studio Code\norg.example.App\n", "flatpak"), {
        rows: [
            row("Mozilla Firefox", "", "133.0", "flatpak"),
            row("GNOME Application Platform version 47", "", "47.0", "flatpak"),
            row("Visual Studio Code", "", "", "flatpak"),
            row("org.example.App", "", "", "flatpak")
        ],
        malformed: 0
    });
});

test("Flatpak version-arrow rows retain both versions", () => {
    assert.deepEqual(parsePackages("org.example.App 1.0 -> 2.0", "flatpak"), {
        rows: [row("org.example.App", "1.0", "2.0", "flatpak")],
        malformed: 0
    });
});

test("duplicates keep the first row and handle prototype-like package names", () => {
    assert.deepEqual(parsePackages("linux 1 -> 2\nlinux 2 -> 3\n__proto__\n__proto__\nconstructor\ntoString\n"), {
        rows: [row("linux", "1", "2"), row("__proto__"), row("constructor"), row("toString")],
        malformed: 0
    });
    assert.deepEqual(parsePackages("Mozilla Firefox 133.0\nMozilla Firefox 134.0\n", "flatpak"), {
        rows: [row("Mozilla Firefox", "", "133.0", "flatpak")],
        malformed: 0
    });
});

test("ANSI colors and carriage returns are removed before parsing and deduplication", () => {
    assert.equal(updates.plainText("\x1b[1;31merror\x1b[0m\r\n\x1b[2Kdone"), "error\ndone");
    assert.deepEqual(parsePackages("\x1b[32mlinux\x1b[0m 1 -> \x1b[38;5;123m2\x1b[0m\r\nlinux 1 -> 2\r\nheld 1 -> 2 \x1b[33m[ignored]\x1b[0m\r\n"), {
        rows: [row("linux", "1", "2")],
        malformed: 0
    });
});

test("malformed repository and AUR lines are counted without losing valid rows", () => {
    for (const source of ["packages", "aur"]) {
        assert.deepEqual(parsePackages("good 1 -> 2\nmissing 1 ->\nmissing -> 2\nextra 1 -> 2 junk\nnot a package row\n", source), {
            rows: [row("good", "1", "2", source)],
            malformed: 4
        });
    }
});

test("empty inputs have no rows, malformed lines, cache or timestamp", () => {
    for (const source of ["packages", "aur", "flatpak"]) {
        assert.deepEqual(parsePackages(" \n\r\n\t", source), { rows: [], malformed: 0 });
    }
    for (const text of ["", "ordinary output without section markers\n"]) {
        assert.deepEqual(parseSnapshot(text), { backend: "", timestamp: 0, hasCache: false, rows: [], malformed: 0 });
    }
});

test("snapshot combines source caches in order without deduplicating across sources", () => {
    const text = snapshot({
        flatpak: "Mozilla Firefox 133.0",
        aur: "shared 3 -> 4\naur-git\nbroken row",
        backend: "cachy-update",
        packages: "shared 1 -> 2\nshared 1 -> 2\nheld 1 -> 2 [ignored]\nbad row",
        time: "1732812345"
    });
    assert.deepEqual(parseSnapshot(text), {
        backend: "cachy-update",
        timestamp: 1732812345,
        hasCache: true,
        rows: [row("shared", "1", "2"), row("shared", "3", "4", "aur"), row("aur-git", "", "", "aur"), row("Mozilla Firefox", "", "133.0", "flatpak")],
        malformed: 2
    });
});

test("empty caches differ from absent caches and time alone is not a package cache", () => {
    assert.deepEqual(parseSnapshot(snapshot({ backend: "arch-update", time: "1732812345" })), {
        backend: "arch-update", timestamp: 1732812345, hasCache: false, rows: [], malformed: 0
    });
    for (const source of ["packages", "aur", "flatpak"]) {
        assert.deepEqual(parseSnapshot(snapshot({ [source]: "" })), {
            backend: "", timestamp: 0, hasCache: true, rows: [], malformed: 0
        });
    }
});

test("missing, empty and invalid timestamps normalize to zero without dropping rows", () => {
    for (const time of [undefined, "", "   ", "not-a-timestamp", "NaN", "Infinity", "-Infinity", "1e999", "0", "-1"]) {
        const sections = { packages: "linux" };
        if (time !== undefined)
            sections.time = time;
        const result = parseSnapshot(snapshot(sections));
        assert.equal(result.timestamp, 0, `timestamp ${JSON.stringify(time)}`);
        assert.equal(result.hasCache, true);
        assert.deepEqual(result.rows, [row("linux")]);
    }
});

test("snapshot timestamp uses the first cache line", () => {
    assert.equal(parseSnapshot(snapshot({ time: "1732812345\nignored subsequent line" })).timestamp, 1732812345);
});

test("unknown snapshot sections and incomplete section headers are ignored", () => {
    assert.deepEqual(parseSnapshot(`preamble\n${snapshot({ backend: "untrusted-backend", unknown: "ignored 1 -> 2" })}\x1epackages`), {
        backend: "", timestamp: 0, hasCache: false, rows: [], malformed: 0
    });
});

test("later complete snapshot sections replace earlier copies", () => {
    const text = snapshot({ backend: "cachy-update", packages: "old 1 -> 2" }) + snapshot({ backend: "arch-update", packages: "new 3 -> 4" });
    assert.deepEqual(parseSnapshot(text), {
        backend: "arch-update", timestamp: 0, hasCache: true, rows: [row("new", "3", "4")], malformed: 0
    });
});

test("filtering is trimmed, case insensitive, source aware and does not mutate rows", () => {
    const rows = Object.freeze([
        Object.freeze(row("Linux", "1", "2")),
        Object.freeze(row("linux-tools", "1", "2", "aur")),
        Object.freeze(row("Mozilla Firefox", "", "133.0", "flatpak"))
    ]);
    for (const [query, source, expected] of [
        ["", "", rows],
        ["   ", "", rows],
        [" LINUX ", "", [rows[0], rows[1]]],
        ["fox", "", [rows[2]]],
        ["", "aur", [rows[1]]],
        ["linux", "packages", [rows[0]]],
        ["linux", "flatpak", []],
        ["", "unknown", []],
        ["133.0", "", []],
        ["missing", "", []]
    ]) {
        const result = updates.filterRows(rows, query, source);
        assert.deepEqual(native(result), expected);
        assert.notEqual(result, rows);
        for (const item of result)
            assert.ok(rows.includes(item));
    }
    assert.deepEqual(native(updates.filterRows([], "linux", "packages")), []);
});

for (const code of [0, 7]) {
    test(`checkError accepts exit ${code} with normal output and blank stderr`, () => {
        assert.equal(updates.checkError(code, "linux 1 -> 2\nNo updates available.\n", " \n\r"), "");
    });
}

for (const code of [124, 137]) {
    test(`checkError classifies exit ${code} as timeout before other diagnostics`, () => {
        assert.equal(updates.checkError(code, "WARNING: partial results", "permission denied"), "timeout");
    });
}

test("checkError reports otherwise unexplained nonzero exit codes", () => {
    for (const code of [1, 2, 42, 126, 127])
        assert.equal(updates.checkError(code, "", ""), `exit:${code}`);
});

test("checkError detects WARNING and ERROR on stdout even after success or exit 7", () => {
    for (const code of [0, 7, 1]) {
        assert.equal(updates.checkError(code, "normal output\n\x1b[33mWARNING: repository unavailable\x1b[0m\r\nERROR: AUR unavailable\n", ""), "WARNING: repository unavailable\nERROR: AUR unavailable");
    }
    assert.equal(updates.checkError(0, "NOTWARNING: not a warning\nWARNING without colon\n", ""), "");
});

test("checkError treats stderr as a diagnostic and combines it before stdout warnings", () => {
    for (const code of [0, 7]) {
        assert.equal(updates.checkError(code, "", "\x1b[31mWARNING: helper stderr\x1b[0m\r\n"), "WARNING: helper stderr");
        assert.equal(updates.checkError(code, "ordinary output", "connection refused\n"), "connection refused");
    }
    assert.equal(updates.checkError(1, "WARNING: stdout warning\n", " stderr detail \n"), "stderr detail\nWARNING: stdout warning");
});

test("checkError limits diagnostic text to 1200 characters", () => {
    assert.equal(updates.checkError(1, "", "x".repeat(1300)), "x".repeat(1200));
    assert.equal(updates.checkError(7, `WARNING: ${"y".repeat(1300)}`, "").length, 1200);
});

test("terminalCommand preserves argument boundaries, paths with spaces and literal shell characters", () => {
    const terminal = Object.freeze(["/opt/Terminal Apps/my terminal", "--class", "System Updates", "--title=Updates; $HOME", "-e"]);
    const shellDir = "/tmp/Shell files/owner's shell";
    assert.deepEqual(native(updates.terminalCommand(terminal, shellDir, "cachy-update")), [
        "uwsm", "app", "--", ...terminal, "/tmp/Shell files/owner's shell/assets/wrap_term_launch.sh", "cachy-update"
    ]);
    assert.equal(terminal.length, 5);
    assert.deepEqual(native(updates.terminalCommand(["foot", "-e"], "/tmp/shell", "arch-update")), [
        "uwsm", "app", "--", "foot", "-e", "/tmp/shell/assets/wrap_term_launch.sh", "arch-update"
    ]);
});

function systemBinary(name) {
    const found = ["/usr/bin", "/bin"].map(directory => path.join(directory, name)).find(candidate => fs.existsSync(candidate));
    assert.ok(found, `${name} is required for isolated wrapper tests`);
    return fs.realpathSync(found);
}

function entries(directory) {
    return fs.readdirSync(directory, { withFileTypes: true }).flatMap(entry => {
        const children = entry.isDirectory() ? entries(path.join(directory, entry.name)).map(child => `${entry.name}/${child}`) : [];
        return [entry.name, ...children];
    }).sort();
}

function fixture(t, options = {}) {
    const directory = fs.mkdtempSync(path.join(os.tmpdir(), "system-updates-offline-"));
    t.after(() => fs.rmSync(directory, { recursive: true, force: true }));
    const bin = path.join(directory, "stub only bin");
    const home = path.join(directory, "isolated home");
    const state = path.join(directory, "state directory with spaces");
    const log = path.join(directory, "commands.jsonl");
    fs.mkdirSync(bin);
    fs.mkdirSync(home);
    fs.symlinkSync(systemBinary("cat"), path.join(bin, "cat"));
    const env = {
        PATH: bin,
        HOME: home,
        XDG_STATE_HOME: state,
        XDG_CACHE_HOME: path.join(directory, "cache"),
        XDG_CONFIG_HOME: path.join(directory, "config"),
        TMPDIR: directory,
        LC_ALL: "POSIX",
        OFFLINE_LOG: log,
        OFFLINE_HELPER_EXIT: String(options.code ?? 0),
        OFFLINE_HELPER_STDOUT: options.stdout ?? "",
        OFFLINE_HELPER_STDERR: options.stderr ?? ""
    };
    const record = `const fs = require("node:fs");
const path = require("node:path");
fs.appendFileSync(process.env.OFFLINE_LOG, JSON.stringify({ command: path.basename(process.argv[1]), args: process.argv.slice(2), locale: process.env.LC_ALL }) + "\\n");
`;
    function executable(name, body) {
        fs.writeFileSync(path.join(bin, name), `#!${process.execPath}\n${record}${body}`, { mode: 0o700 });
    }
    for (const name of ["pacman", "checkupdates", "flatpak", "yay", "paru", "sudo", "doas", "pkexec"]) {
        executable(name, `process.stderr.write("Forbidden external command stub invoked\\n");
process.exit(99);
`);
    }
    for (const backend of options.backends ?? ["cachy-update"]) {
        assert.ok(["cachy-update", "arch-update"].includes(backend));
        executable(backend, `if (JSON.stringify(process.argv.slice(2)) !== JSON.stringify(["--list"])) {
    process.stderr.write("Only --list is allowed in offline tests\\n");
    process.exit(99);
}
process.stdout.write(process.env.OFFLINE_HELPER_STDOUT);
process.stderr.write(process.env.OFFLINE_HELPER_STDERR);
process.exit(Number(process.env.OFFLINE_HELPER_EXIT));
`);
    }
    executable("timeout", `const { spawnSync } = require("node:child_process");
const args = process.argv.slice(2);
if (JSON.stringify(args.slice(0, 2)) !== JSON.stringify(["--kill-after=5s", "300s"]) || !["cachy-update", "arch-update"].includes(args[2])) {
    process.stderr.write("Unexpected timeout invocation\\n");
    process.exit(99);
}
if (process.env.OFFLINE_TIMEOUT_EXIT) {
    process.exit(Number(process.env.OFFLINE_TIMEOUT_EXIT));
}
const target = path.join(path.dirname(process.argv[1]), args[2]);
if (!fs.existsSync(target) || !fs.lstatSync(target).isFile()) {
    process.stderr.write("Refusing a non-fixture helper\\n");
    process.exit(99);
}
const result = spawnSync(process.execPath, [target, ...args.slice(3)], { env: process.env, encoding: "utf8", timeout: 3000 });
if (result.error || result.signal) {
    process.stderr.write("Fixture helper failed\\n");
    process.exit(99);
}
process.stdout.write(result.stdout);
process.stderr.write(result.stderr);
process.exit(result.status);
`);
    return {
        directory,
        home,
        state,
        env,
        cache(parts) {
            const stateHome = env.XDG_STATE_HOME || path.join(home, ".local/state");
            const cacheDir = path.join(stateHome, "arch-update");
            fs.mkdirSync(cacheDir, { recursive: true });
            for (const [part, text] of Object.entries(parts))
                fs.writeFileSync(path.join(cacheDir, `last_updates_check_${part}`), text);
            return cacheDir;
        },
        run(args = ["read"]) {
            return spawnSync(systemBinary("bash"), ["--noprofile", "--norc", wrapper, ...args], {
                cwd: directory, env, encoding: "utf8", timeout: 10000, maxBuffer: 1024 * 1024
            });
        },
        events() {
            return fs.existsSync(log) ? fs.readFileSync(log, "utf8").trim().split("\n").map(line => JSON.parse(line)) : [];
        }
    };
}

function exited(result, code) {
    assert.equal(result.error, undefined, result.error?.message);
    assert.equal(result.signal, null, result.stderr);
    assert.equal(result.status, code, result.stderr);
}

function checkEvents(sandbox, backend) {
    assert.deepEqual(sandbox.events(), [
        { command: "timeout", args: ["--kill-after=5s", "300s", backend, "--list"], locale: "C" },
        { command: backend, args: ["--list"], locale: "C" }
    ]);
}

test("wrapper read consumes all fixture caches under a state path with spaces without executing helpers", t => {
    const sandbox = fixture(t, { backends: ["cachy-update", "arch-update"] });
    const parts = {
        time: "1732812345\n",
        packages: "linux 1 -> 2\nheld 1 -> 2 [ignored]\n",
        aur: "example-git\n",
        flatpak: "Mozilla Firefox 133.0\n"
    };
    sandbox.cache(parts);
    const before = entries(sandbox.directory);
    const result = sandbox.run();
    exited(result, 0);
    assert.equal(result.stderr, "");
    assert.equal(result.stdout, snapshot({ backend: "cachy-update", ...parts }));
    assert.deepEqual(parseSnapshot(result.stdout), {
        backend: "cachy-update", timestamp: 1732812345, hasCache: true,
        rows: [row("linux", "1", "2"), row("example-git", "", "", "aur"), row("Mozilla Firefox", "", "133.0", "flatpak")], malformed: 0
    });
    assert.deepEqual(sandbox.events(), []);
    assert.deepEqual(entries(sandbox.directory), before);
});

for (const [backends, expected] of [
    [["cachy-update", "arch-update"], "cachy-update"],
    [["arch-update"], "arch-update"],
    [[], ""]
]) {
    test(`wrapper default read detects ${expected || "no helper"} without commands or state creation`, t => {
        const sandbox = fixture(t, { backends });
        const before = entries(sandbox.directory);
        const result = sandbox.run([]);
        exited(result, 0);
        assert.equal(result.stdout, snapshot({ backend: expected }));
        assert.equal(result.stderr, "");
        assert.equal(fs.existsSync(sandbox.state), false);
        assert.equal(fs.existsSync(path.join(sandbox.home, ".local")), false);
        assert.deepEqual(sandbox.events(), []);
        assert.deepEqual(entries(sandbox.directory), before);
    });
}

for (const xdgState of [undefined, ""]) {
    test(`wrapper read falls back to HOME when XDG_STATE_HOME is ${xdgState === undefined ? "unset" : "empty"}`, t => {
        const sandbox = fixture(t, { backends: ["arch-update"] });
        if (xdgState === undefined)
            delete sandbox.env.XDG_STATE_HOME;
        else
            sandbox.env.XDG_STATE_HOME = xdgState;
        sandbox.cache({ packages: "home-package\n", flatpak: "" });
        const before = entries(sandbox.directory);
        const result = sandbox.run();
        exited(result, 0);
        assert.equal(result.stdout, snapshot({ backend: "arch-update", packages: "home-package\n", flatpak: "" }));
        assert.equal(result.stderr, "");
        assert.equal(fs.existsSync(sandbox.state), false);
        assert.deepEqual(sandbox.events(), []);
        assert.deepEqual(entries(sandbox.directory), before);
    });
}

test("wrapper read gives XDG_STATE_HOME precedence over a different HOME cache", t => {
    const sandbox = fixture(t, { backends: [] });
    sandbox.env.XDG_STATE_HOME = "";
    sandbox.cache({ packages: "wrong-home-package" });
    sandbox.env.XDG_STATE_HOME = sandbox.state;
    sandbox.cache({ aur: "right-xdg-package" });
    const result = sandbox.run();
    exited(result, 0);
    assert.equal(result.stdout, snapshot({ backend: "", aur: "right-xdg-package" }));
    assert.deepEqual(sandbox.events(), []);
});

for (const code of [0, 7, 1, 42, 127]) {
    test(`wrapper check passes through helper exit ${code}, output and stderr using only --list and LC_ALL=C`, t => {
        const stdout = "linux 1 -> 2\nWARNING: fixture output\n";
        const stderr = "fixture diagnostic\n";
        const sandbox = fixture(t, { backends: ["cachy-update", "arch-update"], code, stdout, stderr });
        const result = sandbox.run(["check"]);
        exited(result, code);
        assert.equal(result.stdout, stdout);
        assert.equal(result.stderr, stderr);
        checkEvents(sandbox, "cachy-update");
        assert.equal(fs.existsSync(sandbox.state), false);
        assert.equal(fs.existsSync(path.join(sandbox.home, ".local")), false);
    });
}

test("wrapper check falls back to an isolated arch-update helper", t => {
    const sandbox = fixture(t, { backends: ["arch-update"], code: 7, stdout: "No updates available.\n" });
    const result = sandbox.run(["check"]);
    exited(result, 7);
    assert.equal(result.stdout, "No updates available.\n");
    assert.equal(result.stderr, "");
    checkEvents(sandbox, "arch-update");
});

for (const code of [124, 137]) {
    test(`wrapper check passes through timeout exit ${code} without running an updater`, t => {
        const sandbox = fixture(t);
        sandbox.env.OFFLINE_TIMEOUT_EXIT = String(code);
        const result = sandbox.run(["check"]);
        exited(result, code);
        assert.equal(result.stdout, "");
        assert.equal(result.stderr, "");
        assert.deepEqual(sandbox.events(), [
            { command: "timeout", args: ["--kill-after=5s", "300s", "cachy-update", "--list"], locale: "C" }
        ]);
    });
}

test("wrapper check with no helper exits 127 before invoking timeout or other commands", t => {
    const sandbox = fixture(t, { backends: [] });
    const before = entries(sandbox.directory);
    const result = sandbox.run(["check"]);
    exited(result, 127);
    assert.equal(result.stdout, "");
    assert.equal(result.stderr, "Cachy-Update or Arch-Update is required to check for updates.\n");
    assert.deepEqual(sandbox.events(), []);
    assert.deepEqual(entries(sandbox.directory), before);
});

test("wrapper rejects an upgrade action with exit 2 and executes no external command", t => {
    const sandbox = fixture(t);
    const before = entries(sandbox.directory);
    const result = sandbox.run(["upgrade"]);
    exited(result, 2);
    assert.equal(result.stdout, "");
    assert.equal(result.stderr, "Unknown system update action.\n");
    assert.deepEqual(sandbox.events(), []);
    assert.deepEqual(entries(sandbox.directory), before);
});

test("wrapper read fails on an unreadable cache when filesystem permissions enforce it", t => {
    const sandbox = fixture(t);
    const cacheDir = sandbox.cache({ packages: "unreadable-package" });
    const cacheFile = path.join(cacheDir, "last_updates_check_packages");
    fs.chmodSync(cacheFile, 0);
    try {
        fs.accessSync(cacheFile, fs.constants.R_OK);
        t.skip("Current user can read mode-000 files; unreadable-cache behavior cannot be reproduced");
        return;
    } catch (error) {
        assert.ok(["EACCES", "EPERM"].includes(error.code));
    }
    const result = sandbox.run();
    assert.equal(result.error, undefined);
    assert.equal(result.signal, null);
    assert.notEqual(result.status, 0);
    assert.match(result.stderr, /Permission denied/);
    assert.equal(result.stdout.includes("unreadable-package"), false);
    assert.deepEqual(sandbox.events(), []);
});
