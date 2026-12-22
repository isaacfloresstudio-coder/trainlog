extends SceneTree

## The UX-audit flows with real input (clicks pushed at a control's centre):
##   - a new day: the last page was yesterday's training day -> TrainLog opens TODAY
##   - the rest timer runs on the clock: moving the clock on (as a sleeping phone does) finishes it
##   - SEND writes <Book>.logbook into the export folder (an override - never Documents), a second
##     SEND replaces it; the shelf's right-click menu has Send; IMPORT starts in Downloads
##   - EDIT BOOK has no EXPORT / DELETE; an empty Training card makes TODAY the gold button
##   - the page's "..." joins MORE in a narrow window (never two overflow buttons)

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


func click_node(n: String, button := MOUSE_BUTTON_LEFT) -> bool:
	var b: Control = app.find_child(n, true, false)
	if b == null or not b.is_visible_in_tree():
		fail("no visible %s" % n)
		return false
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = b.get_global_rect().get_center()
		e.global_position = e.position
		root.push_input(e, true)
		await process_frame
	await frames(3)
	return true


func start_app(dir: String) -> void:
	if app != null:
		app.queue_free()
		await frames(2)
	LogApp.root_override = dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(1280, 800)
	await frames(6)


func run() -> void:
	var base := OS.get_user_data_dir().path_join("ux_flow_%d" % Time.get_ticks_usec())
	var dir := base.path_join("lib")
	var today := Time.get_date_string_from_system()
	var yesterday := LogIndex.add_days(today, -1)

	# --- an empty library: the Training card's TODAY is the gold primary (no OPEN)
	await start_app(dir)
	var training := app.store.book_of_kind("journal")
	app.shelf_select(str(training.id))
	await frames(2)
	if app.find_child("CardOpen", true, false) != null:
		fail("an empty Training card has no OPEN (TODAY does it)")
	var add: Button = app.find_child("CardNewPage", true, false)
	if add == null or add.text != "TODAY" or add.get_index() != 0:
		fail("an empty Training card starts with TODAY")

	# --- yesterday was the last page written: a new day opens TODAY
	var y := app.store.open_journal_day(training, yesterday)
	y.body = "[Pull]\nRing row  3x12 @ +10kg"
	app.store.save_page(training, y)
	app.open_page(str(training.id), str(y.id))
	await frames(2)
	app.store.save_state()
	await start_app(dir)
	if app.screen != "book" or app.find_child("NewWorkout", true, false) == null:
		return finish("a new day opens Training with TODAY's start dialog (screen %s)" % app.screen)
	if not await click_node("StartBlank"): return finish()
	if app.screen != "page" or LogIndex.page_date(app.page) != today:
		return finish("START FROM > Blank page opens today's page (%s)" % app.page.get("title", ""))
	app.editor.insert_text_at_caret("Ring dip  3x8")
	app.save_now()
	await frames(2)
	# ... and today's page is kept when TrainLog opens again the same day
	await start_app(dir)
	if app.screen != "page" or LogIndex.page_date(app.page) != today:
		fail("the same day reopens today's page (%s %s)" % [app.screen, app.page.get("title", "")])

	# --- rest timer: started with a click, finished by the clock (a phone asleep for 3 minutes)
	if app.screen != "page":
		app.open_page(str(training.id), str(app.store.journal_entry(training, today).id))
		await frames(3)
	if not await click_node("RestChip"): return finish()
	if not app.rest_running or app.rest_left < 100:
		fail("clicking REST starts the countdown (%s, %d)" % [app.rest_running, app.rest_left])
	app.rest_clock_offset += 30.0
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)   # (back in front)
	await frames(2)
	if not app.rest_running or app.rest_left > 91 or app.rest_left < 88:
		fail("30 s later by the clock, 30 s less rest (left %d)" % app.rest_left)
	app.rest_clock_offset += 180.0
	await create_timer(1.2).timeout   # (one timer tick)
	await frames(2)
	if app.rest_running or app.rest_left != 0:
		fail("the clock ran past the end: rest is over (running %s, left %d)" % [app.rest_running, app.rest_left])
	if not app.find_children("Flash", "Label", true, false).any(func(l): return str(l.text).begins_with("Rest's up")):
		fail("rest's end is announced")
	app.rest_clock_offset = 0.0

	# --- narrow window: the page's "..." joins MORE (one overflow button)
	root.size = Vector2i(640, 480)
	await frames(6)
	var pm: Button = app.find_child("PageMenu", true, false)
	var more: Button = app.find_child("TopMore", true, false)
	if pm.is_visible_in_tree() and more.is_visible_in_tree():
		fail("narrow: MORE and ... never side by side")
	if not more.is_visible_in_tree():
		fail("narrow: MORE holds the overflow")
	else:
		await click_node("TopMore")
		var menu: PopupMenu = more.get_child(0)
		var texts: Array = []
		for i in menu.item_count:
			texts.append(menu.get_item_text(i))
		if not texts.has("History") or not texts.has("Delete page..."):
			fail("narrow: MORE has the page's items too: %s" % [texts])
		menu.hide()
	root.size = Vector2i(1280, 800)
	await frames(6)

	# --- SEND (top bar) into the override folder, twice = one file, replaced
	var out := base.path_join("exports")
	LogApp.send_dir_override = out
	app.show_shelf()
	await frames(3)
	var program := app.store.book_of_kind("routines")
	app.shelf_select(str(program.id))
	await frames(2)
	if not await click_node("ShelfSend"): return finish()
	var file := out.path_join(LogStore.safe_name(str(program.title)) + ".logbook")
	if not FileAccess.file_exists(file):
		return finish("SEND writes %s" % file)
	var p := app.store.create_page(program, "Upper")
	p.body = "[Push]\nRing dip  3x8"
	app.store.save_page(program, p)
	var size_before := FileAccess.get_file_as_bytes(file).size()
	if not await click_node("ShelfSend"): return finish()
	var files := DirAccess.get_files_at(out)
	if files.size() != 1 or FileAccess.get_file_as_bytes(file).size() <= size_before:
		fail("a second SEND replaces the file (files %s)" % [files])
	if not app.find_children("Flash", "Label", true, false).any(func(l): return str(l.text).begins_with("Sent ")):
		fail("SEND says where the file went")
	# right-click a book: Send is in its menu
	if not await click_node("Spine_" + str(program.title), MOUSE_BUTTON_RIGHT): return finish()
	var bm: PopupMenu = app.find_child("BookMenu", true, false)
	if bm == null:
		fail("right-click a book opens its menu")
	else:
		var items: Array = []
		for i in bm.item_count:
			items.append(bm.get_item_text(i))
		if not items.has("Send (.logbook file)") or not items.has("Edit..."):
			fail("the book menu has Edit... and Send: %s" % [items])
		bm.hide()
	LogApp.send_dir_override = ""
	var dl := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if not dl.is_empty() and DirAccess.dir_exists_absolute(dl) and LogApp.import_start_dir() != dl:
		fail("IMPORT starts in Downloads (%s)" % LogApp.import_start_dir())

	# --- EDIT on the card: EDIT BOOK, no EXPORT, no DELETE
	if not await click_node("CardEdit"): return finish()
	var labels: Array = app.overlay.find_children("*", "Label", true, false).map(func(l): return l.text)
	var buttons: Array = app.overlay.find_children("*", "Button", true, false).map(func(b): return b.text)
	if not labels.has("EDIT BOOK"):
		fail("the card's EDIT opens EDIT BOOK: %s" % [labels.slice(0, 3)])
	if buttons.any(func(t): return str(t).begins_with("EXPORT") or str(t).begins_with("DELETE")):
		fail("EDIT BOOK has no EXPORT / DELETE: %s" % [buttons])
	app.close_overlay()
	finish()


func finish(why: String = "") -> void:
	if not why.is_empty():
		fail(why)
	LogApp.send_dir_override = ""
	print("UX_FLOW_FAIL" if failed else "UX_FLOW_PASS")
	quit(1 if failed else 0)
