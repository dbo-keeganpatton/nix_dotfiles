![sample image](./public/example.png)

# Waybar

Evangelion-UI inspired bar in the campfire palette (indigo plates, violet frames,
amber accent, rose for critical).

- **Clock**: millisecond clock from `scripts/eva-clock.py`, a long-running script that
  prints a JSON line every ~33 ms (`STEP` in the script trades smoothness for CPU).
- **Meters**: battery, audio, memory and CPU use five-cell meters via `format-icons`,
  with a 7-segment readout for the numbers.
- **Fonts** (installed in `nixos/configuration.nix`): JetBrainsMono Nerd Font Mono for text
  and icons, and `7-Segment` for the digits.
- **Palette**: defined in `style.css`; the pango markup in `config.jsonc` and the clock
  script uses the same hex values.
- **Reload**: style changes apply with `pkill -SIGUSR2 waybar`; config changes need a full
  waybar restart.
