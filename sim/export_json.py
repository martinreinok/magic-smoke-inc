#!/usr/bin/env python3
"""Export MagicSmoke_GameData.xlsx to data/game_data.json and game/data/game_data.json (what the Godot game loads).

Usage:  python sim/export_json.py [path/to/MagicSmoke_GameData.xlsx]
"""
import argparse, json, os
from gamedata import read_workbook

here = os.path.dirname(os.path.abspath(__file__))
ap = argparse.ArgumentParser()
ap.add_argument("workbook", nargs="?", default=os.path.join(here, "..", "MagicSmoke_GameData.xlsx"))
ap.add_argument("--out", default=os.path.join(here, "..", "data", "game_data.json"))
ap.add_argument("--game", default=os.path.join(here, "..", "game", "data", "game_data.json"))
a = ap.parse_args()
g = read_workbook(a.workbook)
for path in (a.out, a.game):
    d = os.path.dirname(os.path.abspath(path))
    if path == a.game and not os.path.isdir(d):
        continue
    os.makedirs(d, exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(g, f, ensure_ascii=False, indent=1, default=str)
    print("wrote", os.path.abspath(path))
print(", ".join(f"{k}: {len(v)}" for k, v in g.items() if isinstance(v, list)))
