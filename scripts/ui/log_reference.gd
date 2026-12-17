class_name LogReference
extends RefCounted

## REFERENCE (the side panel's second tab, Ctrl+E): what TrainLog reads on the caret line.
##   an exercise: the built-in exercise it matched, the muscles and tendons it loads (the same
##                profile the Progress book uses), related exercises, how to write it, your history
##   a [Compound] tag (or its count line): sets and chains, one chain's reps / holds / rep-eq,
##                the estimated time under load, and the compound notation
## Everything shown comes from data TrainLog already has; nothing is generated.

const BAR_W := 120.0


static func refresh(app: LogApp, box: VBoxContainer) -> void:
	var ed := app.editor
	var line := ed.get_caret_line()
	var here := ed.line_info(line)
	var compound := {}
	if str(here.get("type", "")) in ["tag", "count"]:
		compound = ed.current_compound()
	var e := ed.current_exercise() if compound.is_empty() else {}
	var sig := "ref|%d|%s|%s|%d" % [line, ed.get_line(line), str(e.get("key", "")), app.index._scanned_ms]
	if not compound.is_empty():
		sig += "|" + str(compound.get("chains", 0)) + str(compound.get("members", []))
	if box.has_meta("sig") and box.get_meta("sig") == sig:
		return
	box.set_meta("sig", sig)
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	if not compound.is_empty():
		_compound(app, box, compound)
	elif not e.is_empty():
		_exercise(app, box, e)
	else:
		_head(box, "REFERENCE")
		_text(box, "Put the cursor on an exercise or a [Compound] tag.", 14, LogUI.MUTED)


# ---------------------------------------------------------------- an exercise

static func _exercise(app: LogApp, box: VBoxContainer, e: Dictionary) -> void:
	var overrides: Dictionary = app.store.state.get("profiles", {})
	var entry := LogBody.match_entry(str(e.name))
	_head(box, "MATCHED")
	var title := _text(box, str(entry.get("name", e.name)), 17, LogUI.INK)
	title.name = "RefName"
	var measure := "hold (seconds)" if str(e.get("unit", "reps")) == "s" else "reps"
	if entry.is_empty():
		_text(box, "You wrote “%s”: not in TrainLog's list, so it's your own exercise. The Progress book counts it once you ASSIGN it a profile there." % e.name, 13, LogUI.MUTED)
	elif LogParse.key_of(str(entry.name)) == str(e.key):
		_text(box, "Exact name · %s" % measure, 13, LogUI.MUTED)
	else:
		_text(box, "You wrote “%s” · %s" % [e.name, measure], 13, LogUI.MUTED)

	var pid := LogBody.profile_id(e, overrides)
	var prof := LogBody.profile(pid) if not pid.is_empty() else {}
	if not prof.is_empty() and not overrides.has(str(e.key)):
		prof = LogBody.adjusted(prof, entry)
	if not prof.is_empty():
		_head(box, "MUSCLES")
		_bars(box, prof.get("muscle_load", {}), 4, LogUI.PLUM)
		_head(box, "TENDONS")
		_bars(box, prof.get("tendon_load", {}), 3, Color("3d5a80"))
		var ev := str(prof.get("evidence", ""))
		if not ev.is_empty():
			_text(box, ev, 12, LogUI.MUTED)

	var related := _related(entry)
	if not related.is_empty():
		_head(box, str(related[0]))
		_text(box, str(related[1]), 14, LogUI.TEXT).name = "RefLadder"
	_progression(box, entry)

	_head(box, "THIS LINE")
	_text(box, _line_summary(e), 14, LogUI.TEXT).name = "RefLine"

	_head(box, "HOW TO WRITE IT")
	var n := str(e.name)
	if str(e.get("unit", "reps")) == "s":
		_code(box, "%s 3x10s\n%s 12s, 10s, 8s" % [n, n])
		_text(box, "Holds count from %d s: 1 rep-equivalent per %d s held." % [LogParse.HOLD_MIN_S, int(LogParse.HOLD_S_PER_REP)], 12, LogUI.MUTED)
	else:
		_code(box, "%s 3x8\n%s 8, 8, 6f\n%s 3x3 (5s hold)" % [n, n, n])
		_text(box, "(5s hold) = a pause on every rep; it counts as held time too.", 12, LogUI.MUTED)
	_code(box, "[Compound] 5x1\n%s %s\n..." % [n, "5s" if str(e.get("unit", "reps")) == "s" else "1"])

	_head(box, "YOUR HISTORY")
	var list := app.index.sessions(str(e.key), app.editor.page_id, app.editor.page_date)
	if list.is_empty():
		_text(box, "First time - nothing logged before this day.", 14, LogUI.MUTED)
	else:
		var best := LogIndex.best_of(list)
		var best_s: Dictionary = list[0]
		for s in list:
			if s.best == best:
				best_s = s
				break
		_text(box, "%d session%s · last %s: %s\n★ Best: %s (%s)" % [list.size(), "" if list.size() == 1 else "s",
			LogJournal.short_date(str(list[0].date)), str(list[0].get("shown", list[0].numbers)),
			LogIndex.best_text(best, best_s), LogJournal.short_date(str(best_s.date))], 14, LogUI.TEXT)


## The audited facts about a rung: its rank, what to have first, the next step, and how much load
## the Progress book counts for it (with the evidence grade behind that number).
static func _progression(box: VBoxContainer, entry: Dictionary) -> void:
	if entry.is_empty() or str(entry.get("ladder", "")).is_empty() or (entry.get("evidence", {}) as Dictionary).is_empty():
		return
	var rank: Dictionary = entry.get("rank", {})
	var bits: Array = []
	if rank.has("og"):
		bits.append(str(rank.og).replace("OG ", "Overcoming Gravity "))
	if rank.has("fig"):
		# "FIG II.10 D" -> "FIG II.10 · value D"
		var f := str(rank.fig).split(" ", false)
		bits.append("%s · value %s" % [" ".join(f.slice(0, f.size() - 1)), f[-1]] if f.size() > 1 else str(rank.fig))
	_head(box, "RANK")
	_text(box, " · ".join(bits) if not bits.is_empty() else "Not ranked by any published source yet.", 13, LogUI.TEXT).name = "RefRank"
	var needs: Array = entry.get("needs", [])
	if not needs.is_empty():
		_head(box, "HAVE FIRST")
		_text(box, " · ".join(needs.map(func(n): return str(n))), 13, LogUI.TEXT).name = "RefNeeds"
	var next: Array = LogParse.catalog().filter(func(c): return (c.get("needs", []) as Array).has(str(entry.name)))
	if not next.is_empty():
		_head(box, "LEADS TO")
		_text(box, " · ".join(next.slice(0, 5).map(func(c): return str(c.name))), 13, LogUI.TEXT).name = "RefNext"
	var ev: Dictionary = entry.get("evidence", {})
	var grade: String = {"M": "measured", "Mo": "lever model", "I": "inference", "S": "sourced rank only", "-": "no evidence found"}.get(str(ev.get("grade", "-")), "")
	_head(box, "LOAD")
	var line := str(ev.get("load", "-"))
	if float(entry.get("load_factor", 1.0)) < 1.0:
		line += "\nProgress book: tendon load %.2f × the top rung's (linear in the lever); muscle load index lower too (it grows with the square root of load)." % float(entry.load_factor)
	_text(box, "%s (%s)" % [line, grade], 12, LogUI.MUTED).name = "RefLoad"


## [heading, text]: a progression ladder (easiest first) if the exercise is on one, else other
## exercises with the same profile; [] if neither.
static func _related(entry: Dictionary) -> Array:
	if entry.is_empty():
		return []
	var ladder := LogParse.ladder_of(str(entry.name))
	if not ladder.is_empty():
		return ["PROGRESSION (EASIER → HARDER)", " → ".join(ladder.map(func(c): return ("[%s]" % c.name) if c.name == entry.name else str(c.name)))]
	var prof := str(entry.get("profile", ""))
	if prof.is_empty():
		return []
	var same: Array = LogParse.catalog().filter(func(c): return str(c.get("profile", "")) == prof and c.name != entry.name)
	if same.is_empty():
		return []
	return ["RELATED", " · ".join(same.slice(0, 5).map(func(c): return str(c.name)))]


## "5 reps · 25 s held = 17.5 rep-eq" (+ "in a compound: 1 per chain × 5 chains").
static func _line_summary(e: Dictionary) -> String:
	if (e.get("sets", []) as Array).is_empty():
		return "No numbers yet - Tab fills last time's."
	var parts: PackedStringArray = []
	if str(e.unit) != "s":
		parts.append("%d rep%s" % [int(e.total), "" if int(e.total) == 1 else "s"])
	var held := LogParse.held_seconds(e)
	if held > 0:
		parts.append("%s held" % LogParse.format_time(held))
	var t := " · ".join(parts) if not parts.is_empty() else "0 s held"
	t += " = %s rep-eq" % LogParse.fmt_eq(LogParse.rep_eq(e))
	if LogParse.short_hold(e):
		t += "\nA hold under %d s isn't a hold, so it adds nothing." % LogParse.HOLD_MIN_S
	if bool(e.get("in_compound", false)):
		t += "\nIn a compound: %s per chain × %d chain%s." % [str(e.numbers), int(e.chains), "" if int(e.chains) == 1 else "s"]
	return t


# ---------------------------------------------------------------- a compound

static func _compound(app: LogApp, box: VBoxContainer, t: Dictionary) -> void:
	var ed := app.editor
	var members: Array = t.get("members", [])
	_head(box, "THIS COMPOUND")
	if not bool(t.get("counted", false)):
		_text(box, "Not counted yet", 17, LogUI.INK).name = "RefName"
		_text(box, "Write how many times you did the chain: on the tag ([Compound] 5x1) or on its own line right after it (5x1). Until then each line keeps its own sets.", 13, LogUI.MUTED)
	else:
		var sets: Array = t.chain_sets
		var same := sets.all(func(s): return int(s.v) == int(sets[0].v))
		var what := ("%d set%s of %d chain%s" % [sets.size(), "" if sets.size() == 1 else "s", int(sets[0].v), "" if int(sets[0].v) == 1 else "s"]) if same \
			else "%d sets: %s chains" % [sets.size(), ", ".join(sets.map(func(s): return str(s.v) + ("f" if bool(s.fail) else "")))]
		_text(box, what, 17, LogUI.INK).name = "RefName"
		var chains := int(t.chains)
		_head(box, "ONE CHAIN")
		_text(box, " → ".join(members.map(func(l): return str(ed.line_info(l).get("name", "")))), 14, LogUI.TEXT)
		var reps_1 := int(t.reps) / maxi(1, chains)
		var held_1 := int(t.held) / maxi(1, chains)
		var eq_1 := float(t.rep_eq) / maxi(1, chains)
		var tr := int(t.transition_s)
		var counted := "Reps: %d · held: %s\nRep-eq: %d + %d s ÷ %d = %s  (× %d = %s)" % [reps_1, LogParse.format_time(held_1), reps_1, held_1,
			int(LogParse.HOLD_S_PER_REP), LogParse.fmt_eq(eq_1), chains, LogParse.fmt_eq(float(t.rep_eq))]
		_text(box, counted, 14, LogUI.TEXT).name = "RefChain"
		_head(box, "TIME UNDER LOAD (ESTIMATE)")
		var est := "≈%s a chain: holds as written, about %d s a rep, %d s per switch (%d switch%s)." % [LogParse.format_time(roundi(float(t.chain_s))),
			int(LogParse.REP_TEMPO_S), tr, members.size() - 1, "" if members.size() == 2 else "es"]
		est += "\nLongest set ≈%s · in all ≈%s." % [LogParse.format_time(roundi(float(t.longest_s))), LogParse.format_time(roundi(float(t.total_s)))]
		_text(box, est, 14, Color("3d5a80")).name = "RefLoad"
		_text(box, "Change the switch time on the tag: [Compound] 5x1 · 3s transitions", 12, LogUI.MUTED)
	_head(box, "HOW TO WRITE IT")
	_code(box, "[Compound] 5x1  → 5 sets of 1 chain\n[Compound] 3x3  → 3 sets of 3 chains\n[Compound] 3, 3, 2f  → chains per set\n[Compound] 4x2 rest 3:00")
	_text(box, "Each line under the tag is one pass: Muscle-up 1, L-sit 5s, Dip 1 (5s hold). A blank line ends the chain.", 12, LogUI.MUTED)


# ---------------------------------------------------------------- pieces

static func _head(box: VBoxContainer, text: String) -> void:
	box.add_child(LogUI.px(text, 8, LogUI.MUTED))


static func _text(box: VBoxContainer, text: String, size: int, colour: Color) -> Label:
	var l := LogUI.label(text, size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	return l


static func _code(box: VBoxContainer, text: String) -> void:
	var l := LogUI.label(text, 13, LogUI.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.PAPER, LogUI.BORDER, 8, 6))
	box.add_child(l)


## The strongest few entries of {id: weight} as labelled bars.
static func _bars(box: VBoxContainer, weights: Dictionary, count: int, colour: Color) -> void:
	var ids: Array = weights.keys().filter(func(k): return float(weights[k]) > 0.0)
	ids.sort_custom(func(a, b): return float(weights[a]) > float(weights[b]))
	for id in ids.slice(0, count):
		var row := LogUI.hbox(8)
		var l := LogUI.label(LogBody.label(str(id)), 13, LogUI.TEXT)
		l.custom_minimum_size.x = 130
		l.clip_text = true
		row.add_child(l)
		var bar := ColorRect.new()
		bar.color = colour
		bar.custom_minimum_size = Vector2(maxf(4.0, BAR_W * clampf(float(weights[id]), 0.0, 1.0)), 9)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		box.add_child(row)
