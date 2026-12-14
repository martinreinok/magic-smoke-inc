"""Reads MagicSmoke_GameData.xlsx (v2) into the game-data dictionary used by the simulator and the game."""
from openpyxl import load_workbook


def _table(ws, header_row=4):
    rows = list(ws.iter_rows(min_row=header_row, values_only=True))
    keys = [str(k).split(" (")[0].strip() if k is not None else None for k in rows[0]]
    out = []
    for r in rows[1:]:
        if r[0] is None or r[0] == "Company #":
            break
        out.append({k: v for k, v in zip(keys, r) if k})
    return out


def _kv(ws):
    return {r["Key"]: r["Value"] for r in _table(ws)}


def _num(v):
    if isinstance(v, str):
        try:
            return float(v)
        except ValueError:
            return v
    return v


def read_workbook(path):
    wb = load_workbook(path, data_only=True)
    g = {"format_version": 2}
    const = _kv(wb["Constants"])
    if any(v is None for v in const.values()):
        raise SystemExit("Workbook has formulas without values: open it in Excel or LibreOffice, save, and try again.")
    g["const"] = {k: v for k, v in const.items() if k not in ("b1_value", "out_ratio", "b1_cost", "cost_ratio", "manager_factor")}
    g["founding"] = _kv(wb["Founding"])
    g["physics"] = _kv(wb["Physics"])
    g["milestones"] = [int(r["Level"]) for r in _table(wb["Milestones"])]
    g["tiers"] = _table(wb["Tiers"])
    g["slots"] = _table(wb["Slots"])
    for s in g["slots"]:
        s["research_required"] = s.get("research_required") or ""
        if s["value_base"] is None:
            raise SystemExit("Workbook has formulas without values: open it in Excel or LibreOffice, save, and try again.")
    g["research_template"] = _table(wb["Research_Template"])
    for r in g["research_template"]:
        r["prerequisite"] = r.get("prerequisite") or ""
        r["gates"] = r.get("gates") or ""
    g["managers"] = _table(wb["Managers"])
    g["specs"] = _table(wb["Specializations"])
    g["facilities"] = _table(wb["Facilities"])
    g["items"] = _table(wb["Items"])
    for it in g["items"]:
        it["producer_spec"] = it.get("producer_spec") or ""
        it["producer_tier"] = -1 if it.get("producer_tier") is None else int(it["producer_tier"])
        it["note"] = it.get("note") or ""
    boms = {}
    for r in _table(wb["Recipes"]):
        boms.setdefault(r["line_id"], []).append([r["input_item"], r["qty"]])
    lines = []
    for ln in _table(wb["Lines"]):
        lines.append({"line_id": ln["line_id"], "spec_id": ln["spec_id"], "tier": int(ln["tier"]), "slot": int(ln["slot"]),
                      "item_id": ln["item_id"], "conversion": ln["conversion"], "bom": boms.get(ln["line_id"], []),
                      "baseline_profit": ln["baseline profit"], "note": ln.get("note") or "",
                      "machine": ln.get("machine") or ""})
    g["lines"] = lines
    g["research"] = _table(wb["Research"])
    for r in g["research"]:
        r["variant"] = r.get("variant") or ""
    g["profile"] = _table(wb["Player_Profile"])
    g["targets"] = _table(wb["Pacing_Targets"])
    return g
