#!/usr/bin/env python3
"""Weather for waybar (custom module, return-type json, run on an interval).

Location, in order of preference:
  1. a place named in the arguments (`eva-weather.py Bentonville, Arkansas`),
     geocoded by Open-Meteo;
  2. geoclue (`where-am-i`, WiFi positioning via beaconDB), with the city name
     from OpenStreetMap Nominatim, looked up again only after moving ~1 km;
  3. IP geolocation (ipinfo.io), if geoclue is missing or times out.
Weather comes from Open-Meteo. None of these need an API key. The last good reading is cached so the plate keeps
showing something (marked stale) while offline.

Units follow the country: Fahrenheit/mph in the US, Celsius/km/h elsewhere.
Set EVA_WEATHER_UNITS=metric or =imperial to override.
"""
import html
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.parse
import urllib.request

def _palette() -> dict:
    """Wallpaper palette written by palette-apply; falls back to the defaults."""
    try:
        with open(os.path.expanduser("~/.cache/palette/palette.json")) as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


_P = _palette()

DIM = _P.get("dim", "#84B596")      # captions
TEXT = _P.get("text", "#E4F3D4")    # main digits
AMBER = _P.get("accent", "#C6E88E")  # accent
ROSE = _P.get("rose", "#E8776F")    # stale / error

CACHE_DIR = os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache"))
CACHE = os.path.join(CACHE_DIR, "eva-weather.json")
PLACE_CACHE = os.path.join(CACHE_DIR, "eva-weather-place.json")  # reverse-geocode results
GEOCLUE_TIMEOUT = 15
TIMEOUT = 6
IMPERIAL_COUNTRIES = {"US", "LR", "MM"}

# WMO weather codes -> (caption, day icon, night icon). Nerd Font weather glyphs.
WMO = {
    0: ("CLEAR", "", ""),
    1: ("MOSTLY CLEAR", "", ""),
    2: ("PARTLY CLOUDY", "", ""),
    3: ("OVERCAST", "", ""),
    45: ("FOG", "", ""),
    48: ("RIME FOG", "", ""),
    51: ("LIGHT DRIZZLE", "", ""),
    53: ("DRIZZLE", "", ""),
    55: ("HEAVY DRIZZLE", "", ""),
    56: ("FREEZING DRIZZLE", "", ""),
    57: ("FREEZING DRIZZLE", "", ""),
    61: ("LIGHT RAIN", "", ""),
    63: ("RAIN", "", ""),
    65: ("HEAVY RAIN", "", ""),
    66: ("FREEZING RAIN", "", ""),
    67: ("FREEZING RAIN", "", ""),
    71: ("LIGHT SNOW", "", ""),
    73: ("SNOW", "", ""),
    75: ("HEAVY SNOW", "", ""),
    77: ("SNOW GRAINS", "", ""),
    80: ("SHOWERS", "", ""),
    81: ("SHOWERS", "", ""),
    82: ("VIOLENT SHOWERS", "", ""),
    85: ("SNOW SHOWERS", "", ""),
    86: ("SNOW SHOWERS", "", ""),
    95: ("THUNDERSTORM", "", ""),
    96: ("THUNDER + HAIL", "", ""),
    99: ("THUNDER + HAIL", "", ""),
}
UNKNOWN = ("UNKNOWN", "", "")
COMPASS = ("N", "NE", "E", "SE", "S", "SW", "W", "NW")
DAYS = ("MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN")


def get_json(url: str) -> dict:
    req = urllib.request.Request(url, headers={"User-Agent": "waybar-weather"})
    with urllib.request.urlopen(req, timeout=TIMEOUT) as r:
        return json.load(r)


def locate(place: str | None) -> tuple[str, str, str, str]:
    """Return (lat, lon, city, country code), from a place name or else by IP."""
    if place:
        # "City, Region/Country": search the city, prefer a result matching the rest.
        name, *rest = [p.strip() for p in place.split(",")]
        hint = (rest[0] if rest else "").lower()
        q = urllib.parse.urlencode({"name": name, "count": 20, "language": "en"})
        results = get_json("https://geocoding-api.open-meteo.com/v1/search?" + q).get("results") or []
        match = [r for r in results if hint and hint in
                 (r.get("admin1", "").lower(), r.get("country", "").lower(), r.get("country_code", "").lower())]
        if not (match or results):
            raise ValueError(f"place not found: {place}")
        r = (match or results)[0]
        return str(r["latitude"]), str(r["longitude"]), r["name"], r.get("country_code", "")
    fix = geoclue()
    if fix:
        lat, lon = fix
        city, country = reverse_geocode(lat, lon)
        return lat, lon, city, country
    geo = get_json("https://ipinfo.io/json")
    lat, lon = geo["loc"].split(",")
    return lat, lon, geo.get("city", "?"), geo.get("country", "")


def geoclue() -> tuple[str, str] | None:
    """One position fix from geoclue, or None if unavailable."""
    if not shutil.which("where-am-i"):
        return None
    try:
        out = subprocess.run(
            ["where-am-i", "-a", "6", "-t", str(GEOCLUE_TIMEOUT)],
            capture_output=True, text=True, timeout=GEOCLUE_TIMEOUT + 5,
        ).stdout
    except (subprocess.SubprocessError, OSError):
        return None
    lat = re.search(r"Latitude:\s*(-?[\d.]+)", out)
    lon = re.search(r"Longitude:\s*(-?[\d.]+)", out)
    return (lat.group(1), lon.group(1)) if lat and lon else None


def reverse_geocode(lat: str, lon: str) -> tuple[str, str]:
    """City and country code for a position; cached per ~1 km grid cell."""
    key = f"{float(lat):.2f},{float(lon):.2f}"
    try:
        with open(PLACE_CACHE) as f:
            cached = json.load(f)
        if cached.get("key") == key:
            return cached["city"], cached["country"]
    except (OSError, ValueError, KeyError):
        pass
    try:
        q = urllib.parse.urlencode({"lat": lat, "lon": lon, "format": "jsonv2", "zoom": 10})
        addr = get_json("https://nominatim.openstreetmap.org/reverse?" + q).get("address", {})
        city = next((addr[k] for k in ("city", "town", "village", "hamlet", "municipality", "county")
                     if k in addr), "?")
        country = addr.get("country_code", "").upper()
    except Exception:
        return "?", ""  # weather still works; units fall back to metric
    os.makedirs(CACHE_DIR, exist_ok=True)
    with open(PLACE_CACHE, "w") as f:
        json.dump({"key": key, "city": city, "country": country}, f)
    return city, country


def fetch(place: str | None) -> dict:
    lat, lon, city, country = locate(place)
    units = os.environ.get("EVA_WEATHER_UNITS") or (
        "imperial" if country in IMPERIAL_COUNTRIES else "metric"
    )
    params = {
        "latitude": lat,
        "longitude": lon,
        "timezone": "auto",
        "forecast_days": 4,
        "current": "temperature_2m,apparent_temperature,relative_humidity_2m,"
                   "weather_code,wind_speed_10m,wind_direction_10m,is_day",
        "daily": "weather_code,temperature_2m_max,temperature_2m_min,"
                 "precipitation_probability_max,sunrise,sunset",
    }
    if units == "imperial":
        params |= {"temperature_unit": "fahrenheit", "wind_speed_unit": "mph"}
    wx = get_json("https://api.open-meteo.com/v1/forecast?" + urllib.parse.urlencode(params))
    return {"place": city, "units": units, "wx": wx, "fetched": time.time()}


def render(data: dict, stale: bool, error: str = "") -> dict:
    cur = data["wx"]["current"]
    daily = data["wx"]["daily"]
    deg = "°F" if data["units"] == "imperial" else "°C"
    speed = "mph" if data["units"] == "imperial" else "km/h"
    caption, day_icon, night_icon = WMO.get(cur["weather_code"], UNKNOWN)
    icon = day_icon if cur.get("is_day", 1) else night_icon
    temp = round(cur["temperature_2m"])

    text = (
        f"<span font_family='JetBrainsMono Nerd Font Propo' size='x-large' foreground='{AMBER}'>{icon}</span> "
        f"<span font_family='7-Segment' size='x-large' foreground='{TEXT}'>{temp}</span>"
        f"<span foreground='{DIM}'>{deg}</span>"
    )
    if stale:
        text += f" <span foreground='{ROSE}'>!</span>"

    wind_dir = COMPASS[round(cur["wind_direction_10m"] / 45) % 8]
    lines = [
        f"<b>{data['place'].upper()}</b>  {caption}",
        f"feels {round(cur['apparent_temperature'])}{deg}   "
        f"humidity {cur['relative_humidity_2m']}%   "
        f"wind {round(cur['wind_speed_10m'])} {speed} {wind_dir}",
        f"sunrise {daily['sunrise'][0][-5:]}   sunset {daily['sunset'][0][-5:]}",
        "",
    ]
    for i, date in enumerate(daily["time"]):
        name = "TODAY" if i == 0 else DAYS[time.strptime(date, "%Y-%m-%d").tm_wday]
        d_caption, d_icon, _ = WMO.get(daily["weather_code"][i], UNKNOWN)
        hi = round(daily["temperature_2m_max"][i])
        lo = round(daily["temperature_2m_min"][i])
        rain = daily["precipitation_probability_max"][i]
        rain = f"{rain:>3}%" if rain is not None else "  -"
        lines.append(f"<tt>{name:<5}  {d_icon}  {hi:>3}{deg} / {lo:>3}{deg}  {rain}</tt>  {d_caption.lower()}")
    updated = time.strftime("%H:%M", time.localtime(data["fetched"]))
    status = f"last update {updated} ({error})" if stale else f"updated {updated}"
    lines += ["", f"<span foreground='{ROSE if stale else DIM}'>{status} · click to refresh</span>"]

    return {
        "text": text,
        "tooltip": "\n".join(lines),
        "class": "stale" if stale else caption.split()[-1].lower().replace("+", ""),
    }


def main() -> None:
    try:
        data = fetch(" ".join(sys.argv[1:]) or None)
        os.makedirs(os.path.dirname(CACHE), exist_ok=True)
        with open(CACHE, "w") as f:
            json.dump(data, f)
        out = render(data, stale=False)
    except Exception as e:  # network down, API hiccup, bad JSON...
        try:
            with open(CACHE) as f:
                out = render(json.load(f), stale=True, error=html.escape(str(e)))
        except Exception:
            out = {
                "text": f"<span size='x-large' foreground='{ROSE}'></span> <span foreground='{DIM}'>NO DATA</span>",
                "tooltip": html.escape(f"weather unavailable: {e}"),
                "class": "stale",
            }
    print(json.dumps(out, ensure_ascii=False), flush=True)


if __name__ == "__main__":
    sys.exit(main())
