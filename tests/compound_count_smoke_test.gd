extends SceneTree

## Counted compounds ([Compound] 5x1 / a count line after the chain), rep-equivalents (1 per 2 s
## held, holds under 2 s don't count), time-under-load estimates, history and the Progress book
## seeing every chain, the exercise names Isaac writes, and the REFERENCE side panel.

var app: LogApp
var failed := false


func fail(what: String) -> void:
	failed = true
	push_error("FAIL: " + what)
	print("FAIL: ", what)


func check(ok: bool, what: String) -> void:
	if not ok:
		fail(what)


func _initialize() -> void:
	run.call_deferred()


func frames(n: int = 3) -> void:
	for i in n:
		await process_frame


func page(text: String) -> Array:
	return LogParse.parse_page(Array(text.split("\n")))


const ISAAC := "[Compound] 5x1\nMuscle-up 1\nL-sit RTO support 5s\nBulgarian ring dip 1 (5s hold)"
const BIG := "[Compound] 3x3\nPull-up 2\nMuscle-up 1\nRing dip 2"


func run() -> void:
	# --- Isaac's workout: 5 sets of one 3-move chain
	var p := page(ISAAC)
	var t: Dictionary = p[0]
	check(bool(t.get("counted", false)) and int(t.chains) == 5 and int(t.set_count) == 5, "[Compound] 5x1 = 5 sets, 5 chains: %s" % [t])
	check(int(p[1].total) == 5 and int(p[2].total) == 25 and int(p[3].total) == 5, "per exercise: 5 muscle-ups, 25 s L-sit, 5 dips: %d %d %d" % [p[1].total, p[2].total, p[3].total])
	check(p[2].unit == "s" and LogParse.held_seconds(p[3]) == 25, "the dip's 5 s pause x 5 = 25 s held")
	check(is_equal_approx(LogParse.rep_eq(p[1]), 5.0) and is_equal_approx(LogParse.rep_eq(p[2]), 12.5) and is_equal_approx(LogParse.rep_eq(p[3]), 17.5),
		"rep-eq 5 / 12.5 / 17.5: %s %s %s" % [LogParse.rep_eq(p[1]), LogParse.rep_eq(p[2]), LogParse.rep_eq(p[3])])
	var tot := LogParse.page_totals(p)
	check(tot.sets == 5 and tot.chains == 5 and tot.reps == 10 and tot.seconds == 50 and is_equal_approx(tot.rep_eq, 35.0),
		"page: 5 sets (not 15), 10 reps, 50 s held, 35 rep-eq: %s" % [tot])
	check(is_equal_approx(float(t.chain_s), 20.0) and is_equal_approx(tot.load_s, 100.0) and is_equal_approx(tot.longest_s, 20.0),
		"≈20 s a chain (10 s held + 2 reps x 3 s + 2 switches x 2 s), 100 s in all: %s %s" % [t.chain_s, tot.load_s])
	check((p[1].sets as Array).size() == 5 and int(LogParse.best_set(p[1])[1]) == 1, "history sees 5 bouts of 1 muscle-up (best set stays 1)")

	# --- the bigger chain: 3 sets of 3 x (2 pull-ups, 1 muscle-up, 2 dips)
	var q := page(BIG)
	var qt := LogParse.page_totals(q)
	check(int(q[1].total) == 18 and int(q[2].total) == 9 and int(q[3].total) == 18, "18 pull-ups, 9 muscle-ups, 18 dips")
	check(qt.sets == 3 and qt.chains == 9 and qt.reps == 45 and is_equal_approx(qt.rep_eq, 45.0), "3 sets, 9 chains, 45 reps: %s" % [qt])
	check(is_equal_approx(float(q[0].set_s[0]), 61.0) and is_equal_approx(qt.load_s, 183.0), "a set ≈61 s (3 chains of 19 s + 2 resets): %s" % [q[0].set_s])
	check(int(q[1].hard_sets) == 3, "each exercise did 3 sets, not 9")

	# --- the count written after the chain
	var r := page("[Compound]\nMuscle-up 1\nL-sit RTO support 5s\nBulgarian ring dip 1 (5s hold)\n5x1")
	check(r[4].type == "count" and int(r[0].chains) == 5 and int(r[0].get("count_line", -1)) == 4, "a count line after the chain counts it")
	check(is_equal_approx(LogParse.page_totals(r).rep_eq, 35.0), "same totals as the tag form")
	check(page("[Compound]\nMuscle-up 1\nDip 1\n\n5x1")[4].type != "count", "a count after a blank line isn't the compound's")

	# --- holds under 2 s
	var s := page("[Compound] 5x1\nMuscle-up 1\nL-sit 1s")
	check(LogParse.short_hold(s[2]) and LogParse.held_seconds(s[2]) == 0 and is_equal_approx(LogParse.rep_eq(s[2]), 0.0), "a 1 s hold isn't a hold")
	check(LogParse.held_seconds(LogParse.parse_line("Ring dip 3x5 (1s hold)")) == 0, "a 1 s pause isn't held time either")
	check(LogParse.held_seconds(LogParse.parse_line("Ring L-sit 3x2s")) == 6, "2 s is enough")

	# --- old meaning, per-set lists, transitions, rest
	var o := page("[Compound]\nMuscle-up 5x1\nL-sit 5x5s")
	check(not bool(o[0].get("counted", true)) and LogParse.page_totals(o).sets == 10, "no count: each line keeps its own sets (old pages unchanged)")
	var l := page("[Compound] 3, 3, 2f · 3s transitions rest 3:00\nPull-up 2\nMuscle-up 1")
	check(int(l[0].chains) == 8 and int(l[0].set_count) == 3 and int(l[0].transition_s) == 3, "3, 3, 2f = 8 chains in 3 sets; 3 s switches: %s" % [l[0]])
	check(bool((l[1].sets as Array)[-1].fail) and not bool((l[1].sets as Array)[0].fail), "the failed set's last chain is marked")
	check(int(l[2].rest_s) == 180, "rest on the tag = rest after the chain")

	# --- "x 1" and a hold written as a count with a pause (Isaac's own way of writing it)
	var xs := page("[Compound]\nMuscle-up x 1\nL-sit RTO Support x 1 (5s hold)\nBulgarian Ring Dips x1 (5s hold)\n5x1")
	check(xs[1].type == "exercise" and str(xs[1].name) == "Muscle-up" and int(xs[1].total) == 5, "Muscle-up x 1: %s" % [xs[1].get("name", xs[1].type)])
	check(xs[2].unit == "s" and int(xs[2].total) == 25 and int(xs[2].hold_s) == 0, "RTO L-sit x 1 (5s hold) = one 5 s hold a chain: %s %s" % [xs[2].get("unit", ""), xs[2].get("total", "")])
	check(xs[3].type == "exercise" and int(xs[3].total) == 5 and int(xs[3].hold_s) == 5, "Dips x1 (5s hold): %s" % [xs[3].get("name", xs[3].type)])
	check(is_equal_approx(LogParse.page_totals(xs).rep_eq, 35.0), "same 35 rep-eq: %s" % LogParse.page_totals(xs).rep_eq)
	check(LogParse.parse_line("Hex bar deadlift 3x5").name == "Hex bar deadlift" and LogParse.parse_line("Box 3x5").total == 15, "names ending in x are left alone")

	# --- names
	for pair in [["Muscle-up", "Strict Ring Muscle-Up"], ["L-sit", "Ring L-Sit"], ["L-sit RTO support", "Turned-Out L-Sit"], ["RTO L-sit", "Turned-Out L-Sit"]]:
		check(str(LogBody.match_entry(pair[0]).get("name", "")) == pair[1], "%s -> %s (got %s)" % [pair[0], pair[1], LogBody.match_entry(pair[0]).get("name", "-")])

	# --- history + Progress
	var dir := OS.get_user_data_dir().path_join("compound_count_test_%d" % Time.get_ticks_usec())
	var st := LogStore.new(dir)
	st.load_all()
	var training: Dictionary = st.books.filter(func(b): return str(b.kind) == "journal")[0]
	var d1 := st.open_journal_day(training, "2026-12-14")
	d1.body = BIG
	st.save_page(training, d1)
	var d2 := st.open_journal_day(training, "2026-12-16")
	d2.body = ISAAC
	st.save_page(training, d2)
	st.state.last_book = ""
	st.state.recent = []
	st.save_state()
	var idx := LogIndex.new(st)
	var mu := idx.sessions(LogParse.key_of("Muscle-up"))
	check(mu.size() == 2 and int(mu[0].total) == 5 and int(mu[1].total) == 9, "muscle-up history: 5 (Dec 16), 9 (Dec 14): %s" % [mu.map(func(x): return x.total)])
	check(str(mu[0].get("shown", "")) == "1 × 5 chains", "LAST TIME shows the chain: %s" % mu[0].get("shown", ""))
	var wk := idx.week_totals(LogIndex.week_start("2026-12-16"))
	check(int(wk.sets) == 8, "week: 3 + 5 compound sets: %d" % wk.sets)
	var a := LogBody.analyze(idx, "2026-12-14", "2026-12-14")
	check(is_equal_approx(float(a.muscle_sets.get("latissimus_dorsi", 0.0)), 6.0), "lats: 3 pull-up sets + 3 muscle-up sets, not 18: %s" % a.muscle_sets.get("latissimus_dorsi", 0.0))

	# --- the page: margins, footer, REFERENCE
	LogApp.root_override = dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(1500, 900)
	await frames(5)
	app.open_page(training.id, str(d2.id))
	await frames(4)
	var ed := app.editor
	check(ed.margin_text(0)[0] == "5 sets · 5 chains", "tag margin: %s" % [ed.margin_text(0)])
	check(ed.margin_text(2) == ["25 s", "= 12.5 rep-eq"], "L-sit margin: %s" % [ed.margin_text(2)])
	check(ed.margin_text(3)[1] == "= 17.5 rep-eq", "dip margin: %s" % [ed.margin_text(3)])
	var foot: String = app.status_label.text
	check("1 compound" in foot and "5 sets" in foot and "5 chains" in foot and "35 rep-eq" in foot and "≈1:40 under load" in foot, "footer: %s" % foot)
	ed.set_caret_line(2)
	await frames(2)
	app.set_side_tab("ref")
	await frames(4)
	ed = app.editor
	ed.set_caret_line(2)
	await frames(3)
	var name_l: Label = app.find_child("RefName", true, false)
	check(name_l != null and name_l.text == "Turned-Out L-Sit", "REFERENCE matches the L-sit line: %s" % (name_l.text if name_l else "none"))
	var line_l: Label = app.find_child("RefLine", true, false)
	check(line_l != null and "12.5 rep-eq" in line_l.text and "× 5 chains" in line_l.text, "REFERENCE line summary: %s" % (line_l.text if line_l else "none"))
	ed.set_caret_line(0)
	await frames(3)
	name_l = app.find_child("RefName", true, false)
	check(name_l != null and name_l.text == "5 sets of 1 chain", "REFERENCE on the tag: %s" % (name_l.text if name_l else "none"))
	var chain_l: Label = app.find_child("RefChain", true, false)
	check(chain_l != null and "= 7" in chain_l.text and "= 35" in chain_l.text, "one chain = 7 rep-eq, 35 in all: %s" % (chain_l.text if chain_l else "none"))
	app.set_side_tab("last")
	await frames(4)
	check(app.find_child("RefName", true, false) == null and app.find_child("SideTabLast", true, false) != null, "back to LAST TIME")
	print("COMPOUND COUNT TEST ", "FAILED" if failed else "PASSED")
	quit(1 if failed else 0)
