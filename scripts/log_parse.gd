class_name LogParse
extends RefCounted

## Reads workout lines written like on paper. Forgiving: anything it can't read is a note.
##   [Pull]                              block tag
##   Ring dip  3x8                       3 sets of 8 reps
##   Ring dip  8, 8, 7f                  sets one by one (f or ! = failed / not clean)
##   Front lever adv tuck  5x10s         holds (s, sec, or 1:30)
##   Ring row  3x12 @ +10kg  t3-1-1      load (kg or lb; @ band / @ -15kg = assisted), tempo
##   Pistol squat  5x1 (16s hold)        a pause held on every rep (also "(hold 16s)", "16s pause")
##   Pistol squat  3x6/side              per side (only when written - 5x1 means 5 in total)
##   Bench press  100x5, 110x3, 120x1    a weight per set (weight x reps; a number over 15 or with
##                                       kg/lb is a weight - 3x5 stays sets x reps); 100x5x3 = 3 sets
##   Squat  3x5 @ 140kg RPE 8            RPE / RIR 2
##   Deadlift  5x3 @ 80%                 % of your estimated max (e1RM from earlier sessions)
##   DB press  3x10 @ 2x30kg             a pair of dumbbells (also "@ 30kg DBs"); load = one dumbbell
##   Bodyweight 76.4kg                   a weigh-in (also "BW 168lb", "Weight 76.4")
##   rest 2:00   (or "... rest 90s" at the end of an exercise line)
##   - note / any line without numbers
## Compounds (parse_page): the lines under a [Compound] tag are one chain, done back to back;
##   [Compound] 5x1          5 sets of 1 chain      [Compound] 3x3   3 sets of 3 chains
##   [Compound] 3, 3, 2f     chains per set         [Compound] 4x2 rest 3:00 · 3s transitions
## or the count on its own line right after the chain ("5x1"). Without a count the lines keep
## their own sets (the old meaning). Holds: 1 rep-equivalent per 2 s held; under 2 s isn't a hold.
## parse_line() never stores anything: the text is the only truth, parsing is recomputed.

const LB_TO_KG := 0.45359237
## Short forms people write -> the words in the catalog names (whole tokens only).
const ALIASES := {
	"adv": "advanced", "fl": "front lever", "bl": "back lever", "mu": "muscle up", "hspu": "handstand push up",
	"rdl": "romanian deadlift", "bss": "bulgarian split squat", "sl": "single leg", "ohp": "overhead press",
	"pullup": "pull up", "pullups": "pull up", "pushup": "push up", "pushups": "push up", "chinup": "chin up",
	"chinups": "chin up", "dips": "dip", "rows": "row", "squats": "squat", "lunges": "lunge", "nordics": "nordic curl",
	"pistols": "pistol squat", "pistol": "pistol squat", "rto": "rto", "lsit": "l sit", "ttb": "toes to bar",
	"t2b": "toes to bar", "hlr": "hanging leg raise", "dl": "deadlift", "tuck": "tuck", "str": "straddle",
	"db": "dumbbell", "bb": "barbell", "kb": "kettlebell",
}
## Kinds (data/exercises.json): bodyweight / hold / skill (your body is the load) and barbell /
## dumbbell / machine (the load you write is the weight lifted).
const EXTERNAL := ["barbell", "dumbbell", "machine"]
## Unit for weights written without one (100x5) - the UNITS setting.
static var default_unit := "kg"
## What you train (settings): which built-in names Tab suggests first.
static var style := ""
const STYLE_GROUPS := {"rings": ["rings", "core", "legs", "strength"], "gym": ["gym", "strength", "legs", "powerlifting", "core"],
	"power": ["powerlifting", "strength", "legs", "gym", "core"]}

static var _catalog: Array = []          # [{name, group, measure, per_side, key, words}]
static var _by_key := {}


static func catalog() -> Array:
	if _catalog.is_empty():
		var f := FileAccess.open("res://data/exercises.json", FileAccess.READ)
		var data = JSON.parse_string(f.get_as_text()) if f != null else null
		if data is Dictionary:
			for e in data.get("exercises", []):
				var entry := {"name": str(e.name), "group": str(e.get("group", "")), "measure": str(e.get("measure", "reps")),
					"per_side": bool(e.get("per_side", false)), "kind": str(e.get("kind", "bodyweight")), "bw": float(e.get("bw", 0.0)),
					"profile": str(e.get("profile", "")), "ladder": str(e.get("ladder", "")), "step": int(e.get("step", 0)),
					"load_bw": float(e.get("load_bw", -1.0)), "note": str(e.get("note", "")),
					"variation": str(e.get("variation", "")), "adjust": e.get("adjust", {}),
					# the audited progression (tools/apply_audit.py): rank, what to have first, how much
					# load relative to the ladder's reference rung (lever model), and the evidence for it
					"rank": e.get("rank", {}), "needs": e.get("needs", []), "load_factor": float(e.get("load_factor", 1.0)),
					"evidence": e.get("evidence", {})}
				entry["key"] = key_of(entry.name)
				entry["words"] = normalize(entry.name)
				_catalog.append(entry)
				_by_key[entry.key] = entry
				for a in e.get("aliases", []):
					if not _by_key.has(key_of(str(a))):
						_by_key[key_of(str(a))] = entry
	return _catalog


## "Front Lever (Advanced Tuck)" / "FL adv tuck" -> "front lever advanced tuck"
static func normalize(name: String) -> String:
	var s := name.to_lower()
	for ch in ["(", ")", "-", "_", "/", ",", ".", "'", "°", "+"]:
		s = s.replace(ch, " ")
	var out: PackedStringArray = []
	for w in s.split(" ", false):
		out.append(ALIASES.get(w, w))
	return " ".join(" ".join(out).split(" ", false))


## Identity of an exercise for history: its words, sorted (so word order doesn't matter).
static func key_of(name: String) -> String:
	var w := Array(normalize(name).split(" ", false))
	w.sort()
	return " ".join(w)


## The catalog entry for a written name ({} if it's one of your own).
static func lookup(name: String) -> Dictionary:
	catalog()
	return _by_key.get(key_of(name), {})


## A progression ladder's rungs, easiest first ([] if the exercise isn't on one).
static func ladder_of(name: String) -> Array:
	var e := lookup(name)
	if str(e.get("ladder", "")).is_empty():
		return []
	var out: Array = catalog().filter(func(c): return str(c.get("ladder", "")) == str(e.ladder))
	out.sort_custom(func(a, b): return int(a.step) < int(b.step))
	return out


## mm:ss / 90s / 90 sec -> seconds (-1 if not a time).
static func parse_time(t: String) -> int:
	var s := t.to_lower().strip_edges()
	if s.contains(":"):
		var p := s.split(":")
		if p.size() == 2 and p[0].is_valid_int() and p[1].is_valid_int():
			return int(p[0]) * 60 + int(p[1])
		return -1
	for suf in ["sec", "s"]:
		if s.ends_with(suf) and s.trim_suffix(suf).is_valid_int():
			return int(s.trim_suffix(suf))
	return -1


static func format_time(sec: int) -> String:
	if sec < 60:
		return "%d s" % sec
	return "%d:%02d" % [sec / 60, sec % 60]


static var _re_load: RegEx
static var _re_tempo: RegEx
static var _re_rest: RegEx
static var _re_sets: RegEx
static var _re_item: RegEx
static var _re_numstart: RegEx
static var _re_side: RegEx
static var _re_hold: RegEx
static var _re_bw: RegEx
static var _re_rpe: RegEx
static var _re_pct: RegEx
static var _re_pair: RegEx
static var _re_wxr: RegEx
static var _re_times: RegEx


static func _compile() -> void:
	if _re_load != null:
		return
	_re_load = RegEx.create_from_string("(?i)@?\\s*([+-]?\\d+(?:\\.\\d+)?)\\s*(kg|lbs|lb)\\b|@\\s*(band|bands|bw|bodyweight|assisted)\\b")
	_re_tempo = RegEx.create_from_string("(?i)\\b(?:t|tempo\\s*)(\\d+-\\d+-\\d+(?:-\\d+)?)\\b")
	_re_rest = RegEx.create_from_string("(?i)\\brest\\s+(\\d+:\\d{2}|\\d+\\s*(?:s|sec)?)\\b")
	# 3x8, 5x10s, 3 x 1:30, 3x6/side
	_re_sets = RegEx.create_from_string("(?i)\\b(\\d+)\\s*x\\s*(\\d+:\\d{2}|\\d+)\\s*(s|sec)?\\b([f!])?")
	# one set: 8, 12s, 1:30, 6f
	_re_item = RegEx.create_from_string("(?i)^(\\d+:\\d{2}|\\d+)(s|sec)?([f!])?$")
	# where the numbers start: first token that is a set / time / count
	_re_numstart = RegEx.create_from_string("(?i)(^|\\s)(\\d+\\s*x\\s*\\d|\\d+:\\d{2}|@|[+-]?\\d+(?:\\.\\d+)?\\s*(?:kg|lbs?)\\b|\\d+(s|sec)?[f!]?(\\s*[,/]|\\s*$|\\s+\\d|\\s+@|\\s+t\\d))")
		# "(16s hold)" / "(hold 16s)" / "(2s pause)" in brackets, or "16s pause" / "pause 16s" - a bare "hold"
	# is not enough ("Hollow hold 30s" is an exercise name).
	_re_hold = RegEx.create_from_string("(?i)\\(\\s*(?:(\\d+)\\s*(?:s|sec|secs|seconds)\\s*(?:hold|pause|iso)|(?:hold|pause)\\s+(\\d+)\\s*(?:s|sec|secs|seconds)?)\\s*\\)|\\b(?:(\\d+)\\s*(?:s|sec|secs|seconds)\\s*pause|pause\\s+(\\d+)\\s*(?:s|sec|secs|seconds)?)\\b")
	_re_bw = RegEx.create_from_string("(?i)^(?:body\\s*weight|bw|weight|weigh[- ]?in)\\s*[:=]?\\s*(\\d+(?:\\.\\d+)?)\\s*(kg|kgs|lbs?)?$")
	_re_rpe = RegEx.create_from_string("(?i)(?:@\\s*)?\\brpe\\s*(\\d+(?:\\.\\d+)?)|\\b(\\d+(?:\\.\\d+)?)\\s*rpe\\b|\\brir\\s*(\\d+)")
	_re_pct = RegEx.create_from_string("@?\\s*(\\d+(?:\\.\\d+)?)\\s*%")
	_re_pair = RegEx.create_from_string("(?i)@?\\s*2\\s*[x×]\\s*(\\d+(?:\\.\\d+)?)\\s*(kg|lbs?)\\b|@?\\s*(\\d+(?:\\.\\d+)?)\\s*(kg|lbs?)\\s*(?:dbs?|dumbbells?)\\b")
	# weight x reps (x sets): 100x5, 102.5kg x 3, 225lb x 5 x 3, 120x1f
	_re_wxr = RegEx.create_from_string("(?i)(?<![\\d.])(\\d+(?:\\.\\d+)?)\\s*(kg|lbs?)?\\s*[x×]\\s*(\\d+)(?:\\s*[x×]\\s*(\\d+))?(?!\\s*(?:s\\b|sec|:|\\d|\\.|kg|lb))([f!])?")
	# "Muscle-up x 1" / "Dips x1": a name, then x and a count = that many
	_re_times = RegEx.create_from_string("(?i)(?<![\\d.]kg)(?<![\\d.]lb)(?<![\\d.]lbs)(?<!\\d)(?<=[a-z)])\\s+[x×]\\s*(?=\\d+(?:s|sec)?\\b)")
	_re_side = RegEx.create_from_string("(?i)/\\s*side\\b|\\b(each|ea|per side)\\b")


## {type: "blank" | "tag" | "note" | "rest" | "exercise",
##  name, key, sets: [{v, fail}], unit: "reps" | "s", load_kg (added; < 0 assisted), load_text,
##  tempo, rest_s, per_side, hold_s (pause on every rep), total, numbers (the text after the name),
##  known (in the catalog)}
static func parse_line(line: String) -> Dictionary:
	_compile()
	var t := line.strip_edges()
	if t.is_empty():
		return {"type": "blank"}
	if t.begins_with("["):
		return {"type": "tag", "name": t.trim_prefix("[").get_slice("]", 0).strip_edges()}
	if t.begins_with("-") or t.begins_with("#") or t.begins_with("//"):
		return {"type": "note"}
	# "a note in quotes" - a whole line, or at the end of an exercise line
	var quote := ""
	if t.begins_with("\"") or t.begins_with("“"):
		return {"type": "note", "quote": t.trim_prefix("\"").trim_prefix("“").trim_suffix("\"").trim_suffix("”").strip_edges()}
	var qi := t.find("\"") if t.find("\"") >= 0 else t.find("“")
	if qi > 0:
		quote = t.substr(qi + 1).trim_suffix("\"").trim_suffix("”").strip_edges()
		t = t.left(qi).strip_edges()
	var bwm := _re_bw.search(t)
	if bwm != null:
		var lb := bwm.get_string(2).to_lower().begins_with("lb") or (bwm.get_string(2).is_empty() and default_unit == "lb")
		return {"type": "bodyweight", "kg": bwm.get_string(1).to_float() * (LB_TO_KG if lb else 1.0),
			"text": bwm.get_string(1) + ("lb" if lb else "kg")}
	t = _re_times.sub(t, " ", true)
	if t.to_lower().begins_with("rest"):
		var rm := _re_rest.search(t)
		if rm != null:
			return {"type": "rest", "rest_s": _rest_seconds(rm.get_string(1))}
	# A pause on every rep can be written anywhere on the line: read it, then parse without it.
	var hold_s := 0
	var hm := _re_hold.search(t)
	var clean := t
	if hm != null:
		for g in [1, 2, 3, 4]:
			if hm.get_string(g) != "":
				hold_s = int(hm.get_string(g))
				break
		clean = (t.left(hm.get_start()) + " " + t.substr(hm.get_end())).strip_edges()
	var m := _re_numstart.search(clean)
	var name := clean if m == null else clean.left(m.get_start(2)).strip_edges()
	name = name.trim_suffix(":").trim_suffix("-").strip_edges()
	# (numbers = everything after the name as written - hold included - for Tab and LAST TIME)
	var numbers := "" if m == null else t.substr(t.find(name) + name.length()).strip_edges() if t.find(name) >= 0 else clean.substr(m.get_start(2)).strip_edges()
	var out := {"type": "exercise", "name": name, "key": key_of(name), "sets": [], "unit": "reps", "load_kg": 0.0,
		"load_text": "", "tempo": "", "rest_s": -1, "per_side": false, "hold_s": hold_s, "total": 0, "numbers": numbers,
		"quote": quote, "kind": "bodyweight", "bw": 0.0, "pair": false, "rpe": 0.0, "rir": -1, "pct": 0.0}
	var cat := lookup(name)
	out["known"] = not cat.is_empty()
	if not cat.is_empty():
		out.unit = "s" if cat.measure == "seconds" else "reps"
		out.kind = cat.kind
		out.bw = cat.bw
		# (one-sided exercises count per side only when you write /side: "5x1" = 5 in total)
	if name.is_empty() or name.substr(0, 1).is_valid_int():
		return {"type": "note"}
	if numbers.is_empty():
		# Just a name so far: an exercise if it's in the catalog (Tab can fill last time's
		# numbers); otherwise a note - the editor still checks it against your own names.
		return out if out.known else {"type": "note", "name": name, "key": out.key}
	var rest := "" if m == null else clean.substr(m.get_start(2)).strip_edges()
	# RPE / RIR, % of max
	var rp := _re_rpe.search(rest)
	if rp != null:
		if rp.get_string(3) != "":
			out.rir = int(rp.get_string(3))
		else:
			out.rpe = (rp.get_string(1) if rp.get_string(1) != "" else rp.get_string(2)).to_float()
		rest = rest.substr(0, rp.get_start()) + " " + rest.substr(rp.get_end())
	var pm := _re_pct.search(rest)
	if pm != null:
		out.pct = pm.get_string(1).to_float()
		out.load_text = "@ %s%%" % pm.get_string(1)
		rest = rest.substr(0, pm.get_start()) + " " + rest.substr(pm.get_end())
	# a weight per set: 100x5, 110x3, 120x1
	var wx := _re_wxr.search_all(rest)
	var weight_mode := false
	for w in wx:
		if w.get_string(2) != "" or w.get_string(1).contains(".") or w.get_string(1).to_float() > 15.0:
			weight_mode = true
	if weight_mode:
		var top := 0.0
		var top_text := ""
		for w in wx:
			var lb := w.get_string(2).to_lower().begins_with("lb") or (w.get_string(2).is_empty() and default_unit == "lb")
			var kg := w.get_string(1).to_float() * (LB_TO_KG if lb else 1.0)
			var n := clampi(int(w.get_string(4)) if w.get_string(4) != "" else 1, 1, 50)
			for i in n:
				out.sets.append({"v": int(w.get_string(3)), "fail": w.get_string(5) != "" and i == n - 1, "load_kg": kg})
			if kg > top:
				top = kg
				top_text = w.get_string(1) + ("lb" if lb else "kg")
			rest = rest.replace(w.get_string(), " ")
		out.load_kg = top
		out.load_text = top_text
		if out.kind not in EXTERNAL and not out.known:
			out.kind = "barbell"
	# a pair of dumbbells
	var dp := _re_pair.search(rest)
	if dp != null:
		var g := 1 if dp.get_string(1) != "" else 3
		var unit := "lb" if dp.get_string(g + 1).to_lower().begins_with("lb") else "kg"
		out.load_kg = dp.get_string(g).to_float() * (LB_TO_KG if unit == "lb" else 1.0)
		out.load_text = "2×" + dp.get_string(g) + unit
		out.pair = true
		if not out.known:
			out.kind = "dumbbell"
		rest = rest.substr(0, dp.get_start()) + " " + rest.substr(dp.get_end())
	# load
	var lm := _re_load.search(rest) if not weight_mode and dp == null else null
	if lm != null:
		if lm.get_string(3) != "":
			out.load_text = "@ " + lm.get_string(3).to_lower()
			out.load_kg = -0.001 if lm.get_string(3).to_lower() in ["band", "bands", "assisted"] else 0.0
		else:
			var v := lm.get_string(1).to_float()
			var unit := "lb" if lm.get_string(2).to_lower().begins_with("lb") else "kg"
			out.load_kg = v * (LB_TO_KG if unit == "lb" else 1.0)
			out.load_text = lm.get_string(1) + unit
			# your own exercise: "+10kg" is added to your body, "100kg" (no sign) is a weight lifted
			if not out.known and not lm.get_string(1).begins_with("+") and not lm.get_string(1).begins_with("-") and v > 0:
				out.kind = "barbell"
		rest = rest.substr(0, lm.get_start()) + " " + rest.substr(lm.get_end())
	var tm := _re_tempo.search(rest)
	if tm != null:
		out.tempo = tm.get_string(1)
		rest = rest.substr(0, tm.get_start()) + " " + rest.substr(tm.get_end())
	var rm2 := _re_rest.search(rest)
	if rm2 != null:
		out.rest_s = _rest_seconds(rm2.get_string(1))
		rest = rest.substr(0, rm2.get_start()) + " " + rest.substr(rm2.get_end())
	if _re_side.search(rest) != null:
		out.per_side = true
		rest = _re_side.sub(rest, " ", true)
	var seconds := false
	var any_time := false
	# NxM forms
	for sm in _re_sets.search_all(rest):
		var n := clampi(int(sm.get_string(1)), 0, 50)
		var val := sm.get_string(2)
		var v := parse_time(val) if val.contains(":") else int(val)
		if val.contains(":") or sm.get_string(3) != "":
			any_time = true
		for i in n:
			out.sets.append({"v": v, "fail": sm.get_string(4) != "" and i == n - 1})
		rest = rest.replace(sm.get_string(), " ")
	# lists
	for tok in rest.replace(",", " ").split(" ", false):
		var im := _re_item.search(tok.strip_edges())
		if im == null:
			continue
		var raw := im.get_string(1)
		var v := parse_time(raw) if raw.contains(":") else int(raw)
		if raw.contains(":") or im.get_string(2) != "":
			any_time = true
		out.sets.append({"v": v, "fail": im.get_string(3) != ""})
	# A hold exercise written as a count with a pause - "RTO L-sit 1 (5s hold)" - is that many holds
	# of the pause's length.
	if out.unit == "s" and not any_time and hold_s > 0:
		var holds: Array = []
		for st in out.sets:
			for k in clampi(int(st.v), 0, 50):
				holds.append({"v": hold_s, "fail": bool(st.fail) and k == int(st.v) - 1})
		out.sets = holds
		out.hold_s = 0
		any_time = true
	seconds = any_time or out.unit == "s"
	out.unit = "s" if seconds else "reps"
	if seconds and not out.known and out.kind == "bodyweight":
		out.kind = "hold"
	if out.sets.is_empty():
		return {"type": "note"} if not out.known else out
	var total := 0
	for s in out.sets:
		total += int(s.v)
	out.total = total
	return out


static func _rest_seconds(t: String) -> int:
	var s := t.replace(" ", "")
	var v := parse_time(s)
	return v if v >= 0 else int(s)


## The best set of a line: [load_kg, value, hold_s] (compared load first, then reps/seconds,
## then the pause held on each rep).
static func best_set(e: Dictionary) -> Array:
	var line_load := float(e.get("load_kg", 0.0))
	var best: Array = []
	for clean_only in [true, false]:
		for s in e.get("sets", []):
			if clean_only and bool(s.fail):
				continue
			var b := [float(s.get("load_kg", line_load)), int(s.v), int(e.get("hold_s", 0))]
			if best.is_empty() or better(b, best):
				best = b
		if not best.is_empty():
			break
	return best if not best.is_empty() else [line_load, 0, int(e.get("hold_s", 0))]


static func better(a: Array, b: Array) -> bool:
	if absf(a[0] - b[0]) > 0.01:
		return a[0] > b[0]
	if a[1] != b[1]:
		return a[1] > b[1]
	return (a[2] if a.size() > 2 else 0) > (b[2] if b.size() > 2 else 0)


## Seconds held on a line: holds, plus the pause on every rep; both sides when /side. Holds (and
## pauses) under HOLD_MIN_S aren't holds and count nothing.
static func held_seconds(e: Dictionary) -> int:
	var s := 0
	if e.get("unit", "reps") == "s":
		for x in e.get("sets", []):
			if int(x.v) >= HOLD_MIN_S:
				s += int(x.v)
	elif int(e.get("hold_s", 0)) >= HOLD_MIN_S:
		s = int(e.total) * int(e.hold_s)
	return s * (2 if bool(e.get("per_side", false)) else 1)


## Reps plus holds on one scale: 1 rep-equivalent = HOLD_S_PER_REP seconds held (Isaac's rule:
## 2 s is the shortest valid hold). A paused rep counts the rep and its pause. A bookkeeping
## convention for comparing days - not a claim that a 2 s hold loads you like one rep.
static func rep_eq(e: Dictionary) -> float:
	var reps := 0 if e.get("unit", "reps") == "s" else int(e.total) * (2 if bool(e.get("per_side", false)) else 1)
	return reps + held_seconds(e) / HOLD_S_PER_REP


## A hold (or a pause on each rep) written shorter than HOLD_MIN_S.
static func short_hold(e: Dictionary) -> bool:
	if e.get("unit", "reps") == "s":
		return (e.get("sets", []) as Array).any(func(x): return int(x.v) < HOLD_MIN_S)
	return int(e.get("hold_s", 0)) > 0 and int(e.hold_s) < HOLD_MIN_S


## "35" / "17.5"
static func fmt_eq(v: float) -> String:
	return ("%.1f" % v).trim_suffix(".0")


## Estimated seconds per rep: the tempo written (t3-1-1 = 5 s), else REP_TEMPO_S.
static func rep_seconds(e: Dictionary) -> float:
	var t := str(e.get("tempo", ""))
	if t.is_empty():
		return REP_TEMPO_S
	var s := 0.0
	for p in t.split("-"):
		s += float(p)
	return s if s > 0.0 else REP_TEMPO_S


## Estimated seconds of one bout (a set, or one exercise's part of a chain): holds as written,
## reps x (tempo + pause). Both sides when /side.
static func bout_seconds(e: Dictionary, v: int) -> float:
	var s := float(v) if e.get("unit", "reps") == "s" else v * (rep_seconds(e) + int(e.get("hold_s", 0)))
	return s * (2.0 if bool(e.get("per_side", false)) else 1.0)


# ---------------------------------------------------------------- whole pages, compounds

const HOLD_MIN_S := 2           # the shortest hold that counts
const HOLD_S_PER_REP := 2.0     # 1 rep-equivalent per 2 s held
const REP_TEMPO_S := 3.0        # estimate per rep when no tempo is written
const TRANSITION_S := 2         # estimate per switch between exercises in a compound

static var _re_countline: RegEx
static var _re_trans: RegEx


static func is_compound_tag(name: String) -> bool:
	var n := name.to_lower()
	return n.begins_with("compound") or n.begins_with("superset")


## What's written after a compound tag (or on its count line): "5x1", "3, 3, 2f", "4x2 rest 3:00",
## "5x1 · 3s transitions" -> {sets: [{v = chains, fail}], rest_s, transition_s (-1 = default)}.
static func compound_count(text: String) -> Dictionary:
	_compile_page()
	var t := text.replace("·", " ").strip_edges()
	var trans := -1
	var tm := _re_trans.search(t)
	if tm != null:
		trans = int(tm.get_string(1))
		t = (t.left(tm.get_start()) + " " + t.substr(tm.get_end())).strip_edges()
	var out := {"sets": [], "rest_s": -1, "transition_s": trans}
	if t.is_empty():
		return out
	var e := parse_line("Compound " + t)
	if e.get("type", "") == "exercise":
		out.sets = (e.sets as Array).filter(func(s): return int(s.v) > 0)
		out.rest_s = int(e.rest_s)
	return out


static func _compile_page() -> void:
	if _re_countline != null:
		return
	_re_trans = RegEx.create_from_string("(?i)(\\d+)\\s*(?:s|sec|secs|seconds)?\\s*transitions?\\b")
	_re_countline = RegEx.create_from_string("(?i)^(\\d+\\s*x\\s*\\d+[f!]?|\\d+[f!]?(\\s*,\\s*\\d+[f!]?)*)(\\s+rest\\s+[\\d:]+\\s*(s|sec)?)?(\\s*·?\\s*\\d+\\s*(s|sec)?\\s*transitions?)?$")


## Every line of a page, read together, so compounds can count: parse_line() per line, plus
##   every line:   planned (copied in, not done), set_count (sets it adds to the page)
##   compound tag: compound, members (line numbers), counted, chain_sets, chains, transition_s,
##                 chain_s / set_s / total_s / longest_s (estimates), rep_eq
##   members of a counted compound: sets = one bout per chain, total = per chain x chains,
##                 per_chain, chains, hard_sets (= the compound's sets), shown ("1 × 5 chains")
##   the count line after a chain: type "count"
## planned: stripped line texts that are planned; is_name: Callable(name) -> true for your own
## exercise names (a name with no numbers yet still counts as an exercise).
static func parse_page(lines: Array, planned := {}, is_name := Callable()) -> Array:
	_compile_page()
	var out: Array = []
	var groups: Array = []
	var cur := {}
	for i in lines.size():
		var raw := str(lines[i])
		var e := parse_line(raw)
		if e.type == "note" and e.has("name") and is_name.is_valid() and is_name.call(str(e.name)):
			e = {"type": "exercise", "name": str(e.name), "key": str(e.key), "sets": [], "total": 0, "unit": "reps",
				"load_kg": 0.0, "load_text": "", "per_side": false, "numbers": "", "known": false, "hold_s": 0}
		e["planned"] = planned.has(raw.strip_edges())
		e["set_count"] = (e.sets as Array).size() if e.type == "exercise" else 0
		var s := raw.strip_edges()
		if not cur.is_empty() and not (cur.lines as Array).is_empty() and (cur.count.sets as Array).is_empty() \
				and _re_countline.search(s) != null:
			var c := compound_count(s)
			if c.transition_s < 0:
				c.transition_s = cur.count.transition_s
			cur.count = c
			out.append({"type": "count", "planned": false, "set_count": 0, "tag": cur.tag})
			out[cur.tag]["count_line"] = i
			groups.append(cur)
			cur = {}
			continue
		if e.type in ["tag", "blank"]:
			if not cur.is_empty() and not (cur.lines as Array).is_empty():
				groups.append(cur)
			cur = {}
		if e.type == "tag" and is_compound_tag(str(e.name)):
			cur = {"tag": i, "lines": [], "count": compound_count(raw.substr(raw.find("]") + 1) if raw.contains("]") else "")}
		elif e.type == "exercise" and not cur.is_empty():
			cur.lines.append(i)
		out.append(e)
	if not cur.is_empty() and not (cur.lines as Array).is_empty():
		groups.append(cur)
	for g in groups:
		_apply_compound(out, g)
	return out


static func _apply_compound(out: Array, g: Dictionary) -> void:
	var tag: Dictionary = out[g.tag]
	var members: Array = g.lines
	var count: Dictionary = g.count
	tag["compound"] = true
	tag["members"] = members
	tag["transition_s"] = int(count.transition_s) if int(count.transition_s) >= 0 else TRANSITION_S
	var sets: Array = count.sets
	tag["counted"] = not sets.is_empty()
	if sets.is_empty():
		return
	var chains := 0
	for s in sets:
		chains += int(s.v)
	tag["chain_sets"] = sets
	tag["chains"] = chains
	tag["set_count"] = sets.size()
	if int(count.rest_s) > 0:
		tag["rest_s"] = int(count.rest_s)
		var last: Dictionary = out[members[members.size() - 1]]
		if int(last.get("rest_s", -1)) <= 0:
			last["rest_s"] = int(count.rest_s)
	var chain_s := float(tag.transition_s) * maxi(0, members.size() - 1)
	var eq := 0.0
	var reps := 0
	var held := 0
	for l in members:
		var e: Dictionary = out[l]
		if (e.sets as Array).is_empty():
			continue
		var one: Array = e.sets
		for x in one:
			chain_s += bout_seconds(e, int(x.v))
		var per_chain := int(e.total)
		var bouts: Array = []
		for s in sets:
			for c in int(s.v):
				for k in one.size():
					var b: Dictionary = one[k].duplicate()
					b["fail"] = bool(b.get("fail", false)) or (bool(s.fail) and c == int(s.v) - 1 and k == one.size() - 1)
					b["set_start"] = c == 0 and k == 0
					bouts.append(b)
		e["per_chain"] = per_chain
		e["chains"] = chains
		e["sets"] = bouts
		e["total"] = per_chain * chains
		e["hard_sets"] = sets.size()
		e["set_count"] = 0   # (the tag counts the compound's sets once)
		e["in_compound"] = true
		e["shown"] = "%s × %d chain%s" % [str(e.numbers), chains, "" if chains == 1 else "s"]
		if not bool(e.get("planned", false)):
			eq += rep_eq(e)
			held += held_seconds(e)
			if e.unit != "s":
				reps += int(e.total) * (2 if bool(e.per_side) else 1)
	var set_s: Array = []
	var total_s := 0.0
	for s in sets:
		var t := int(s.v) * chain_s + maxi(0, int(s.v) - 1) * float(tag.transition_s)
		set_s.append(t)
		total_s += t
	tag["chain_s"] = chain_s
	tag["set_s"] = set_s
	tag["total_s"] = total_s
	tag["longest_s"] = set_s.max()
	tag["rep_eq"] = eq
	tag["reps"] = reps
	tag["held"] = held


## Page totals from parse_page(): {exercises, sets, reps, seconds (held), rep_eq, compounds,
## chains, load_s, longest_s (estimates; only when the page has a counted compound)}.
static func page_totals(info: Array) -> Dictionary:
	var t := {"exercises": 0, "sets": 0, "reps": 0, "seconds": 0, "rep_eq": 0.0, "compounds": 0, "chains": 0,
		"load_s": 0.0, "longest_s": 0.0}
	var keys := {}
	for e in info:
		if bool(e.get("planned", false)):
			continue
		if e.get("type", "") == "tag" and bool(e.get("counted", false)):
			t.compounds += 1
			t.chains += int(e.chains)
			t.sets += int(e.set_count)
			t.load_s += float(e.total_s)
			t.longest_s = maxf(t.longest_s, float(e.longest_s))
			continue
		if e.get("type", "") != "exercise" or (e.sets as Array).is_empty():
			continue
		keys[e.key] = true
		t.sets += int(e.set_count)
		t.seconds += held_seconds(e)
		t.rep_eq += rep_eq(e)
		if e.unit != "s":
			t.reps += int(e.total) * (2 if e.per_side else 1)
		if not bool(e.get("in_compound", false)):
			for s in e.sets:
				var b := bout_seconds(e, int(s.v))
				t.load_s += b
				t.longest_s = maxf(t.longest_s, b)
	t.exercises = keys.size()
	if t.compounds == 0:
		t.load_s = 0.0
		t.longest_s = 0.0
	return t


## Margin text for a line's total: "36", "50 s", "24/side", "36 · +10kg", "5 · +28kg · 16s hold".
static func total_text(e: Dictionary) -> String:
	var t := format_time(int(e.total)) if e.unit == "s" else str(e.total)
	if bool(e.per_side):
		t += "/side"
	if not str(e.load_text).is_empty():
		t += " · " + ("top " if _per_set(e) else "") + str(e.load_text).trim_prefix("@ ")
	if float(e.get("rpe", 0.0)) > 0.0:
		t += " · RPE " + ("%.1f" % e.rpe).trim_suffix(".0")
	if int(e.get("hold_s", 0)) > 0:
		t += " · %ds hold" % int(e.hold_s)
	return t


static func _per_set(e: Dictionary) -> bool:
	var loads := {}
	for s in e.get("sets", []):
		if s.has("load_kg"):
			loads[snappedf(float(s.load_kg), 0.01)] = true
	return loads.size() > 1


## This line vs the previous session of the same exercise (prev = {} if there is none):
## {mark: "new" | "up" | "same" | "down" | "best", text}
static func compare(e: Dictionary, prev: Dictionary, best_before: Array, units := "kg") -> Dictionary:
	if prev.is_empty():
		return {"mark": "new", "text": "new"}
	var mine := best_set(e)
	if not best_before.is_empty() and better(mine, best_before):
		return {"mark": "best", "text": "★ BEST"}
	var dl := float(e.load_kg) - float(prev.load_kg)
	if absf(dl) > 0.01:
		var v := absf(dl) / (LB_TO_KG if units == "lb" else 1.0)
		var amount := ("%.1f" % v).trim_suffix(".0") + units
		return {"mark": "up" if dl > 0 else "down", "text": ("▲ +" if dl > 0 else "▼ -") + amount}
	var d := int(e.total) - int(prev.total)
	if d == 0:
		var dh := int(e.get("hold_s", 0)) - int(prev.get("hold_s", 0))
		if dh != 0:
			return {"mark": "up" if dh > 0 else "down", "text": ("▲ +%ds hold" if dh > 0 else "▼ %ds hold") % dh}
		return {"mark": "same", "text": "="}
	var unit := "s" if e.unit == "s" else ""
	return {"mark": "up" if d > 0 else "down", "text": ("▲ +%d%s" if d > 0 else "▼ %d%s") % [d, unit]}


# ---------------------------------------------------------------- strength relative to bodyweight

## "112.5kg" / "248lb" (rounded to 0.5, in the UNITS setting).
static func fmt_kg(kg: float, units := "kg") -> String:
	var v := kg / (LB_TO_KG if units == "lb" else 1.0)
	return ("%.1f" % (roundf(v * 2.0) / 2.0)).trim_suffix(".0") + units


## A set's strength relative to bodyweight. best = [load_kg, reps/seconds, hold]; mode "exact" or
## "effective". Returns {} when there's nothing meaningful to say, else {value, text, what}:
##   barbell/dumbbell/machine: load / BW (effective: + the body mass moved, e.g. squats 0.88 BW)
##   bodyweight moves:          (BW + added) / BW (effective: share of BW moved + added; "≈")
##   holds (levers, planche):   added load as % of BW - leverage, not mass, makes them hard
static func ratio(e: Dictionary, best: Array, bw_kg: float, mode := "exact") -> Dictionary:
	var kind := str(e.get("kind", "bodyweight"))
	if bw_kg <= 0.0 or best.is_empty() or kind == "skill":
		return {}
	var load := float(best[0]) * (2.0 if bool(e.get("pair", false)) else 1.0)
	var f := float(e.get("bw", 0.0)) if mode == "effective" else 0.0
	if kind == "hold" or str(e.get("unit", "reps")) == "s":
		if absf(load) < 0.01:
			return {}
		var pct := load / bw_kg * 100.0
		return {"value": pct, "text": "%+d%% BW" % roundi(pct), "what": "added"}
	var v := 0.0
	if kind in EXTERNAL:
		if load <= 0.0:
			return {}
		v = (load + f * bw_kg) / bw_kg
	else:
		if absf(load) < 0.01 and f <= 0.0:
			return {}
		v = ((f if f > 0.0 else 1.0) * bw_kg + load) / bw_kg
	return {"value": v, "text": ("≈" if f > 0.0 else "") + ("%.2f×BW" % v), "what": "x_bw"}


## Estimated one-rep max (Epley: w × (1 + reps/30)) from a set of 1-10 reps; {} otherwise.
## Bodyweight moves are estimated on body + added load, then shown as the added load ("+38kg").
static func e1rm(e: Dictionary, best: Array, bw_kg: float) -> Dictionary:
	if best.is_empty() or str(e.get("unit", "reps")) == "s" or int(best[1]) < 1 or int(best[1]) > 10:
		return {}
	var r := int(best[1])
	var k := func(w: float) -> float: return w if r == 1 else w * (1.0 + r / 30.0)
	var kind := str(e.get("kind", "bodyweight"))
	if kind in EXTERNAL:
		if float(best[0]) <= 0.0:
			return {}
		return {"kg": k.call(float(best[0])), "added": false}
	if kind == "bodyweight" and bw_kg > 0.0 and absf(float(best[0])) > 0.01:
		return {"kg": k.call(bw_kg + float(best[0])) - bw_kg, "added": true}
	return {}


static func e1rm_text(x: Dictionary, units := "kg") -> String:
	if x.is_empty():
		return ""
	return "e1RM " + ("+" if bool(x.added) and float(x.kg) >= 0.0 else "") + fmt_kg(float(x.kg), units)


## DOTS points (Konertz; the coefficients USAPL and OpenPowerlifting publish). sex "m" / "f".
static func dots(total_kg: float, bw_kg: float, sex: String) -> float:
	if total_kg <= 0.0 or bw_kg <= 0.0 or not sex in ["m", "f"]:
		return 0.0
	var c: Array = [-0.0000010930, 0.0007391293, -0.1918759221, 24.0900756, -307.75076] if sex == "m" \
		else [-0.0000010706, 0.0005158568, -0.1126655495, 13.6175032, -57.96288]
	var w := clampf(bw_kg, 40.0, 210.0 if sex == "m" else 150.0)
	var d: float = c[0] * pow(w, 4) + c[1] * pow(w, 3) + c[2] * w * w + c[3] * w + c[4]
	return total_kg * 500.0 / d
