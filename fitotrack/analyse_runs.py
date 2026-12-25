#!/usr/bin/env python3
"""Summarise FitoTrack GPX workouts. Read-only: reads files, prints to stdout, writes nothing.

Usage: python3 -I analyse_runs.py FILE [FILE ...]
Each FILE is a .gpx, or the saved JSON result of the Nextcloud read tool
(content may be base64). Prints JSON, oldest workout first. No coordinates are printed.
"""
import base64
import json
import math
import re
import sys
import xml.etree.ElementTree as ET
from datetime import datetime
from zoneinfo import ZoneInfo

NZ = ZoneInfo("Pacific/Auckland")
WALK_BELOW = 2.0  # m/s (slower than 8:20 per km), smoothed; an estimate
WINDOW = 10  # seconds each side for smoothing


def tag(e):
    return e.tag.split("}")[-1]


def load(path):
    text = open(path, encoding="utf-8").read()
    name = path
    if text.lstrip().startswith("{"):
        d = json.loads(text)
        name, text = d.get("path", path), d["content"]
        if d.get("encoding") == "base64":
            text = base64.b64decode(text).decode("utf-8")
    if not text.strip():
        raise ValueError("empty file (upload did not finish)")
    if "<!DOCTYPE" in text or "<!ENTITY" in text:
        raise ValueError("unexpected XML declarations")
    return name.split("/")[-1], ET.fromstring(text.encode("utf-8"))


def dist(a, b):
    p, q = math.radians(a[0]), math.radians(b[0])
    dl = math.radians(b[1] - a[1])
    h = math.sin((q - p) / 2) ** 2 + math.cos(p) * math.cos(q) * math.sin(dl / 2) ** 2
    return 2 * 6371000 * math.asin(math.sqrt(h))


def clock(s):
    s = round(s)
    return f"{s // 60}:{s % 60:02d}"


def analyse(path):
    name, root = load(path)
    segs = []
    for s in root.iter():
        if tag(s) != "trkseg":
            continue
        pts = []
        for p in s:
            t = next((c.text for c in p if tag(c) == "time"), None)
            if t:
                t = datetime.fromisoformat(t.strip().replace("Z", "+00:00"))
                pts.append((float(p.get("lat")), float(p.get("lon")), t))
        if pts:
            segs.append(pts)
    steps, D, T = [], 0.0, 0.0  # steps: (time, dt, metres), moving time only
    for s in segs:
        for a, b in zip(s, s[1:]):
            dt, m = (b[2] - a[2]).total_seconds(), dist(a, b)
            if dt > 0:
                steps.append((T + dt / 2, dt, m))
                D, T = D + m, T + dt
    if not steps or D < 1:
        raise ValueError("no usable track")
    splits, d, t, mark = [], 0.0, 0.0, 0.0
    for _, dt, m in steps:
        while d + m >= 1000 * (len(splits) + 1):
            at = t + dt * (1000 * (len(splits) + 1) - d) / m
            splits.append({"km": len(splits) + 1, "pace": clock(at - mark)})
            mark = at
        d, t = d + m, t + dt
    rest = D - 1000 * len(splits)
    if rest >= 100:
        splits.append({"km": round(rest / 1000, 2), "part": True, "pace": clock((T - mark) / rest * 1000)})
    walk = 0.0
    for mid, dt, _ in steps:
        near = [(x, y) for c, x, y in steps if abs(c - mid) <= WINDOW]
        if sum(y for _, y in near) / sum(x for x, _ in near) < WALK_BELOW:
            walk += dt
    kind = re.search(r"\d{4}-\d\d-\d\d_\d\d-\d\d-(.+)\.gpx$", name)
    pause = sum((b[0][2] - a[-1][2]).total_seconds() for a, b in zip(segs, segs[1:]))
    return {
        "file": name,
        "start_nz": segs[0][0][2].astimezone(NZ).strftime("%Y-%m-%d %H:%M"),
        "type": kind.group(1) if kind else "unknown",
        "distance_km": round(D / 1000, 2),
        "duration": clock(T),
        "paused": clock(pause),
        "pace_per_km": clock(T / D * 1000),
        "speed_kmh": round(D / T * 3.6, 1),
        "splits": splits,
        "walking_estimate": clock(walk),
    }


out, bad = [], []
for f in sys.argv[1:]:
    try:
        out.append(analyse(f))
    except Exception as e:
        bad.append({"file": f.split("/")[-1], "problem": str(e)})
print(json.dumps({"workouts": sorted(out, key=lambda w: w["start_nz"]), "unreadable": bad}, indent=1))
