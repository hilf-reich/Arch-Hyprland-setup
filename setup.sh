#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="${REPO_DIR}/dotfiles"
PACMAN_LIST="${REPO_DIR}/packages/pacman.txt"
AUR_LIST="${REPO_DIR}/packages/aur.txt"
GAMING_PACMAN_LIST="${REPO_DIR}/packages/gaming-pacman.txt"
GAMING_AUR_LIST="${REPO_DIR}/packages/gaming-aur.txt"
GAMING_SYSCTL="${REPO_DIR}/system/99-gaming.conf"
BACKUP_DIR="${HOME}/.config-backup-$(date +%Y%m%d-%H%M%S)"
ENABLE_GAMING=false

usage() {
    cat <<EOF
Verwendung: $(basename "$0") [OPTIONEN]

Optionen:
  --gaming    Aktiviert multilib + CachyOS-Repos, installiert Gaming-Pakete
              (NVIDIA RTX 3070, linux-cachyos, Steam, Discord, proton-cachyos,
              ananicy-cpp) und setzt Gaming-Sysctl-Einstellungen.
  -h, --help  Zeigt diese Hilfe an.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --gaming)
            ENABLE_GAMING=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unbekannte Option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

read_pkg_list() {
    local file="$1"
    grep -vE '^\s*(#|$)' "$file"
}

clone_nord_wallpapers() {
    local wp_dir="${HOME}/Pictures/wallpapers/nord"
    local repos=(
        "nordic-wallpapers|https://github.com/linuxdotexe/nordic-wallpapers.git"
        "nord-backgrounds|https://github.com/dxnst/nord-backgrounds.git"
        "nord-background|https://github.com/ChrisTitusTech/nord-background.git"
    )

    echo "==> Klone/aktualisiere Nord-Wallpaper-Repos nach ${wp_dir}"
    mkdir -p "${wp_dir}"
    for entry in "${repos[@]}"; do
        local name="${entry%%|*}"
        local url="${entry#*|}"
        local dest="${wp_dir}/${name}"
        if [[ -d "${dest}/.git" ]]; then
            echo "    Update: ${name}"
            git -C "${dest}" pull --ff-only || echo "    Warnung: Konnte ${name} nicht aktualisieren."
        else
            echo "    Clone:  ${name}"
            git clone --depth 1 "${url}" "${dest}" || echo "    Warnung: Konnte ${name} nicht klonen."
        fi
    done
}

enable_multilib() {
    if grep -qE '^\[multilib\]' /etc/pacman.conf; then
        echo "    [multilib] ist bereits aktiviert."
        return
    fi

    echo "==> Aktiviere [multilib] in /etc/pacman.conf"
    sudo cp /etc/pacman.conf /etc/pacman.conf.bak-arch-hyprland
    sudo sed -i '/^#\[multilib\]/,/^#Include = \/etc\/pacman.d\/mirrorlist/ s/^#//' /etc/pacman.conf
}

setup_cachyos_repos() {
    if grep -qE '^\[cachyos' /etc/pacman.conf; then
        echo "    CachyOS-Repos sind bereits in /etc/pacman.conf vorhanden."
        return
    fi

    echo "==> Richte CachyOS-Repositories ein"
    local cachy_tmp
    cachy_tmp="$(mktemp -d)"
    curl -fsSL https://mirror.cachyos.org/cachyos-repo.tar.xz -o "${cachy_tmp}/cachyos-repo.tar.xz"
    tar -xf "${cachy_tmp}/cachyos-repo.tar.xz" -C "${cachy_tmp}"
    (cd "${cachy_tmp}/cachyos-repo" && sudo ./cachyos-repo.sh)
    rm -rf "${cachy_tmp}"
}

echo "==> Starte Arch-Hyprland Setup"
echo "    Repo:   ${REPO_DIR}"
echo "    Gaming: ${ENABLE_GAMING}"

if ! command -v pacman >/dev/null 2>&1; then
    echo "Fehler: Dieses Skript ist für Arch Linux (pacman nicht gefunden)." >&2
    exit 1
fi

if [[ "${ENABLE_GAMING}" == true ]]; then
    enable_multilib
    setup_cachyos_repos
fi

echo "==> Installiere offizielle Pakete (pacman)"
mapfile -t PACMAN_PKGS < <(read_pkg_list "${PACMAN_LIST}")
if [[ "${ENABLE_GAMING}" == true ]]; then
    mapfile -t GAMING_PACMAN_PKGS < <(read_pkg_list "${GAMING_PACMAN_LIST}")
    PACMAN_PKGS+=("${GAMING_PACMAN_PKGS[@]}")
fi
if [[ ${#PACMAN_PKGS[@]} -gt 0 ]]; then
    sudo pacman -Syu --needed --noconfirm "${PACMAN_PKGS[@]}"
fi

if ! command -v paru >/dev/null 2>&1; then
    echo "==> Installiere AUR-Helper paru-bin"
    TMP_DIR="$(mktemp -d)"
    trap 'rm -rf "${TMP_DIR}"' EXIT
    git clone https://aur.archlinux.org/paru-bin.git "${TMP_DIR}/paru-bin"
    (cd "${TMP_DIR}/paru-bin" && makepkg -si --noconfirm)
fi

echo "==> Installiere AUR-Pakete (paru)"
mapfile -t AUR_PKGS < <(read_pkg_list "${AUR_LIST}")
if [[ "${ENABLE_GAMING}" == true ]]; then
    mapfile -t GAMING_AUR_PKGS < <(read_pkg_list "${GAMING_AUR_LIST}")
    AUR_PKGS+=("${GAMING_AUR_PKGS[@]}")
fi
if [[ ${#AUR_PKGS[@]} -gt 0 ]]; then
    paru -S --needed --noconfirm "${AUR_PKGS[@]}"
fi

if [[ "${ENABLE_GAMING}" == true ]]; then
    echo "==> Kopiere Gaming-Sysctl nach /etc/sysctl.d/99-gaming.conf"
    sudo install -Dm644 "${GAMING_SYSCTL}" /etc/sysctl.d/99-gaming.conf
    sudo sysctl --system >/dev/null
fi

echo "==> Verlinke/kopiere Dotfiles nach ${HOME}"
backup_created=false
while IFS= read -r -d '' src; do
    rel="${src#${DOTFILES_DIR}/}"
    dest="${HOME}/${rel}"
    mkdir -p "$(dirname "${dest}")"

    if [[ -e "${dest}" && ! -L "${dest}" ]]; then
        if [[ "${backup_created}" == false ]]; then
            mkdir -p "${BACKUP_DIR}"
            backup_created=true
        fi
        mkdir -p "${BACKUP_DIR}/$(dirname "${rel}")"
        cp -a "${dest}" "${BACKUP_DIR}/${rel}"
        echo "    Backup: ${dest} -> ${BACKUP_DIR}/${rel}"
    fi

    ln -sfn "${src}" "${dest}"
    echo "    Link:   ${dest} -> ${src}"
done < <(find "${DOTFILES_DIR}" -type f -print0)

clone_nord_wallpapers

echo "==> Aktiviere Systemd-Dienste"
sudo systemctl enable --now NetworkManager.service || true
systemctl --user daemon-reload || true
systemctl --user enable pipewire.socket wireplumber.service || true
if [[ "${ENABLE_GAMING}" == true ]]; then
    sudo systemctl enable --now ananicy-cpp.service || true
    systemctl --user enable pipewire-pulse.socket || true
fi

echo "==> Fertig!"
if [[ "${backup_created}" == true ]]; then
    echo "    Alte Konfigurationsdateien wurden gesichert in: ${BACKUP_DIR}"
fi
if [[ "${ENABLE_GAMING}" == true ]]; then
    echo ""
    echo "    Gaming-Nacharbeiten:"
    echo "    1. Bootloader aktualisieren, damit linux-cachyos als Kernel auswählbar ist"
    echo "       (z. B. grub-mkconfig -o /boot/grub/grub.cfg oder systemd-boot-Eintrag prüfen)."
    echo "    2. Kernel-Parameter für NVIDIA prüfen: nvidia_drm.modeset=1 nvidia_drm.fbdev=1"
    echo "    3. In ~/.config/hypr/hyprland.lua den NVIDIA-Env-Block einkommentieren."
    echo "    4. Danach neu starten."
fi
echo "    Hinweis: Nach dem ersten Login ggf. Hyprland neu starten."
