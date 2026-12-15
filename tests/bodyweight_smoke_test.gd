extends SceneTree

## Bodyweight + gym, with real input: the first-run question (style -> example routine, units,
## bodyweight typed in), weigh-in lines (ratios use the weight you were that day), EXACT vs
## EFFECTIVE, gym/powerlifting lines (weight per set, RPE, @ 80% of e1RM, dumbbell pairs),
## the POWERLIFTING card (total + DOTS), and Tab suggesting what you train first.

var app: LogApp
var failed := false


func fail(what: String) -> void:
	failed = true
	push_error("FAIL: " + what)
	print("FAIL: ", what)


func _initialize() -> void:
	run.call_deferred()


func frames(n: int = 3) -> void:
	for i in n:
		await process_frame


func click_node(n: String) -> bool:
	var b: Control = app.find_child(n, true, false)
	if b == null or not b.is_visible_in_tree():
		fail("no visible %s" % n)
		return false
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = b.get_global_rect().get_center()
		e.global_position = e.position
		root.push_input(e, true)
		await process_frame
	await frames(3)
	return true


func key(code: int, ctrl := false) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.ctrl_pressed = ctrl
		e.pressed = pressed
		root.push_input(e)
	await frames(3)


func type_text(text: String) -> void:
	for ch in text:
		var e := InputEventKey.new()
		e.unicode = ch.unicode_at(0)
		e.keycode = ch.to_upper().unicode_at(0) if ch != " " else KEY_SPACE
		e.pressed = true
		root.push_input(e)
		var up := e.duplicate()
		up.pressed = false
		up.unicode = 0
		root.push_input(up)
		await process_frame
	await frames(2)


func run() -> void:
	var dir := OS.get_user_data_dir().path_join("bw_test_%d" % Time.get_ticks_usec())
	var s := LogStore.new(dir)
	s.load_all()
	var training: Dictionary = s.books.filter(func(b): return str(b.kind) == "journal")[0]
	var days := [
		["2026-11-02", "Bodyweight 80kg\nPistol Squat 5x1 (16s hold) @ +20kg\nBench press  100x5, 110x3, 120x1\nBack squat  3x5 @ 150kg RPE 8\nDeadlift  180x3"],
		["2026-11-09", "Pistol Squat 5x1 (16s hold) @ +24kg\nPull-up 3x5 @ +20kg"],
		["2026-11-16", "Bodyweight 75kg\nPistol Squat 5x1 (16s hold) @ +24kg"],
	]
	for d in days:
		var p := s.open_journal_day(training, d[0])
		p.body = d[1]
		s.save_page(training, p)
	s.state.last_book = ""
	s.state.recent = []
	s.save_state()
	LogApp.root_override = dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(1400, 900)
	await frames(5)

	# --- first run: style + units + bodyweight, typed
	app.welcome_dialog()
	await frames(3)
	if not await click_node("Setting_style_POWERLIFTING"): return finish()
	if not await click_node("Setting_units_KG"): return finish()
	var wf: LineEdit = app.find_child("ProfileWeight", true, false)
	var hf: LineEdit = app.find_child("ProfileHeight", true, false)
	if wf == null or hf == null:
		return finish("the welcome asks for bodyweight and height")
	wf.grab_focus()
	await type_text("78.5")
	hf.grab_focus()
	await type_text("178")
	if not await click_node("WelcomeStart"): return finish()
	if app.setting("style") != "power" or not is_equal_approx(float(app.setting("bw_kg")), 78.5) or not is_equal_approx(float(app.setting("height_cm")), 178.0):
		fail("welcome saved style/bodyweight/height: %s %s %s" % [app.setting("style"), app.setting("bw_kg"), app.setting("height_cm")])
	var n_before: int = app.store.books.size()
	if not app.store.books.any(func(b): return str(b.title) == "Squat / Bench / Deadlift (example)" and str(b.kind) == "routines"):
		fail("POWERLIFTING adds an example program book: %s" % [app.store.books.map(func(b): return b.title)])
	app.store.add_style_routines("power")
	if app.store.books.size() != n_before:
		fail("the example program is added once")
	if app.overlay != null and is_instance_valid(app.overlay) and not app.overlay.is_queued_for_deletion():
		fail("START closes the welcome")

	# --- weigh-ins: each day uses the weight you were then
	var idx := app.index
	idx.invalidate()
	if idx.bodyweight_on("2026-11-09") != 80.0 or idx.bodyweight_on("2026-11-20") != 75.0 or idx.bodyweight_on("2026-10-01") != 78.5:
		fail("bodyweight on a day: last weigh-in before it, else the profile: %s %s %s" % [idx.bodyweight_on("2026-11-09"), idx.bodyweight_on("2026-11-20"), idx.bodyweight_on("2026-10-01")])
	var ps := idx.sessions(LogParse.key_of("Pistol Squat"))
	# newest first: Nov 16 (+24 @ 75) = 1.32, Nov 9 (+24 @ 80) = 1.30, Nov 2 (+20 @ 80) = 1.25
	if ps.map(func(x): return x.ratio.text) != ["1.32×BW", "1.30×BW", "1.25×BW"]:
		fail("pistol ×BW uses that day's weight: %s" % [ps.map(func(x): return x.ratio.get("text", ""))])
	var bench: Dictionary = idx.sessions(LogParse.key_of("Bench press"))[0]
	if bench.ratio.text != "1.50×BW" or LogParse.e1rm_text(bench.e1rm) != "e1RM 120kg":
		fail("bench 120x1 at 80 = 1.50×BW, e1RM 120: %s %s" % [bench.ratio, bench.e1rm])
	var pu: Dictionary = idx.sessions(LogParse.key_of("Pull-up"))[0]
	if LogParse.e1rm_text(pu.e1rm) != "e1RM +36.5kg":
		fail("weighted pull-up e1RM on body + load: %s" % LogParse.e1rm_text(pu.e1rm))
	# EFFECTIVE
	app.set_setting("ratio", "effective")
	ps = idx.sessions(LogParse.key_of("Pistol Squat"))
	if ps[0].ratio.text != "≈1.26×BW":
		fail("effective pistol (0.94 BW moved + 24) at 75 = ≈1.26×BW: %s" % ps[0].ratio)
	app.set_setting("ratio", "exact")

	# --- powerlifting: heaviest 150 + 120 + 180 = 450; DOTS needs sex
	var pl := idx.powerlifting()
	if pl.get("total", 0.0) != 450.0 or pl.get("dots", 0.0) != 0.0:
		fail("total 450, no DOTS without sex: %s" % pl)
	app.set_setting("sex", "m")
	pl = idx.powerlifting()
	if absf(float(pl.dots) - LogParse.dots(450.0, 75.0, "m")) > 0.01:
		fail("DOTS at the latest weigh-in (75): %s" % pl.dots)
	app.open_exercise("")
	await frames(3)
	var tl: Label = app.find_child("PowerliftingTotal", true, false)
	if tl == null or not tl.text.begins_with("Total 450kg") or not tl.text.contains("DOTS"):
		fail("the POWERLIFTING card: %s" % (tl.text if tl != null else "none"))
	var bl: Label = app.find_child("BodyweightLatest", true, false)
	if bl == null or not bl.text.begins_with("75kg  ▼ -5kg"):
		fail("BODYWEIGHT shows the latest weigh-in and change: %s" % (bl.text if bl != null else "none"))
	app.open_exercise(LogParse.key_of("Pistol Squat"))
	await frames(3)
	var sl: Label = app.find_child("StatsStrength", true, false)
	if sl == null or sl.text != "1.32×BW  ·  e1RM +24kg":
		fail("the exercise's best ×BW: %s" % (sl.text if sl != null else "none"))
	if app.find_child("StatsRatioChart", true, false) == null:
		fail("a ×BW-per-session chart")

	# --- writing a gym day: @ 80% resolves from the e1RM; weigh-in margin; Tab = powerlifting first
	var tb := app.store.find_book(str(training.id))
	var today := app.store.open_journal_day(tb, "2026-11-23")
	today.body = "Bodyweight 76kg"
	app.store.save_page(tb, today)
	app.open_page(training.id, str(today.id))
	await frames(3)
	if app.editor == null:
		return finish("the day opens in the editor (%s, %s, %s)" % [app.screen, today.get("id"), app.store.find_book(str(training.id)).pages.map(func(e): return e.file)])
	app.editor.grab_focus()
	app.editor.set_caret_line(0)
	app.editor.set_caret_column(15)
	await key(KEY_ENTER)
	await type_text("Back squat 3x5 @ 80%")
	await key(KEY_ENTER)
	var sq: Dictionary = app.editor.line_info(1)
	if not sq.has("load_kg"):
		return finish("typed lines: %s / %s" % [JSON.stringify(app.editor.text), sq])
	# e1RM before: 150 x 5 = 175 -> 80% = 140
	if not is_equal_approx(float(sq.load_kg), 140.0) or LogParse.total_text(sq) != "15 · 80% ≈ 140kg":
		fail("@ 80%% of the e1RM (175) = 140: %s / %s" % [sq.load_kg, LogParse.total_text(sq)])
	if app.editor.line_info(0).type != "bodyweight":
		fail("a weigh-in line")
	await type_text("pa")
	await key(KEY_TAB)
	if not app.editor.get_line(2).begins_with("Paused"):
		fail("powerlifting style: 'pa' + Tab = a paused lift first: %s" % app.editor.get_line(2))

	# --- settings: the PROFILE fields edit the same values
	app.settings_dialog()
	await frames(3)
	var sw: LineEdit = app.find_child("ProfileWeight", true, false)
	if sw == null or sw.text != "78.5":
		fail("SETTINGS shows the profile bodyweight: %s" % (sw.text if sw != null else "none"))
	app.close_overlay()
	finish()


func finish(why: String = "") -> void:
	if not why.is_empty():
		fail(why)
	print("LOG_BW_FAIL" if failed else "LOG_BW_PASS")
	quit(1 if failed else 0)
