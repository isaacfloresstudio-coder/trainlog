extends SceneTree

## The audited push/press progression (data/exercises.json, written by tools/apply_audit.py from the
## audit Isaac approved): every rung resolves, prerequisites exist and never loop, steps are in order,
## names people write find the new rungs, the load factor lowers load points but not hard sets, and
## REFERENCE shows rank, what to have first and what it leads to.

var failed := false
var app: LogApp


func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		print("FAIL: ", what)


func _initialize() -> void:
	run.call_deferred()


func frames(n: int = 3) -> void:
	for i in n:
		await process_frame


func run() -> void:
	var cat := LogParse.catalog()
	var by := {}
	for c in cat:
		by[str(c.name)] = c
	# --- the data
	var ladders := {}
	var rungs := 0
	for c in cat:
		if (c.get("evidence", {}) as Dictionary).is_empty():
			continue
		rungs += 1
		ladders[str(c.ladder)] = (ladders.get(str(c.ladder), []) as Array) + [int(c.step)]
		for n in c.needs:
			check(by.has(str(n)), "%s needs %s, which isn't an exercise" % [c.name, n])
		var f := float(c.load_factor)
		check(f > 0.0 and f <= 1.0, "%s load factor %s in (0, 1]" % [c.name, f])
		check(str(c.evidence.get("grade", "")) in ["M", "Mo", "I", "S", "-"], "%s has an evidence grade" % c.name)
	for c in cat:
		for k in (c.get("adjust", {}) as Dictionary):
			check(k in ["muscle_load", "tendon_load", "bodyweight_fraction"], "%s: adjust key '%s' is ignored by the core (use muscle_load / tendon_load)" % [c.name, k])
	check(LogBody.adjusted(LogBody.profile("ring_dip"), by["Bar Dip"]).muscle_load.get("pectoralis_major", 0.0) == 0.8, "bar dip adjustment applied")
	check(rungs == 113, "113 audited rungs (57 push + 56 pull): %d" % rungs)
	check(ladders.keys().size() == 13, "13 ladders: %s" % [ladders.keys()])
	for l in ladders:
		var st: Array = ladders[l]
		var sorted_st := st.duplicate()
		sorted_st.sort()
		check(sorted_st == range(1, st.size() + 1), "%s steps 1..%d: %s" % [l, st.size(), sorted_st])
	# prerequisites never loop (depth-first, colour marking)
	var state := {}
	var cyc := [false]
	var visit := func(n: String, self_ref: Callable) -> void:
		if state.get(n, 0) == 1:
			cyc[0] = true
			return
		if state.get(n, 0) == 2:
			return
		state[n] = 1
		for m in (by.get(n, {}).get("needs", []) as Array):
			self_ref.call(str(m), self_ref)
		state[n] = 2
	for c in cat:
		visit.call(str(c.name), visit)
	check(not cyc[0], "no prerequisite loops")
	# the approved specifics
	check(by["Maltese (Band-Assisted)"].needs == ["Planche (Full)", "Iron Cross (Full / 90°)"], "Maltese needs the full planche AND the cross: %s" % [by["Maltese (Band-Assisted)"].needs])
	check((by["Victorian (Straddle)"].needs as Array).has("Back Lever (Full)"), "Victorian needs the back lever")
	check(str(by["Victorian (Full)"].rank.get("fig", "")).ends_with("E") and str(by["Maltese (Full)"].rank.get("fig", "")).ends_with("D"), "FIG: Victorian E, Maltese D")
	check(is_equal_approx(float(by["Planche (Full)"].load_factor), 1.0) and float(by["Planche (Tuck)"].load_factor) < float(by["Planche (Advanced Tuck)"].load_factor), "planche factors rise with the lever")
	check(float(by["Iron Cross (Arms 45°)"].load_factor) < float(by["Iron Cross (Arms 75°)"].load_factor), "cross factors rise with the arm angle")
	check(str(by["Turned-Out Ring Dip"].variation) == "Ring Dip/RTO", "RTO dips use the RTO adjustment")
	# the approved pull specifics
	check((by["Iron Cross (Full / 90°)"].needs as Array).has("Front Lever (Half-Lay)"), "the full cross needs front lever strength")
	check((by["Cross to Back Lever"].needs as Array).has("Iron Cross (Full / 90°)"), "cross to back lever comes after the cross")
	check(int(by["Front Lever (One Leg)"].step) < int(by["Front Lever (Straddle)"].step), "front lever: one leg before straddle (model order)")
	check(int(by["Bar Muscle-up"].step) > int(by["Strict Ring Muscle-Up"].step), "bar muscle-up after the ring one")
	check(float(by["Back Lever (Tuck)"].load_factor) < float(by["Back Lever (Straddle)"].load_factor), "back lever factors rise with the lever")
	# --- names people write
	for pair in [["RTO push ups", "RTO Ring Push-up"], ["Tuck planche push-ups", "Planche Push-up (Tuck)"], ["Impossible dips", "Impossible Dip"],
			["Half lay planche", "Planche (Half-Lay)"], ["90 degree push-up", "90° Push-up"], ["Freestanding HSPU", "Freestanding Handstand Push-up"],
			["Inverted cross", "Inverted Cross"], ["Planche (tuck)", "Planche (Tuck)"],
			["One arm chin-up", "One-Arm Chin-up"], ["Archer pull-ups", "Archer Ring Pull-up"], ["Bar muscle-up", "Bar Muscle-up"],
			["Half lay front lever", "Front Lever (Half-Lay)"], ["Iron cross pullout", "Hang Pull to Cross"], ["Muscle-up", "Strict Ring Muscle-Up"]]:
		check(str(LogBody.match_entry(str(pair[0])).get("name", "")) == str(pair[1]), "'%s' -> %s: %s" % [pair[0], pair[1], LogBody.match_entry(str(pair[0])).get("name", "none")])
	check(LogParse.ladder_of("Planche (Tuck)").map(func(c): return c.name) == ["Planche Lean", "Planche (Tuck)", "Planche (Advanced Tuck)", "Planche (Straddle)", "Planche (Half-Lay)", "Planche (Full)", "Planche Press to Handstand"], "planche ladder in order: %s" % [LogParse.ladder_of("Planche (Tuck)").map(func(c): return c.name)])

	# --- the Progress book: same hard sets, less load for the shorter lever
	var dir := OS.get_user_data_dir().path_join("progression_test_%d" % Time.get_ticks_usec())
	var s := LogStore.new(dir)
	s.load_all()
	var training := s.book_of_kind("journal")
	var d1 := s.open_journal_day(training, "2026-12-01")
	d1.body = "Planche (Tuck) 3x10s"
	s.save_page(training, d1)
	var d2 := s.open_journal_day(training, "2026-12-02")
	d2.body = "Planche (Full) 3x10s"
	s.save_page(training, d2)
	var d3 := s.open_journal_day(training, "2026-12-03")
	d3.body = "RTO push ups 3x8\nPseudo-planche push-up 3x5"
	s.save_page(training, d3)
	s.state["settings"] = {"bw_kg": 75.0, "style": "rings"}
	s.save_state()
	var idx := LogIndex.new(s)
	var tuck := LogBody.analyze(idx, "2026-12-01", "2026-12-01")
	var full := LogBody.analyze(idx, "2026-12-02", "2026-12-02")
	check(tuck.muscle_sets == full.muscle_sets, "hard sets are the same for tuck and full planche: %s vs %s" % [tuck.muscle_sets, full.muscle_sets])
	var tk := float(tuck.tendon_load.get("biceps_long_head_tendon", 0.0))
	var fl := float(full.tendon_load.get("biceps_long_head_tendon", 0.0))
	# tendons: linear in the lever (Isaac's call); muscles: the core's square-root index
	var lf := float(by["Planche (Tuck)"].load_factor)
	check(fl > 0.0 and absf(tk / fl - lf) < 0.01, "tuck planche tendon load %.2f × full: %.3f / %.3f" % [lf, tk, fl])
	var mt := float(tuck.muscle_load.get("anterior_deltoid", 0.0))
	var mf := float(full.muscle_load.get("anterior_deltoid", 0.0))
	var want := (0.65 + sqrt(lf)) / (0.65 + 1.0)
	check(mf > 0.0 and absf(mt / mf - want) < 0.02, "muscle index: tuck %.2f × full (square root): %.3f / %.3f" % [want, mt, mf])
	var pu := LogBody.analyze(idx, "2026-12-03", "2026-12-03")
	check(pu.uncounted.is_empty(), "RTO and pseudo-planche push-ups are counted: %s" % [pu.uncounted])

	# --- REFERENCE on a rung
	LogApp.root_override = dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(1500, 900)
	await frames(5)
	app.open_page(training.id, str(d1.id))
	await frames(4)
	app.set_side_tab("ref")
	await frames(4)
	app.editor.set_caret_line(0)
	await frames(4)
	var nm: Label = app.find_child("RefName", true, false)
	check(nm != null and nm.text == "Planche (Tuck)", "REFERENCE matched: %s" % (nm.text if nm else "none"))
	var rk: Label = app.find_child("RefRank", true, false)
	check(rk != null and "Overcoming Gravity L6" in rk.text, "rank shown: %s" % (rk.text if rk else "none"))
	var nd: Label = app.find_child("RefNeeds", true, false)
	check(nd != null and "Planche Lean" in nd.text and "Ring L-Sit" in nd.text, "have first: %s" % (nd.text if nd else "none"))
	var nx: Label = app.find_child("RefNext", true, false)
	check(nx != null and "Planche (Advanced Tuck)" in nx.text, "leads to: %s" % (nx.text if nx else "none"))
	var ld: Label = app.find_child("RefLoad", true, false)
	check(ld != null and "0.31" in ld.text and "lever model" in ld.text, "load line: %s" % (ld.text if ld else "none"))
	print("PROGRESSION TEST ", "FAILED" if failed else "PASSED")
	quit(1 if failed else 0)
