#!/usr/bin/env bash
set -euo pipefail

updater=""
if command -v cachy-update >/dev/null 2>&1; then
    updater="cachy-update"
elif command -v arch-update >/dev/null 2>&1; then
    updater="arch-update"
fi

case "${1:-read}" in
    read)
        printf '\036backend\n%s\n' "$updater"
        state_dir="${XDG_STATE_HOME:-${HOME}/.local/state}/arch-update"
        for part in time packages aur flatpak; do
            state_file="${state_dir}/last_updates_check_${part}"
            if [[ -f "$state_file" ]]; then
                printf '\036%s\n' "$part"
                cat -- "$state_file"
                printf '\n'
            fi
        done
        ;;
    check)
        if [[ -z "$updater" ]]; then
            printf '%s\n' 'Cachy-Update or Arch-Update is required to check for updates.' >&2
            exit 127
        fi
        export LC_ALL=C
        exec timeout --kill-after=5s 300s "$updater" --list
        ;;
    *)
        printf '%s\n' 'Unknown system update action.' >&2
        exit 2
        ;;
esac
