#!/usr/bin/env python3
"""Millisecond clock for waybar (custom module, return-type json, no interval).

Prints one JSON line every ~33 ms. Digits are monospace so the plate never
changes width while the milliseconds roll.
"""
import json
import sys
import time

STEP = 0.033
DIM = "#9970CC"   # captions / separators
TEXT = "#EDE0FF"  # main digits
AMBER = "#FFAA44"  # milliseconds

DAYS = ("MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN")


def render(now: float) -> str:
    t = time.localtime(now)
    ms = int((now % 1) * 1000)
    return (
        f"<span size='x-large' foreground='{DIM}'>\U000F0954</span> "
        f"<span font_family='7-Segment' size='x-large' foreground='{TEXT}'>{t.tm_hour:02d}:{t.tm_min:02d}:{t.tm_sec:02d}</span>"
        f"<span size='x-large' weight='bold' foreground='{TEXT}'>.</span>"
        f"<span font_family='7-Segment' size='x-large' foreground='{AMBER}'>{ms:03d}</span>"
    )


def main() -> None:
    last_date = ""
    tooltip = ""
    while True:
        now = time.time()
        date = time.strftime("%Y-%m-%d", time.localtime(now))
        if date != last_date:
            last_date = date
            tooltip = f"{date} {DAYS[time.localtime(now).tm_wday]}"
        try:
            print(json.dumps({"text": render(now), "tooltip": tooltip}, ensure_ascii=False), flush=True)
        except BrokenPipeError:
            return
        # Sleep to the next step boundary so updates stay evenly spaced.
        time.sleep(STEP - (time.time() % STEP))


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
