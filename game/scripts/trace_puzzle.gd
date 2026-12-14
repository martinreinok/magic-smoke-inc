class_name TracePuzzle
## Trace-routing puzzle generator ("connect the pads, traces can't cross").
## A random Hamiltonian path covers the whole grid; cutting it into segments gives pad pairs.
## Every puzzle is therefore solvable by construction, and verify_solution() proves it.


static func _zigzag(n: int) -> Array:
	var p: Array = []
	for y in range(n):
		for x in range(n):
			p.append(Vector2i(x if y % 2 == 0 else n - 1 - x, y))
	return p


static func _backbite(path: Array, n: int, rng: RandomNumberGenerator) -> Array:
	if rng.randi() % 2 == 0:
		path.reverse()
	var e: Vector2i = path[path.size() - 1]
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var q: Vector2i = e + dirs[rng.randi() % 4]
	if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n or q == path[path.size() - 2]:
		return path
	var j := path.find(q)
	var head := path.slice(0, j + 1)
	var tail := path.slice(j + 1)
	tail.reverse()
	return head + tail


static func generate(n: int, pairs: int, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var path := _zigzag(n)
	for k in range(n * n * 12):
		path = _backbite(path, n, rng)
	# split the path into `pairs` segments, each at least 3 cells long
	var total := path.size()
	pairs = clampi(pairs, 1, total / 3)
	var lengths: Array = []
	for k in range(pairs):
		lengths.append(3)
	for k in range(total - 3 * pairs):
		lengths[rng.randi() % pairs] += 1
	var segs: Array = []
	var pads: Array = []
	var i := 0
	for L in lengths:
		var seg := path.slice(i, i + L)
		segs.append(seg)
		pads.append([seg[0], seg[seg.size() - 1]])
		i += L
	return {"size": n, "pads": pads, "solution": segs}


static func verify_solution(pz: Dictionary) -> bool:
	var n: int = pz["size"]
	var used := {}
	for k in range(pz["pads"].size()):
		var seg: Array = pz["solution"][k]
		var pad: Array = pz["pads"][k]
		if seg.size() < 2 or seg[0] != pad[0] or seg[seg.size() - 1] != pad[1]:
			return false
		for j in range(seg.size()):
			var c: Vector2i = seg[j]
			if c.x < 0 or c.y < 0 or c.x >= n or c.y >= n or used.has(c):
				return false
			used[c] = true
			if j > 0:
				var d: Vector2i = c - seg[j - 1]
				if abs(d.x) + abs(d.y) != 1:
					return false
	return true
