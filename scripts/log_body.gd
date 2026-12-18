class_name LogBody
extends RefCounted

## PROGRESS: what your logged training did to your muscles and tendons, from the shared
## pocketlog_core model (the same numbers Fit and PocketLog compute).
##   * Working sets per muscle: every logged set except [Warm-up] blocks. A muscle the movement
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


## Comparison labels only. These never pool PRs or infer a training weight.
static func family(pid: String, exercise_name := "") -> String:
	match pid:
		"bench_press", "ring_push_up", "planche_push_up": return "Horizontal press"
		"handstand_push_up", "overhead_press": return "Vertical press"
		"single_leg_squat", "back_squat", "front_squat", "split_squat", "sissy_squat", "leg_press", "wall_sit": return "Knee dominant"
		"ring_row", "barbell_row", "front_lever_row": return "Horizontal pull"
		"chin_up", "vertical_pull": return "Vertical pull"
		"hip_hinge", "conventional_deadlift", "sumo_deadlift": return "Hip hinge"
		"support": return "Ring support"
		"hang", "inverted_hang": return "Hang"
		"german_hang", "german_pullout", "skin_the_cat": return "Shoulder extension"
		"ring_dip": return "Dip"
		"muscle_up": return "Muscle-up transition"
		"front_pull": return "Front lever"
		"back_lever", "back_lever_bent_arm": return "Back lever"
		"planche": return "Planche"
		"cross": return "Iron cross"
		"compression", "hanging_leg_raise": return "Hip compression"
		"handstand": return "Handstand"
		"scapular_hang": return "Scapular control"
		"maltese": return "Maltese"
		"victorian": return "Victorian"
		"nordic_curl", "leg_curl": return "Knee flexion"
		"hip_thrust": return "Hip extension"
		"leg_extension": return "Knee extension"
		"calf_raise": return "Plantar flexion"
		"tibialis_raise": return "Dorsiflexion"
		"plyometric": return "Jump"
		"copenhagen", "hip_adduction": return "Hip adduction"
		"anti_extension", "rollout": return "Trunk anti-extension"
		"arch_hold", "back_extension": return "Trunk extension"
		"jerk": return "Power press"
		"curl", "reverse_curl": return "Elbow flexion"
		"shrug": return "Scapular elevation"
		"lateral_raise": return "Shoulder abduction"
		"rear_delt_fly", "face_pull": return "Rear shoulder"
		"chest_fly": return "Chest fly"
		"triceps_extension", "skull_crusher": return "Elbow extension"
		"hip_abduction": return "Hip abduction"
		"spinal_flexion": return "Trunk flexion"
		"landmine_press": return "Angled press"
		"inverted_cross": return "Inverted cross"
	# Catalog skills without tissue profiles get a descriptive label only.
	if pid.is_empty():
		match str(LogParse.lookup(exercise_name).get("name", "")):
			"Shoulder Extension Mobility": return "Shoulder mobility"
			"Correct Ring Rotation": return "Ring control"
			"Basic Straight-Leg Swings", "Swings Above Horizontal", "Forward Roll to Swing": return "Ring swing"
			"Back Tuck Dismount", "Back Pike / Layout Dismount", "Advanced Dismount Progression": return "Dismount"
			"Backward Roll to Support", "Forward Roll to Support", "Front Uprise to Support", "Back Uprise", "Kip to Support": return "Support transition"
			"Dislocate", "Inlocate": return "Shoulder rotation"
	return ""


## Reference geometry from tools/lever_model.py, both shoulders combined.
## Only fixed, unweighted static positions with unambiguous geometry.
const SHOULDER_NM_PER_KG := {
	"Planche (Tuck)": 1.26,
	"Planche (Advanced Tuck)": 2.73,
	"Planche (Half-Lay)": 3.77,
	"Planche (Full)": 4.05,
	"Iron Cross (Arms 45°)": 3.91,
	"Iron Cross (Arms 60°)": 4.79,
	"Iron Cross (Arms 75°)": 5.35,
	"Iron Cross (Full / 90°)": 5.54,
}


static func reference_moment(session: Dictionary) -> float:
	var best: Array = session.get("best", [])
	var bw := float(session.get("bw_kg", 0.0))
	if bw <= 0 or best.size() < 2 or float(best[0]) != 0 or int(best[1]) <= 0 or str(session.get("unit", "")) != "s":
		return 0.0
	var name := str(session.get("name", ""))
	return bw * float(SHOULDER_NM_PER_KG.get(name, 0.0))


## Shared with the website export. Lever factors apply after this step.
static func load_share(entry: Dictionary, prof: Dictionary) -> float:
	if str(entry.get("kind", "")) in LogParse.EXTERNAL:
		return 0.0
	var share := float(entry.get("load_bw", -1.0))
	return share if share >= 0.0 else float(prof.get("bodyweight_fraction", 1.0))


static func estimate_note(a: Dictionary) -> String:
	var notes: PackedStringArray = []
	if a.unscored > 0:
		notes.append("%d bouts excluded from load points (+ partial, -- unavailable)" % a.unscored)
	if a.default_effort > 0:
		notes.append("%d bouts estimated at RPE 7" % a.default_effort)
	if a.default_weight > 0:
		notes.append("%d bouts estimated at 70 kg" % a.default_weight)
	return "; ".join(notes)


## Tempo is eccentric / pause / concentric / optional pause.
## A separate hold is additional. Preserve unspecified motion as an estimate.
static func phases(e: Dictionary, value: int) -> Dictionary:
	var n := value * (2 if bool(e.get("per_side", false)) else 1)
	var times := {"eccentric": 0, "concentric": 0, "estimated": 0, "paused": 0, "static": 0}
	if str(e.unit) == "s":
		times["static"] = n if value >= LogParse.HOLD_MIN_S else 0   # under 2 s isn't a hold
		return times
	times.paused = n * pause_s(e)
	var t := str(e.get("tempo", "")).split("-")
	if t.size() >= 3 and int(t[0]) + int(t[1]) + int(t[2]) + (int(t[3]) if t.size() == 4 else 0) > 0:
		times.eccentric = n * int(t[0])
		times.concentric = n * int(t[2])
		times.paused += n * (int(t[1]) + (int(t[3]) if t.size() == 4 else 0))
	else:
		times.estimated = n * LogParse.REP_TEMPO_S
	return times


## A written pause on every rep, if it's a real hold (2 s or more, as on the page).
static func pause_s(e: Dictionary) -> int:
	var p := int(e.get("hold_s", 0))
	return p if p >= LogParse.HOLD_MIN_S else 0


static func phase_text(a: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key in a.phases:
		if a.phases[key] > 0:
			var label_text := "Est. motion" if key == "estimated" else str(key).capitalize()
			parts.append("%s %s" % [label_text, LogParse.format_time(int(a.phases[key]))])
	return " / ".join(parts)


## Count time in exercises involving each tissue, including unscored assistance.
## Overlapping rows are not additive. No assumption about strain or adaptation.
static func add_exposure(table: Dictionary, weights: Dictionary, times: Dictionary, day: String, omitted: bool, warm: bool, rated: bool) -> void:
	for key in weights:
		if float(weights[key]) <= 0:
			continue
		if not table.has(key):
			table[key] = {"days": {}, "moving": 0, "estimated": 0, "paused": 0, "static": 0,
				"omitted": 0, "omitted_work": 0, "working": 0, "rated": 0}
		var row: Dictionary = table[key]
		row.days[day] = true
		row.moving += times.eccentric + times.concentric
		for phase in ["estimated", "paused", "static"]:
			row[phase] += times[phase]
		if omitted:
			row.omitted += 1
		if not warm:
			row.working += 1
			if omitted:
				row.omitted_work += 1   # (the tendon comparison only cares about working bouts)
			if rated:
				row.rated += 1


static func score_text(points: float, missing: int) -> String:
	if missing == 0:
		return str(roundi(points))
	return "%d+" % roundi(points) if points > 0.0 else "--"


static func exposure_text(row: Dictionary) -> String:
	var parts: PackedStringArray = []
	for phase in ["moving", "estimated", "paused", "static"]:
		if row[phase] > 0:
			var caption := "est. motion" if phase == "estimated" else str(phase)
			parts.append("%s %s" % [LogParse.format_time(int(row[phase])), caption])
	parts.append("%d training day%s" % [row.days.size(), "" if row.days.size() == 1 else "s"])
	if row.working > 0:
		parts.append("effort logged for %d/%d work bouts" % [row.rated, row.working])
	if row.omitted > 0:
		parts.append("%d excluded from load" % row.omitted)
	return " / ".join(parts)


## Analysis of the training dated from..to (inclusive, yyyy-mm-dd).
## {workouts, sets, seconds, muscle_sets{}, muscle_load{}, tendon_load{}, uncounted{name: sets}, skills{name: sets}}
static func analyze(index: LogIndex, from: String, to: String) -> Dictionary:
	index._scan()
	var overrides: Dictionary = index.store.state.get("profiles", {})
	var out := {"workouts": 0, "sets": 0, "seconds": 0.0, "muscle_sets": {}, "muscle_load": {}, "tendon_load": {},
		"muscle_time": {}, "tendon_time": {}, "phases": {}, "unscored": 0, "default_effort": 0, "default_weight": 0, "uncounted": {}, "skills": {}}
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
			var share := load_share({"kind": e.get("kind", ""), "load_bw": entry.get("load_bw", -1.0)}, prof)
			# a shorter lever loads the same tissues less (tuck planche 0.31 of a full one's shoulder
			# moment). Muscles: it lowers the effective load in the core's index (which grows with its
			# square root, as for added weight). Tendons: linear, because tendon force
			# follows the joint moment - tendon points are the full rung's times the factor.
			# Hard-set counts don't change (a hard set is a hard set for you).
			var lever := float(entry.get("load_factor", 1.0))
			var full_share := share
			share *= lever
			var ex := {"muscle_load": prof.get("muscle_load", {}), "tendon_load": prof.get("tendon_load", {}),
				"bodyweight_fraction": share}
			for s in e.sets:
				# working sets per muscle (once per set: a compound set's chains are one set)
				if not warm and bool(s.get("set_start", true)):
					for m in ex.muscle_load:
						var w := float(ex.muscle_load[m])
						var c := 1.0 if w >= FULL_SET else (0.5 if w >= HALF_SET else 0.0)
						if c > 0.0:
							out.muscle_sets[m] = float(out.muscle_sets.get(m, 0.0)) + c
				# load index (core model)
				var load := float(s.get("load_kg", e.load_kg)) * (2.0 if bool(e.get("pair", false)) else 1.0)
				var sides := 2.0 if bool(e.get("per_side", false)) else 1.0
				if str(e.unit) == "s" and int(s.v) < LogParse.HOLD_MIN_S:
					continue   # a hold under 2 s isn't a hold: no time, no load (as on the page)
				var times := phases(e, int(s.v))
				for key in times:
					out.phases[key] = out.phases.get(key, 0) + times[key]
					out.seconds += times[key]
				# A band is encoded as -0.001. Never invent a resistance for it.
				var omitted := load < 0.0 and (load > -0.01 or bw <= 0.0 or lever != 1.0 or -load >= share * bw)
				if load >= 0 and "assist" in str(entry.get("name", "")).to_lower():
					omitted = true
				var rated := float(e.rpe) > 0 or (int(e.rir) >= 0 and str(e.unit) != "s")
				add_exposure(out.muscle_time, ex.muscle_load, times, date, omitted, warm, rated)
				add_exposure(out.tendon_time, ex.tendon_load, times, date, omitted, warm, rated)
				if omitted:
					out.unscored += 1
					continue
				if bw <= 0.0:
					out.default_weight += 1
				var effort := float(e.get("rpe", 0.0))
				if effort <= 0.0 and int(e.get("rir", -1)) >= 0 and str(e.unit) != "s":
					effort = maxf(1.0, 10.0 - float(e.rir))
				if effort <= 0.0:
					out.default_effort += 1
				var mass := bw if bw > 0.0 else 70.0
				ex.bodyweight_fraction = share + minf(load, 0.0) / mass
				var rec := {"tempo_seconds_per_rep": LogParse.rep_seconds(e), "external_load_kg": maxf(load, 0.0), "rpe": effort if effort > 0.0 else 7.0,
					"pause_seconds": float(pause_s(e))}
				if str(e.unit) == "s":
					rec["hold_seconds"] = float(s.v)
				else:
					rec["reps"] = float(s.v)
				var r := PocketTrainingLoadService.analyze_set(ex, rec, {"body_weight_kg": mass})
				var tendon_pts: Dictionary = r.tendon_exposure_points
				if lever < 1.0:
					var ex_full := ex.duplicate()
					ex_full.bodyweight_fraction = 0.0 if str(e.get("kind", "")) in LogParse.EXTERNAL else full_share
					var rf := PocketTrainingLoadService.analyze_set(ex_full, rec, {"body_weight_kg": mass})
					tendon_pts = {}
					for t in rf.tendon_exposure_points:
						tendon_pts[t] = float(rf.tendon_exposure_points[t]) * lever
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
	keys.merge(week.tendon_time)
	keys.merge(prior.tendon_time)
	var baseline := weeks_with_training >= 2   # fewer earlier weeks: no comparison yet
	for t in keys:
		var now := float(week.tendon_load.get(t, 0.0))
		var avg := float(prior.tendon_load.get(t, 0.0)) / 4.0
		# Working bouts that couldn't be scored (unknown assistance). In the 4 weeks before, they make
		# the average too low (the ratio too high), so no comparison. In this week they make the total
		# too low: the ratio is then a lower bound - a caution it already reaches still holds.
		var gaps_now := int(week.tendon_time.get(t, {}).get("omitted_work", 0))
		var gaps_before := int(prior.tendon_time.get(t, {}).get("omitted_work", 0))
		var ratio := now / avg if avg > 0.0 and baseline and gaps_before == 0 else -1.0
		var caution := baseline and gaps_before == 0 and ((ratio >= CAUTION) or (avg <= 0.0 and now > 0.0))
		if gaps_now > 0 and not caution:
			ratio = -1.0   # a minimum below the threshold says nothing: withheld
		out[t] = {"week": now, "avg4": avg, "ratio": ratio, "baseline": baseline, "caution": caution,
			"missing_now": int(week.tendon_time.get(t, {}).get("omitted", 0)), "gaps": gaps_now + gaps_before,
			"gaps_now": gaps_now, "gaps_before": gaps_before}
	return out


## "+35%", "> +300%", "new", "building baseline"
static func change_text(t: Dictionary) -> String:
	if int(t.get("gaps_before", 0)) > 0 or (int(t.get("gaps_now", 0)) > 0 and not bool(t.get("caution", false))):
		return "partial data"
	if int(t.get("gaps_now", 0)) > 0 and float(t.get("ratio", -1.0)) > 0.0:
		var low := roundi((float(t.ratio) - 1.0) * 100.0)
		return "at least > +300%" if low > 300 else "at least %+d%%" % low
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
	if w.seconds > 0:
		lines.append(phase_text(w))
	if not estimate_note(w).is_empty():
		lines.append(estimate_note(w))
	lines.append("[Muscles - working sets this week, load index, vs the week before]")
	for r in rows(w.muscle_sets, prev.muscle_sets):
		if r[1] <= 0.0 and r[2] <= 0.0:
			continue
		var d: float = r[1] - r[2]
		lines.append("%s  %s set%s  ·  load %s  %s" % [label(r[0]), fmt_sets(r[1]), "" if is_equal_approx(r[1], 1.0) else "s", score_text(float(w.muscle_load.get(r[0], 0.0)), int(w.muscle_time.get(r[0], {}).get("omitted", 0))),
			"=" if absf(d) < 0.01 else ("▲ +%s" % fmt_sets(d) if d > 0 else "▼ %s" % fmt_sets(d))])
	lines.append("")
	lines.append("[Tendons - load index, vs the weekly average of the 4 weeks before]")
	var scores: Dictionary = w.tendon_load.duplicate()
	for id in w.tendon_time:
		if not scores.has(id):
			scores[id] = 0.0
	for r in rows(scores, {}):
		var t: Dictionary = trend.get(r[0], {})
		var vs := change_text(t)
		lines.append("%s  %s  ·  %s%s" % [label(r[0]), score_text(r[1], int(t.get("missing_now", 0))), vs, "  - worth easing in" if bool(t.get("caution", false)) else ""])
	for group in ["muscle_time", "tendon_time"]:
		if w[group].is_empty():
			continue
		lines.append("")
		lines.append("[%s - exercise time including warm-ups, rows overlap]" % label(group))
		var ids: Array = w[group].keys()
		ids.sort()
		for id in ids:
			lines.append("%s  %s" % [label(id), exposure_text(w[group][id])])
	if not (w.uncounted as Dictionary).is_empty():
		lines.append("")
		lines.append("[Not counted - no profile yet (ASSIGN one in PROGRESS)]")
		for n in w.uncounted:
			lines.append("%s  %d set%s" % [n, w.uncounted[n], "" if int(w.uncounted[n]) == 1 else "s"])
	lines.append("")
	lines.append("- " + DISCLAIMER + " Working sets: every set outside [Warm-up]; a muscle the movement loads strongly counts 1, moderately 1/2. Load index: time under tension × effort × load (pocketlog_core %s)." % PocketTrainingLoadService.MODEL_VERSION)
	lines.append("")
	lines.append("[Your notes]")
	lines.append("")
	return "\n".join(lines)
