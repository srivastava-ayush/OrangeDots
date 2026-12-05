#!/usr/bin/env bash
# One-command installer orchestrator for OrangeDots.
#
# `scripts/install.py` stays deliberately config-only (links + presets). This
# script wraps it with the rest of the first-run setup: preflight checks,
# official/AUR packages, the CLI, and the native QML modules. Services,
# Hyprland plugins, and uninstall remain explicit for now.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/orangedots"
BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"

DRY_RUN=0
ASSUME_YES=0
FULL=0
DO_PACKAGES=1
DO_AUR=1
DO_CLI=1
DO_BUILD=1
DO_FONTS=1
REBUILD_NATIVE=0
SYSTEM_UPDATE=0
INSTALL_AUR_HELPER=0
CONFIG_HOME=""
BACKUP_DIR=""

usage() {
    cat <<'EOF'
Usage: bash bootstrap.sh [options]

Install the Orange OS shell and, with --full, the bundled Hyprland dotfiles.

Phases (all run by default):
  packages   official Arch packages from packages/pacman.txt
  aur        AUR packages from packages/aur.txt
  cli        the vendored `orangeos` command
  build      native QML modules (CMake + sudo install)
  fonts      verify the expected font families
  configs    link the shell / full dotfiles via install.sh

Options:
  --dry-run                 print every action without changing anything
  --yes, -y                 use defaults and pass --noconfirm to package tools
  --full                    also link the personal Hyprland dotfiles
  --shell-only              link only the shell (default)
  --no-packages             skip official packages
  --no-aur                  skip AUR packages
  --no-cli                  skip the orangeos CLI
  --no-build                skip the native modules
  --no-fonts                skip the font checks
  --rebuild-native          rebuild native modules even when the stamp matches
  --system-update           run `pacman -Syu` before installing packages
  --install-aur-helper      build/install paru only when no AUR helper exists
  --config-home PATH        forwarded to scripts/install.py (testing/staging)
  --backup-dir PATH         forwarded to scripts/install.py (testing/staging)
  -h, --help                show this help

Environment:
  AUR_HELPER=paru|yay       force a specific AUR helper
  ORANGEDOTS_JOBS=2         native build parallelism (default: 2)

Examples:
  bash bootstrap.sh --dry-run
  bash bootstrap.sh
  bash bootstrap.sh --full
  bash bootstrap.sh --no-build --no-packages   # only link configs
EOF
}

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

run() {
    if ((DRY_RUN)); then
        printf '    +'
        printf ' %q' "$@"
        printf '\n'
        return 0
    fi
    "$@"
}

confirm() {
    local prompt="$1"
    if ((ASSUME_YES)); then
        return 0
    fi
    if [[ ! -t 0 ]]; then
        return 1
    fi
    local reply
    read -r -p "$prompt [y/N] " reply
    [[ "$reply" =~ ^[Yy]$ ]]
}

require_cmd() {
    local cmd="$1"
    if ! have "$cmd"; then
        if ((DRY_RUN)); then
            warn "Missing command (dry-run continues): $cmd"
        else
            die "Required command not found: $cmd"
        fi
    fi
}

read_packages() {
    local file="$1"
    [[ -f "$file" ]] || die "Missing package list: $file"
    mapfile -t PACKAGES < <(awk '!/^[[:space:]]*(#|$)/ { sub(/[[:space:]]+#.*/, ""); print }' "$file")
    ((${#PACKAGES[@]} > 0)) || die "Empty package list: $file"
}

native_rev() {
    git -C "$REPO" rev-parse HEAD 2>/dev/null || printf 'unknown'
}

native_dirty() {
    [[ -n "$(git -C "$REPO" status --porcelain -- quickshell/caelestia 2>/dev/null)" ]]
}

preflight() {
    say "Preflight"

    ((EUID != 0)) || die "Run as your normal user, not root (the installer never runs Quickshell as root)."

    if [[ ! -f /etc/arch-release ]]; then
        if ((DRY_RUN)); then
            warn "This does not look like Arch Linux; dry-run continues."
        else
            die "Orange OS targets Arch Linux only."
        fi
    fi

    require_cmd git
    require_cmd python3
    if ((DO_PACKAGES)); then
        require_cmd pacman
        require_cmd sudo
    fi
    if ((DO_AUR)); then
        require_cmd sudo
    fi
    if ((DO_BUILD)); then
        require_cmd cmake
        require_cmd ninja
        require_cmd pkg-config
        require_cmd c++
        require_cmd sudo
    fi
    if ((DO_CLI)); then
        if ! python3 -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 13) else 1)'; then
            if ((DRY_RUN)); then
                warn "Python 3.13+ is required by orangeos-cli; dry-run continues."
            else
                die "orangeos-cli requires Python 3.13 or newer (found $(python3 --version 2>&1))."
            fi
        fi
    fi

    if ((DO_BUILD)) && ! have qs; then
        warn "quickshell is not on PATH; quickshell-git will provide it."
    fi
    if ! have hyprctl; then
        warn "hyprctl is not on PATH; start Hyprland before using the full desktop."
    fi

    if ((!DRY_RUN)) && ((DO_PACKAGES || DO_AUR || DO_BUILD)); then
        say "Requesting sudo"
        sudo -v || die "sudo authentication failed."
    fi

    info "Repo:  $REPO"
    info "Mode:  $([[ $FULL == 1 ]] && echo 'full dotfiles' || echo 'shell only')"
    info "Steps: packages=$DO_PACKAGES aur=$DO_AUR cli=$DO_CLI build=$DO_BUILD fonts=$DO_FONTS configs=1"
}

phase_packages() {
    if ((!DO_PACKAGES)); then
        info "Skipping official packages."
        return 0
    fi

    say "Official packages"
    read_packages "$REPO/packages/pacman.txt"
    info "Package list: packages/pacman.txt"

    if ((SYSTEM_UPDATE)); then
        if confirm "Run a full system upgrade first (pacman -Syu)?"; then
            local -a update_flags=()
            ((ASSUME_YES)) && update_flags+=(--noconfirm)
            run sudo pacman -Syu "${update_flags[@]}"
        fi
    fi

    local -a flags=(--needed)
    ((ASSUME_YES)) && flags+=(--noconfirm)
    run sudo pacman -S "${flags[@]}" "${PACKAGES[@]}"
}

detect_aur_helper() {
    local helper="${AUR_HELPER:-}"
    if [[ -n "$helper" ]]; then
        if ! have "$helper"; then
            die "AUR_HELPER=$helper is not installed."
        fi
        printf '%s\n' "$helper"
        return 0
    fi
    local candidate
    for candidate in paru yay; do
        if have "$candidate"; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done
    return 1
}

install_aur_helper() {
    local helper=paru
    if ((DRY_RUN)); then
        info "Would clone and makepkg -si https://aur.archlinux.org/$helper.git" >&2
        printf '%s\n' "$helper"
        return 0
    fi
    require_cmd makepkg
    local tmp
    tmp="$(mktemp -d)"
    info "Building $helper from the AUR..." >&2
    run git clone "https://aur.archlinux.org/$helper.git" "$tmp/$helper"
    local -a flags=(-si)
    ((ASSUME_YES)) && flags+=(--noconfirm)
    (cd "$tmp/$helper" && makepkg "${flags[@]}" >&2)
    rm -rf "$tmp"
    printf '%s\n' "$helper"
}

phase_aur() {
    if ((!DO_AUR)); then
        info "Skipping AUR packages."
        return 0
    fi

    say "AUR packages"
    read_packages "$REPO/packages/aur.txt"
    info "Package list: packages/aur.txt"

    local helper
    if ! helper="$(detect_aur_helper)"; then
        if ((INSTALL_AUR_HELPER)); then
            helper="$(install_aur_helper)"
        elif ((DRY_RUN)); then
            warn "No AUR helper (paru/yay) found; would skip: ${PACKAGES[*]}"
            return 0
        else
            die "No AUR helper found. Install paru or yay, pass --install-aur-helper, or use --no-aur."
        fi
    fi
    [[ -n "$helper" ]] || die "Could not determine an AUR helper."

    local -a flags=(--needed)
    ((ASSUME_YES)) && flags+=(--noconfirm)
    run "$helper" -S "${flags[@]}" "${PACKAGES[@]}"
}

is_our_cli() {
    local target="$1"
    if [[ -f "$target" && ! -L "$target" ]] && grep -qF 'Generated by OrangeDots bootstrap.sh' "$target" 2>/dev/null; then
        return 0
    fi
    local resolved
    resolved="$(readlink -f "$target" 2>/dev/null || true)"
    [[ "$resolved" == *"/pipx/venvs/orangeos-cli/"* ]] && return 0
    [[ "$resolved" == *"/uv/tools/orangeos-cli/"* ]] && return 0
    [[ "$resolved" == *"/orangeos/venv/"* ]] && return 0
    return 1
}

phase_cli() {
    if ((!DO_CLI)); then
        info "Skipping orangeos CLI."
        return 0
    fi

    say "OrangeOS CLI"
    local target="$BIN_DIR/orangeos"

    if ((DRY_RUN)); then
        if have pipx; then
            info "Would install with pipx: $REPO/orangeos-cli"
        elif have uv; then
            info "Would install with uv: $REPO/orangeos-cli"
        else
            info "Would create ${XDG_DATA_HOME:-$HOME/.local/share}/orangeos/venv and link $target"
        fi
        return 0
    fi

    if [[ -e "$target" || -L "$target" ]] && ! is_our_cli "$target"; then
        mkdir -p "$STATE_DIR/backups/bin"
        local saved
        saved="$STATE_DIR/backups/bin/orangeos.$(date +%Y%m%dT%H%M%S).$$"
        mv "$target" "$saved"
        info "Backed up existing orangeos to $saved"
    fi

    if have pipx; then
        run pipx install --force "$REPO/orangeos-cli"
    elif have uv; then
        run uv tool install --force "$REPO/orangeos-cli"
    else
        local venv="${XDG_DATA_HOME:-$HOME/.local/share}/orangeos/venv"
        run python3 -m venv "$venv"
        run "$venv/bin/python" -m pip install --upgrade pip
        run "$venv/bin/python" -m pip install --upgrade --force-reinstall "$REPO/orangeos-cli"
        mkdir -p "$BIN_DIR"
        cat >"$target" <<EOF
#!/usr/bin/env sh
# Generated by OrangeDots bootstrap.sh. Do not edit.
exec "$venv/bin/orangeos" "\$@"
EOF
        chmod +x "$target"
    fi

    if have orangeos; then
        run orangeos --version
    elif [[ -x "$target" ]]; then
        run "$target" --version
    else
        warn "orangeos was installed but is not on PATH. Add $BIN_DIR to PATH."
    fi
}

phase_build() {
    if ((!DO_BUILD)); then
        info "Skipping native modules."
        return 0
    fi

    say "Native modules"
    local src="$REPO/quickshell/caelestia"
    local build="$src/build"
    local stamp="$STATE_DIR/native.rev"
    local rev
    rev="$(native_rev)"

    if ((!REBUILD_NATIVE)) && [[ "$rev" != unknown ]] && [[ -f "$stamp" ]] && [[ -x /usr/lib/caelestia/version ]] && ! native_dirty; then
        if [[ "$(cat "$stamp")" == "$rev" ]]; then
            info "Already built for $rev; skipping (use --rebuild-native to force)."
            return 0
        fi
    fi

    local missing_pkgs=()
    local pkg
    for pkg in Qt6Core Qt6WaylandClient wayland-client libqalculate libpipewire-0.3 aubio; do
        pkg-config --exists "$pkg" || missing_pkgs+=("$pkg")
    done
    if ! pkg-config --exists libcava && ! pkg-config --exists cava; then
        missing_pkgs+=(libcava)
    fi
    if ((${#missing_pkgs[@]} > 0)); then
        if ((DRY_RUN)); then
            warn "Missing pkg-config modules: ${missing_pkgs[*]}"
        else
            die "Missing pkg-config modules: ${missing_pkgs[*]}. Install the matching -dev packages and re-run."
        fi
    fi

    local qt_version
    qt_version="$(pkg-config --modversion Qt6Core 2>/dev/null || printf 'unknown')"
    info "Qt: $qt_version"
    if ((DRY_RUN)); then
        info "Would configure/build/install $build (sudo install)"
        return 0
    fi

    local jobs="${ORANGEDOTS_JOBS:-2}"
    [[ "$jobs" =~ ^[1-9][0-9]*$ ]] || die "ORANGEDOTS_JOBS must be a positive integer."

    run cmake -S "$src" -B "$build" -G Ninja \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/usr \
        '-DENABLE_MODULES=extras;plugin;m3shapes' \
        -DVERSION=1.0.0
    run cmake --build "$build" --parallel "$jobs"
    run sudo cmake --install "$build"

    mkdir -p "$STATE_DIR"
    if native_dirty; then
        printf '%s-dirty\n' "$rev" >"$stamp"
        info "Source tree is dirty; next run will rebuild."
    else
        printf '%s\n' "$rev" >"$stamp"
        info "Stamped native build for $rev."
    fi
}

phase_fonts() {
    if ((!DO_FONTS)); then
        info "Skipping font checks."
        return 0
    fi

    say "Fonts"
    if ! have fc-list; then
        warn "fc-list is unavailable; install fontconfig and re-check."
        return 0
    fi

    local -a families=(
        "Material Symbols Rounded"
        "CaskaydiaCove|Cascadia Code"
        "JetBrainsMono Nerd Font"
        "Rubik"
    )
    local missing_fonts=0
    local pattern
    for pattern in "${families[@]}"; do
        if ! grep -Eqi -- "$pattern" < <(fc-list : family 2>/dev/null); then
            warn "Font family not found: $pattern"
            missing_fonts=1
        fi
    done
    if ((missing_fonts == 0)); then
        info "All expected font families are present."
    fi

    if ((!DRY_RUN)) && have fc-cache; then
        run fc-cache -f >/dev/null
    fi
}

phase_configs() {
    say "Configuration links"
    local -a args=()
    ((FULL)) && args+=(--full)
    [[ -n "$CONFIG_HOME" ]] && args+=(--config-home "$CONFIG_HOME")
    [[ -n "$BACKUP_DIR" ]] && args+=(--backup-dir "$BACKUP_DIR")

    if ((DRY_RUN)); then
        bash "$REPO/install.sh" --dry-run "${args[@]}"
    else
        bash "$REPO/install.sh" "${args[@]}"
    fi
}

finish() {
    say "Done"
    if ((DRY_RUN)); then
        info "Dry run complete; nothing changed."
        return 0
    fi
    info "Test the shell in the foreground: qs -c caelestia -n   (Ctrl+C while unlocked to stop)"
    info "Start it for real:                orangeos shell -d"
    if ((FULL)); then
        info "Full Hyprland config linked; review the monitor/app/shortcut assumptions in ~/.config/hypr."
        info "A new Hyprland session is needed for autostart and keybinds."
    fi
    info "Docs: README.md (installation, updating) and docs/STRUCTURE.md."
}

while (($# > 0)); do
    case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --yes | -y) ASSUME_YES=1 ;;
    --full) FULL=1 ;;
    --shell-only) FULL=0 ;;
    --no-packages) DO_PACKAGES=0 ;;
    --no-aur) DO_AUR=0 ;;
    --no-cli) DO_CLI=0 ;;
    --no-build) DO_BUILD=0 ;;
    --no-fonts) DO_FONTS=0 ;;
    --rebuild-native) REBUILD_NATIVE=1 ;;
    --system-update) SYSTEM_UPDATE=1 ;;
    --install-aur-helper) INSTALL_AUR_HELPER=1 ;;
    --config-home)
        [[ $# -ge 2 ]] || die "--config-home needs a path."
        CONFIG_HOME="$2"
        shift
        ;;
    --backup-dir)
        [[ $# -ge 2 ]] || die "--backup-dir needs a path."
        BACKUP_DIR="$2"
        shift
        ;;
    -h | --help)
        usage
        exit 0
        ;;
    *)
        die "Unknown option: $1 (try --help)."
        ;;
    esac
    shift
done

preflight
phase_packages
phase_aur
phase_cli
phase_build
phase_fonts
phase_configs
finish
