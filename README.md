# BrokeMan's Hyprland (for KDE)
Yeah I made this with claude, but the KDE tiling managers available bugged me too much.


# Claude yap:
Hyprland-style tiling and animations on KDE Plasma 6 (Wayland), built from KWin
scripts and effects. You keep Plasma, its panels and its settings.

What you get:

- **Automatic tiling** with [Polonium](https://github.com/Codrax/polonium/tree/fixes)
  (fork of [zeroxoneafour/polonium](https://github.com/zeroxoneafour/polonium))
- **Animated focus border**: a rounded border around the focused window. When you
  switch windows it fades, glides to the new window and fades back in. Hidden for
  maximized and fullscreen windows.
- **Smooth movement**: windows glide to their new spot when the layout changes
  (Polonium Smooth Movement, a fork of
  [Geometry Change](https://github.com/peterfajdiga/kwin4_effect_geometry_change)
  by Peter Fajdiga)
- **Rounded corners** on all windows except maximized ones
  ([KDE Rounded Corners](https://github.com/matinlotfali/KDE-Rounded-Corners) by
  Matin Lotfaliei)
- **Open animation**: new windows fade in and grow into place (KWin's built-in Scale
  effect)
- **Double-tap swap**: tap Meta+Arrow to focus the window in that direction; tap it
  again quickly to swap the two windows
- Windows go back to the same spot after you minimize, maximize or fullscreen them
- Popups and dialogs float without leaving a gap in the layout
- **Ignore Processes** filter, e.g. `steam`

Every part has its own on/off switch.

## Requirements

- Arch-based distro (Arch, CachyOS, EndeavourOS, ...)
- KDE Plasma 6 on Wayland
- An AUR helper: `paru` or `yay`

## Install

```bash
git clone https://github.com/Codrax/Ripoff-Hyperland-on-KDE.git
cd Ripoff-Hyperland-on-KDE
bash install.bash
```

The script will:

1. Install build tools (`git`, `base-devel`, `zip`, `nodejs`, `npm`, `kpackage`) with pacman
2. Install `kwin-effect-rounded-corners-git` from the AUR. It is compiled against your
   KWin, because prebuilt copies often target a different KWin version and won't load.
3. Clone the Polonium fork into `~/.local/src/ripoff-hyprland-on-kde`, then build and
   install it along with Polonium Smooth Movement
4. Turn on Polonium, Smooth Movement, Rounded Corners and Scale, and turn off the
   original Geometry Change (Smooth Movement replaces it)
5. Offer to restart KWin

Polonium Effects configures Rounded Corners itself each time it starts: the corner
radius comes from Polonium's *Corner Radius* setting, tiled windows are rounded,
maximized windows stay square, Rounded Corners' own outline is off (Polonium draws
the focus border), and it draws rounded shadows (the window decoration's square shadow
would leave a visible square at each rounded corner).

**Restart KWin, or log out and back in, after installing.** KWin keeps scripts cached
in memory, so turning Polonium off and on in settings does not load a new version.
After that, Polonium's settings apply as soon as you press Apply.
`kwin_wayland --replace &` restarts KWin without logging out, but apps running
through XWayland will close.

Run the script again to update. It pulls and reinstalls the latest Polonium and Smooth
Movement, rebuilds Rounded Corners if a KWin update stopped it loading, and keeps every
setting and shortcut you changed yourself.

The script sets Meta+arrows to focus (double tap to swap) and Meta+Alt+arrows to resize,
freeing KWin's own Quick Tile and Switch Window shortcuts on those keys. Shortcuts you
already changed stay as they are.

## Settings

- **Polonium Effects**: System Settings → Window Management → KWin Scripts → Polonium
  → configure → *Polonium Effects* tab. Switches for the focus border, border
  animation, smooth movement, rounded corners and open animation, plus the border's
  width, color, corner radius and animation duration.
- **Double-tap time**: *General* tab → Double Tap Delay (0 turns swapping off).
- **Ignore Processes**: *Filters* tab.
- Smooth Movement duration and Rounded Corners details: System Settings → Window
  Management → Desktop Effects.

The corner radius is set in Polonium Effects (*Corner Radius*), which applies it to
both the windows and the focus border. Changes made in Rounded Corners' own settings
are overwritten the next time Polonium starts.

## Uninstall

```bash
kpackagetool6 -t KWin/Script -r polonium
kpackagetool6 -t KWin/Effect -r polonium_smooth_movement
sudo pacman -R kwin-effect-rounded-corners-git
```

Then restart KWin or log out.

## Credits

- Codrax: idea, design and testing of this setup, the Polonium fork and Polonium Effects
- Polonium by Vaughan Milliman (MIT)
- Geometry Change by Peter Fajdiga (GPLv3); Polonium Smooth Movement is a modified copy
- KDE Rounded Corners by Matin Lotfaliei
- Changes and this installer written with Claude (Anthropic)
