# Arch-Hyprland Setup

Lokaler Snapshot der Arch-Linux-VM-Umgebung (`tome`), vorbereitet für ein späteres GitHub-Repository.

## Enthaltene Dateien

- `setup.sh` — Installiert offizielle Pakete, bootstrapt `paru-bin`, installiert AUR-Pakete, verlinkt die Dotfiles (mit automatischem Backup), erzeugt `~/.local/state/noctalia/settings.toml` (dynamischer `${HOME}`-Pfad, `telemetry_enabled = false`, ohne `Virtual-1`), konfiguriert & aktiviert `greetd` (`noctalia-greeter`) und aktiviert die wichtigsten Dienste. Mit `--gaming` optional zusätzlich: `[multilib]`, CachyOS-Repos, Gaming-Pakete (NVIDIA RTX 3070), Sysctl-Tweaks, `~/.config/hypr/nvidia.lua`, `ananicy-cpp`, NVIDIA-Suspend-Dienste und Bootloader-Erkennung/Hinweise.
- `packages/pacman.txt` — Explizit installierte offizielle Arch-Pakete.
- `packages/aur.txt` — AUR-Pakete (`hyprsysteminfo`, `snappy-switcher`).
- `packages/gaming-pacman.txt` — Optionale Gaming-Pakete (CachyOS-Kernel `linux-cachyos`, `linux-cachyos-nvidia-open`, Steam, Discord, `proton-cachyos`, `gamescope`, `mangohud`, `ananicy-cpp`, 32-bit PipeWire/Vulkan).
- `packages/gaming-aur.txt` — Optionale Gaming-AUR-Pakete (`protonup-qt`, `game-devices-udev`).
- `system/99-gaming.conf` — Sysctl-Konfiguration (`vm.max_map_count = 2147483642`).
- `dotfiles/` — Aktuelle Konfigurationen:
  - `.config/hypr/hyprland.lua` (Hyprland mit Lua-Config, Nord-Farbschema + Noctalia-Template, `kb_layout = "de"`, `mainMod = "SUPER"`, `SUPER + W` für Wallpaper-Wechsel, Gaming-Regeln für `steam_app_*`/`gamescope`, `allow_tearing`, `vrr = 2`, optionales `pcall(require, "nvidia")`)
  - `.config/snappy-switcher/config.ini` (`nord.ini`)
  - `.config/kitty/kitty.conf` (`include themes/noctalia.conf`)
  - `.config/dolphinrc`

## Verwendung auf einer frischen Arch-Installation

```bash
git clone <DEINE-REPO-URL>
cd arch-hyprland
chmod +x setup.sh

# Standard (Basis-Desktop / VM):
./setup.sh

# Mit Gaming-Stack (CachyOS-Repos, RTX 3070, Steam, Discord):
./setup.sh --gaming
```

## Gaming-Nacharbeiten (nach `./setup.sh --gaming`)

1. Bootloader aktualisieren, damit `linux-cachyos` als Kernel auswählbar ist (`setup.sh` erkennt GRUB bzw. `systemd-boot` und gibt die passenden Hinweise aus).
2. Kernel-Parameter prüfen: `nvidia_drm.modeset=1 nvidia_drm.fbdev=1`.
3. `~/.config/hypr/nvidia.lua` und die NVIDIA-Suspend-Dienste (`nvidia-suspend`, `nvidia-hibernate`, `nvidia-resume`) werden von `./setup.sh --gaming` automatisch eingerichtet.
4. Hinweis: `ananicy-cpp` + `cachyos-ananicy-rules` übernehmen die Prozess-Priorisierung — daher ist `gamemode` bewusst nicht enthalten (beide würden sich sonst in die Quere kommen).

## Nord-Wallpaper & Farbschema

`setup.sh` klont automatisch (per Shallow-Clone `--depth 1`) drei kuratierte Nord-Wallpaper-Repos nach `~/Pictures/wallpapers/nord/`:

- `linuxdotexe/nordic-wallpapers`
- `dxnst/nord-backgrounds`
- `ChrisTitusTech/nord-background`

Noctalia übernimmt den automatischen Wallpaper-Wechsel alle 10 Minuten (`interval_seconds = 600`, `order = "random"`, `recursive = true`) sowie die **Nord**-Farbtemplates (`builtin = "Nord"`) für Hyprland (`~/.config/hypr/noctalia.lua`) und Kitty (`~/.config/kitty/themes/noctalia.conf`). Snappy-Switcher nutzt das mitgelieferte `nord.ini`. Mit `SUPER + W` wechselst du per `noctalia msg wallpaper-random` jederzeit manuell zum nächsten Hintergrund.

## Systemeinstellungen der VM (zur Info)

- Locale: `de_DE.UTF-8`
- Konsolen-Keymap: `de-latin1`
- Zeitzone: `Europe/Berlin`
- Kernel beim Snapshot: `7.3.11-arch1-2`
