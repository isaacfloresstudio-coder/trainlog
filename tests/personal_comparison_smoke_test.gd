extends SceneTree

var failed := false


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func _initialize() -> void:
	var store := LogStore.new(OS.get_user_data_dir().path_join("comparison_%d" % Time.get_ticks_usec()))
	store.load_all()
	var book := store.book_of_kind("journal")
	var rows := [
		"Bench Press 1x5 @ 100kg\nPull-up 1x3 @ +10kg\nPistol Squat 1x1 @ +20kg (30s hold)\nPlanche (Full) 10s",
		"[Warm-up]\nBench Press 1x5 @ 170kg\n[Work]\nBench Press 1x5 @ 120kg t3-1-1\nBench Press 1x3 @ 125kg\nPistol Squat 1x1 @ +40kg\nPlanche (Full) 20s @ band",
		"Bench Press 1x5 @ 90kg RPE 8\nBench Press 1x5 @ 80kg\nPull-up 1x3 @ +20kg RIR 2\nPistol Squat 1x1 @ +28kg (30s hold)\nPlanche (Full) 12s",
		"Bench Press 5f @ 140kg\nPull-up 1x3 @ band\nPlanche (Full) 15s @ +5kg"
	]
	for i in rows.size():
		var page := store.open_journal_day(book, "2026-01-0%d" % (i + 1))
		page.body = rows[i]
		store.save_page(book, page)
	var index := LogIndex.new(store)
	var day := "2026-01-03"
	var bench := index.personal_comparison(LogParse.key_of("Bench Press"), day)
	check("90.0%" in LogExerciseScreen.comparison_text(bench, "kg") and bench.current.rpe == 8, "bench excludes warm-up, same day, other reps and tempo")
	check(index.personal_comparison(LogParse.key_of("Pull-up"), day).is_empty(), "missing mass")
	store.state["settings"] = {"bw_kg": 80.0}
	var pull := index.personal_comparison(LogParse.key_of("Pull-up"), day)
	check(pull.current.rir == 2 and pull.current.value > pull.prior.value, "weighted pull")
	var pistol := index.personal_comparison(LogParse.key_of("Pistol Squat"), day)
	check(pistol.prior.kg == 20 and pistol.current.pause == 30, "paused single")
	var hold := index.personal_comparison(LogParse.key_of("Planche (Full)"), day)
	check(hold.prior.value == 10 and hold.current.value == 12, "static seconds")
	check(index.personal_comparison(LogParse.key_of("Planche (Full)"), "2026-01-04").prior.is_empty(), "weighted hold")
	for name in ["Bench Press", "Pull-up"]:
		check(index.personal_comparison(LogParse.key_of(name), "2026-01-04").is_empty(), "no fallback to earlier day for " + name)
	quit(1 if failed else 0)
