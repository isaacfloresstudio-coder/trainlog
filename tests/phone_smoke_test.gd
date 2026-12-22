extends SceneTree

## Phone layout (AppPhone.simulate - the same code paths as the Android build, at a phone's
## 400 x 860 logical size): no screen or dialog runs off the right edge, the back gesture steps
## back, and on the phone OPEN FOLDER and the display-size setting are hidden.
## TrainLog: the key bar types x , @ kg at the caret and the rest timer sits on it; LAST TIME is a sheet.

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


## Every visible control ends inside the window (deepest offenders only).
func fits(where: String) -> void:
	await frames(4)
	var vw: float = root.get_visible_rect().size.x
	var out: Array = []
	_walk(app, vw, out)
	if not out.is_empty():
		fail("%s fits a phone: %s" % [where, ", ".join(out.slice(0, 4))])


func _walk(n: Node, vw: float, out: Array) -> void:
	var child_over := false
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree() and c.get_global_rect().end.x > vw + 2.0:
			child_over = true
		_walk(c, vw, out)
	if not child_over and n is Control and n.is_visible_in_tree() and n.get_global_rect().end.x > vw + 2.0:
		out.append("%s (%s, ends at %d)" % [n.name, n.get_class(), n.get_global_rect().end.x])


func tap(node: Control) -> void:
	var at := node.get_global_rect().get_center()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		root.push_input(e, true)
		await frames(1)
	await frames(2)


func run() -> void:
	var dir := OS.get_user_data_dir().path_join("phone_test")
	if DirAccess.dir_exists_absolute(dir):
		OS.move_to_trash(dir)
	LogApp.root_override = dir
	AppPhone.simulate = true
	root.size = Vector2i(400, 860)
	app = preload("res://scenes/app.tscn").instantiate()
	app.scale_forced = 1.0
	app.forced_size = Vector2(400, 860)
	root.add_child(app)
	await frames(6)
	if root.get_visible_rect().size.x > 420:
		fail("the test window is phone-sized (%s)" % root.get_visible_rect().size)
	await fits("the shelf")
	if app.find_children("*", "Button", true, false).any(func(b): return b.is_visible_in_tree() and str(b.text).begins_with("OPEN FOLDER")):
		fail("no OPEN FOLDER on a phone")
	var today_btn: Control = app.find_child("ShelfToday", true, false)
	if today_btn == null or not today_btn.is_visible_in_tree():
		fail("the phone shelf has TODAY on its top bar (not in MORE)")
	# SEND on a phone asks which book (no card says which is selected)
	app.find_child("ShelfSend", true, false).pressed.emit()
	await frames(3)
	if app.find_child("SendDialog", true, false) == null:
		fail("SEND on a phone opens the book chooser")
	else:
		await fits("the SEND chooser")
	app.close_overlay()
	app.settings_dialog()
	await fits("settings")
	var done: Control = app.find_child("SettingsDone", true, false)
	if done == null or not done.is_visible_in_tree() or done.get_global_rect().end.y > root.get_visible_rect().size.y:
		fail("settings' DONE is on screen without scrolling (%s)" % (done.get_global_rect() if done != null else "none"))
	var small: Array = app.overlay.find_children("Setting_*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and b.size.y < LogUI.TOUCH - 0.5)
	if not small.is_empty():
		fail("settings choices are >= 44 px tall on a phone: %s %s" % [small[0].name, small[0].size])
	if app.find_children("Setting_ui_scale*", "Button", true, false).any(func(b): return b.is_visible_in_tree()):
		fail("no display-size choice on a phone (it always fits the screen)")
	app.close_overlay()
	app.book_dialog({})
	await fits("the new-book dialog")
	app.close_overlay()
	app.find_dialog()
	await fits("the find box")
	var q: LineEdit = app.find_child("FindQuery", true, false)
	q.text = "a"
	q.text_changed.emit("a")
	await frames(3)
	for b in app.overlay.find_children("*", "Button", true, false):
		if b.has_meta("act") and b.is_visible_in_tree():
			if b.size.y < LogUI.TOUCH - 0.5:
				fail("find rows are >= 44 px tall (%s)" % b.size)
			var right: Label = b.get_child(0).get_child(1)
			if right.size.x + 0.5 < right.get_minimum_size().x or right.get_global_rect().end.x > b.get_global_rect().end.x + 0.5:
				fail("a find row's right label is cut: '%s'" % right.text)
			break
	app.close_overlay()
	var training: Dictionary = app.store.books.filter(func(b): return str(b.kind) == "journal")[0]
	var today := Time.get_date_string_from_system()
	app.new_workout_dialog(training, today)
	await fits("the new-workout dialog")
	app.close_overlay()
	var day := app.store.open_journal_day(training, today)
	day.body = "[Compound] 5x1\nMuscle-up 1\nL-sit RTO support 5s\nBulgarian ring dip 1 (5s hold)\n\n[Pull]\nFront lever adv tuck  5x10s\nRing row  3x12 @ +12.5kg  t3-1-1\nRing pull-up  8, 8, 6f\nRing dip 3x10 +10kg"
	app.store.save_page(training, day)
	app.index.invalidate(str(day.id))
	app.open_page(training.id, str(day.id))
	await fits("a training day")
	# the margin is narrow enough that a typical set line fits on one line, and its totals aren't cut
	var pe: LogWorkoutEdit = app.editor
	if pe.get_gutter_width(0) > LogWorkoutEdit.PHONE_GUTTER_MAX:
		fail("the phone margin stays narrow (%d)" % pe.get_gutter_width(0))
	for i in pe.get_line_count():
		if pe.get_line(i) in ["Ring dip 3x10 +10kg", "Ring pull-up  8, 8, 6f", "Front lever adv tuck  5x10s"] and pe.get_line_wrap_count(i) > 0:
			fail("'%s' fits on one line on a phone" % pe.get_line(i))
		var mt: Array = pe.margin_text(i)
		var mf := pe.get_theme_font("font")
		var mfs := maxi(12, pe.get_theme_font_size("font_size") - 6)
		if not str(mt[0]).is_empty() and pe._fit(mf, str(mt[0]), mfs, pe.get_gutter_width(0) - 17.0) != str(mt[0]):
			fail("margin '%s' fits the phone margin uncut" % mt[0])
	if app.find_child("PageHead", true, false) != null:
		fail("no page heading on a phone training day (the date is in the top bar)")
	for k in app.find_children("Key_*", "Button", true, false):
		if k.size.x < LogUI.TOUCH - 0.5 or k.size.y < LogUI.TOUCH - 0.5:
			fail("key %s is >= 44 x 44 (%s)" % [k.name, k.size])
	for n in ["RestMinus", "RestPlus"]:
		var rb: Control = app.find_child(n, true, false)
		if rb.size.x < LogUI.TOUCH - 0.5 or rb.size.y < LogUI.TOUCH - 0.5:
			fail("%s is >= 44 x 44 (%s)" % [n, rb.size])
	var bar: Control = app.find_child("KeyBar", true, false)
	if bar == null or not bar.is_visible_in_tree():
		fail("a training day has the key bar on a phone")
	elif app.find_child("RestChip", true, false) == null or not bar.is_ancestor_of(app.find_child("RestChip", true, false)):
		fail("the rest timer sits on the key bar")
	if app.show_last or app.find_child("LastSide", true, false) != null:
		fail("LAST TIME starts closed on a phone")
	# type with the key bar: Ring dip 3 x 10 @ +5 kg
	var ed: LogWorkoutEdit = app.editor
	ed.set_caret_line(ed.get_line_count() - 1)
	ed.set_caret_column(ed.get_line(ed.get_line_count() - 1).length())
	ed.insert_text_at_caret("\nRing dip  3")
	await tap(app.find_child("Key_x", true, false))
	ed.insert_text_at_caret("10")
	await tap(app.find_child("Key_at", true, false))
	ed.insert_text_at_caret("+5")
	await tap(app.find_child("Key_kg", true, false))
	if ed.get_line(ed.get_caret_line()) != "Ring dip  3x10 @ +5kg":
		fail("key bar typing: '%s'" % ed.get_line(ed.get_caret_line()))
	if str(ed.line_info(ed.get_caret_line()).get("type", "")) != "exercise" or int(ed.line_info(ed.get_caret_line()).get("total", 0)) != 30:
		fail("the key-bar line parses (3x10 = 30): %s" % ed.line_info(ed.get_caret_line()))
	await tap(app.find_child("LastTimeButton", true, false))
	await frames(4)
	var side: Control = app.find_child("LastSide", true, false)
	if side == null or not side.is_visible_in_tree():
		fail("LAST TIME opens as a sheet")
	else:
		await fits("the LAST TIME sheet")
		if app.editor.size.y < 120:
			fail("the page keeps room beside the sheet (%d)" % app.editor.size.y)
	app.open_history()
	await fits("history")
	app.open_exercise("")
	await fits("the exercise list")
	app.open_exercise(LogParse.key_of("Ring row"))
	await fits("one exercise")
	app.open_book(LogStore.PROGRESS_ID)
	await fits("progress")
	app.open_book(training.id)
	await fits("the training calendar")
	var dayb: Control = app.find_child("Day_" + today, true, false)
	if dayb == null or dayb.size.x < LogUI.TOUCH - 0.5 or dayb.size.y < LogUI.TOUCH - 0.5:
		fail("calendar days are >= 44 x 44 on a phone (%s)" % (dayb.size if dayb != null else "none"))
	var jl: Control = app.find_child("JournalList", true, false)
	if jl == null or jl.size.y < 100:
		fail("the workout list shows under the calendar (%s)" % (jl.size if jl != null else "none"))
	var jt: Control = app.find_child("JournalToday", true, false)
	if jt == null or not jt.is_visible_in_tree():
		fail("TODAY stays on the calendar's top bar on a phone")
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)
	if app.screen != "shelf":
		fail("back from a book goes to the shelf (%s)" % app.screen)

	AppPhone.simulate = false
	print("PHONE_FAIL" if failed else "PHONE_PASS")
	quit(1 if failed else 0)
