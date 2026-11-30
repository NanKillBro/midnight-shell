function plainText(text) {
    return text.replace(/\x1b\[[0-?]*[ -/]*[@-~]/g, "").replace(/\r/g, "");
}

function parsePackages(text, source) {
    var rows = [];
    var seen = Object.create(null);
    var malformed = 0;
    var lines = plainText(text).split("\n");
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim();
        if (!line || /\[ignored\]$/.test(line))
            continue;
        var name = "";
        var previousVersion = "";
        var nextVersion = "";
        var match = line.match(/^(\S+)\s+(\S+)\s+->\s+(\S+)(?:\s+\[[^\]]+\])?$/);
        if (match) {
            name = match[1];
            previousVersion = match[2];
            nextVersion = match[3];
        } else if (source === "flatpak") {
            var flatpak = line.match(/^(.+?)\s+(\d\S*)$/);
            name = flatpak ? flatpak[1] : line;
            nextVersion = flatpak ? flatpak[2] : "";
        } else if (/^\S+$/.test(line)) {
            name = line;
        } else {
            malformed++;
            continue;
        }
        if (!seen[name]) {
            seen[name] = true;
            rows.push({name: name, previousVersion: previousVersion, nextVersion: nextVersion, source: source});
        }
    }
    return {rows: rows, malformed: malformed};
}

function parseSnapshot(text) {
    var sections = Object.create(null);
    var chunks = text.split("\x1e");
    for (var i = 1; i < chunks.length; i++) {
        var newline = chunks[i].indexOf("\n");
        if (newline >= 0)
            sections[chunks[i].slice(0, newline)] = chunks[i].slice(newline + 1).trim();
    }
    var rows = [];
    var malformed = 0;
    var sources = ["packages", "aur", "flatpak"];
    for (var j = 0; j < sources.length; j++) {
        var result = parsePackages(sections[sources[j]] || "", sources[j]);
        rows = rows.concat(result.rows);
        malformed += result.malformed;
    }
    var seconds = Number((sections.time || "").split("\n")[0]);
    return {
        backend: ["cachy-update", "arch-update"].indexOf(sections.backend) >= 0 ? sections.backend : "",
        timestamp: isFinite(seconds) && seconds > 0 ? seconds : 0,
        hasCache: sources.some(function(source) { return sections[source] !== undefined; }),
        rows: rows,
        malformed: malformed
    };
}

function filterRows(rows, query, source) {
    var needle = query.trim().toLowerCase();
    return rows.filter(function(row) {
        return (!source || row.source === source) && (!needle || row.name.toLowerCase().indexOf(needle) >= 0);
    });
}

function checkError(code, stdout, stderr) {
    if (code === 124 || code === 137)
        return "timeout";
    var errors = plainText(stderr).trim();
    var warnings = plainText(stdout).split("\n").filter(function(line) {
        return /\b(WARNING|ERROR):/.test(line);
    }).join("\n").trim();
    if (errors || warnings)
        return [errors, warnings].filter(function(value) { return !!value; }).join("\n").slice(0, 1200);
    return code === 0 || code === 7 ? "" : "exit:" + code;
}

function terminalCommand(terminal, shellDir, backend) {
    return ["uwsm", "app", "--"].concat(terminal, [shellDir + "/assets/wrap_term_launch.sh", backend]);
}
