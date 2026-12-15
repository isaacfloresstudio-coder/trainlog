extends SceneTree

## [Compound] groups and holds, written the way ring athletes often write them: consecutive lines under the
## tag are one group (a blank line / new tag ends it, any size); one bracket + one rest per group,
## the countdown only after the group's last exercise; "(16s hold)" = a pause on every rep
## (margin, held time, ▲ +2s hold vs last time, Tab fills it).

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
	var dir := OS.get_user_data_dir().path_join("compound_test_%d" % Time.get_ticks_usec())
	var s := LogStore.new(dir)
	s.load_all()
	var training: Dictionary = s.books.filter(func(b): return str(b.kind) == "journal")[0]
	var d1 := s.open_journal_day(training, "2020-01-06")
	d1.body = "Pistol Squat 5x1 (16s hold) @ +28kg"
	s.save_page(training, d1)
	var d2 := s.open_journal_day(training, "2020-01-08")
	d2.body = "[Compound]\nBack Lever Raises 2x2 (5s hold)\nInverted Deadlifts 2x4 (3s hold)\n\nBulgarian Ring Dips 2x5 (2s hold)\nFalse Grip Pull-ups 2x6 (2s hold)\nRTO Support (Wide) 2x20s\n\n[Legs]\nPistol Squat 5x1 (18s hold) @ +28kg\nHyper Extensions 3x6 (6s hold) @+4.5kg"
	s.save_page(training, d2)
	s.state.last_book = ""
	s.state.recent = []
	s.save_state()
	LogApp.root_override = dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(1400, 860)
	await frames(5)
	app.set_setting("rest_auto", true)
	app.open_page(training.id, str(d2.id))
	await frames(4)
	var ed := app.editor

	# --- groups
	var a: Dictionary = ed.line_info(1)
	var b: Dictionary = ed.line_info(4)
	if not a.has("group") or (a.group as Array) != [1, 2]:
		fail("Back Lever Raises + Inverted Deadlifts are one compound: %s" % a.get("group", "none"))
	if b.has("group") or ed.line_info(5).has("group"):
		fail("after a blank line, lines aren't a compound unless they get their own tag")
	if ed.line_info(9).has("group") or ed.line_info(10).has("group"):
		fail("lines under a new tag ([Legs]) aren't grouped")
	if ed.line_info(1).rest_key != ed.line_info(2).rest_key or ed.line_info(4).rest_key != LogParse.key_of("Bulgarian Ring Dips"):
		fail("one rest per group; ordinary lines keep their own")
	var orig := ed.text
	await set_text(orig.replace("[Legs]", "[Compound]"))
	if (ed.line_info(9).get("group", []) as Array) != [9, 10]:
		fail("a second [Compound] makes its own group: %s" % [ed.line_info(9).get("group", "none")])
	await set_text(orig.replace("Back Lever Raises 2x2 (5s hold)\n", "Back Lever Raises 2x2 (5s hold)\nHollow body 2x20s\n"))
	if (ed.line_info(1).get("group", []) as Array) != [1, 2, 3]:
		fail("a compound can be 3 long: %s" % [ed.line_info(1).get("group", "none")])
	await set_text(orig)
	if str(ed.line_info(4).get("cmp", {}).get("text", "")) != "new" or ed.line_info(0).block_sets != 4:
		fail("lines in a compound still get vs-last-time marks and count in the block: %s, %d" % [ed.line_info(4).get("cmp", {}), ed.line_info(0).block_sets])
	# --- holds in the margin, footer and vs last time
	if LogParse.total_text(ed.line_info(9)) != "5 · +28kg · 18s hold" or ed.line_info(9).get("cmp", {}).get("mark", "") != "best":
		fail("Pistol 18s hold vs 16s last time = best: %s %s" % [LogParse.total_text(ed.line_info(9)), ed.line_info(9).get("cmp", {})])
	if not app.status_label.text.contains("held"):
		fail("footer counts time held (holds + pauses): %s" % app.status_label.text)
	var held: int = ed.totals().seconds
	if held != 2 * 2 * 5 + 2 * 4 * 3 + 10 * 2 + 12 * 2 + 40 + 5 * 18 + 18 * 6:
		fail("held seconds = holds + reps x pause: %d" % held)

	# --- the rest timer: caret into the group shows the group, Enter mid-group doesn't rest
	ed.grab_focus()
	await caret_end(1)
	var chip: Button = app.find_child("RestChip", true, false)
	if app.rest_key != a.rest_key or str(chip.get_meta("rest_name", "")) != "Back Lever Raises + Inverted Deadlifts":
		fail("moving into a compound shows its rest: '%s'" % chip.get_meta("rest_name", ""))
	await key(KEY_ENTER)
	await frames(2)
	if app.rest_running:
		fail("Enter after the first exercise of a compound doesn't start the rest")
	ed.undo()
	await caret_end(2)
	await key(KEY_ENTER)
	await frames(2)
	if not app.rest_running or app.rest_key != a.rest_key:
		fail("Enter after the group's last exercise starts the group's rest (running %s)" % app.rest_running)
	await key(KEY_UP, false, true)
	if app.rest_for(a.rest_key) != 135:
		fail("Alt+Up changes the compound's rest (remembered): %d" % app.rest_for(a.rest_key))
	app.rest_toggle()
	ed.undo()

	# --- Tab: [comp -> [Compound]; a name -> last time's numbers with the hold
	await caret_end(ed.get_line_count() - 1)
	await type_text("\n\n[comp")
	await key(KEY_TAB)
	if line_of("[Compound]") < 0 or Array(ed.text.split("\n")).count("[Compound]") != 2:
		fail("'[comp' + Tab = [Compound]: %s" % JSON.stringify(ed.text.right(40)))
	await type_text("Pistol Squat")
	await key(KEY_TAB)
	if not ed.text.ends_with("Pistol Squat  5x1 (16s hold) @ +28kg"):
		fail("Tab fills last time's numbers including the hold: %s" % JSON.stringify(ed.text.right(50)))
	finish()


func set_text(t: String) -> void:
	app.editor.select_all()
	app.editor.insert_text_at_caret(t)
	await frames(4)


func finish(why: String = "") -> void:
	if not why.is_empty():
		fail(why)
	print("LOG_COMPOUND_FAIL" if failed else "LOG_COMPOUND_PASS")
	quit(1 if failed else 0)
