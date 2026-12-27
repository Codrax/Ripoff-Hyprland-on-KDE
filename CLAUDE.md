# Ripoff Hyperland on KDE

Installer (`install.bash`) and README for a Hyprland-style KDE Plasma 6 setup. The code
it installs lives in the Polonium fork: github.com/Codrax/polonium, branch `fixes`
(locally `~/Repositories/polonium`). Read that repo's CLAUDE.md for how Polonium,
Polonium Effects and the effects are built, tested and configured.

- The README intro is written by Codrax; keep it as is.
- `install.bash` must stay safe to rerun: use `kw_default` (writes only unset keys) for
  settings, `kw` only for values that must always be forced (`poloniumEnabled`).
- Rounded Corners comes from the AUR `-git` package so it matches the user's KWin.
- Polonium configures Rounded Corners itself (radius, rounded shadows, tiling), so the
  installer doesn't write `[Round-Corners]`.
- Check syntax with `bash -n install.bash`. The script hasn't been run end to end.
