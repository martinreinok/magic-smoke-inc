extends Node
## Loads res://data/game_data.json (exported from MagicSmoke_GameData.xlsx by sim/export_json.py)
## and offers typed lookups. No balance number is hard-coded in the game: they all come from here.

const DATA_PATH := "res://data/game_data.json"

var raw: Dictionary = {}
var consts: Dictionary = {}
var founding: Dictionary = {}
var physics: Dictionary = {}
var milestones: Array = []
var tiers: Dictionary = {}            # int tier -> row
var slots: Dictionary = {}            # "t:k" -> row
var n_slots: Dictionary = {}          # tier -> number of line slots
var research_template: Array = []     # R1..R12 in order
var rt: Dictionary = {}               # rid -> template row (cost, effect, gates...)
var managers: Array = []
var manager_by_id: Dictionary = {}
var specs: Array = []
var spec_by_id: Dictionary = {}
var facilities: Dictionary = {}       # "spec:t" -> {name, story}
var items: Dictionary = {}            # item_id -> row
var lines: Dictionary = {}            # "spec:t:k" -> row
var research_text: Dictionary = {}    # "spec:rid" -> {name, puzzle, variant, fact}
var producer_of: Dictionary = {}      # item_id -> "spec:t:k" of the line that makes it
var load_error := ""


func _ready() -> void:
	load_data(DATA_PATH)


func load_data(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		load_error = "Cannot open %s" % path
		push_error(load_error)
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		load_error = "Game data is not valid JSON"
		push_error(load_error)
		return false
	raw = parsed
	consts = raw.get("const", {})
	founding = raw.get("founding", {})
	physics = raw.get("physics", {})
	milestones = []
	for m in raw.get("milestones", []):
		milestones.append(int(m))
	milestones.sort()
	tiers.clear()
	for t in raw.get("tiers", []):
		tiers[int(t["tier"])] = t
	slots.clear()
	n_slots.clear()
	for s in raw.get("slots", []):
		slots["%d:%d" % [int(s["tier"]), int(s["slot"])]] = s
		n_slots[int(s["tier"])] = int(n_slots.get(int(s["tier"]), 0)) + 1
	research_template = raw.get("research_template", [])
	rt.clear()
	for r in research_template:
		rt[r["rid"]] = r
	managers = raw.get("managers", [])
	manager_by_id.clear()
	for m in managers:
		manager_by_id[m["manager_id"]] = m
	specs = raw.get("specs", [])
	spec_by_id.clear()
	for s in specs:
		spec_by_id[s["spec_id"]] = s
	facilities.clear()
	for fa in raw.get("facilities", []):
		facilities["%s:%d" % [fa["spec_id"], int(fa["tier"])]] = fa
	items.clear()
	for it in raw.get("items", []):
		items[it["item_id"]] = it
	lines.clear()
	producer_of.clear()
	for l in raw.get("lines", []):
		var key := "%s:%d:%d" % [l["spec_id"], int(l["tier"]), int(l["slot"])]
		lines[key] = l
		producer_of[l["item_id"]] = key
	research_text.clear()
	for r in raw.get("research", []):
		research_text["%s:%s" % [r["spec_id"], r["rid"]]] = r
	return true


func cf(key: String, default: float = 0.0) -> float:
	return float(consts.get(key, default))


func ff(key: String, default: float = 0.0) -> float:
	return float(founding.get(key, default))


func pf(key: String, default: float = 0.0) -> float:
	return float(physics.get(key, default))


static func as_bool(v: Variant) -> bool:
	return str(v).strip_edges().to_upper() in ["TRUE", "1", "YES"]


func spec_ids() -> Array:
	var out: Array = []
	for s in specs:
		out.append(s["spec_id"])
	return out


func spec_name(spec: String) -> String:
	return str(spec_by_id.get(spec, {}).get("name", spec))


func tier_count() -> int:
	return tiers.size()


func slot(t: int, k: int) -> Dictionary:
	return slots.get("%d:%d" % [t, k], {})


func line(spec: String, t: int, k: int) -> Dictionary:
	return lines.get("%s:%d:%d" % [spec, t, k], {})


func facility(spec: String, t: int) -> Dictionary:
	return facilities.get("%s:%d" % [spec, t], {"name": "Facility %d" % (t + 1), "story": ""})


func research(spec: String, rid: String) -> Dictionary:
	## The template row (cost, effect, prerequisite) merged with this specialization's text.
	var r: Dictionary = rt.get(rid, {}).duplicate()
	var txt: Dictionary = research_text.get("%s:%s" % [spec, rid], {})
	for k in ["name", "puzzle", "variant", "fact", "icon"]:
		r[k] = txt.get(k, "")
	return r


func item_name(item_id: String) -> String:
	return str(items.get(item_id, {}).get("name", item_id))


func producible(item_id: String) -> bool:
	return producer_of.has(item_id)


func producer_spec(item_id: String) -> String:
	if not producer_of.has(item_id):
		return ""
	return str(producer_of[item_id]).split(":")[0]
