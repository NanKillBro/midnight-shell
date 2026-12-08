.pragma library

var DEFAULT_PORT = 42580;

function normalizePort(port) {
    var n = Number(port);
    if (!isFinite(n))
        return 0;
    n = Math.floor(n);
    if (n < 1 || n > 65535)
        return 0;
    return n;
}

function parseSections(raw) {
    var sections = {};
    var parts = String(raw || "").split("\x1e");
    for (var i = 1; i < parts.length; i++) {
        var part = parts[i];
        var nl = part.indexOf("\n");
        var key = (nl === -1 ? part : part.slice(0, nl)).trim();
        var value = nl === -1 ? "" : part.slice(nl + 1).replace(/\n+$/, "");
        if (key)
            sections[key] = value;
    }
    return sections;
}

function portSpecMatches(spec, targetPort) {
    if (!spec || targetPort <= 0)
        return false;
    var items = String(spec).split(",");
    for (var i = 0; i < items.length; i++) {
        var token = items[i].trim();
        if (!token)
            continue;
        var sep = token.indexOf(":") !== -1 ? ":" : token.indexOf("-") !== -1 ? "-" : "";
        if (sep) {
            var bounds = token.split(sep);
            if (bounds.length === 2) {
                var start = parseInt(bounds[0].trim(), 10);
                var end = parseInt(bounds[1].trim(), 10);
                if (!isNaN(start) && !isNaN(end) && targetPort >= start && targetPort <= end)
                    return true;
            }
        } else {
            var single = parseInt(token, 10);
            if (!isNaN(single) && single === targetPort)
                return true;
        }
    }
    return false;
}

function isNonLanInterface(iface) {
    if (!iface)
        return false;
    return /^(lo|tailscale|wg|tun|tap|docker|virbr|podman|br-|veth|cni)/i.test(iface);
}

function isLanOrAnySource(src) {
    if (!src || src === "0.0.0.0/0" || src === "::/0")
        return true;
    return /^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.|fe80:|fc|fd)/i.test(src);
}

function iptablesAllowsPort(rulesText, proto, targetPort) {
    if (!rulesText || targetPort <= 0)
        return false;

    var lines = String(rulesText).split(/\r?\n/);
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim();
        if (!line || line.charAt(0) === "#")
            continue;

        var chainMatch = line.match(/^-A\s+(INPUT|ufw6?-(?:before|user|after)-input)\b/);
        if (!chainMatch)
            continue;
        var chain = chainMatch[1];

        var targetMatch = line.match(/\s-j\s+(ACCEPT|DROP|REJECT)\b/);
        if (!targetMatch)
            continue;
        var isAccept = targetMatch[1] === "ACCEPT";

        if (/\s(?:-m\s+(?:conntrack|state|addrtype)|--ctstate|--state|--icmp-type|--sports?)\b/.test(line))
            continue;

        var ifaceMatch = line.match(/\s(?:-i|--in-interface)\s+(\S+)/);
        if (ifaceMatch && isNonLanInterface(ifaceMatch[1]))
            continue;

        var protoMatch = line.match(/\s(?:-p|--protocol)\s+(\S+)/);
        var dportMatch = line.match(/\s--dports?\s+(\S+)/);

        if (!dportMatch) {
            if (chain === "ufw-before-input" || chain === "ufw6-before-input")
                continue;
            // Blanket user allow rule (e.g., `ufw allow from 192.168.1.0/24`)
            var srcMatch = line.match(/\s(?:-s|--source)\s+(\S+)/);
            var dstMatch = line.match(/\s(?:-d|--destination)\s+(\S+)/);
            var protoOk = !protoMatch || protoMatch[1] === "all" || protoMatch[1] === proto;
            if (isAccept && protoOk && !dstMatch && (!srcMatch || isLanOrAnySource(srcMatch[1])))
                return true;
            continue;
        }

        if (!protoMatch || protoMatch[1] !== proto)
            continue;

        if (portSpecMatches(dportMatch[1], targetPort))
            return isAccept;
    }

    return false;
}

function firewalldAllows(xmlText, proto, targetPort) {
    if (!xmlText || targetPort <= 0)
        return false;

    if (proto === "udp" && targetPort === 5353) {
        if (/<service\b[^>]*\bname=["']mdns["']/.test(xmlText))
            return true;
    }

    var portTagRe = /<port\b([^>]*)\/?>/g;
    var match;
    while ((match = portTagRe.exec(xmlText)) !== null) {
        var attrs = match[1];
        var protoAttr = attrs.match(/\bprotocol=["']([^"']+)["']/);
        var portAttr = attrs.match(/\bport=["']([^"']+)["']/);
        if (protoAttr && portAttr && protoAttr[1].toLowerCase() === proto) {
            if (portSpecMatches(portAttr[1], targetPort))
                return true;
        }
    }

    return false;
}

function nftAllows(rulesText, proto, targetPort) {
    if (!rulesText || targetPort <= 0)
        return false;

    var lines = String(rulesText).split(/\r?\n/);
    var re = new RegExp("\\b" + proto + "\\s+dport\\s+(?:\\{([^}]+)\\}|([0-9]+(?:-[0-9]+)?))");
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].replace(/#.*/, "").trim();
        if (!line || !/\baccept\b/.test(line))
            continue;
        var m = line.match(re);
        if (!m)
            continue;
        var spec = m[1] || m[2];
        if (portSpecMatches(spec, targetPort))
            return true;
    }

    return false;
}

function backendDisplayName(backend) {
    switch (backend) {
    case "ufw":
        return "UFW";
    case "firewalld":
        return "firewalld";
    case "nftables":
        return "nftables";
    case "iptables":
        return "iptables";
    default:
        return "None";
    }
}

function buildCommands(opts) {
    var commands = [];

    if (opts.avahiStatus === "inactive") {
        commands.push({
            label: "Start Avahi (mDNS) daemon",
            command: "sudo systemctl enable --now avahi-daemon"
        });
    } else if (opts.avahiStatus === "missing") {
        commands.push({
            label: "Enable Avahi (after installing avahi)",
            command: "sudo systemctl enable --now avahi-daemon"
        });
    }

    if (!opts.firewallActive)
        return commands;

    var needMdns = opts.mdnsAllowed !== "allowed";
    var needTcp = opts.effectivePort > 0 && opts.tcpAllowed !== "allowed";

    if (!needMdns && !needTcp)
        return commands;

    var port = opts.effectivePort;

    if (opts.backend === "ufw") {
        var ufwParts = [];
        if (needMdns)
            ufwParts.push("sudo ufw allow 5353/udp comment 'Avahi mDNS'");
        if (needTcp)
            ufwParts.push("sudo ufw allow " + port + "/tcp comment 'Quick Share'");
        commands.push({
            label: "Allow Quick Share in UFW",
            command: ufwParts.join(" && ")
        });
    } else if (opts.backend === "firewalld") {
        var fwArgs = ["--permanent"];
        if (needMdns)
            fwArgs.push("--add-service=mdns");
        if (needTcp)
            fwArgs.push("--add-port=" + port + "/tcp");
        commands.push({
            label: "Allow Quick Share in firewalld",
            command: "sudo firewall-cmd " + fwArgs.join(" ") + " && sudo firewall-cmd --reload"
        });
    } else if (opts.backend === "nftables") {
        var nftParts = [];
        if (needMdns)
            nftParts.push("sudo nft add rule inet filter input udp dport 5353 accept");
        if (needTcp)
            nftParts.push("sudo nft add rule inet filter input tcp dport " + port + " accept");
        commands.push({
            label: "Allow Quick Share in nftables",
            command: nftParts.join(" && ")
        });
    } else if (opts.backend === "iptables") {
        var iptParts = [];
        if (needMdns)
            iptParts.push("sudo iptables -A INPUT -p udp --dport 5353 -j ACCEPT");
        if (needTcp)
            iptParts.push("sudo iptables -A INPUT -p tcp --dport " + port + " -j ACCEPT");
        commands.push({
            label: "Allow Quick Share in iptables",
            command: iptParts.join(" && ")
        });
    }

    return commands;
}

function parseReport(rawOutput, configuredPort, listeningPort) {
    var sections = parseSections(rawOutput);
    var avahiStatus = sections.avahi || "inactive";
    var avahiActive = avahiStatus === "active";
    var backend = sections.backend || "none";
    var firewallActive = sections.firewall_active === "1";
    var defaultPolicy = (sections.default_policy || "UNKNOWN").toUpperCase();
    var rulesReadable = sections.rules_readable === "1";
    var zone = sections.zone || "";

    var reqPort = normalizePort(configuredPort);
    var livePort = normalizePort(listeningPort);
    var effectivePort = livePort > 0 ? livePort : reqPort;
    var portFallback = livePort > 0 && reqPort > 0 && livePort !== reqPort;

    var mdnsAllowed = "allowed";
    var tcpAllowed = effectivePort > 0 ? "allowed" : "random";

    if (firewallActive) {
        if (backend === "ufw" && defaultPolicy === "ACCEPT") {
            mdnsAllowed = "allowed";
            tcpAllowed = effectivePort > 0 ? "allowed" : "random";
        } else if (!rulesReadable) {
            mdnsAllowed = "unknown";
            tcpAllowed = effectivePort > 0 ? "unknown" : "random";
        } else if (backend === "ufw" || backend === "iptables") {
            var rulesV4 = sections.rules_v4 || "";
            mdnsAllowed = iptablesAllowsPort(rulesV4, "udp", 5353) ? "allowed" : "blocked";
            if (effectivePort > 0)
                tcpAllowed = iptablesAllowsPort(rulesV4, "tcp", effectivePort) ? "allowed" : "blocked";
        } else if (backend === "firewalld") {
            var rulesXml = sections.rules_xml || "";
            mdnsAllowed = firewalldAllows(rulesXml, "udp", 5353) ? "allowed" : "blocked";
            if (effectivePort > 0)
                tcpAllowed = firewalldAllows(rulesXml, "tcp", effectivePort) ? "allowed" : "blocked";
        } else if (backend === "nftables") {
            var rulesNft = sections.rules_nft || "";
            mdnsAllowed = nftAllows(rulesNft, "udp", 5353) ? "allowed" : "blocked";
            if (effectivePort > 0)
                tcpAllowed = nftAllows(rulesNft, "tcp", effectivePort) ? "allowed" : "blocked";
        }
    }

    var commands = buildCommands({
        avahiStatus: avahiStatus,
        firewallActive: firewallActive,
        backend: backend,
        mdnsAllowed: mdnsAllowed,
        tcpAllowed: tcpAllowed,
        effectivePort: effectivePort
    });

    var backendLabel = backendDisplayName(backend);
    var status = "ok";
    var summary = "";
    var detail = "";

    if (!avahiActive) {
        status = "action_required";
        summary = avahiStatus === "missing" ? "Avahi daemon is not installed" : "Avahi daemon is not running";
        detail = "Quick Share relies on Avahi (mDNS) to discover nearby devices and advertise this computer.";
    } else if (!firewallActive) {
        status = "ok";
        summary = "No active firewall blocking Quick Share";
        detail = effectivePort > 0
            ? "Avahi is active and no host firewall is blocking mDNS (UDP 5353) or TCP port " + effectivePort + "."
            : "Avahi is active and no host firewall was detected.";
    } else if (effectivePort === 0) {
        status = mdnsAllowed === "blocked" ? "action_required" : "warning";
        summary = mdnsAllowed === "blocked"
            ? backendLabel + " is blocking mDNS and TCP port is random"
            : backendLabel + " is active with a random TCP port";
        detail = "Set a fixed TCP port (e.g. " + DEFAULT_PORT + ") so a single firewall rule keeps incoming transfers working across restarts.";
    } else if (mdnsAllowed === "blocked" || tcpAllowed === "blocked") {
        status = "action_required";
        var blockedItems = [];
        if (mdnsAllowed === "blocked")
            blockedItems.push("mDNS (UDP 5353)");
        if (tcpAllowed === "blocked")
            blockedItems.push("TCP port " + effectivePort);
        summary = backendLabel + " is blocking " + blockedItems.join(" and ");
        detail = portFallback
            ? "Configured port " + reqPort + " was busy, so Quick Share fell back to TCP port " + livePort + ". Run the command below or choose another free port."
            : "Run the command below in a terminal so nearby devices can connect to this computer, then click Check again.";
    } else if (mdnsAllowed === "unknown" || tcpAllowed === "unknown") {
        status = "unknown";
        summary = backendLabel + " is active (rules need root to inspect)";
        detail = "Rule files are not readable without root. Run the command below if incoming transfers are blocked.";
    } else {
        status = portFallback ? "warning" : "ok";
        summary = portFallback
            ? "Ready on fallback TCP port " + livePort
            : "Firewall is configured for Quick Share";
        detail = portFallback
            ? "Configured port " + reqPort + " was busy; listening on TCP port " + livePort + " which is allowed by " + backendLabel + "."
            : backendLabel + " allows both mDNS (UDP 5353) and TCP port " + effectivePort + ".";
    }

    return {
        avahiStatus: avahiStatus,
        avahiActive: avahiActive,
        backend: backend,
        backendLabel: backendLabel,
        firewallActive: firewallActive,
        defaultPolicy: defaultPolicy,
        rulesReadable: rulesReadable,
        zone: zone,
        configuredPort: reqPort,
        listeningPort: livePort,
        effectivePort: effectivePort,
        portFallback: portFallback,
        mdnsAllowed: mdnsAllowed,
        tcpAllowed: tcpAllowed,
        status: status,
        summary: summary,
        detail: detail,
        commands: commands
    };
}
