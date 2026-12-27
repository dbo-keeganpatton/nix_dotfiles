![sample image](./public/example.png)

# Waybar

Evangelion-UI inspired bar in the firewatch-wallpaper palette (forest-green plates, lime frames,
mint accent, rose for critical).

- **Clock**: millisecond clock from `scripts/eva-clock.py`, a long-running script that
  prints a JSON line every ~33 ms (`STEP` in the script trades smoothness for CPU).
- **Weather**: `scripts/eva-weather.py` runs every 15 min (click to refresh). It follows
  you via geoclue (WiFi positioning through beaconDB, enabled in `nix_modules/services.nix`),
  falls back to IP lookup, or uses a fixed place passed in `config.jsonc`. The forecast
  comes from Open-Meteo; no API keys.
  The tooltip has details and a 4-day forecast; the last reading is cached in
  `~/.cache/eva-weather.json` and shown with a red `!` while offline. Units follow the
  country, or set `EVA_WEATHER_UNITS=metric|imperial`.
- **Meters**: battery, audio, memory and CPU use five-cell meters via `format-icons`,
  with a 7-segment readout for the numbers.
- **Fonts** (installed in `nixos/configuration.nix`): JetBrainsMono Nerd Font Mono for text
  and icons, and `7-Segment` for the digits.
- **Palette**: defined in `style.css`; the pango markup in `config.jsonc` and the clock
  script uses the same hex values.
- **Reload**: style changes apply with `pkill -SIGUSR2 waybar`; config changes need a full
  waybar restart.
