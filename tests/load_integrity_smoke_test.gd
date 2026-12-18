extends SceneTree

var failed := false


func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		failed = true


func sample(line: String, bw := 80.0) -> Dictionary:
	var store := LogStore.new(OS.get_user_data_dir().path_join("integrity_%d" % Time.get_ticks_usec()))
	store.load_all()
	var book := store.book_of_kind("journal")
	var day := "2026-01-07"
	var page := store.open_journal_day(book, day)
	page.body = line
	store.save_page(book, page)
	store.state["settings"] = {"bw_kg": bw}
	return LogBody.analyze(LogIndex.new(store), day, day)


func _initialize() -> void:
	var plain := sample("Push-up 1x5")
	var slow := sample("Push-up 1x5 t3-1-1 RIR 3")
	var assist := sample("Push-up 1x5 @ -15kg")
	var band := sample("Push-up 1x5 @ band")
	check(plain.seconds == 15 and slow.seconds == 25, "tempo")
	check(slow.default_effort == 0 and plain.default_effort == 1, "effort")
	check(slow.muscle_load.pectoralis_major > plain.muscle_load.pectoralis_major, "tempo points")
	check(assist.muscle_load.pectoralis_major < plain.muscle_load.pectoralis_major, "assistance")
	check(assist.tendon_load.distal_triceps_tendon < plain.tendon_load.distal_triceps_tendon, "tendon")
	check(band.unscored == 1 and band.seconds == 15 and band.muscle_load.is_empty() and band.tendon_load.is_empty(), "band")
	check(sample("Push-up 1x5 @ -15kg", 0.0).unscored == 1, "missing mass")
	check(sample("Pistol Squat 1x1 /side (30s hold)").seconds == 66, "pause and sides")
	check(slow.phases.eccentric == 15 and slow.phases.concentric == 5 and slow.phases.paused == 5, "phase split")
	check(plain.phases.estimated == 15, "no invented split")
	var detailed := sample("Push-up 1x2 t3-1-2-1 (4s hold)")
	check(detailed.seconds == 22 and detailed.phases.paused == 12, "four fields and extra pause")
	var hold := LogBody.phases({"unit": "s", "per_side": true}, 15)
	check(hold["static"] == 30 and hold.estimated == 0, "static both sides")
	for entry in LogParse.catalog():
		check(not LogBody.family(entry.profile, entry.name).is_empty(), "family missing for " + entry.name)
	check(LogBody.family("", "Unknown custom drill").is_empty(), "custom drill")
	var planche := {"name": "Planche (Full)", "unit": "s", "best": [0, 5, 0], "bw_kg": 80}
	check(is_equal_approx(LogBody.reference_moment(planche), 324.0), "reference torque")
	planche.best[0] = -0.001
	check(LogBody.reference_moment(planche) == 0, "no band torque")
	check(LogBody.SHOULDER_NM_PER_KG.size() == 8, "four planches and four crosses")
	for key in LogBody.SHOULDER_NM_PER_KG:
		check(not LogParse.lookup(key).is_empty(), "unknown torque reference " + key)
	var chest: Dictionary = detailed.muscle_time.pectoralis_major
	check(chest.moving == 10 and chest.paused == 12 and chest.days.size() == 1, "chest time")
	check(slow.tendon_time.distal_triceps_tendon.rated == 1, "rated work")
	check(band.tendon_time.distal_triceps_tendon.omitted == 1, "band omitted")
	var named := sample("Assisted Pistol Squat 1x1 (30s hold)")
	check(named.unscored == 1 and named.tendon_time.patellar_tendon.paused == 30, "implicit assistance")
	var store := LogStore.new(OS.get_user_data_dir().path_join("gaps_%d" % Time.get_ticks_usec()))
	store.load_all()
	var book := store.book_of_kind("journal")
	var index := LogIndex.new(store)
	for d in ["2026-01-01", "2026-01-08", "2026-01-15", "2026-01-22"]:
		var page := store.open_journal_day(book, d)
		page.body = "Push-up 1x5" + (" @ band" if d == "2026-01-15" else "") + "\nPistol Squat 1x1"
		store.save_page(book, page)
	for day in ["2026-01-15", "2026-01-22"]:
		var trend := LogBody.tendon_trend(index, day)
		var arm: Dictionary = trend.distal_triceps_tendon
		check(arm.gaps == 1 and arm.ratio < 0 and not arm.caution and LogBody.change_text(arm) == "partial data", "incomplete " + day)
		check(trend.patellar_tendon.gaps == 0 and trend.patellar_tendon.ratio > 0, "unaffected knee")
	check(LogBody.score_text(0, 1) == "--" and LogBody.score_text(10, 1) == "10+", "missing scores")
	check("partial data" in LogBody.week_text(index, "2026-01-12"), "weekly gap")
	check(LogBody.family("bench_press") == LogBody.family("ring_push_up"), "horizontal press")
	quit(1 if failed else 0)
