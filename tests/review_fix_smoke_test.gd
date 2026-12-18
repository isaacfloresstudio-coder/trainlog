extends SceneTree

## 0.4.0 review fixes: the weekly summary when a muscle was trained only the week before, the tendon
## caution with an unscored (band) set, warm-up gaps, and holds under 2 s in Progress time.

var failed := false


func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FAIL: " + what)
		print("FAIL: ", what)


func _initialize() -> void:
	var base := OS.get_user_data_dir().path_join("review_fix_%d" % Time.get_ticks_usec())
	var mk := func(name: String, pages: Array) -> LogIndex:
		var st := LogStore.new(base + "_" + name)
		st.load_all()
		var book := st.book_of_kind("journal")
		for p in pages:
			var page := st.open_journal_day(book, p[0])
			page.body = p[1]
			st.save_page(book, page)
		return LogIndex.new(st)

	# 1. a muscle trained the week before, not this week: the weekly summary still builds
	var i1: LogIndex = mk.call("week", [["2026-11-30", "Bodyweight 80kg\nPull-up 3x8"], ["2026-12-08", "Back squat 3x5 @ 100kg"]])
	var txt := LogBody.week_text(i1, "2026-12-07")
	check(txt.length() > 100 and "Quadriceps" in txt, "weekly summary with last week's lats: %d chars" % txt.length())

	# 2. a 6x spike with one band set in a working block: the caution still shows (as a minimum)
	var spike := []
	for d in ["2026-11-09", "2026-11-16", "2026-11-23", "2026-11-30"]:
		spike.append([d, "Bodyweight 80kg\nRing dip 3x5"])
	spike.append(["2026-12-09", "Bodyweight 80kg\n[Push]\nRing dip 1x5 @ band\nRing dip 8x10 @ +20kg"])
	var tt := LogBody.tendon_trend(mk.call("spike", spike), "2026-12-09")
	var dt: Dictionary = tt.distal_triceps_tendon
	check(bool(dt.caution) and int(dt.gaps_now) == 1 and str(LogBody.change_text(dt)).begins_with("at least"), "spike + band set this week: caution kept, %s / %s" % [dt.caution, LogBody.change_text(dt)])

	# 2b. a band set only in a warm-up doesn't count as a gap
	spike[4] = ["2026-12-09", "Bodyweight 80kg\n[Warm-up]\nRing dip 1x5 @ band\n\n[Push]\nRing dip 8x10 @ +20kg"]
	dt = LogBody.tendon_trend(mk.call("warm", spike), "2026-12-09").distal_triceps_tendon
	check(int(dt.gaps) == 0 and bool(dt.caution) and float(dt.ratio) > 1.5, "warm-up band set: full comparison, %s" % [dt])

	# 2c. a band set in the 4 weeks before: the average is too low, so no comparison
	spike[4] = ["2026-12-09", "Bodyweight 80kg\nRing dip 3x5"]
	spike[1] = ["2026-11-16", "Bodyweight 80kg\nRing dip 3x5 @ band"]
	dt = LogBody.tendon_trend(mk.call("before", spike), "2026-12-09").distal_triceps_tendon
	check(int(dt.gaps_before) > 0 and float(dt.ratio) < 0 and not bool(dt.caution) and LogBody.change_text(dt) == "partial data", "gap before: withheld, %s" % [dt])

	# 3. holds under 2 s count nothing in Progress, as on the page
	var i3: LogIndex = mk.call("short", [["2026-12-10", "Bodyweight 80kg\nRing L-sit 5x1s\nRing dip 3x5 (1s hold)"]])
	var a := LogBody.analyze(i3, "2026-12-10", "2026-12-10")
	check(int(a.phases["static"]) == 0 and int(a.phases.paused) == 0, "1 s holds / pauses: no static or paused time: %s" % [a.phases])
	check(not a.muscle_time.has("hip_flexors") and not a.muscle_load.has("hip_flexors"), "a 1 s L-sit adds no hip-flexor time or load")
	var a2 := LogBody.analyze(mk.call("ok", [["2026-12-10", "Bodyweight 80kg\nRing L-sit 5x2s"]]), "2026-12-10", "2026-12-10")
	check(int(a2.phases["static"]) == 10, "2 s holds count: %s" % [a2.phases])

	print("REVIEW FIX TEST ", "FAILED" if failed else "PASSED")
	quit(1 if failed else 0)
