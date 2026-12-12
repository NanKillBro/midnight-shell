<h1 align=center>MiDnight Shell</h1>

<!-- test pkgit -->

<div align=center>

![GitHub last commit](https://img.shields.io/github/last-commit/NanKillBro/midnight-shell?style=for-the-badge&labelColor=101418&color=9ccbfb)
![GitHub Repo stars](https://img.shields.io/github/stars/NanKillBro/midnight-shell?style=for-the-badge&labelColor=101418&color=b9c8da)
![GitHub repo size](https://img.shields.io/github/repo-size/NanKillBro/midnight-shell?style=for-the-badge&labelColor=101418&color=d3bfe6)
[![Discord invite](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fdiscordapp.com%2Fapi%2Finvites%2FBGDCFCmMBk%3Fwith_counts%3Dtrue&query=approximate_member_count&style=for-the-badge&logo=discord&logoColor=ffffff&label=discord&labelColor=101418&color=96f1f1&link=https%3A%2F%2Fdiscord.gg%2FBGDCFCmMBk)](https://discord.gg/BGDCFCmMBk)

</div>

> [!NOTE]
> Originally created by [DiM](https://github.com/dim-ghub/midnight-shell) (who stopped maintaining the original repo to work on [KiiteShell](https://github.com/Kiite-Org/KiiteShell)), this fork is maintained by [NanKill](https://github.com/NanKillBro) and synced directly with upstream [caelestia-shell](https://github.com/caelestia-dots/shell).

## Changes in this fork

This repository is [NanKill's](https://github.com/NanKillBro) maintained continuation of
[dim-ghub/midnight-shell](https://github.com/dim-ghub/midnight-shell), synced directly against
[caelestia-dots/shell](https://github.com/caelestia-dots/shell). It builds on dim-ghub's fork
features plus:

| Change | Detail | Commit |
| --- | --- | --- |
| **Bar — active-window position** ([issue #58](https://github.com/dim-ghub/midnight-shell/issues/58)) | The centre section floats in the free gap between the start and end sections instead of being pinned to the bar's midpoint, so it rises as the tray/clock/power group grows — matching upstream caelestia's behaviour. The title's elision width is derived from the same gap, so titles no longer truncate to `Desk...`. | [`8d76a07d`](https://github.com/NanKillBro/midnight-shell/commit/8d76a07d) |
| **Bar — active-window stale title** | Closing a Hyprland special workspace (SUPER+D/M/R) onto an empty desktop used to leave the Active Window label on the overlay's window title instead of `Desktop`. Quickshell ignores Hyprland's empty `activewindowv2` event, so its last toplevel stays stale; the fork filter now also requires the focused monitor to report that same special workspace as open, while the normal-workspace check is unchanged. | [`774968eb`](https://github.com/NanKillBro/midnight-shell/commit/774968eb) |
| **Bar — special-workspace icons** | Every special-workspace button used to show the same app icons: Hyprland 0.57 reports workspace id `-1` for all special workspaces, so the icon lookup matched every special window. Windows are now matched by workspace name, so each overlay shows only its own app icons; the area picker uses the same name-based lookup. | [`7180a7af`](https://github.com/NanKillBro/midnight-shell/commit/7180a7af) |
| **Bar — clock calendar popout** | Hovering the bar clock opens a calendar popout that reuses the dashboard calendar and shares its month state, so navigation stays in sync. The popout is toggled by `bar.popouts.clock` (Nexus → Taskbar → Clock) and sized by `sizes.bar.clockCalendarWidth` (default 340). | [`142f3f4c`](https://github.com/NanKillBro/midnight-shell/commit/142f3f4c) |
| **Launcher — uwsm** | Apps launched from the launcher run through `uwsm app --`, so they register with the systemd user session. The non-terminal path replaces `entry.execute()`, which only forwarded the command to `Quickshell.execDetached`, so behaviour is otherwise unchanged. | [`a2031eab`](https://github.com/NanKillBro/midnight-shell/commit/a2031eab) |
| **Utilities — popup stability** | The utilities panel content loads synchronously and stays loaded once ready (`status === Loader.Ready`) instead of being an async loader destroyed on every close. The panel height and slide animation derive from the content, so previously every open slid up as a ~22px stub and popped a second time when the async content landed ~200–260 ms later (seconds under CPU load). | [`02c3ccb0`](https://github.com/NanKillBro/midnight-shell/commit/02c3ccb0) |
| **Menus — popup offset** | Every `Menu`-based popup opened shifted right by its own width and could fall off-screen near the display edge. The four side defaults (`Menu.Right`, `Menu.Bottom`, `Menu.Top`) resolved to the inherited `Item.TransformOrigin` members instead of the component's `Side` enum, so the x binding skipped its width subtraction. Fully qualifying the defaults as `Menu.Side.*` makes menus right-align to their attach item again. | [`7984f5fb`](https://github.com/NanKillBro/midnight-shell/commit/7984f5fb) |
| **Keep Awake — persistence** | `inhibitIdle` and `inhibitingIdleSince` moved from `RuntimeState` to `PersistentState`, so Keep Awake survives shell restarts and the utilities card keeps the correct "active since" time. | [`8dcced6e`](https://github.com/NanKillBro/midnight-shell/commit/8dcced6e) |
| **Bad Apple — overlay removed** | The Bad Apple overlay was always mapped as a second full-screen `caelestia-drawers` layer, so Hyprland blurred two 1920x1080 surfaces whenever Transparency was enabled. The overlay, its video/controller shader code and asset, quick toggle, Nexus entries and config default are removed, cutting GPU usage and improving performance — on Intel Iris Xe at 1080p120, idle transparency cost dropped from 2.01 W to 1.12 W. | [`3a11fb02`](https://github.com/NanKillBro/midnight-shell/commit/3a11fb02) |
| **Idle — controller wake** | Controller/joystick activity inhibits lock, display-off and suspend for a configurable hold time (default 30 s). A native evdev/udev service watches `ID_INPUT_JOYSTICK` event nodes, supports hotplug and virtual controllers (Steam Input, Sunshine), and is exposed as `general.idle.inhibitWhenJoystick` / `joystickTimeout` (now configured under Nexus → System → Battery). | [`0cc892f7`](https://github.com/NanKillBro/midnight-shell/commit/0cc892f7) |
| **Connectivity — external devices** | Nexus → Connectivity → External devices lists connected hardware and mounted storage. Connect/disconnect toasts are configurable, and composite devices retain their settled name and icon during removal. | [`c7176849`](https://github.com/NanKillBro/midnight-shell/commit/c71768490ef72bfcea5dbfdd587850b039557533) |
| **System — updates** | Nexus → System → Updates loads saved package data only when opened, with search, System/AUR/Flatpak filters, manual refresh and terminal upgrades through Cachy-Update or Arch-Update. Missing helpers disable the actions; failed or timed-out checks preserve the previous list. | [`87661eae`](https://github.com/NanKillBro/midnight-shell/commit/87661eaee2e15f2ae37932d81e9cdfd8e6da48fd) |
| **Performance — focused VRAM boost** | Native `dmem.low` VRAM prioritization for the focused Hyprland window (discrete GPUs via `dmem` cgroups), replacing standalone `hyprland-focused-booster`. Boosts the full cgroup ancestor chain strictly beneath `app.slice` so `uwsm`-launched apps under `app-graphical.slice` receive effective VRAM protection, reverts stored paths cleanly on focus change/exit/shutdown, and is configured via `utilities.vramBooster.{enabled,percentage}` under Nexus → Game Mode (active independently of Game Mode). | [`70df43c8`](https://github.com/NanKillBro/midnight-shell/commit/70df43c8108d5283a292b26636f8f3be6721eedd) |
| **Utilities — screen recorder replay mode** | `Recorder` inspects `/proc/<pid>/cmdline` for `gpu-screen-recorder` instances instead of checking bare `pidof`, distinguishing replay buffers (`-r <seconds>`, e.g. from `gpu-screen-recorder-ui`) from regular recordings. When replay is active, the Utilities Screen recorder card shows a steady `REPLAY` badge and bounded buffer duration (`Last <time>` or `<cur> / <max>` while filling) instead of an unbounded `REC` timer, with a **Save** button (`SIGUSR1`, resetting the local fill counter when `-restart-replay-on-save yes` is set) and a clean **Stop** button (`SIGINT` to the replay PID). | [`eb7310a8`](https://github.com/NanKillBro/midnight-shell/commit/eb7310a82eab1d2a609097a60b8f42aa108c3c2e) |
| **Nexus — settings search** | Wired up the Nexus `"Search settings"` bar (previously a UI stub) to search across all top-level pages, sub-pages and settings with multi-word/fuzzy ranking, `developerMode` gating, direct deep sub-page navigation (`navigateTo` + `StackPage` stack reset), keyboard controls (`Up`/`Down`/`Enter`/`Esc`), and App Launcher-style animated result transitions (`VerticalFadeListView` + diffed `ListModel`). | [`e393b625`](https://github.com/NanKillBro/midnight-shell/commit/e393b6252d4b8e3e9f8e16bdce07c710e0aafdd3) |
| **System — battery settings** | Added a top-level **Battery** tab under Nexus → System (`BatteryPage.qml`, `batteryhelpers.js`) showing a taskbar-style battery status card (icon, level, charging state, time remaining, energy/rate/health, and thermal/lap degradation warnings), a live `PowerProfiles` slider (adapting to 2 or 3 stops with profile-hold info), deduplicated Bluetooth + UPower accessory batteries, and live `general.idle` screen-off, sleep, sleep-action, lock, audio/charging keep-awake, and controller keep-awake controls (moved from Game Mode). | [`1fa173af`](https://github.com/NanKillBro/midnight-shell/commit/1fa173af244758bd10e30e9b8d1b3bf90ecc486b) |
| **Connectivity — Bluetooth toasts** | Added `BluetoothDaemon` for Bluetooth device connect and disconnect toasts (showing device icon and reported battery level after a 400 ms settle delay, suppressing already-connected startup devices and transient pairing states), gamepad icon matching in `Icons.getBluetoothIcon()`, and the `utilities.toasts.bluetoothDeviceChanged` toggle under Nexus → Services → Notifications → Toast events. | [`bf26f25a`](https://github.com/NanKillBro/midnight-shell/commit/bf26f25abb3535813ff4a707d729d90f00710eec) |
| **Connectivity — display settings** | Added a top-level **Display** tab under Nexus → Connectivity (`DisplayPage.qml`, `MonitorCanvas.qml`, `ConfirmChangesBanner.qml`, `DisplaySettings.qml`, `displayhelpers.js`) for Hyprland Lua monitor and rendering configuration: interactive drag-and-snap monitor arrangement, capability-gated per-monitor resolution, refresh rate, scale, orientation, mirror, VRR, and HDR/SDR controls, a collapsed-by-default Advanced section (10-bit colour, colour spaces, direct scanout, tearing, Auto-HDR, XWayland zero scaling, hardware cursors, DPMS wake), a 15-second live-test auto-revert confirmation before saving to `~/.config/caelestia/hypr-monitors.lua`, and Option A locking that greys out settings already overridden in `~/.config/caelestia/hypr-user.lua`. | [`05831b76`](https://github.com/NanKillBro/midnight-shell/commit/05831b768e969f89db2d42a9047ed16cba50f882) |
| **Background — desktop clock corner fringe** | Fixed a 1px bright fringe along rounded corners of `DesktopClock` when both background blur and drop shadow are enabled by compositing the unmasked blur and background plate inside a single rounded mask wrapper (`Mask`). | [`812acb9f`](https://github.com/NanKillBro/midnight-shell/commit/812acb9f992e1cc1bb4985bdc68d35dc606d41ea) |
| **Background — upstream alignment** | Removed the fork-only Desktop Lyrics overlay and settings (dashboard media lyrics remain unchanged) and aligned the background audio visualiser (`Visualiser.qml` and `VisualiserBars`) back with upstream `caelestia-dots/shell` to reduce merge conflicts on upstream syncs. | [`13e31590`](https://github.com/NanKillBro/midnight-shell/commit/13e315907785c51f30976b657ca546d16668f4d1) |
| **Services — Quick Share port & firewall check** | Added a configurable fixed TCP port (`services.quickSharePort`, default `42580`, `0` for random ephemeral, with automatic ephemeral fallback if busy and live rebind/Avahi re-advertisement) plus an unprivileged firewall & Avahi status check (`quickshare_firewall.sh`, `quicksharefirewall.js`) under Nexus → Services → Quick Share with copyable commands for UFW, firewalld, nftables, and iptables. | [`0189b16f`](https://github.com/NanKillBro/midnight-shell/commit/0189b16f53688cacfe700b9e5e87ced3775ed43d) |
| **Shortcuts & Notifs — special-workspace fullscreen check** | Opening a Hyprland special workspace over a fullscreen app previously still blocked all shell shortcuts (`launcher`, `sidebar`, `dashboard`, `session`, etc.) because `Shortcuts.qml` and `Notifs.qml` checked the underlying normal workspace instead of the active special workspace. Both now check the open special workspace first, matching `ContentWindow.qml`. | [`6fe3c260`](https://github.com/NanKillBro/midnight-shell/commit/6fe3c260463969b794625e8dc0f1b1a51436be7d) |
| **Drawers — fullscreen drawer & focus-grab cleanup** | Closing a special workspace over a fullscreen app while the sidebar was open previously left `screenState.sidebar` and `HyprlandFocusGrab` active behind the fullscreen window. `ContentWindow.qml` now closes `sidebar`, `utilities`, `workspaceDrawer`, and tray popouts on fullscreen transitions and guards `focusGrab.active` against fullscreen state. | [`648a9384`](https://github.com/NanKillBro/midnight-shell/commit/648a9384e0895814b162de8c9be742c5b4412a2b) |
| **Nexus — fullscreen overlay setting & selector fix** | Added the **"Show over fullscreen"** (`general.showOverFullscreen`) toggle under Nexus → Panels (with per-monitor support, direct-scanout note, search indexing, and word-wrapped `ToggleRow` subtexts) and fixed the blank Notifications **"Show in fullscreen"** dropdown caused by a missing `notifFullscreenValues` reference. | [`b59ed968`](https://github.com/NanKillBro/midnight-shell/commit/b59ed968cfdba833bd3b99260b1964c8c93f93e9) |
| **Fullscreen — scanout-aware overlays & Hyprland top-layer toggle** | Added a **"Show over fullscreen without direct scanout"** (`general.showOverFullscreenWithoutScanout`, default `false`, per-monitor) toggle under Nexus → Panels that performs a single coalesced async `j/monitors` check via `HyprExtras::checkDirectScanout()` only when notifications, toasts, or OSD trigger while fullscreen (zero polling), temporarily remounting `ContentWindow` onto `WlrLayer.Overlay` only when `directScanoutTo` is inactive and returning cleanly to `WlrLayer.Top` afterward. Also added an **"Allow new top layers over fullscreen"** (`layers:allow_new_top_layers_over_existing_fullscreen`) toggle under Nexus → Display → Advanced so `caelestia-drawers` hides immediately behind fullscreen apps on Hyprland 0.57+ after closing special workspaces or temporary overlays. | [`5e0877a3`](https://github.com/NanKillBro/midnight-shell/commit/5e0877a3abe38c2a6cac283a7e7232347790b705) |

The "Fork Features" section below describes what dim-ghub's fork adds on top of caelestia.


https://github.com/user-attachments/assets/774a8872-4d95-45b9-a4b6-409d8394dadc


## Fork Features

This fork adds the following features on top of the official shell:

- **Launchers**: Emoji Picker, Clipboard History, Window Switcher, and Hyprland Keybinds.
- **Wallpapers**: GIF/video support with auto-pause, plus Wallhaven integration.
- **Games**: Playable Chrome Dino runner embedded in the notification dock.
- **Dashboard**: Developer console terminal tab with history and autocomplete.
- **Bar**: MacOS-style app dock, Material workspace icons, DND toggle, a clock hover calendar, and a live drag-and-drop components editor.
- **Desktop**: Shimeji pets, dynamic wallpaper recoloring, and Bezel Mode.
- **Lock Screen**: Configurable auto-lock on startup (`lockOnStartup`), redesigned profile and clock layout, and improved forecast UI.
- **Hyprland**: Full support for the new Lua-based window focus and dispatching commands (`hl.dsp`).
- **QuickShare**: Supports the android feature, allowing file transfers between your devices (w/ avahi daemon)
- **Polkit**: Supplies its own built-in polkit daemon, with animations.
  

## Installation

> [!NOTE]
> This repository is a maintained **FORK** of [dim-ghub/midnight-shell](https://github.com/dim-ghub/midnight-shell) and [caelestia-dots/shell](https://github.com/caelestia-dots/shell).
> This maintained fork is available at [NanKillBro/midnight-shell](https://github.com/NanKillBro/midnight-shell).

### Arch Linux (this fork)

<details><summary id="dependencies">Dependencies</summary>

-   [`midnight-cli` (this fork is recommended and required for some features to work)](https://github.com/dim-ghub/midnight-cli)
-   [`quickshell-git`](https://quickshell.outfoxxed.me) - this has to be the git version, not the latest tagged version
-   [`ddcutil`](https://github.com/rockowitz/ddcutil)
-   [`brightnessctl`](https://github.com/Hummer12007/brightnessctl)
-   [`app2unit`](https://github.com/Vladimir-csp/app2unit)
-   [`libcava`](https://github.com/LukashonakV/cava)
-   [`networkmanager`](https://gitlab.freedesktop.org/NetworkManager/NetworkManager)
-   [`lm_sensors`](https://github.com/lm-sensors/lm-sensors)
-   [`aubio`](https://github.com/aubio/aubio)
-   [`libpipewire`](https://github.com/PipeWire/pipewire)
-   [`libqalculate`](https://github.com/Qalculate/libqalculate)
-   [`protobuf`](https://protobuf.dev/)
-   [`bash`](https://www.gnu.org/software/bash)
-   `qt6-base`
-   `qt6-declarative`

Optional dependencies for [system updates](#system-updates):

-   `cachy-update` or `arch-update` — checks for updates and performs interactive upgrades.
-   `uwsm` and a terminal configured in `general.apps.terminal` — launches the updater for review and confirmation.

Build dependencies:

-   [`cmake`](https://gitlab.kitware.com/cmake/cmake)
-   [`ninja`](https://github.com/ninja-build/ninja)
</details>

**To install the shell, you can either use [pkgit](https://git.symlinx.net/pkgit) or the [AUR package](https://aur.archlinux.org/packages/midnight-shell-git)**

Using `pkgit`:

Install [`pkgit`](https://git.symlinx.net/pkgit) (also available on the AUR as [`pkgit-git`](https://aur.archlinux.org/packages/pkgit-git)).

Then you can simply install the shell directly from GitHub without cloning it:

```sh
pkgit -i https://github.com/NanKillBro/midnight-shell
```


Using `AUR`
```sh
paru -S midnight-shell-git
# or yay -S midnight-shell-git
```

> [!NOTE]
> The recommended way to fully install MiDnight Shell is using [MiDnight CLI](https://github.com/dim-ghub/midnight-cli)'s command "`caelestia install`".

#### Manual installation

To install the shell manually, install all dependencies and clone **this fork** to `$XDG_CONFIG_HOME/quickshell/caelestia`.
Then simply build and install using `cmake`:

```sh
cd $XDG_CONFIG_HOME/quickshell
git clone https://github.com/NanKillBro/midnight-shell.git caelestia

cd caelestia
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/
cmake --build build
sudo cmake --install build
```

> [!TIP]
> You can customise the installation location via the CMake flags `INSTALL_LIBDIR`, `INSTALL_QMLDIR`, and
> `INSTALL_QSCONFDIR` for the libraries (e.g. the version helper), QML plugin, and Quickshell config directories
> respectively. If you set the `INSTALL_LIBDIR` flag, the `CAELESTIA_LIB_DIR` variable must also be set to
> the same directory in your system's environment.
>
> For example, installing to `~/.config/quickshell/caelestia` for easy local changes:
>
> ```sh
> mkdir -p ~/.config/quickshell/caelestia
> cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/ -DINSTALL_QSCONFDIR="$HOME/.config/quickshell/caelestia"
> cmake --build build
> sudo cmake --install build
> sudo chown -R $USER ~/.config/quickshell/caelestia
> ```

### Nix
> [!WARNING]
> This repository has limited/no support for NixOS! Proceed at your own risk.

You can run the shell directly via `nix run`:

```sh
nix run github:NanKillBro/midnight-shell
```

Or add it to your system configuration:

```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    midnight-shell = {
      url = "github:NanKillBro/midnight-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
```

The package is available as `midnight-shell.packages.<system>.default`, which can be added to your
`environment.systemPackages`, `users.users.<username>.packages`, `home.packages` if using home-manager,
or a devshell. The shell can then be run via `midnight-shell`.

> [!TIP]
> The default package does not have the CLI enabled by default, which is required for full funcionality.
> To enable the CLI, use the `with-cli` package.

For home-manager, you can also use the MiDnight's home manager module (explained in [home manager module](#home-manager-module)) that installs and configures the shell and the CLI.

## Components

-   Widgets: [`Quickshell`](https://quickshell.outfoxxed.me)
-   Window manager: [`Hyprland`](https://hyprland.org)
-   Dots: [`caelestia`](https://github.com/caelestia-dots)

## Global Shortcuts

All keybinds are accessible via Hyprland [global shortcuts](https://wiki.hypr.land/Configuring/Basics/Binds#dbus-global-shortcuts).

### Available Shortcuts

| Shortcut Name | Description |
|---------------|-------------|
| `caelestia:controlCenter` | Open control center |
| `caelestia:launcher` | Toggle launcher |
| `caelestia:dashboard` | Toggle dashboard |
| `caelestia:session` | Toggle session menu |
| `caelestia:sidebar` | Toggle sidebar |
| `caelestia:utilities` | Toggle utilities panel |
| `caelestia:emoji` | Open emoji picker |
| `caelestia:clipboard` | Open clipboard history |
| `caelestia:windowSwitcher` | Open window switcher |
| `caelestia:keybinds` | Open keybinds list |
| `caelestia:wallpaper` | Open wallpaper picker |
| `caelestia:showall` | Toggle all UI elements |
| `caelestia:terminal` | Toggle terminal drawer |

### Hyprland Keybind Examples

To bind these shortcuts in Hyprland, add to your config:

```conf
# Launcher and UI elements
bind = SUPER, SPACE, global, caelestia:launcher
bind = SUPER, RETURN, global, caelestia:launcher
bind = SUPER, S, global, caelestia:controlCenter

# New features in this fork
bind = SUPER, E, global, caelestia:emoji
bind = SUPER, V, global, caelestia:clipboard
bind = SUPER, W, global, caelestia:windowSwitcher
bind = SUPER, K, global, caelestia:keybinds
bind = SUPER, B, global, caelestia:wallpaper
bind = SUPER, T, global, caelestia:terminal

# Other toggles
bind = SUPER, D, global, caelestia:dashboard
bind = SUPER, N, global, caelestia:sidebar
bind = SUPER, M, global, caelestia:utilities
```

## Migration from Official Caelestia

If you're migrating from the official caelestia shell to this fork, you may need to update your `shell.json` to include the new configuration options:

```json
"launcher": {
    "favouriteEmojis": [],
    "favouriteClips": []
},
"shimeji": {
    "enabled": false,
    "path": "root:/assets/shimeji/pusheen/",
    "count": 1,
    "autoHide": true,
    "excludedScreens": [],
    "screenCounts": {}
},
"background": {
    "videoWallpaperPaused": false,
    "videoWallpaperSoundEnabled": false,
    "videoWallpaperPauseOnFullscreen": false,
    "videoWallpaperPauseOnTiled": false,
    "videoWallpaperPauseOnAllDisplays": false,
    "videoWallpaperMuteOnMedia": false
},
"utilities": {
    "quickToggles": [
        { "id": "wallpaper", "enabled": true },
        { "id": "pauseWallpaper", "enabled": true }
    ]
}
```

## Usage

You can start the shell by running `caelestia shell -d` (preferred) or `qs -c caelestia -n -d`.
You may omit `-d` from the command to keep the shell attached to the current terminal if necessary,
though you likely want it to be detached (so it doesn't close when the terminal is closed).

If using the [Caelestia dotfiles][dots-repo], the shell will be autostarted on login
via a `hl.on("hyprland.start", ...)` function in the Hyprland config.

### Shortcuts/IPC

All keybinds are accessible via Hyprland [global shortcuts](https://wiki.hypr.land/Configuring/Basics/Binds#dbus-global-shortcuts).
If using the entire caelestia dots, the keybinds are already configured for you.
Otherwise, [this file](https://github.com/caelestia-dots/caelestia/blob/main/hypr/hyprland/keybinds.lua#L52-L67)
contains an example on how to use global shortcuts.

All IPC commands can be accessed via `caelestia shell ...`, for example:

```sh
caelestia shell mpris getActive trackTitle
```

You can view the list of available IPC commands by running `caelestia shell -s`.

### PFP/Wallpapers

The profile picture for the dashboard is read from the file `~/.face`. You can set it by clicking it in the dashboard,
or by manually copying or symlinking your image to the path.

The wallpapers for the wallpaper switcher are read from `~/Pictures/Wallpapers`
by default. To change it, modify `paths.wallpaperDir` in `~/.config/caelestia/shell.json`.

To set the wallpaper, you can type `>wallpaper` in the launcher to open the wallpaper switcher.
Alternatively, you can also use `caelestia wallpaper -f <path_to_wallpaper>` to set the wallpaper directly.
Use `caelestia wallpaper -h` for more info about this command.

### System updates

Open **Nexus → System → Updates** to view saved system, AUR and Flatpak updates, including
version changes when available. Package data loads only when this page opens; opening other
Settings pages does not trigger an update check. Search and source filters help navigate large lists.

On Arch-based systems, install `cachy-update` or `arch-update` to enable update actions.
Cachy-Update takes priority when both commands are available. The page reads the helper's existing
cache from `${XDG_STATE_HOME:-$HOME/.local/state}/arch-update/` and follows its configuration for
repository, AUR and Flatpak checks.

- **Check for updates** runs a fresh check. Checks time out after five minutes; failures show an
  error and preserve the previous list. The timestamp identifies saved or stale results.
- **Install updates** opens the interactive helper through `uwsm` in the terminal configured by
  `general.apps.terminal`, where you can review and confirm the full upgrade. Check again after
  finishing to refresh the page.

If neither helper is installed, the page shows an installation message and disables both actions.
Existing cached results remain viewable.

### External devices

Open **Nexus → Connectivity → External devices** to view connected hardware and mounted storage.
Connect/disconnect toasts are enabled by default. Toggle **External device changes** in
**Nexus → Shell → Services → Notifications → Toast events**, or set
`utilities.toasts.externalDeviceChanged` in `shell.json`. Turning off toasts keeps the device list
active. Device monitoring uses the native plugin; rebuild and install it when upgrading from a
version without this feature.

### Focused VRAM boost

Open **Nexus → Game Mode → Focused VRAM boost** (or set `utilities.vramBooster.enabled` and
`utilities.vramBooster.percentage` in `shell.json`) to protect discrete GPU VRAM (`dmem.low`) for
the currently focused Hyprland window. This runs independently of the Game Mode toggle.

Requirements:

- A `dmem`-capable kernel (Linux 7.3+, `linux-cachyos`, or `linux-dmemcg`) and a discrete GPU
  exposed in `/sys/fs/cgroup/dmem.capacity`.
- `dmemcg-booster` (`dmemcg-booster-user.service` / `dmemcg-booster-system.service`) enabled so the
  `dmem` controller is delegated to `app.slice`.
- Apps running in systemd `app.slice` scopes (e.g. via `uwsm app --`, used by the shell launcher).

Disable or remove standalone `hyprland-focused-booster` when enabling this feature so two daemons
do not contend on `dmem.low`. Live status can be checked via IPC (`caelestia shell vramBooster
activeCgroup`, `isRunning`, `isAvailable`, `devices`, `lastError`).

### Screen recorder replay mode

When `gpu-screen-recorder` is running in replay mode (`-r <seconds>`, such as when started from
`gpu-screen-recorder-ui`), the Utilities **Screen recorder** card detects the replay buffer rather
than treating it as an unbounded recording:

- Displays a steady **REPLAY** badge and the replay buffer duration (`Last 15:00` once filled, or
  `<elapsed> / <duration>` while filling — resetting the local fill timer after a save when
  `-restart-replay-on-save yes` is active).
- **Save** sends `SIGUSR1` directly to the replay `gpu-screen-recorder` PID (preserving
  `gpu-screen-recorder-ui`'s save handling) and briefly confirms with **Replay saved**.
- **Stop** sends `SIGINT` directly to the replay PID so replay stops cleanly without killing
  `gpu-screen-recorder-ui` or invoking `caelestia record`.
- Regular recordings started from the shell (`caelestia record`) or externally continue to show the
  `REC` badge, elapsed timer, and Pause/Stop controls.

### Nexus settings search

Type into the **Search settings** bar at the top of Nexus to find top-level pages, nested sub-pages,
and individual settings across all sections:

- Supports case-insensitive multi-word queries, acronym/compact fuzzy matching, and automatically
  hides developer-only entries (`Shell Tokens`) unless Developer Mode is enabled.
- Selecting a result jumps directly to its page and nested sub-page stack (for example,
  `Panels › Taskbar › Clock` or `Services › Game mode › Target windows`) while keeping normal Back
  navigation intact.
- Supports keyboard navigation (`Up` / `Down` to move selection, `Enter` to open, `Esc` to clear the
  search query first before closing Nexus) with smooth App Launcher-style list transitions.

### Nexus battery settings

Open **Nexus → System → Battery** to manage power, accessories, and idle behaviour in one place:

- **Battery status**: displays a dynamic battery icon matching the taskbar, charge percentage,
  charging/discharging status, estimated time remaining or until full, energy/power-rate/health
  readouts when reported by `UPower`, and thermal/lap performance degradation warnings.
- **Power profile slider**: switch between **Power Saver**, **Balanced**, and **Performance**
  (adapting to two stops when `PowerProfiles.hasPerformanceProfile` is false) via drag, scroll, or
  clicking stop labels, synced live with `power-profiles-daemon` and the taskbar popout.
- **Accessory batteries**: lists battery levels for connected Bluetooth devices and wireless UPower
  peripherals (mice, keyboards, headsets, controllers) with MAC/name deduplication so Bluetooth
  devices reported by both BlueZ and UPower appear once.
- **Screen & sleep**: edits `general.idle` in `~/.config/caelestia/shell.json` live (no Hyprland
  config changes needed) for **Turn off display**, **Sleep**, **Sleep action**
  (`suspendThenHibernate` / `suspend` / `hibernate`), **Lock screen**, **Lock before sleep**,
  **Keep awake while playing audio**, **Keep awake while charging**, and **Controller keeps awake**
  / **Controller hold time** (moved from Game Mode).

## Updating

### Packaged install (AUR)

If you installed via `pkgit`, you can update using `pkgit -u`.
> [!NOTE]
> If `pkgit -u` fails to update the shell for any reason, run `pkgit -fi midnight-shell`. If that command throws an error, simply run it again.

If installed manually, pull the latest changes and re-run the installation:

```sh
cd $XDG_CONFIG_HOME/quickshell/caelestia
git pull
pkgit -i .
```

## Uninstalling

To cleanly uninstall the shell and its components, simply run `pkgit`'s uninstall command:

```sh
pkgit -r midnight-shell
```

or your AUR helper's uninstall command.

## Configuring

All configuration options belong in `~/.config/caelestia/shell.json`. This file is _not_ created by
default; you must create it manually. Options that you omit from the config file will use their default
values.

### Per-monitor configuration

You can configure per-monitor options in `~/.config/caelestia/monitors/<monitor_name>/shell.json`.
List the names of your available monitors by running:

```sh
hyprctl monitors -j | jq -r '.[].name'
```

Options set in these files will **override** the respective options in the global config. Any options not present in
per-monitor configs will inherit their values from the global config.


For example, to automatically hide the bar on the monitor named `DP-1`:

**`~/.config/caelestia/monitors/DP-1/shell.json`**

```json
{
    "bar": {
        "persistent": false
    }
}
```

> [!NOTE]
> Not all options respect per-monitor overrides. Most notably, the following options will only read
> from the global config, and ignore the respective option in per-monitor config files.
>
> <details><summary>Ignored options</summary>
>
> - `appearance`: `anim.*`, `transparency.*`, `pitchBlack`, `islands`
> - `audio`: all options
> - `bar.tray`: `hiddenIcons`, `iconSubs`
> - `bar.workspaces`: `ignoredTags`, `specialWorkspaceIcons`, `windowIcons`, `workspaceIcons`, `wsIcons`
> - `dashboard`: `mediaUpdateInterval`, `profilePicShape`, `resourceUpdateInterval`
> - `general`: `apps.*`, `battery.*`, `idle.*`, `language`, `logo`
> - `launcher`: `actionPrefix`, `actions`, `emoji`, `enableDangerousActions`, `favouriteApps`, `hiddenApps`, `specialPrefix`, `useFuzzy.*`, `vimKeybinds`
> - `lock`: `enableFaceAuth`, `enableFprint`, `faceAuthProvider`, `maxFaceAuthTries`, `maxFprintTries`, `triggerFaceAuthOnWake`
> - `nexus`: `networkRescanInterval`
> - `notifs`: `actionOnClick`, `defaultExpireTimeout`, `expire`, `fullscreen`, `fullscreenExpireTimeout`
> - `paths`: `lyricsDir`, `wallpaperDir`
> - `services`: `audioIncrement`, `brightnessIncrement`, `clockFormat`, `dataUnits`, `defaultPlayer`, `gpuType`, `lyricsBackend`, `maxVolume`, `playerAliases`, `quickSharePort`, `sensorUnits`, `smartScheme`, `visualiserBars`, `weatherLocation`, `weatherUnits`
> - `utilities`: `gameMode.*`, `toasts.*`, `vpn.*`, `vramBooster.*`
>
> </details>

### Example configuration

> [!WARNING]
> The example configuration includes **ALL** configuration options in `shell.json`. It is
> **not** recommended to copy and paste this entire configuration into `shell.json`,
> as options or their default values may change across updates, resulting in a stale config.
>
> This is meant to serve as a reference of all the available options, and you should
> <ins>only add the ones you want to change</ins> to `shell.json`.

<details><summary>Example config</summary>

```json
{
    "ai": {
        "activeOllamaModel": "llama3",
        "activeProvider": "ollama",
        "defaultOllamaModel": "llama3",
        "defaultProvider": "ollama",
        "enableCelestialMode": false,
        "enableOllama": true,
        "enableOpenClaw": false,
        "enableOpenRouter": false,
        "ollamaModel": "llama3",
        "ollamaUrl": "http://localhost:11434",
        "openClawModel": "openclaw/default",
        "openClawToken": "",
        "openClawUrl": "http://127.0.0.1:18789",
        "openRouterApiKey": "",
        "openRouterModel": "openrouter/auto",
        "openRouterUrl": "https://openrouter.ai/api/v1",
        "recentModels": [],
        "saveChatHistory": true,
        "snapToDefaultOllama": true
    },
    "appearance": {
        "anim": {
            "durations": {
                "scale": 1
            }
        },
        "deformScale": 1,
        "font": {
            "body": {
                "family": "GoogleSansFlex",
                "large": {
                    "family": "",
                    "italic": false,
                    "size": 16,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 400
                },
                "medium": {
                    "family": "",
                    "italic": false,
                    "size": 14,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 400
                },
                "small": {
                    "family": "",
                    "italic": false,
                    "size": 12,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 400
                }
            },
            "clock": "Rubik",
            "headline": {
                "family": "GoogleSansFlex",
                "large": {
                    "family": "",
                    "italic": false,
                    "size": 32,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 500
                },
                "medium": {
                    "family": "",
                    "italic": false,
                    "size": 28,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 500
                },
                "small": {
                    "family": "",
                    "italic": false,
                    "size": 24,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 500
                }
            },
            "icon": {
                "extraLarge": {
                    "family": "",
                    "italic": false,
                    "size": 36,
                    "vaxes": {},
                    "weight": 400
                },
                "family": "Material Symbols Rounded",
                "large": {
                    "family": "",
                    "italic": false,
                    "size": 24,
                    "vaxes": {},
                    "weight": 400
                },
                "medium": {
                    "family": "",
                    "italic": false,
                    "size": 18,
                    "vaxes": {},
                    "weight": 400
                },
                "small": {
                    "family": "",
                    "italic": false,
                    "size": 15,
                    "vaxes": {},
                    "weight": 400
                }
            },
            "label": {
                "family": "GoogleSansFlex",
                "large": {
                    "family": "",
                    "italic": false,
                    "size": 14,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 500
                },
                "medium": {
                    "family": "",
                    "italic": false,
                    "size": 12,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 500
                },
                "small": {
                    "family": "",
                    "italic": false,
                    "size": 11,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 400
                }
            },
            "mono": {
                "family": "CaskaydiaCove NF",
                "large": {
                    "family": "",
                    "italic": false,
                    "size": 16,
                    "vaxes": {},
                    "weight": 400
                },
                "medium": {
                    "family": "",
                    "italic": false,
                    "size": 14,
                    "vaxes": {},
                    "weight": 400
                },
                "small": {
                    "family": "",
                    "italic": false,
                    "size": 12,
                    "vaxes": {},
                    "weight": 400
                }
            },
            "scale": 1,
            "title": {
                "family": "GoogleSansFlex",
                "large": {
                    "family": "",
                    "italic": false,
                    "size": 22,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 500
                },
                "medium": {
                    "family": "",
                    "italic": false,
                    "size": 16,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 500
                },
                "small": {
                    "family": "",
                    "italic": false,
                    "size": 14,
                    "vaxes": {
                        "ROND": 25
                    },
                    "weight": 500
                }
            },
            "workspaces": "Rubik"
        },
        "padding": {
            "scale": 1
        },
        "pitchBlack": false,
        "rounding": {
            "scale": 1
        },
        "spacing": {
            "scale": 1
        },
        "transparency": {
            "base": 0.85,
            "enabled": false,
            "layers": 0.4
        }
    },
    "audio": {
        "sounds": {
            "cameraClick": true,
            "chargingStarted": true,
            "disabledNotifApps": [],
            "effectTick": true,
            "enabled": true,
            "lock": true,
            "lowBattery": true,
            "notificationSound": "Iapetus.wav",
            "notificationVolume": 1,
            "screenRecord": true,
            "sfxVolume": 1,
            "unlock": true
        }
    },
    "general": {
        "logo": "",
        "showOverFullscreen": false,
        "mediaGifSpeedAdjustment": 300,
        "sessionGifSpeed": 0.7,
        "apps": {
            "terminal": ["foot"],
            "audio": ["pwvucontrol"],
            "playback": ["mpv"],
            "explorer": ["thunar"]
        },
        "idle": {
            "lockBeforeSleep": true,
            "inhibitWhenAudio": true,
            "inhibitWhenCharging": false,
            "inhibitWhenJoystick": true,
            "joystickTimeout": 30,
            "timeouts": [
                {
                    "timeout": 180,
                    "idleAction": "lock",
                    "inhibitWhenAudio": false,
                    "inhibitWhenCharging": false,
                    "respectInhibitors": true
                },
                {
                    "timeout": 300,
                    "idleAction": "dpms off",
                    "returnAction": "dpms on"
                },
                {
                    "timeout": 600,
                    "idleAction": ["suspendThenHibernate"]
                }
            ]
        },
        "battery": {
            "warnLevels": [
                {
                    "level": 20,
                    "title": "Low battery",
                    "message": "You might want to plug in a charger",
                    "icon": "battery_android_frame_2"
                },
                {
                    "level": 10,
                    "title": "Did you see the previous message?",
                    "message": "You should probably plug in a charger <b>now</b>",
                    "icon": "battery_android_frame_1"
                },
                {
                    "level": 5,
                    "title": "Critical battery level",
                    "message": "PLUG THE CHARGER RIGHT NOW!!",
                    "icon": "battery_android_alert",
                    "critical": true
                }
            ],
            "criticalLevel": 3
        }
    },
    "background": {
        "desktopClock": {
            "background": {
                "blur": true,
                "enabled": false,
                "opacity": 0.7
            },
            "enabled": false,
            "invertColors": false,
            "position": "bottom-right",
            "scale": 1,
            "shadow": {
                "blur": 0.4,
                "enabled": true,
                "opacity": 0.7
            }
        },
        "enabled": true,
        "videoWallpaperMuteOnMedia": false,
        "videoWallpaperPauseOnAllDisplays": false,
        "videoWallpaperPauseOnFullscreen": false,
        "videoWallpaperPauseOnTiled": false,
        "videoWallpaperPaused": false,
        "videoWallpaperSoundEnabled": false,
        "visualiser": {
            "autoHide": true,
            "blur": false,
            "enabled": false,
            "rounding": 1,
            "spacing": 1,
            "centerGap": 0.2
        },
        "wallpaperEnabled": true
    },
    "bar": {
        "persistent": true,
        "showOnHover": true,
        "dragThreshold": 20,
        "scrollActions": {
            "workspaces": true,
            "volume": true,
            "brightness": true
        },
        "popouts": {
            "activeWindow": true,
            "tray": true,
            "statusIcons": true,
            "clock": true
        },
        "workspaces": {
            "shown": 5,
            "activeIndicator": true,
            "occupiedBg": false,
            "showWindows": true,
            "showWindowsOnSpecialWorkspaces": true,
            "maxWindowIcons": 5,
            "activeTrail": false,
            "perMonitorWorkspaces": true,
            "displayType": "shapes",
            "label": "  ",
            "occupiedLabel": "󰮯",
            "activeLabel": "󰮯",
            "capitalisation": "preserve",
            "specialWorkspaceIcons": [
                {
                    "name": "steam",
                    "icon": "sports_esports"
                }
            ],
            "ignoredTags": [
                "hide_in_bar",
                "xwl_popup"
            ],
            "windowIcons": [
                {
                    "regex": "steam(_app_(default|[0-9]+))?",
                    "icon": "sports_esports"
                }
            ]
        },
        "activeWindow": {
            "compact": false,
            "inverted": false,
            "showOnHover": true
        },
        "clock": {
            "background": false,
            "showDate": false,
            "showIcon": true
        },
        "dock": {
            "monitorCenter": true,
            "recolourIcons": false
        },
        "dragThreshold": 20,
        "peripheralBatteryExcluded": [],
        "statusIcons": [
            {
                "id": "lockStatus",
                "enabled": true
            },
            {
                "id": "audio",
                "enabled": false
            },
            {
                "id": "microphone",
                "enabled": false
            },
            {
                "id": "kbLayout",
                "enabled": false
            },
            {
                "id": "network",
                "enabled": true
            },
            {
                "id": "bluetooth",
                "enabled": true
            },
            {
                "id": "battery",
                "enabled": true
            },
            {
                "id": "peripheralBattery",
                "enabled": false
            },
            {
                "id": "notifications",
                "enabled": true
            }
        ],
        "tray": {
            "background": false,
            "compact": false,
            "hiddenIcons": [],
            "iconSubs": [],
            "recolour": false
        },
        "workspaces": {
            "activeIndicator": true,
            "activeLabel": " \udb82\udfaf",
            "activeTrail": false,
            "capitalisation": "preserve",
            "label": "\uf444 ",
            "maxWindowIcons": 5,
            "occupiedBg": false,
            "occupiedLabel": " \udb82\udfaf",
            "perMonitorWorkspaces": true,
            "showWindows": true,
            "showWindowsOnSpecialWorkspaces": true,
            "shown": 5,
            "specialWorkspaceIcons": [],
            "useIcon": true,
            "windowIcons": [
                {
                    "icon": "sports_esports",
                    "regex": "steam(_app_(default|[0-9]+))?"
                }
            ],
            "wsIcons": []
        }
    },
    "border": {
        "rounding": 25,
        "smoothing": 20,
        "thickness": 10
    },
    "dashboard": {
        "colorizeMediaGif": true,
        "dragThreshold": 50,
        "enabled": true,
        "mediaUpdateInterval": 500,
        "performance": {
            "showBattery": true,
            "showCpu": true,
            "showGpu": true,
            "showMemory": true,
            "showNetwork": true,
            "showStorage": true
        },
        "profilePicShape": 9,
        "resourceUpdateInterval": 1000,
        "showDashboard": true,
        "showHyprlandSplash": false,
        "showMedia": true,
        "showOnHover": true,
        "showPerformance": true,
        "showTerminal": true,
        "showWeather": true
    },
    "enabled": true,
    "general": {
        "apps": {
            "audio": [
                "pavucontrol"
            ],
            "explorer": [
                "thunar"
            ],
            "playback": [
                "mpv"
            ],
            "terminal": [
                "foot"
            ]
        },
        "battery": {
            "criticalLevel": 3,
            "warnLevels": [
                {
                    "icon": "battery_android_frame_2",
                    "level": 20,
                    "message": "You might want to plug in a charger",
                    "title": "Low battery"
                },
                {
                    "icon": "battery_android_frame_1",
                    "level": 10,
                    "message": "You should probably plug in a charger <b>now</b>",
                    "title": "Did you see the previous message?"
                },
                {
                    "critical": true,
                    "icon": "battery_android_alert",
                    "level": 5,
                    "message": "PLUG THE CHARGER RIGHT NOW!!",
                    "title": "Critical battery level"
                }
            ]
        },
        "idle": {
            "inhibitWhenAudio": true,
            "inhibitWhenJoystick": true,
            "joystickTimeout": 30,
            "lockBeforeSleep": true,
            "timeouts": [
                {
                    "idleAction": "lock",
                    "timeout": 180
                },
                {
                    "idleAction": "dpms off",
                    "returnAction": "dpms on",
                    "timeout": 300
                },
                {
                    "idleAction": [
                        "loginctl",
                        "suspend"
                    ],
                    "timeout": 600
                }
            ]
        },
        "logo": "",
        "mediaGifSpeedAdjustment": 300,
        "sessionGifSpeed": 0.7,
        "showOverFullscreen": false
    },
    "launcher": {
        "actionPrefix": ">",
        "actions": [
            {
                "command": [
                    "autocomplete",
                    "calc"
                ],
                "description": "Do simple math equations (powered by Qalc)",
                "icon": "calculate",
                "name": "Calculator"
            },
            {
                "command": [
                    "autocomplete",
                    "scheme"
                ],
                "description": "Change the current colour scheme",
                "icon": "palette",
                "name": "Scheme"
            },
            {
                "command": [
                    "autocomplete",
                    "wallpaper"
                ],
                "description": "Change the current wallpaper",
                "icon": "image",
                "name": "Wallpaper"
            },
            {
                "command": [
                    "autocomplete",
                    "variant"
                ],
                "description": "Change the current scheme variant",
                "icon": "colors",
                "name": "Variant"
            },
            {
                "command": [
                    "caelestia",
                    "wallpaper",
                    "-r"
                ],
                "description": "Switch to a random wallpaper",
                "icon": "casino",
                "name": "Random"
            },
            {
                "command": [
                    "setMode",
                    "light"
                ],
                "description": "Change the scheme to light mode",
                "icon": "light_mode",
                "name": "Light"
            },
            {
                "command": [
                    "setMode",
                    "dark"
                ],
                "description": "Change the scheme to dark mode",
                "icon": "dark_mode",
                "name": "Dark"
            },
            {
                "command": [
                    "loginctl",
                    "poweroff"
                ],
                "dangerous": true,
                "description": "Shutdown the system",
                "icon": "power_settings_new",
                "name": "Shutdown"
            },
            {
                "command": [
                    "loginctl",
                    "reboot"
                ],
                "dangerous": true,
                "description": "Reboot the system",
                "icon": "cached",
                "name": "Reboot"
            },
            {
                "command": [
                    "hyprctl",
                    "dispatch",
                    "exit"
                ],
                "dangerous": true,
                "description": "Log out of the current session",
                "icon": "exit_to_app",
                "name": "Logout"
            },
            {
                "command": [
                    "loginctl",
                    "lock-session"
                ],
                "description": "Lock the current session",
                "icon": "lock",
                "name": "Lock"
            },
            {
                "command": [
                    "loginctl",
                    "suspend"
                ],
                "description": "Suspend then hibernate",
                "icon": "bedtime",
                "name": "Sleep"
            },
            {
                "command": [
                    "caelestia",
                    "shell",
                    "nexus",
                    "open"
                ],
                "description": "Configure the shell",
                "icon": "settings",
                "name": "Settings"
            },
            {
                "command": [
                    "autocomplete",
                    "emoji"
                ],
                "description": "Pick an emoji to copy",
                "icon": "emoji_emotions",
                "name": "Emoji"
            },
            {
                "command": [
                    "autocomplete",
                    "clipboard"
                ],
                "description": "View clipboard history",
                "icon": "content_paste",
                "name": "Clipboard"
            },
            {
                "command": [
                    "autocomplete",
                    "windows"
                ],
                "description": "Switch to another window",
                "enabled": true,
                "icon": "apps",
                "name": "Windows"
            },
            {
                "command": [
                    "autocomplete",
                    "keybinds"
                ],
                "description": "View all keybinds",
                "icon": "keyboard",
                "name": "Keybinds"
            }
        ],
        "dragThreshold": 50,
        "enableDangerousActions": false,
        "enabled": true,
        "favouriteApps": [],
        "favouriteClips": [],
        "favouriteEmojis": [],
        "hiddenApps": [],
        "maxShown": 7,
        "maxWallpapers": 9,
        "showOnHover": false,
        "specialPrefix": "@",
        "useFuzzy": {
            "actions": false,
            "apps": false,
            "clipboard": false,
            "emoji": false,
            "schemes": false,
            "variants": false,
            "wallpapers": false
        },
        "vimKeybinds": false
    },
    "lock": {
        "enabled": true,
        "useWallpaper": false,
        "enableFprint": true,
        "hideNotifs": false,
        "maxFprintTries": 5,
        "profilePicShape": 12,
        "recolourLogo": true,
        "enableFaceAuth": true,
        "faceAuthProvider": "Howdy",
        "maxFaceAuthTries": 3,
        "triggerFaceAuthOnWake": true,
        "enableSessionControls": true
    },
    "nexus": {
        "networkRescanInterval": 15000,
        "wallpapersPerRow": 4
    },
    "notifs": {
        "actionOnClick": false,
        "clearThreshold": 0.3,
        "defaultExpireTimeout": 5000,
        "expandThreshold": 20,
        "expire": true,
        "fullscreen": "On",
        "defaultExpireTimeout": 5000,
        "fullscreenExpireTimeout": 2000,
        "groupPreviewNum": 3,
        "openExpanded": false
    },
    "osd": {
        "enableBrightness": true,
        "enableMicrophone": false,
        "enabled": true,
        "hideDelay": 2000
    },
    "paths": {
        "cacheDir": "/home/dim/.cache/caelestia",
        "lockNoNotifsPic": "root:/assets/dino.png",
        "lyricsDir": "/home/dim/Music/Lyrics/",
        "mediaGif": "root:/assets/bongocat.gif",
        "noNotifsPic": "root:/assets/dino.png",
        "sessionGif": "root:/assets/kurukuru.gif",
        "wallpaperDir": "/home/dim/Pictures/Wallpapers"
    },
    "services": {
        "weatherLocation": "",
        "useFahrenheit": false,
        "useFahrenheitPerformance": false,
        "useTwelveHourClock": false,
        "gpuType": "Auto",
        "visualiserBars": 60,
        "audioIncrement": 0.1,
        "brightnessIncrement": 0.1,
        "defaultPlayer": "Spotify",
        "gpuType": "",
        "lyricsBackend": "Auto",
        "maxVolume": 1,
        "playerAliases": [
            {
                "from": "com.github.th_ch.youtube_music",
                "to": "YT Music"
            }
        ],
        "quickSharePort": 42580,
        "smartScheme": true,
        "useFahrenheit": true,
        "useFahrenheitPerformance": false,
        "useTwelveHourClock": true,
        "visualiserBars": 60,
        "weatherLocation": ""
    },
    "session": {
        "commands": {
            "hibernate": [
                "loginctl",
                "hibernate"
            ],
            "logout": [
                "hyprctl",
                "dispatch",
                "exit"
            ],
            "reboot": [
                "loginctl",
                "reboot"
            ],
            "shutdown": [
                "loginctl",
                "poweroff"
            ],
            "lock": [
                "loginctl",
                "lock-session"
            ]
        },
        "dragThreshold": 30,
        "enabled": true,
        "icons": {
            "hibernate": "downloading",
            "logout": "logout",
            "reboot": "cached",
            "shutdown": "power_settings_new",
            "lock": "lock"
        },
        "vimKeybinds": false
    },
    "shimeji": {
        "autoHide": true,
        "count": 1,
        "enabled": true,
        "excludedScreens": [],
        "path": "root:/assets/shimeji/pusheen/",
        "screenCounts": {}
    },
    "sidebar": {
        "enabled": true,
        "showOnHover": false,
        "minHoverThreshold": 200,
        "dragThreshold": 80
    },
    "utilities": {
        "enabled": true,
        "maxToasts": 4,
        "quickToggles": [
            {
                "enabled": true,
                "id": "wifi"
            },
            {
                "enabled": true,
                "id": "bluetooth"
            },
            {
                "enabled": true,
                "id": "quickshare"
            },
            {
                "enabled": true,
                "id": "mic"
            },
            {
                "enabled": true,
                "id": "settings"
            },
            {
                "enabled": true,
                "id": "gameMode"
            },
            {
                "enabled": true,
                "id": "dnd"
            },
            {
                "enabled": false,
                "id": "vpn"
            },
            {
                "enabled": true,
                "id": "wallpaper"
            }
        ],
        "toasts": {
            "audioInputChanged": true,
            "audioOutputChanged": true,
            "bluetoothDeviceChanged": true,
            "capsLockChanged": true,
            "chargingChanged": true,
            "configLoaded": true,
            "dndChanged": true,
            "externalDeviceChanged": true,
            "fullscreen": "off",
            "gameModeChanged": true,
            "kbLayoutChanged": true,
            "kbLimit": true,
            "nowPlaying": false,
            "numLockChanged": true,
            "transparency": false,
            "transparencyBase": 0.85,
            "vpnChanged": true
        },
        "vpn": {
            "enabled": false,
            "provider": []
        },
        "gameMode": {
            "autoEnable": true,
            "autoEnableRegexes": [],
            "disableHyprlandAnimations": true,
            "disableHyprlandBlur": true,
            "disableHyprlandGaps": true,
            "disableHyprlandShadows": true,
            "disableShimeji": true,
            "disableShellTransparency": true,
            "disableToastTransparency": true,
            "disableWindowTransparency": true,
            "options": {
                "animations:enabled": 0,
                "decoration:blur:enabled": 0,
                "decoration:rounding": 0,
                "decoration:shadow:enabled": 0,
                "general:allow_tearing": 1,
                "general:border_size": 1,
                "general:gaps_in": 0,
                "general:gaps_out": 0
            }
        },
        "vramBooster": {
            "enabled": false,
            "percentage": 100
        }
    },
    "winfo": {}
}
```

</details>

### Advanced configuration

> [!CAUTION]
> Do NOT change any of these options unless you know what you are doing. These options control the
> tokens used internally within the shell, and can cause visual issues if modified incorrectly.
> The available options may change or be removed without notice across versions.

A separate `~/.config/caelestia/shell-tokens.json` file allows editing the internal tokens without
touching the source code of the shell. These tokens affect the dimensions and appearance of visual elements,
including individual rounding, spacing, padding, font size, animation durations and curves, and the sizes of
certain components. The appearance scale values in `shell.json` are multiplied against these base
token values to produce the final computed values.

Per-monitor token overrides are also available at
`~/.config/caelestia/monitors/<monitor_name>/shell-tokens.json`.

### Home Manager Module

For NixOS users, a Home Manager module is also available.

<details><summary><code>home.nix</code></summary>

```nix
programs.caelestia = {
  enable = true;
  systemd = {
    enable = false; # if you prefer starting from your compositor
    target = "graphical-session.target";
    environment = [];
  };
  settings = {
    bar.statusIcons = [
      { id = "lockStatus"; enabled = true; }
      { id = "network"; enabled = true; }
      { id = "bluetooth"; enabled = true; }
      { id = "battery"; enabled = false; }
    ];
    paths.wallpaperDir = "~/Images";
  };
  cli = {
    enable = true; # Also add caelestia-cli to path
    settings = {
      theme.enableGtk = false;
    };
  };
};
```

The module automatically adds the shell to the path with **full functionality**. The CLI is not required; however, you can enable and configure it.

</details>

## FAQ

### Need help or support?

You can join the Caelestia Discord server for assistance and discussion [here][discord].

### I want to make my own changes to the Hyprland config!

Try disabling VRR in the hyprland config. You can do this by adding the following to `~/.config/caelestia/hypr-user.conf`:

```conf
misc {
    vrr = 0
}
```

### How do I enable blur for the Polkit dialog?

Add the following layer rule to your `~/.config/caelestia/hypr-user.conf`:

```conf
layerrule = no_anim true, match:namespace caelestia-polkit, blur true, ignore_alpha 0.1
```

### I want to make my own changes to the hyprland config!

You can add your custom hyprland configs to `~/.config/caelestia/hypr-user.conf`.

### I want to make my own changes to other stuff!

See the [manual installation](#manual-installation) section for this fork.

### I want to disable ___ feature!

Please read the [configuring](#configuring) section in the readme.
If there is no corresponding option, make feature request.

### How do I make my colour scheme change to match my wallpaper?

Set a wallpaper via `>wallpaper` in the launcher or `caelestia wallpaper`, and set the scheme to the dynamic scheme via 
`>scheme` in the launcher or `caelestia scheme set`, e.g.:

```sh
caelestia wallpaper -f <path_to_wallpaper>
caelestia scheme set -n dynamic
```

### My wallpapers aren't showing up in the launcher!

The launcher pulls wallpapers from `~/Pictures/Wallpapers` by default. You can change this in the config. Additionally,
the launcher only shows an odd number of wallpapers at one time. If you only have 2 wallpapers, consider getting more
(or just putting one).

## Credits

Originally created as MiDnight Shell by [@dim-ghub](https://github.com/dim-ghub) on top of [caelestia-dots/shell](https://github.com/caelestia-dots/shell), and now maintained by [@NanKillBro](https://github.com/NanKillBro).

Thanks to the Hyprland Discord community (especially the homies in #rice-discussion) for all the help and suggestions
for improving these dots!

A special thanks to [@outfoxxed](https://github.com/outfoxxed) for making Quickshell and the effort put into fixing issues
and implementing various feature requests.

Another special thanks to [@end_4](https://github.com/end-4) for his [config](https://github.com/end-4/dots-hyprland)
which helped me a lot with learning how to use Quickshell.

Finally, another thank you to all the configs I took inspiration from (only one for now):

-   [Axenide/Ax-Shell](https://github.com/Axenide/Ax-Shell)

## Stonks 📈

<a href="https://www.star-history.com/#NanKillBro/midnight-shell&Date">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=NanKillBro/midnight-shell&type=Date&theme=dark" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=NanKillBro/midnight-shell&type=Date" />
   <img alt="Star History Chart" src="https://api.star-history.com/svg?repos=NanKillBro/midnight-shell&type=Date" />
 </picture>
</a>

[dots-repo]: https://github.com/caelestia-dots/caelestia
[discord]: https://caelestiashell.com/discord
