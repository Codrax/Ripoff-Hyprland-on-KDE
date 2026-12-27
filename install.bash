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
"$AUR" -S --needed kwin-effect-rounded-corners-git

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
info "Enabling Polonium and effects"
kw() { kwriteconfig6 --file kwinrc --group "$1" --key "$2" "$3"; }

kw Plugins poloniumEnabled true
kw Plugins polonium_smooth_movementEnabled true
kw Plugins kwin4_effect_shapecornersEnabled true
kw Plugins scaleEnabled true
# Smooth Movement is a fork of Geometry Change, never run both
kw Plugins kwin4_effect_geometry_changeEnabled false

# Rounded Corners: round tiled windows too, square when maximized,
# no outline of its own (Polonium draws the focus border)
kw Round-Corners Size 10
kw Round-Corners InactiveCornerRadius 10
kw Round-Corners DisableRoundTile false
kw Round-Corners DisableOutlineTile true
kw Round-Corners DisableRoundMaximize true
kw Round-Corners OutlineThickness 0
kw Round-Corners InactiveOutlineThickness 0
kw Round-Corners SecondOutlineThickness 0
kw Round-Corners InactiveSecondOutlineThickness 0

# Polonium Effects (these are also the defaults, written so they show in settings)
kw Script-polonium FocusBorder true
kw Script-polonium FocusBorderAnimate true
kw Script-polonium FocusBorderWidth 3
kw Script-polonium FocusBorderColor "#3daee9"
kw Script-polonium FocusBorderRadius 10
kw Script-polonium FocusBorderDuration 250
kw Script-polonium EffectSmoothMovement true
kw Script-polonium EffectRoundedCorners true
kw Script-polonium EffectOpenAnimation true
kw Script-polonium DoubleTapDelay 250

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
