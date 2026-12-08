#!/usr/bin/env bash
set -euo pipefail

emit_section() {
    printf '\036%s\n%s\n' "$1" "$2"
}

emit_file_section() {
    local name="$1"
    shift
    printf '\036%s\n' "$name"
    local path
    for path in "$@"; do
        if [[ -r "$path" ]]; then
            head -c 65536 -- "$path"
            printf '\n'
        fi
    done
}

# 1. Avahi mDNS daemon status
avahi_status="missing"
if command -v systemctl >/dev/null 2>&1; then
    if systemctl is-active --quiet avahi-daemon 2>/dev/null; then
        avahi_status="active"
    elif systemctl list-unit-files avahi-daemon.service 2>/dev/null | grep -q 'avahi-daemon\.service'; then
        avahi_status="inactive"
    elif command -v avahi-daemon >/dev/null 2>&1; then
        avahi_status="inactive"
    fi
elif [[ -S /run/avahi-daemon/socket ]]; then
    avahi_status="active"
elif command -v avahi-daemon >/dev/null 2>&1; then
    avahi_status="inactive"
fi
emit_section "avahi" "$avahi_status"

# 2. Active firewall backend detection (unprivileged, never invokes sudo/polkit)
backend="none"
firewall_active="0"
default_policy="UNKNOWN"
rules_readable="1"
zone=""

is_unit_active() {
    command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "$1" 2>/dev/null
}

ufw_enabled_in_conf() {
    [[ -r /etc/ufw/ufw.conf ]] && grep -Eq '^[[:space:]]*ENABLED[[:space:]]*=[[:space:]]*yes([[:space:]]|$)' /etc/ufw/ufw.conf
}

if is_unit_active ufw && { ufw_enabled_in_conf || [[ ! -r /etc/ufw/ufw.conf ]]; }; then
    backend="ufw"
    firewall_active="1"
    if [[ -r /etc/default/ufw ]]; then
        policy_line="$(grep -E '^[[:space:]]*DEFAULT_INPUT_POLICY=' /etc/default/ufw | tail -n 1 || true)"
        policy_val="${policy_line#*=}"
        policy_val="${policy_val//\"/}"
        policy_val="${policy_val//\'/}"
        policy_val="${policy_val//[[:space:]]/}"
        if [[ -n "$policy_val" ]]; then
            default_policy="$policy_val"
        fi
    fi
    if [[ -r /etc/ufw/user.rules ]]; then
        rules_readable="1"
        emit_file_section "rules_v4" /etc/ufw/before.rules /etc/ufw/user.rules /etc/ufw/after.rules
        emit_file_section "rules_v6" /etc/ufw/before6.rules /etc/ufw/user6.rules /etc/ufw/after6.rules
    else
        rules_readable="0"
    fi
elif is_unit_active firewalld; then
    backend="firewalld"
    firewall_active="1"
    zone="public"
    if [[ -r /etc/firewalld/firewalld.conf ]]; then
        zone_line="$(grep -E '^[[:space:]]*DefaultZone=' /etc/firewalld/firewalld.conf | tail -n 1 || true)"
        zone_val="${zone_line#*=}"
        zone_val="${zone_val//[[:space:]]/}"
        if [[ -n "$zone_val" ]]; then
            zone="$zone_val"
        fi
    fi
    zone_etc="/etc/firewalld/zones/${zone}.xml"
    zone_usr="/usr/lib/firewalld/zones/${zone}.xml"
    if [[ -r "$zone_etc" ]]; then
        rules_readable="1"
        emit_file_section "rules_xml" "$zone_etc"
    elif [[ ! -e "$zone_etc" && -r "$zone_usr" ]]; then
        rules_readable="1"
        emit_file_section "rules_xml" "$zone_usr"
    else
        rules_readable="0"
    fi
elif is_unit_active nftables; then
    backend="nftables"
    firewall_active="1"
    if [[ -r /etc/nftables.conf ]]; then
        rules_readable="1"
        emit_file_section "rules_nft" /etc/nftables.conf
    else
        rules_readable="0"
    fi
elif is_unit_active iptables; then
    backend="iptables"
    firewall_active="1"
    if [[ -r /etc/iptables/iptables.rules ]]; then
        rules_readable="1"
        emit_file_section "rules_v4" /etc/iptables/iptables.rules
    else
        rules_readable="0"
    fi
fi

emit_section "backend" "$backend"
emit_section "firewall_active" "$firewall_active"
emit_section "default_policy" "$default_policy"
emit_section "rules_readable" "$rules_readable"
if [[ -n "$zone" ]]; then
    emit_section "zone" "$zone"
fi
