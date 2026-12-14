class_name ThermalPuzzle
extends RefCounted
## Tube-furnace puzzle. Pick a temperature and a time to hit a target:
##   * oxidation (dry or wet): Deal–Grove model, x² + A·x = B·t, B and B/A Arrhenius in T
##   * diffusion (phosphorus or boron): junction depth ≈ 2·√(D·t), D = D0·exp(−Ea / kT)
## Every target comes from a real setting on the dial, so the puzzle is always solvable.
## The same formulas are checked against the Python reference in the tests.

var kind := "thermal_oxidation"   # or "thermal_diffusion"
var variant := "wet"              # dry/wet or phosphorus/boron
var P: Dictionary = {}
var temps: Array = []             # °C
var times: Array = []             # minutes
var target_um := 0.0
var tolerance := 0.12
var solution := Vector2i()        # (temperature index, time index) used to make the target
var attempts := 0


static func oxide_um(phys: Dictionary, v: String, temp_c: float, minutes: float) -> float:
	var k := float(phys["boltzmann_ev"])
	var T := temp_c + 273.15
	var B := float(phys["ox_%s_C1" % v]) * exp(-float(phys["ox_%s_E1" % v]) / (k * T))
	var BA := float(phys["ox_%s_C2" % v]) / float(phys["orientation_100_factor"]) * exp(-float(phys["ox_%s_E2" % v]) / (k * T))
	var A := B / BA
	return (-A + sqrt(A * A + 4.0 * B * minutes / 60.0)) / 2.0


static func diffusion_um(phys: Dictionary, dopant: String, temp_c: float, minutes: float) -> float:
	var k := float(phys["boltzmann_ev"])
	var T := temp_c + 273.15
	var D := float(phys["diff_%s_D0" % dopant]) * exp(-float(phys["diff_%s_Ea" % dopant]) / (k * T))
	return 2.0 * sqrt(D * minutes * 60.0) * 1e4


static func temp_in_name(research_name: String) -> int:
	## "Thermal oxidation (1100 °C)" -> 1100, else -1. The research name then tells you the recipe's
	## temperature and the puzzle is to find the time, as in a real process sheet.
	var re := RegEx.new()
	re.compile("(\\d{3,4})\\s*°C")
	var m := re.search(research_name)
	return int(m.get_string(1)) if m else -1


static func make(puzzle_kind: String, v: String, phys: Dictionary, seed: int, hint_temp: int = -1) -> ThermalPuzzle:
	var p := ThermalPuzzle.new()
	p.kind = puzzle_kind
	p.P = phys
	p.variant = v if v != "" else ("wet" if puzzle_kind == "thermal_oxidation" else "phosphorus")
	p.tolerance = float(phys.get("tolerance", 0.12))
	var t0 := int(phys.get("temp_min_c", 800))
	var t1 := int(phys.get("temp_max_c", 1200))
	var st := int(phys.get("temp_step_c", 10))
	for t in range(t0, t1 + 1, st):
		p.temps.append(t)
	for s in str(phys.get("times_min", "5,10,15,20,30,45,60,90,120,180,240")).split(","):
		p.times.append(int(s))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# targets from the middle of the dials, so neither extreme is the trivial answer
	var ti := rng.randi_range(p.temps.size() / 5, p.temps.size() * 4 / 5)
	var mi := rng.randi_range(2, p.times.size() - 3)
	if p.kind == "thermal_oxidation" and p.variant == "dry":
		# gate oxides are thin: keep them in the tens of nanometres, like the 20 nm in a homemade DRAM
		ti = rng.randi_range(p.temps.find(900) if p.temps.has(900) else 0, p.temps.find(1000) if p.temps.has(1000) else p.temps.size() - 1)
		mi = rng.randi_range(3, 7)
	if hint_temp > 0 and p.temps.has(hint_temp):
		ti = p.temps.find(hint_temp)
	p.solution = Vector2i(ti, mi)
	p.target_um = p.result_um(p.temps[ti], p.times[mi])
	return p


func result_um(temp_c: float, minutes: float) -> float:
	if kind == "thermal_oxidation":
		return oxide_um(P, variant, temp_c, minutes)
	return diffusion_um(P, variant, temp_c, minutes)


func fire(temp_c: float, minutes: float) -> Dictionary:
	## Run the furnace. Returns {value, ok, hint}.
	attempts += 1
	var v := result_um(temp_c, minutes)
	var ok: bool = abs(v - target_um) <= tolerance * target_um
	var hint := "On target."
	if not ok:
		hint = "Too thin: hotter or longer." if v < target_um else "Too thick: cooler or shorter."
		if kind == "thermal_diffusion":
			hint = "Too shallow: hotter or longer." if v < target_um else "Too deep: cooler or shorter."
	return {"value": v, "ok": ok, "hint": hint}


func measure_word() -> String:
	return "oxide thickness" if kind == "thermal_oxidation" else "junction depth"


func goal_text() -> String:
	if kind == "thermal_oxidation":
		return "Grow %s of %s oxide." % [length_text(target_um), variant]
	return "Drive the %s %s deep." % [variant, length_text(target_um)]


static func length_text(um: float) -> String:
	if um < 1.0:
		return "%d nm" % int(round(um * 1000.0))
	return "%.2f µm" % um
