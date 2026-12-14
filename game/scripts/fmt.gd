class_name Fmt
## Number and time formatting for idle-game sized numbers.
## Floats (64-bit) cover up to ~1.8e308, enough for Acts I–III. Past that a mantissa/exponent
## big-number type will be needed (see BUILD_LOG.md).

const SHORT := ["", "K", "M", "B", "T"]


static func suffix_for(exp3: int) -> String:
	if exp3 < SHORT.size():
		return SHORT[exp3]
	# aa, ab, ... az, ba, ... after trillions (aa = 1e15)
	var n := exp3 - SHORT.size()
	var a := n / 26
	var b := n % 26
	return char(97 + a) + char(97 + b)


static func num(x: float) -> String:
	if is_nan(x):
		return "?"
	if x < 0.0:
		return "-" + num(-x)
	if x < 1000.0:
		if x < 10.0 and x != floor(x):
			return "%.2f" % x
		if x < 100.0 and x != floor(x):
			return "%.1f" % x
		return "%d" % int(round(x))
	var exp3 := int(floor(log(x) / log(10.0) / 3.0))
	var mant := x / pow(10.0, exp3 * 3)
	if mant >= 999.995:
		mant /= 1000.0
		exp3 += 1
	var s := "%.2f" % mant if mant < 10.0 else ("%.1f" % mant if mant < 100.0 else "%d" % int(mant))
	return s + suffix_for(exp3)


static func money(x: float) -> String:
	return "€" + num(x)


static func rate(x: float) -> String:
	return "€" + num(x) + "/s"


static func duration(seconds: float) -> String:
	var s := int(max(seconds, 0.0))
	if s < 60:
		return "%ds" % s
	if s < 3600:
		return "%dm %02ds" % [s / 60, s % 60]
	if s < 86400:
		return "%dh %02dm" % [s / 3600, (s % 3600) / 60]
	return "%dd %dh" % [s / 86400, (s % 86400) / 3600]
