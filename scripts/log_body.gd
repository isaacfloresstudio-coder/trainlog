class_name LogBody
extends RefCounted

## PROGRESS: what your logged training did to your muscles and tendons, from the shared
## pocketlog_core model (the same numbers Fit and PocketLog compute).
##   * Hard sets per muscle: every logged set except [Warm-up] blocks. A muscle the movement
##     loads with weight >= 0.75 counts the set as 1, 0.5-0.74 as 1/2 (fractional counting, as
##     in volume research). From your log; only the exercise -> muscle mapping is inferred.
##   * Load index (muscles and tendons): core's PocketTrainingLoadService - time under tension
##     (reps x (tempo + pause), or hold time) x effort (RPE, default 7) x sqrt(relative load),
##     spread over the movement's weights. A model-based planning estimate, not tissue strain.
##   * Tendon caution: the last 7 days vs the weekly average of the 4 weeks before, when it's
##     1.5x or more ("worth easing in") - a heuristic, not a risk prediction.
## Exercises without a profile (your own names) are listed as NOT COUNTED; ASSIGN gives one a
## profile (kept in .logbook/state.json "profiles").

const RINGS := preload("res://addons/pocketlog_core/scripts/rings_anatomy_profiles.gd")
const BARBELL := preload("res://addons/pocketlog_core/scripts/barbell_anatomy_profiles.gd")
const GENERAL := preload("res://addons/pocketlog_core/scripts/general_anatomy_profiles.gd")
const FULL_SET := 0.75
const HALF_SET := 0.5
const CAUTION := 1.5
const DISCLAIMER := "Planning estimates from your log - not measurements of muscle growth, tissue strain or injury risk."


## A core profile by id ({} if unknown), from whichever set has it.
static func profile(id: String) -> Dictionary:
	if RINGS.PROFILES.has(id):
		var r: Dictionary = RINGS.PROFILES[id].duplicate(true)
		r["bodyweight_fraction"] = float(RINGS.BODYWEIGHT_FRACTION.get(id, 1.0))
		return r
	if BARBELL.PROFILES.has(id):
		var b: Dictionary = BARBELL.PROFILES[id].duplicate(true)
		b["bodyweight_fraction"] = float(BARBELL.BODYWEIGHT_FRACTION.get(id, 0.0))
		return b
	return GENERAL.by_id(id)


## Every profile id with a readable label, for ASSIGN: [[id, label]] sorted by label.
static func all_profiles() -> Array:
	var out: Array = []
	for src in [RINGS.PROFILES, BARBELL.PROFILES, GENERAL.PROFILES]:
		for id in src:
			out.append([id, label(id)])
	out.sort_custom(func(a, b): return a[1] < b[1])
	return out


static func label(id: String) -> String:
	return id.replace("_", " ").capitalize()


## The profile id an exercise line uses: yours (ASSIGN) first, then the built-in list's - also
## for names written a bit differently (plurals, a variation in brackets: "False Grip Pull-ups",
## "RTO Support (Wide)" count as False Grip Pull-up / RTO Support).
static func profile_id(e: Dictionary, overrides: Dictionary) -> String:
	var mine := str(overrides.get(str(e.get("key", "")), ""))
	if not mine.is_empty():
		return mine
	var p := str(e.get("profile", ""))
	if p.is_empty():
		p = str(match_entry(str(e.get("name", ""))).get("profile", ""))
	return p


## A profile with an exercise's own changes merged over it: the core's variation adjustment
## (e.g. "Foundational Support/Wide RTO Support") and the catalog entry's "adjust" (0 removes).
static func adjusted(prof: Dictionary, entry: Dictionary) -> Dictionary:
	var v := str(entry.get("variation", ""))
	if not v.is_empty() and RINGS.VARIATION_ADJUSTMENTS.has(v):
		prof = RINGS.apply_adjustment(prof, RINGS.VARIATION_ADJUSTMENTS[v])
	if not (entry.get("adjust", {}) as Dictionary).is_empty():
		prof = RINGS.apply_adjustment(prof, entry.adjust)
	return prof


static var _matched := {}

## The built-in exercise a written name is (closest to): exact, then without brackets/plurals,
## then the longest built-in name whose words are all in it ({} if none).
static func match_entry(name: String) -> Dictionary:
	if _matched.has(name):
		return _matched[name]
	var hit := LogParse.lookup(name)
	if hit.is_empty():
		var base := _words(name)
		hit = LogParse.lookup(" ".join(base))
		if hit.is_empty():
			var best := 0
			for c in LogParse.catalog():
				if str(c.get("profile", "")).is_empty():
					continue
				var cw := _words(str(c.name))
				if cw.size() > best and cw.all(func(w): return base.has(w)):
					best = cw.size()
					hit = c
	_matched[name] = hit
	return hit


## Words of a name without bracketed parts, singular ("raises" -> "raise", not "press" -> "pres").
static func _words(name: String) -> Array:
	var n := name
	while n.contains("(") and n.contains(")"):
		n = n.left(n.find("(")) + " " + n.substr(n.find(")") + 1)
	var out: Array = []
	for w in LogParse.normalize(n).split(" ", false):
		out.append(w.trim_suffix("s") if w.length() >= 3 and w.ends_with("s") and not w.ends_with("ss") else w)
	return out


## Analysis of the training dated from..to (inclusive, yyyy-mm-dd).
## {workouts, sets, seconds, muscle_sets{}, muscle_load{}, tendon_load{}, uncounted{name: sets}, skills{name: sets}}
static func analyze(index: LogIndex, from: String, to: String) -> Dictionary:
	index._scan()
	var overrides: Dictionary = index.store.state.get("profiles", {})
	var out := {"workouts": 0, "sets": 0, "seconds": 0.0, "muscle_sets": {}, "muscle_load": {}, "tendon_load": {},
		"uncounted": {}, "skills": {}}
	for p in index._pages.values():
		var date := str(p.date)
		if date < from or date > to or (p.raw as Array).is_empty():
			continue
		out.workouts += 1
		var bw := index.bodyweight_on(date)
		for e0 in p.raw:
			var e: Dictionary = e0.duplicate()
			index.resolve_pct(e, date)
			var pid := profile_id(e, overrides)
			var prof := profile(pid) if not pid.is_empty() else {}
			# the exact variation you wrote (Wide RTO, Bulgarian dips, false grip...) unless you ASSIGNed one
			if not prof.is_empty() and not overrides.has(str(e.get("key", ""))):
				prof = adjusted(prof, match_entry(str(e.name)))
			var n_sets: int = int(e.get("hard_sets", (e.sets as Array).size()))   # (a compound: its sets, not its chains)
			out.sets += n_sets
			if prof.is_empty():
				var bucket := "skills" if str(e.get("kind", "")) == "skill" else "uncounted"
				out[bucket][str(e.name)] = int(out[bucket].get(str(e.name), 0)) + n_sets
				continue
			var warm := str(e.get("block", "")).to_lower().begins_with("warm")
			# share of bodyweight lifted: the exercise's own (e.g. feet-elevated ring rows 0.75), else the profile's
			var entry := match_entry(str(e.name))
			var share := float(entry.get("load_bw", -1.0))
			if share < 0.0:
				share = float(prof.get("bodyweight_fraction", 1.0))
			# a shorter lever loads the same tissues less (tuck planche 0.31 of a full one's shoulder
			# moment). Muscles: it lowers the effective load in the core's index (which grows with its
			# square root, as for added weight). Tendons (Isaac's call): linear, because tendon force
			# follows the joint moment - tendon points are the full rung's times the factor.
			# Hard-set counts don't change (a hard set is a hard set for you).
			var lever := float(entry.get("load_factor", 1.0))
			var full_share := share
			share *= lever
			var ex := {"muscle_load": prof.get("muscle_load", {}), "tendon_load": prof.get("tendon_load", {}),
				"bodyweight_fraction": 0.0 if str(e.get("kind", "")) in LogParse.EXTERNAL else share}
			for s in e.sets:
				# hard sets per muscle (once per set: a compound set's chains are one set)
				if not warm and bool(s.get("set_start", true)):
					for m in ex.muscle_load:
						var w := float(ex.muscle_load[m])
						var c := 1.0 if w >= FULL_SET else (0.5 if w >= HALF_SET else 0.0)
						if c > 0.0:
							out.muscle_sets[m] = float(out.muscle_sets.get(m, 0.0)) + c
				# load index (core model)
				var load := float(s.get("load_kg", e.load_kg)) * (2.0 if bool(e.get("pair", false)) else 1.0)
				var rec := {"external_load_kg": maxf(load, 0.0), "rpe": float(e.rpe) if float(e.get("rpe", 0.0)) > 0.0 else 7.0,
					"pause_seconds": float(e.get("hold_s", 0))}
				if str(e.unit) == "s":
					rec["hold_seconds"] = float(s.v)
				else:
					rec["reps"] = float(s.v)
				var r := PocketTrainingLoadService.analyze_set(ex, rec, {"body_weight_kg": bw})
				var tendon_pts: Dictionary = r.tendon_exposure_points
				if lever < 1.0:
					var ex_full := ex.duplicate()
					ex_full.bodyweight_fraction = 0.0 if str(e.get("kind", "")) in LogParse.EXTERNAL else full_share
					var rf := PocketTrainingLoadService.analyze_set(ex_full, rec, {"body_weight_kg": bw})
					tendon_pts = {}
					for t in rf.tendon_exposure_points:
						tendon_pts[t] = float(rf.tendon_exposure_points[t]) * lever
				var sides := 2.0 if bool(e.get("per_side", false)) else 1.0
				out.seconds += float(r.time_under_tension_seconds) * sides
				for m in r.muscle_load_points:
					out.muscle_load[m] = float(out.muscle_load.get(m, 0.0)) + float(r.muscle_load_points[m]) * sides
				for t in tendon_pts:
					out.tendon_load[t] = float(out.tendon_load.get(t, 0.0)) + float(tendon_pts[t]) * sides
	return out


## The live view's numbers: the last `days` days ending today vs the `days` before, plus each
## tendon's last 7 days vs the weekly average of the 4 weeks before.
static func report(index: LogIndex, today: String, days := 7) -> Dictionary:
	var now := analyze(index, LogIndex.add_days(today, -(days - 1)), today)
	var before := analyze(index, LogIndex.add_days(today, -(2 * days - 1)), LogIndex.add_days(today, -days))
	return {"now": now, "before": before, "tendons": tendon_trend(index, today), "days": days}


## {tendon: {week, avg4, ratio (-1 = nothing before), caution}}
static func tendon_trend(index: LogIndex, today: String) -> Dictionary:
	var week := analyze(index, LogIndex.add_days(today, -6), today)
	var prior := analyze(index, LogIndex.add_days(today, -34), LogIndex.add_days(today, -7))
	var weeks_with_training := 0
	for w in 4:
		if analyze(index, LogIndex.add_days(today, -13 - 7 * w), LogIndex.add_days(today, -7 - 7 * w)).workouts > 0:
			weeks_with_training += 1
	var out := {}
	var keys: Dictionary = week.tendon_load.duplicate()
	keys.merge(prior.tendon_load)
	var baseline := weeks_with_training >= 2   # fewer earlier weeks: no comparison yet
	for t in keys:
		var now := float(week.tendon_load.get(t, 0.0))
		var avg := float(prior.tendon_load.get(t, 0.0)) / 4.0
		var ratio := now / avg if avg > 0.0 and baseline else -1.0
		out[t] = {"week": now, "avg4": avg, "ratio": ratio, "baseline": baseline,
			"caution": baseline and ((ratio >= CAUTION) or (avg <= 0.0 and now > 0.0))}
	return out


## "+35%", "> +300%", "new", "building baseline"
static func change_text(t: Dictionary) -> String:
	if not bool(t.get("baseline", false)):
		return "building baseline"
	if float(t.ratio) < 0.0:
		return "new" if float(t.week) > 0.0 else "-"
	var pct := roundi((float(t.ratio) - 1.0) * 100.0)
	return "> +300%" if pct > 300 else "%+d%%" % pct


## Rows sorted by value: [[id, now, before]]
static func rows(now: Dictionary, before: Dictionary) -> Array:
	var keys: Dictionary = now.duplicate()
	keys.merge(before)
	var out: Array = []
	for k in keys:
		out.append([k, float(now.get(k, 0.0)), float(before.get(k, 0.0))])
	out.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[2] > b[2]))
	return out


static func fmt_sets(v: float) -> String:
	return ("%.1f" % v).trim_suffix(".0")


# ---------------------------------------------------------------- weekly pages

## One page per finished week (Mon-Sun) with training, written once into the Progress book and
## then left alone - your notes under [Your notes] are never overwritten. Returns pages written.
static func write_week_pages(index: LogIndex, today: String) -> int:
	var store := index.store
	var book := store.find_book(LogStore.PROGRESS_ID)
	if book.is_empty():
		return 0
	index._scan()
	var mondays := {}
	for p in index._pages.values():
		if not (p.raw as Array).is_empty():
			mondays[LogIndex.week_start(str(p.date))] = true
	var this_monday := LogIndex.week_start(today)
	var written := 0
	var keys := mondays.keys()
	keys.sort()
	for monday in keys:
		if monday >= this_monday:
			continue
		var file := "Week of %s.md" % monday
		if book.pages.any(func(e): return str(e.file) == file):
			continue
		var p := store.create_page(book, "Week of %s" % monday, 0)
		p.body = week_text(index, monday)
		store.save_page(book, p)
		written += 1
	# newest week first
	book.pages.sort_custom(func(a, b): return str(a.file) > str(b.file))
	store.save_book(book)
	return written


static func week_text(index: LogIndex, monday: String) -> String:
	var sunday := LogIndex.add_days(monday, 6)
	var w := analyze(index, monday, sunday)
	var prev := analyze(index, LogIndex.add_days(monday, -7), LogIndex.add_days(monday, -1))
	var trend := tendon_trend(index, sunday)
	var bw := index.bodyweight_on(sunday)
	var units := LogParse.default_unit
	var lines: PackedStringArray = []
	lines.append("%s - %s" % [LogJournal.long_date(monday), LogJournal.long_date(sunday)])
	lines.append("%d workout%s  ·  %d sets  ·  %s under load%s" % [w.workouts, "" if w.workouts == 1 else "s", w.sets,
		LogParse.format_time(roundi(w.seconds)), ("  ·  bodyweight " + LogParse.fmt_kg(bw, units)) if bw > 0.0 else ""])
	lines.append("")
	lines.append("[Muscles - hard sets this week, load index, vs the week before]")
	for r in rows(w.muscle_sets, prev.muscle_sets):
		if r[1] <= 0.0 and r[2] <= 0.0:
			continue
		var d: float = r[1] - r[2]
		lines.append("%s  %s set%s  ·  load %d  %s" % [label(r[0]), fmt_sets(r[1]), "" if is_equal_approx(r[1], 1.0) else "s", roundi(float(w.muscle_load.get(r[0], 0.0))),
			"=" if absf(d) < 0.01 else ("▲ +%s" % fmt_sets(d) if d > 0 else "▼ %s" % fmt_sets(d))])
	lines.append("")
	lines.append("[Tendons - load index, vs the weekly average of the 4 weeks before]")
	for r in rows(w.tendon_load, {}):
		var t: Dictionary = trend.get(r[0], {})
		var vs := change_text(t)
		lines.append("%s  %d  ·  %s%s" % [label(r[0]), roundi(r[1]), vs, "  - worth easing in" if bool(t.get("caution", false)) else ""])
	if not (w.uncounted as Dictionary).is_empty():
		lines.append("")
		lines.append("[Not counted - no profile yet (ASSIGN one in PROGRESS)]")
		for n in w.uncounted:
			lines.append("%s  %d set%s" % [n, w.uncounted[n], "" if int(w.uncounted[n]) == 1 else "s"])
	lines.append("")
	lines.append("- " + DISCLAIMER + " Hard sets: every set outside [Warm-up]; a muscle the movement loads strongly counts 1, moderately 1/2. Load index: time under tension × effort × load (pocketlog_core %s)." % PocketTrainingLoadService.MODEL_VERSION)
	lines.append("")
	lines.append("[Your notes]")
	lines.append("")
	return "\n".join(lines)
