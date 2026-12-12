pragma Singleton

import QtQuick
import Caelestia.I18n

QtObject {
    id: root

    readonly property var pageKeywords: ({
            0: "wallpaper style theme dark light colours colors transparency bezel islands",
            1: "background desktop clock visualiser visualizer shimeji",
            2: "tokens rounding spacing padding font sizes developer",
            3: "display monitor screen resolution refresh rate hz scale orientation rotate position layout mirror vrr adaptive sync freesync gsync hdr 10-bit bitdepth colour color space direct scanout tearing xwayland",
            4: "network wifi wi-fi ethernet vpn internet connection",
            5: "bluetooth connected devices pairing audio headset mouse keyboard",
            6: "external devices usb hardware storage drives peripherals",
            7: "audio sound volume sfx effects microphone speaker mute",
            8: "battery power profile saver balanced performance charging accessories bluetooth sleep suspend hibernate display dpms screen timeout idle lock controller gamepad joystick joywake",
            9: "updates system packages pacman aur flatpak cachy upgrade",
            10: "plugins extensions modules",
            11: "panels dashboard taskbar bar launcher sidebar utilities dock",
            12: "apps applications default browser terminal editor favourites hidden",
            13: "hyprland window manager variables keybinds shortcuts user config lua",
            14: "services polling lyrics game mode notifications toasts discord pip quick share vram",
            15: "language region locale weather temperature units clock format 12h 24h",
            16: "about system info hostname distro kernel firmware credits developer mode"
        })

    readonly property list<var> extraEntries: [
        // 0: Wallpaper & style
        {
            pageIdx: 0,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Display wallpaper"),
            description: Tr.tr("Recolor wallpaper, hardware decoder, animated transitions"),
            keywords: "wallpaper recolor video hardware decoder battery pause transitions"
        },
        {
            pageIdx: 0,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Transparency"),
            description: Tr.tr("Base and layer transparency levels"),
            keywords: "transparent opacity blur glass appearance"
        },
        {
            pageIdx: 0,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Dark theme"),
            description: Tr.tr("Switch between dark and light shell appearance"),
            keywords: "light mode dark mode appearance theme"
        },
        {
            pageIdx: 0,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Bezel mode (Pitch black)"),
            description: Tr.tr("Make the shell pitch black to blend with display bezels"),
            keywords: "oled black bezel islands floating widget"
        },
        {
            pageIdx: 0,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Islands"),
            description: Tr.tr("Floating widget style for shell elements"),
            keywords: "floating widgets appearance experimental"
        },
        {
            pageIdx: 0,
            subPages: [1],
            kind: "subpage",
            icon: "wallpaper",
            label: Tr.tr("Select wallpaper"),
            description: Tr.tr("Browse and choose local wallpapers"),
            keywords: "wallpapers image gif video background"
        },
        {
            pageIdx: 0,
            subPages: [1, 4],
            kind: "subpage",
            icon: "image_search",
            label: Tr.tr("Wallhaven"),
            breadcrumb: `${Tr.tr("Wallpaper & style")} › ${Tr.tr("Select wallpaper")}`,
            description: Tr.tr("Search and download online wallpapers"),
            keywords: "wallhaven online wallpaper download"
        },
        {
            pageIdx: 0,
            subPages: [1, 5],
            kind: "subpage",
            icon: "movie",
            label: Tr.tr("Wallpaper Engine"),
            breadcrumb: `${Tr.tr("Wallpaper & style")} › ${Tr.tr("Select wallpaper")}`,
            description: Tr.tr("Animated Wallpaper Engine backgrounds and audio mute"),
            keywords: "wallpaper engine steam animated video mute"
        },
        {
            pageIdx: 0,
            subPages: [3],
            kind: "subpage",
            icon: "palette",
            label: Tr.tr("Colours"),
            description: Tr.tr("Smart colour scheme, scheme style and distribution"),
            keywords: "colors palette material scheme matugen theme"
        },

        // 1: Background elements
        {
            pageIdx: 1,
            subPages: [1],
            kind: "subpage",
            icon: "schedule",
            label: qsTr("Desktop clock"),
            description: Tr.tr("Enable desktop clock, invert colors, background, blur, shadow"),
            keywords: "clock time desktop widget background blur shadow"
        },
        {
            pageIdx: 1,
            subPages: [2],
            kind: "subpage",
            icon: "graphic_eq",
            label: qsTr("Background visualiser"),
            description: Tr.tr("Audio visualiser bars, auto-hide, blur"),
            keywords: "visualizer audio cava bars spectrum"
        },
        {
            pageIdx: 1,
            subPages: [3],
            kind: "subpage",
            icon: "pets",
            label: qsTr("Shimeji characters"),
            description: Tr.tr("Desktop mascot pets and auto-hide behaviour"),
            keywords: "shimeji pets mascot characters desktop"
        },

        // 2: Shell Tokens (developerOnly)
        {
            pageIdx: 2,
            subPages: [1],
            kind: "subpage",
            label: qsTr("Rounding & Spacing"),
            description: qsTr("Adjust outer margins, paddings, and corner rounding"),
            keywords: "corner radius margin padding spacing layout"
        },
        {
            pageIdx: 2,
            subPages: [2],
            kind: "subpage",
            label: qsTr("Font Sizes"),
            description: qsTr("Set typography scaling for interface text"),
            keywords: "fonts typography standard monospace text scale"
        },
        {
            pageIdx: 2,
            subPages: [3],
            kind: "subpage",
            label: qsTr("Bar & Dashboard Sizes"),
            description: qsTr("Adjust widths of top bar widgets and dashboard tiles"),
            keywords: "status bar widgets dashboard sizes widths"
        },
        {
            pageIdx: 2,
            subPages: [4],
            kind: "subpage",
            label: qsTr("Window & Lock Sizes"),
            description: qsTr("Modify proportions for main settings window and lock screen"),
            keywords: "lock screen nexus window information overlay proportions"
        },
        {
            pageIdx: 2,
            subPages: [5],
            kind: "subpage",
            label: qsTr("Shell Element Sizes"),
            description: qsTr("Configure launcher grid, notifications, OSD, and sidebars"),
            keywords: "launcher grid notifications osd volume sliders popouts panels"
        },

        // 3: Display
        {
            pageIdx: 3,
            subPages: [],
            kind: "setting",
            icon: "aspect_ratio",
            label: Tr.tr("Resolution & refresh rate"),
            description: Tr.tr("Per-monitor resolution, refresh rate, scale and orientation"),
            keywords: "display monitor resolution refresh rate hz scale scaling orientation rotate portrait landscape"
        },
        {
            pageIdx: 3,
            subPages: [],
            kind: "setting",
            icon: "view_quilt",
            label: Tr.tr("Display arrangement"),
            description: Tr.tr("Drag monitors to reposition, enable, disable or mirror outputs"),
            keywords: "monitor position layout arrangement multi-monitor mirror disable output"
        },
        {
            pageIdx: 3,
            subPages: [],
            kind: "setting",
            icon: "sync",
            label: Tr.tr("Adaptive Sync (VRR)"),
            description: Tr.tr("Per-monitor and global variable refresh rate settings"),
            keywords: "vrr adaptive sync freesync gsync variable refresh rate gaming"
        },
        {
            pageIdx: 3,
            subPages: [],
            kind: "setting",
            icon: "hdr_on",
            label: Tr.tr("HDR & colour depth"),
            description: Tr.tr("High Dynamic Range, 10-bit colour, colour spaces and SDR tuning"),
            keywords: "hdr 10-bit bitdepth color colour space srgb wide bt2020 dci-p3 sdr brightness saturation eotf"
        },
        {
            pageIdx: 3,
            subPages: [],
            kind: "setting",
            icon: "tune",
            label: Tr.tr("Advanced rendering"),
            description: Tr.tr("Direct scanout, screen tearing, Auto-HDR, XWayland scaling, hardware cursors and fullscreen top layers"),
            keywords: "direct scanout allow tearing auto-hdr xwayland force zero scaling hardware cursor dpms wake content type layers fullscreen top allow_new_top_layers_over_existing_fullscreen"
        },

        // 4: Network
        {
            pageIdx: 4,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Wi-Fi"),
            description: Tr.tr("Wireless toggle, active connection and available networks"),
            keywords: "wifi wireless wlan network"
        },
        {
            pageIdx: 4,
            subPages: [],
            kind: "setting",
            label: Tr.tr("VPN"),
            description: Tr.tr("Manage VPN connections and providers"),
            keywords: "vpn wireguard openvpn proxy tunnel"
        },
        {
            pageIdx: 4,
            subPages: [5],
            kind: "subpage",
            label: Tr.tr("All networks"),
            description: Tr.tr("Browse all nearby Wi-Fi networks"),
            keywords: "wifi scan nearby networks"
        },
        {
            pageIdx: 4,
            subPages: [6],
            kind: "subpage",
            label: Tr.tr("Saved networks"),
            description: Tr.tr("View and manage saved Wi-Fi profiles"),
            keywords: "wifi known profiles credentials forget"
        },
        {
            pageIdx: 4,
            subPages: [2],
            kind: "subpage",
            label: Tr.tr("Add network"),
            description: Tr.tr("Connect to a hidden or manual Wi-Fi network"),
            keywords: "hidden ssid wpa wpa2 wpa3 manual wifi"
        },
        {
            pageIdx: 4,
            subPages: [4],
            kind: "subpage",
            label: Tr.tr("Add provider"),
            description: Tr.tr("Configure a new VPN provider and custom commands"),
            keywords: "vpn add provider setup"
        },

        // 5: Connected devices
        {
            pageIdx: 5,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Bluetooth"),
            description: Tr.tr("Toggle Bluetooth, discoverability and pairability"),
            keywords: "bluetooth discoverable pairable wireless devices"
        },
        {
            pageIdx: 5,
            subPages: [2],
            kind: "subpage",
            icon: "bluetooth_searching",
            label: Tr.tr("Pair new device"),
            description: Tr.tr("Scan for and pair nearby Bluetooth devices"),
            keywords: "bluetooth scan pair connect new device"
        },

        // 6: External devices
        {
            pageIdx: 6,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Connected hardware"),
            description: Tr.tr("Inspect connected USB devices and removable storage"),
            keywords: "usb storage drives mouse keyboard controller udev"
        },

        // 7: Audio
        {
            pageIdx: 7,
            subPages: [1],
            kind: "subpage",
            label: Tr.tr("App volumes"),
            description: Tr.tr("Adjust per-application output volume and mute"),
            keywords: "per app mixer stream volume mute audio"
        },
        {
            pageIdx: 7,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Sound effects"),
            description: Tr.tr("SFX volume, notification volume, lock, charging, record sounds"),
            keywords: "sfx camera click charging volume tick screen lock unlock low battery record"
        },
        {
            pageIdx: 7,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Notification silencing"),
            description: Tr.tr("Mute notification sounds for specific apps"),
            keywords: "mute silence notification audio apps"
        },

        // 8: Battery
        {
            pageIdx: 8,
            subPages: [],
            kind: "setting",
            icon: "speed",
            label: Tr.tr("Power profile"),
            description: Tr.tr("Switch between Power Saver, Balanced and Performance modes"),
            keywords: "power profile saver balanced performance mode cpu battery"
        },
        {
            pageIdx: 8,
            subPages: [],
            kind: "setting",
            icon: "bluetooth_connected",
            label: Tr.tr("Accessory batteries"),
            description: Tr.tr("Battery levels for connected Bluetooth and wireless peripherals"),
            keywords: "accessories peripheral bluetooth mouse keyboard headphones controller battery"
        },
        {
            pageIdx: 8,
            subPages: [],
            kind: "setting",
            icon: "bedtime",
            label: Tr.tr("Screen & sleep"),
            description: Tr.tr("Turn off display timer, sleep timer, lock timeout and keep-awake rules"),
            keywords: "screen off display dpms sleep suspend hibernate lock timeout timer idle charging audio controller gamepad"
        },
        {
            pageIdx: 8,
            subPages: [],
            kind: "setting",
            icon: "sports_esports",
            label: Tr.tr("Controller keeps awake"),
            description: Tr.tr("Prevent idle lock, screen off and sleep while using a controller"),
            keywords: "controller gamepad joystick joywake idle awake sleep hold time"
        },

        // 9: Updates
        {
            pageIdx: 9,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Install updates"),
            description: Tr.tr("Check and install system, AUR and Flatpak package updates"),
            keywords: "cachy-update arch-update pacman aur flatpak packages upgrade"
        },

        // 11: Panels
        {
            pageIdx: 11,
            subPages: [1],
            kind: "subpage",
            icon: "dashboard",
            label: Tr.tr("Dashboard"),
            description: Tr.tr("Tabs, profile picture shape, media, weather, performance widgets"),
            keywords: "dashboard tabs media performance weather terminal profile picture lock screen cpu gpu memory battery"
        },
        {
            pageIdx: 11,
            subPages: [2],
            kind: "subpage",
            icon: "dock_to_bottom",
            label: Tr.tr("Taskbar"),
            description: Tr.tr("Bar position, persistent mode, hover reveal, scroll actions"),
            keywords: "bar top bottom left right persistent hover scroll volume brightness"
        },
        {
            pageIdx: 11,
            subPages: [2, 6],
            kind: "subpage",
            icon: "view_column",
            label: Tr.tr("Taskbar components"),
            breadcrumb: `${Tr.tr("Panels")} › ${Tr.tr("Taskbar")}`,
            description: Tr.tr("Arrange start, center and end taskbar entries"),
            keywords: "bar layout entries reorder sections components"
        },
        {
            pageIdx: 11,
            subPages: [2, 7],
            kind: "subpage",
            icon: "workspaces",
            label: Tr.tr("Workspaces"),
            breadcrumb: `${Tr.tr("Panels")} › ${Tr.tr("Taskbar")}`,
            description: Tr.tr("Workspace count, indicators, window icons, special workspaces"),
            keywords: "bar workspaces active trail occupied icons special"
        },
        {
            pageIdx: 11,
            subPages: [2, 8],
            kind: "subpage",
            icon: "web_asset",
            label: Tr.tr("Active window"),
            breadcrumb: `${Tr.tr("Panels")} › ${Tr.tr("Taskbar")}`,
            description: Tr.tr("Active window title display, compact mode, popout on hover"),
            keywords: "bar window title compact inverted hover"
        },
        {
            pageIdx: 11,
            subPages: [2, 9],
            kind: "subpage",
            icon: "apps",
            label: Tr.tr("Tray"),
            breadcrumb: `${Tr.tr("Panels")} › ${Tr.tr("Taskbar")}`,
            description: Tr.tr("System tray background, recolour icons, compact, hover popout"),
            keywords: "system tray icons recolour compact"
        },
        {
            pageIdx: 11,
            subPages: [2, 10],
            kind: "subpage",
            icon: "tune",
            label: Tr.tr("Status icons"),
            breadcrumb: `${Tr.tr("Panels")} › ${Tr.tr("Taskbar")}`,
            description: Tr.tr("Status icon behaviour and popout on hover"),
            keywords: "bar status icons battery network bluetooth hover"
        },
        {
            pageIdx: 11,
            subPages: [2, 11],
            kind: "subpage",
            icon: "schedule",
            label: Tr.tr("Clock"),
            breadcrumb: `${Tr.tr("Panels")} › ${Tr.tr("Taskbar")}`,
            description: Tr.tr("Bar clock date, icon, seconds and calendar hover popout"),
            keywords: "bar clock date seconds calendar hover popout"
        },
        {
            pageIdx: 11,
            subPages: [2, 12],
            kind: "subpage",
            icon: "dock_to_bottom",
            label: Tr.tr("Dock"),
            breadcrumb: `${Tr.tr("Panels")} › ${Tr.tr("Taskbar")}`,
            description: Tr.tr("Enable dock, monitor center alignment and icon recolouring"),
            keywords: "dock macos bar icons center"
        },
        {
            pageIdx: 11,
            subPages: [2, 13],
            kind: "subpage",
            icon: "code",
            label: Tr.tr("GitHub"),
            breadcrumb: `${Tr.tr("Panels")} › ${Tr.tr("Taskbar")}`,
            description: Tr.tr("Taskbar GitHub widget background and icon colour"),
            keywords: "github bar notifications widget"
        },
        {
            pageIdx: 11,
            subPages: [2, 14],
            kind: "subpage",
            icon: "music_note",
            label: Tr.tr("Spotify"),
            breadcrumb: `${Tr.tr("Panels")} › ${Tr.tr("Taskbar")}`,
            description: Tr.tr("Track title cutoff, visualizer, auto-hide and volume slider"),
            keywords: "spotify media bar visualizer music player"
        },
        {
            pageIdx: 11,
            subPages: [3],
            kind: "subpage",
            icon: "search",
            label: Tr.tr("Launcher"),
            description: Tr.tr("Fuzzy search, vim keybinds, action prefix and drag threshold"),
            keywords: "launcher fuzzy search apps actions schemes variants wallpapers vim"
        },
        {
            pageIdx: 11,
            subPages: [4],
            kind: "subpage",
            icon: "side_navigation",
            label: Tr.tr("Sidebar"),
            description: Tr.tr("News tab, AI Assistant, OpenRouter and OpenClaw settings"),
            keywords: "sidebar news ai assistant openrouter openclaw tool usage"
        },
        {
            pageIdx: 11,
            subPages: [5],
            kind: "subpage",
            icon: "widgets",
            label: Tr.tr("Utilities"),
            description: Tr.tr("Keep awake, screen recorder and quick toggles panel"),
            keywords: "utilities keep awake screen recorder quick toggles dnd vpn screenshot"
        },
        {
            pageIdx: 11,
            subPages: [],
            kind: "setting",
            icon: "fullscreen",
            label: Tr.tr("Show over fullscreen"),
            description: Tr.tr("Allow shell overlays (notifications, toasts, OSD) above fullscreen apps"),
            keywords: "fullscreen overlay direct scanout notifications toasts osd showOverFullscreen"
        },
        {
            pageIdx: 11,
            subPages: [],
            kind: "setting",
            icon: "fullscreen",
            label: Tr.tr("Show over fullscreen when not in direct scanout"),
            description: Tr.tr("Temporarily show notifications, toasts and OSD over fullscreen apps only when direct scanout is inactive"),
            keywords: "fullscreen overlay direct scanout notifications toasts osd showOverFullscreenWithoutScanout"
        },

        // 12: Apps
        {
            pageIdx: 12,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Default applications"),
            description: Tr.tr("Set preferred terminal, browser, editor and file manager"),
            keywords: "default apps terminal browser editor file manager"
        },
        {
            pageIdx: 12,
            subPages: [1],
            kind: "subpage",
            label: Tr.tr("All apps"),
            description: Tr.tr("Browse installed apps, set favourites and hidden"),
            keywords: "installed applications favourites favorites hidden launcher"
        },

        // 13: Hyprland
        {
            pageIdx: 13,
            subPages: [1],
            kind: "subpage",
            label: qsTr("Variables"),
            description: qsTr("Apps, touchpad, blur, shadow, gaps and window styling"),
            keywords: "hyprland variables touchpad blur shadow gaps rounding borders"
        },
        {
            pageIdx: 13,
            subPages: [2],
            kind: "subpage",
            label: qsTr("Keybinds"),
            description: qsTr("Workspaces, window groups, window actions and app shortcuts"),
            keywords: "hyprland keybinds hotkeys shortcuts bindings"
        },
        {
            pageIdx: 13,
            subPages: [3],
            kind: "subpage",
            label: qsTr("User configuration"),
            description: qsTr("Custom Hyprland Lua configuration file"),
            keywords: "hyprland user config lua rules custom"
        },

        // 14: Services
        {
            pageIdx: 14,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Polling"),
            description: Tr.tr("Media refresh, system stats refresh and Wi-Fi rescan intervals"),
            keywords: "poll interval cpu memory gpu wifi rescan refresh"
        },
        {
            pageIdx: 14,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Media & lyrics"),
            description: Tr.tr("Lyrics backend and preferred media player"),
            keywords: "lyrics backend default player mpris media"
        },
        {
            pageIdx: 14,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Input increments"),
            description: Tr.tr("Volume step, brightness step and max volume limit"),
            keywords: "volume step brightness step max volume scroll increment"
        },
        {
            pageIdx: 14,
            subPages: [1],
            kind: "subpage",
            icon: "notifications",
            label: Tr.tr("Notifications"),
            description: Tr.tr("Notifications, toasts, timeouts, transparency and toast events"),
            keywords: "notifications toasts fullscreen expire popup charging external device bluetooth game mode dnd now playing"
        },
        {
            pageIdx: 14,
            subPages: [2],
            kind: "subpage",
            icon: "sports_esports",
            label: Tr.tr("Game mode"),
            description: Tr.tr("Auto-enable, Hyprland overrides and VRAM boost"),
            keywords: "game mode gaming animations blur gaps shadows transparency"
        },
        {
            pageIdx: 14,
            subPages: [2],
            kind: "setting",
            icon: "memory",
            label: Tr.tr("Focused VRAM boost"),
            breadcrumb: `${qsTr("Services")} › ${Tr.tr("Game mode")}`,
            description: Tr.tr("Prioritize focused window VRAM on discrete GPU"),
            keywords: "vram boost dmem gpu gaming performance focused window"
        },
        {
            pageIdx: 14,
            subPages: [2, 3],
            kind: "subpage",
            icon: "sports_esports",
            label: Tr.tr("Target windows"),
            breadcrumb: `${qsTr("Services")} › ${Tr.tr("Game mode")}`,
            description: Tr.tr("Manage applications that trigger Game mode automatically"),
            keywords: "game mode target windows list auto-enable"
        },
        {
            pageIdx: 14,
            subPages: [4],
            kind: "subpage",
            icon: "forum",
            label: Tr.tr("Discord Rich Presence"),
            description: Tr.tr("Broadcast status, SteamGridDB integration and manual presence"),
            keywords: "discord arpc vesktop rich presence steamgriddb steam games"
        },
        {
            pageIdx: 14,
            subPages: [5],
            kind: "subpage",
            icon: "picture_in_picture",
            label: Tr.tr("Picture in Picture"),
            description: Tr.tr("Anchor quadrant and follow active focus for PiP windows"),
            keywords: "pip picture in picture floating video window"
        },
        {
            pageIdx: 14,
            subPages: [6],
            kind: "subpage",
            icon: "share",
            label: Tr.tr("Quick Share"),
            description: Tr.tr("Auto-start, TCP port, and firewall check"),
            keywords: "quick share nearby share file transfer firewall port ufw firewalld mdns avahi"
        },
        {
            pageIdx: 14,
            subPages: [6],
            kind: "setting",
            label: Tr.tr("Quick Share firewall & port"),
            description: Tr.tr("Configure the Quick Share TCP port and inspect firewall status"),
            keywords: "quick share firewall ufw firewalld nftables iptables port 42580 mdns avahi"
        },

        // 15: Language & region
        {
            pageIdx: 15,
            subPages: [],
            kind: "setting",
            label: Tr.tr("UI language"),
            description: Tr.tr("The language used in the shell UI"),
            keywords: "language locale translation i18n"
        },
        {
            pageIdx: 15,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Units"),
            description: Tr.tr("Temperature, system temperatures and data size units"),
            keywords: "celsius fahrenheit kelvin binary decimal kib mib kb mb units"
        },
        {
            pageIdx: 15,
            subPages: [],
            kind: "setting",
            label: Tr.tr("Clock format"),
            description: Tr.tr("12-hour or 24-hour time display across the shell"),
            keywords: "time date 12-hour 24-hour am pm clock format"
        },

        // 16: About
        {
            pageIdx: 16,
            subPages: [],
            kind: "setting",
            label: Tr.tr("System"),
            description: Tr.tr("Hostname, distro, kernel, firmware and loaded plugins"),
            keywords: "about hardware software version info credits developer mode"
        }
    ]

    readonly property var entries: {
        const list = [];
        const pages = PageRegistry.pages;

        for (let i = 0; i < pages.length; i++) {
            const page = pages[i];
            list.push({
                id: `page:${i}`,
                pageIdx: i,
                subPages: [],
                kind: "page",
                label: page.label,
                description: page.description,
                breadcrumb: "",
                icon: page.icon,
                noFill: page.noFill ?? false,
                developerOnly: page.developerOnly ?? false,
                keywords: root.pageKeywords[i] ?? ""
            });
        }

        for (let j = 0; j < root.extraEntries.length; j++) {
            const item = root.extraEntries[j];
            const parentPage = pages[item.pageIdx];
            if (!parentPage)
                continue;
            list.push({
                id: `extra:${j}`,
                pageIdx: item.pageIdx,
                subPages: item.subPages,
                kind: item.kind ?? "setting",
                label: item.label,
                description: item.description ?? "",
                breadcrumb: item.breadcrumb ?? parentPage.label,
                icon: item.icon ?? parentPage.icon,
                noFill: item.noFill ?? parentPage.noFill ?? false,
                developerOnly: item.developerOnly ?? parentPage.developerOnly ?? false,
                keywords: `${item.keywords ?? ""} ${parentPage.label}`
            });
        }

        return list;
    }

    readonly property var entryById: {
        const map = Object.create(null);
        for (let i = 0; i < entries.length; i++)
            map[entries[i].id] = entries[i];
        return map;
    }
}
