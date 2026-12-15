extends SceneTree

## A training day with real input: TODAY -> "Same as last time" (lines planned, greyed, not
## counted) -> Tab confirms a line, editing confirms another -> margins (total, =, ★ BEST) ->
## typing part of a name + Tab finishes it and shows its rest in the top bar (Alt+Up changes it,
## remembered) -> Tab fills last time's numbers -> Enter starts the rest countdown (auto) ->
## LAST TIME lists earlier sessions -> "[co" + Tab = [Core] -> saved file, no planned left.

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


func key(code: int, ctrl := false, alt := false) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.ctrl_pressed = ctrl
		e.alt_pressed = alt
		e.pressed = pressed
		root.push_input(e)
	await frames(3)


func type_text(text: String) -> void:
	for ch in text:
		if ch == "\n":
			await key(KEY_ENTER)
			continue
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


func line_of(prefix: String) -> int:
	for i in app.editor.get_line_count():
		if app.editor.get_line(i).begins_with(prefix):
			return i
	return -1


func caret_end(line: int) -> void:
	app.editor.set_caret_line(line)
	app.editor.set_caret_column(app.editor.get_line(line).length())
	await frames(2)


func run() -> void:
	var dir := OS.get_user_data_dir().path_join("workout_test_%d" % Time.get_ticks_usec())
	var s := LogStore.new(dir)
	s.load_all()
	var training: Dictionary = s.books.filter(func(b): return str(b.kind) == "journal")[0]
	var d1 := s.open_journal_day(training, "2020-01-06")
	d1.body = "[Pull]\nRing row  3x12 @ +10kg\nL-sit  12s, 10s, 10s\nPistol squat  3x5/side"
	s.save_page(training, d1)
	var d2 := s.open_journal_day(training, "2020-01-08")
	d2.body = "[Pull]\nRing row  3x12 @ +10kg\nL-sit  15s, 12s, 12s"
	d2["routine"] = "Pull day"
	s.save_page(training, d2)
	s.state.last_book = ""
	s.state.last_page = ""
	s.state.recent = []
	s.save_state()
	LogApp.root_override = dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(1400, 860)
	await frames(5)
	var today := Time.get_date_string_from_system()

	# --- TODAY on the Training card -> the start dialog
	app.shelf_select(training.id)
	await frames(2)
	if not await click_node("CardNewPage"): return finish()
	if app.find_child("NewWorkout", true, false) == null:
		return finish("TODAY on an empty day asks how to start")
	for n in ["StartSameAsLast", "StartBlank"]:
		if app.find_child(n, true, false) == null:
			fail("the start dialog offers %s" % n)
	if app.find_children("StartRoutine_*", "Button", true, false).is_empty():
		fail("the start dialog offers the routines")
	if not await click_node("StartSameAsLast"): return finish()
	if app.screen != "page" or str(app.page.title) != today:
		return finish("Same as last time opens today (%s)" % app.page.get("title", ""))
	var ed := app.editor
	var row := line_of("Ring row")
	var lsit := line_of("L-sit")
	if row < 0 or ed.get_line(row) != "Ring row  3x12 @ +10kg" or ed.get_line(lsit) != "L-sit  15s, 12s, 12s":
		return finish("last time's lines and numbers are copied: %s" % JSON.stringify(ed.text))
	if not ed.is_planned(row) or not ed.is_planned(lsit) or ed.line_info(row).has("cmp"):
		fail("copied lines are planned (greyed, no margins)")
	if not app.status_label.text.contains("2 planned") or not app.status_label.text.begins_with("0 exercises"):
		fail("planned lines don't count yet: %s" % app.status_label.text)
	if not str(app.page.get("routine", "")) == "Pull day":
		fail("the routine name carries over: %s" % app.page.get("routine", ""))

	# --- Tab confirms a planned line as is, and moves to the next planned one
	await caret_end(row)
	await key(KEY_TAB)
	if ed.is_planned(row) or ed.get_caret_line() != lsit:
		fail("Tab confirms Ring row and moves to the next planned line (caret %d)" % ed.get_caret_line())
	if LogParse.total_text(ed.line_info(row)) != "36 · +10kg" or ed.line_info(row).get("cmp", {}).get("mark", "") != "same":
		fail("confirmed Ring row: 36 · +10kg, '=' vs last time: %s" % ed.line_info(row).get("cmp", {}))
	# --- editing confirms too; a longer hold than ever = ★ BEST
	ed.select(lsit, 0, lsit, ed.get_line(lsit).length())
	await type_text("L-sit  20s, 15s, 15s")
	if ed.is_planned(lsit) or ed.line_info(lsit).get("cmp", {}).get("mark", "") != "best":
		fail("edited L-sit is done and a new best: %s" % ed.line_info(lsit).get("cmp", {}))

	# --- part of a name + Tab: the name, and its rest shows up in the top bar
	await key(KEY_ENTER)
	await type_text("pis")
	var sug := ed.suggestion()
	if sug.get("text", "") != "Pistol squat":
		fail("'pis' suggests your Pistol squat first: %s" % sug)
	await key(KEY_TAB)
	var pl := ed.get_caret_line()
	if ed.get_line(pl) != "Pistol squat":
		fail("Tab finishes the name: %s" % ed.get_line(pl))
	var chip: Button = app.find_child("RestChip", true, false)
	var for_l: Label = app.find_child("RestFor", true, false)
	if not app.rest_fresh or chip.text != "REST 2:00" or for_l.text != "PISTOL SQUAT":
		fail("starting an exercise shows its rest (chip '%s', for '%s', fresh %s)" % [chip.text, for_l.text, app.rest_fresh])
	await key(KEY_UP, false, true)
	if chip.text != "REST 2:15" or app.rest_for(LogParse.key_of("Pistol squat")) != 135:
		fail("Alt+Up adds 15 s to this exercise's rest: %s" % chip.text)
	if not await click_node("RestMinus"): return finish()
	await click_node("RestPlus")
	if app.rest_for(LogParse.key_of("Pistol squat")) != 135:
		fail("- then + is back to 2:15")
	ed.grab_focus()
	await caret_end(pl)
	# --- Tab right after the name: last time's numbers
	if ed.suggestion().get("kind", "") != "numbers":
		fail("after a whole name Tab offers last time's numbers: %s" % ed.suggestion())
	await key(KEY_TAB)
	if ed.get_line(pl) != "Pistol squat  3x5/side" or LogParse.total_text(ed.line_info(pl)) != "15/side":
		fail("Tab fills '3x5/side' (15/side): %s" % ed.get_line(pl))
	# --- Enter after a set: the countdown starts (auto-start on), from this exercise's rest
	app.set_setting("rest_auto", true)
	await key(KEY_ENTER)
	await frames(2)
	if not app.rest_running or app.rest_left < 133 or app.rest_left > 135 or app.rest_fresh:
		fail("Enter after a set starts the rest countdown at 2:15 (running %s, left %d)" % [app.rest_running, app.rest_left])
	await click_node("RestChip")
	if app.rest_running:
		fail("clicking the chip stops the countdown")

	# --- LAST TIME on Ring row: both earlier sessions, newest first, and the best set
	ed.grab_focus()
	await caret_end(row)
	await frames(2)
	var rows: Array = app.find_child("LastBox", true, false).find_children("LastRow*", "", false, false)
	if rows.size() != 2:
		fail("LAST TIME lists the 2 earlier Ring row sessions (got %d)" % rows.size())
	var best: Label = app.find_child("LastBest", true, false)
	if best == null or not best.text.contains("12 reps") or not best.text.contains("+10kg"):
		fail("best set shown: %s" % (best.text if best != null else "none"))

	# --- block tags
	await caret_end(ed.get_line_count() - 1)
	await type_text("\n[co")
	await key(KEY_TAB)
	if line_of("[Core]") < 0:
		fail("'[co' + Tab = [Core]: %s" % JSON.stringify(ed.text))
	await type_text("Hollow hold  30, 25")
	var hh := line_of("Hollow hold")
	if LogParse.total_text(ed.line_info(hh)) != "55 s" or ed.line_info(hh).get("cmp", {}).get("mark", "") != "new":
		fail("Hollow hold counts seconds (catalog) and is new: %s" % LogParse.total_text(ed.line_info(hh)))

	# --- saved: no planned lines left, routine kept
	app.save_now()
	var text := LogStore.read_text(app.store.page_path(app.current_book(), app.store.page_entry(app.current_book(), str(app.page.id))))
	if text.contains("planned:") or not text.contains("routine: Pull day") or not text.contains("Pistol squat  3x5/side"):
		fail("saved page: %s" % text.left(300))
	if app.index.sessions(LogParse.key_of("Pistol squat")).size() != 2:
		fail("today's pistols are in the history now")
	finish()


func finish(why: String = "") -> void:
	if not why.is_empty():
		fail(why)
	print("LOG_WORKOUT_FAIL" if failed else "LOG_WORKOUT_PASS")
	quit(1 if failed else 0)
