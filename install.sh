#!/usr/bin/env bash
# Ripoff Hyprland on KDE - installer
#
# Sets up Hyprland-style tiling and animations on KDE Plasma 6 (Wayland, Arch-based distros):
#   - Polonium (Codrax fork): tiling, double-tap swap, focus border, Polonium Effects settings
#   - Polonium Smooth Movement: windows glide when the layout changes
#   - Rounded Corners (built from the AUR so it matches your KWin version)
#   - KWin Scale effect: windows fade in and grow when they open
#
# Usage: bash install.bash [--no-restart]

set -euo pipefail

POLONIUM_REPO="https://github.com/Codrax/polonium.git"
POLONIUM_BRANCH="fixes"
SRC_DIR="${RIPOFF_SRC_DIR:-$HOME/.local/src/ripoff-hyprland-on-kde}"
RESTART=1
[[ "${1:-}" == "--no-restart" ]] && RESTART=0

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m==>\033[0m %s\n' "$*" >&2; exit 1; }

# --- checks ---------------------------------------------------------------
command -v pacman >/dev/null || die "This installer is for Arch-based distros (pacman not found)."
command -v kwin_wayland >/dev/null || die "KWin (KDE Plasma 6) not found."
[[ "${XDG_SESSION_TYPE:-}" == "wayland" ]] || warn "You are not in a Wayland session; this setup is made for Plasma Wayland."
[[ $EUID -ne 0 ]] || die "Run this as your normal user, not root (it asks for sudo when needed)."

if command -v paru >/dev/null; then AUR=paru
elif command -v yay >/dev/null; then AUR=yay
else die "An AUR helper is needed (paru or yay)."
fi

# --- packages -------------------------------------------------------------
info "Installing build dependencies"
sudo pacman -S --needed git base-devel zip nodejs npm kpackage

info "Installing Rounded Corners (built against your KWin)"
if pacman -Q kwin-effect-rounded-corners >/dev/null 2>&1; then
    warn "Replacing the prebuilt kwin-effect-rounded-corners package: prebuilt copies often target a different KWin version and fail to load."
fi
# it's a KWin plugin, so it must be rebuilt when KWin updates: rebuild it whenever the
# running KWin can't load the installed copy
if pacman -Q kwin-effect-rounded-corners-git >/dev/null 2>&1 &&
    qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.listOfEffects 2>/dev/null | grep -qx kwin4_effect_shapecorners; then
    info "Rounded Corners is installed and loads in this KWin"
else
    "$AUR" -S kwin-effect-rounded-corners-git
fi

# --- polonium -------------------------------------------------------------
info "Fetching Polonium into $SRC_DIR"
mkdir -p "$(dirname "$SRC_DIR")"
if [[ -d "$SRC_DIR/.git" ]]; then
    git -C "$SRC_DIR" fetch origin "$POLONIUM_BRANCH"
    git -C "$SRC_DIR" checkout "$POLONIUM_BRANCH"
    git -C "$SRC_DIR" reset --hard "origin/$POLONIUM_BRANCH"
else
    git clone --branch "$POLONIUM_BRANCH" "$POLONIUM_REPO" "$SRC_DIR"
fi

info "Building and installing Polonium"
make -C "$SRC_DIR" build install cleanall

info "Installing Polonium Smooth Movement"
make -C "$SRC_DIR" effects

# --- configuration --------------------------------------------------------
# Only settings that aren't set yet are written, so running this again to update keeps
# whatever you changed in settings.
info "Enabling Polonium and effects"
kw() { kwriteconfig6 --file kwinrc --group "$1" --key "$2" "$3"; }
kw_default() {
    if [[ -z "$(kreadconfig6 --file kwinrc --group "$1" --key "$2")" ]]; then
        kw "$1" "$2" "$3"
    fi
}

kw Plugins poloniumEnabled true
kw_default Plugins polonium_smooth_movementEnabled true
kw_default Plugins kwin4_effect_shapecornersEnabled true
kw_default Plugins scaleEnabled true
# Smooth Movement is a fork of Geometry Change, never run both
kw_default Plugins kwin4_effect_geometry_changeEnabled false

# Polonium Effects (these are also the defaults, written so they show in settings).
# Polonium sets the Rounded Corners radius and options itself from FocusBorderRadius.
kw_default Script-polonium FocusBorder true
kw_default Script-polonium FocusBorderAnimate true
kw_default Script-polonium FocusBorderWidth 3
kw_default Script-polonium FocusBorderColor "#3daee9"
kw_default Script-polonium FocusBorderRadius 10
kw_default Script-polonium FocusBorderDuration 250
kw_default Script-polonium EffectSmoothMovement true
kw_default Script-polonium EffectRoundedCorners true
kw_default Script-polonium EffectOpenAnimation true
kw_default Script-polonium DoubleTapDelay 250

# --- shortcuts ------------------------------------------------------------
# Polonium uses Meta+arrows to focus (double tap swaps) and Meta+Alt+arrows to resize.
# Shortcuts you changed yourself are left alone: only ones still on their default move.
info "Setting shortcuts"
META=$((0x10000000)) ALT=$((0x08000000))
LEFT=$((0x01000012)) UP=$((0x01000013)) RIGHT=$((0x01000014)) DOWN=$((0x01000015))
ga() { busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel "$@"; }
# set <action> <description> <key or empty>, only if the action is still on its default
set_shortcut() {
    local id=(4 kwin "$1" KWin "$2") current default
    current=$(ga shortcutKeys as "${id[@]}" 2>/dev/null) || return 0
    default=$(ga defaultShortcutKeys as "${id[@]}" 2>/dev/null) || return 0
    # not registered yet: Polonium registers it with its new default when it loads
    [[ "$default" == "a(ai) 0" && "$current" == "a(ai) 0" ]] && return 0
    [[ "$current" == "$default" ]] || return 0
    if [[ -n "$3" ]]; then
        ga setForeignShortcutKeys "asa(ai)" "${id[@]}" 1 4 "$3" 0 0 0 >/dev/null
    else
        ga setForeignShortcutKeys "asa(ai)" "${id[@]}" 0 >/dev/null
    fi
}
if busctl --user status org.kde.kglobalaccel >/dev/null 2>&1; then
    # free KWin's own Meta+arrow and Meta+Alt+arrow shortcuts first
    set_shortcut "Window Quick Tile Left" "Quick Tile Window to the Left" ""
    set_shortcut "Window Quick Tile Right" "Quick Tile Window to the Right" ""
    set_shortcut "Window Quick Tile Top" "Quick Tile Window to the Top" ""
    set_shortcut "Window Quick Tile Bottom" "Quick Tile Window to the Bottom" ""
    set_shortcut "Switch Window Left" "Switch to Window to the Left" ""
    set_shortcut "Switch Window Right" "Switch to Window to the Right" ""
    set_shortcut "Switch Window Up" "Switch to Window Above" ""
    set_shortcut "Switch Window Down" "Switch to Window Below" ""
    set_shortcut PoloniumActivateLeft "Polonium: Activate Left" $((META | LEFT))
    set_shortcut PoloniumActivateRight "Polonium: Activate Right" $((META | RIGHT))
    set_shortcut PoloniumActivateAbove "Polonium: Activate Above" $((META | UP))
    set_shortcut PoloniumActivateBelow "Polonium: Activate Below" $((META | DOWN))
    set_shortcut PoloniumResizeLeft "Polonium: Resize Tile Left" $((META | ALT | LEFT))
    set_shortcut PoloniumResizeRight "Polonium: Resize Tile Right" $((META | ALT | RIGHT))
    set_shortcut PoloniumResizeUp "Polonium: Resize Tile Up" $((META | ALT | UP))
    set_shortcut PoloniumResizeDown "Polonium: Resize Tile Down" $((META | ALT | DOWN))
    set_shortcut PoloniumPlaceLeft "Polonium: Place Window Left" ""
    set_shortcut PoloniumPlaceRight "Polonium: Place Window Right" ""
    set_shortcut PoloniumPlaceAbove "Polonium: Place Window Above" ""
    set_shortcut PoloniumPlaceBelow "Polonium: Place Window Below" ""
else
    warn "Couldn't reach the shortcut service; set shortcuts in System Settings > Shortcuts."
fi

# --- apply ----------------------------------------------------------------
info "Done."
echo
echo "KWin caches scripts, so the new Polonium only loads after KWin restarts."
if [[ $RESTART -eq 1 && "${XDG_SESSION_TYPE:-}" == "wayland" ]]; then
    read -r -p "Restart KWin now? Apps running through XWayland will close. [y/N] " answer
    if [[ "$answer" =~ ^[Yy]$ ]]; then
        setsid -f kwin_wayland --replace >/dev/null 2>&1 </dev/null
        exit 0
    fi
fi
echo "Log out and back in (or run: kwin_wayland --replace &) to finish."
