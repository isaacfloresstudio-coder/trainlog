extends SceneTree

## The shelf laid out like TapeDeck's library - real input.
## Shelf: click a book = select it (card shows its pages, screen stays SHELF); arrows move the
## selection; Enter / double-click / OPEN open it where you left off; a card row opens that page;
## the dashed + opens NEW BOOK; DELETE asks, then moves the book to .trash.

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


func click_at(p: Vector2, double := false, button := MOUSE_BUTTON_LEFT) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.double_click = double and pressed
		e.position = p
		e.global_position = p
		root.push_input(e, true)
		await process_frame


func click(name_or_text: String, double := false) -> bool:
	for b in app.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and (b.name == name_or_text or (b is Button and b.text == name_or_text)):
			var p: Vector2 = b.get_global_rect().get_center()
			await click_at(p)
			if double:
				await click_at(p, true)
			await frames(3)
			return true
	fail("no visible button '%s'" % name_or_text)
	return false


func key(code: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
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


func card_title() -> String:
	var t: Label = app.find_child("CardTitle", true, false)
	return t.text if t != null else ""


func run() -> void:
	# (its own parent: new libraries are made next to it)
	var dir := OS.get_user_data_dir().path_join("shelf_test_%d/Logbook" % Time.get_ticks_usec())
	var s := LogStore.new(dir)
	s.load_all()
	var nd := s.book_of_kind("routines")
	var a := s.create_page(nd, "Streetlights")
	a.body = "[Verse 1]\nStreetlights hum"
	s.save_page(nd, a)
	var b := s.create_page(nd, "Mile Markers")
	b.body = "Counting the miles"
	s.save_page(nd, b)
	s.state.last_book = ""
	LogApp.root_override = dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(1280, 800)
	await frames(5)
	app.show_shelf()
	await frames(4)

	# --- shelf: same pieces as TapeDeck's library
	for n in ["Bookcase", "ShelfCard", "SavedIn", "OpenFolder", "SwitchLibrary", "LibraryName", "Spine_Training", "Spine_Routines", "Spine_Notes"]:
		if app.find_child(n, true, false) == null:
			fail("shelf has %s" % n)
	if app.find_child("PICK UP WHERE YOU LEFT OFF", true, false) != null:
		fail("old side panels are gone")
	if not await click("Spine_Routines"): return finish()
	if app.screen != "shelf" or card_title() != "ROUTINES":
		return finish("a click selects the book and shows its card (%s, '%s')" % [app.screen, card_title()])
	if app.find_child("CardPage_Streetlights", true, false) == null or app.find_child("CardPage_Mile Markers", true, false) == null:
		fail("the card lists the book's pages")
	await key(KEY_LEFT)
	if card_title() != "PROGRESS":
		fail("Left picks the previous book (%s)" % card_title())
	await key(KEY_RIGHT)
	if card_title() != "ROUTINES":
		fail("Right picks the next book (%s)" % card_title())

	# a card row opens that page; back on the shelf, Enter reopens it (where you left off)
	if not await click("CardPage_Mile Markers"): return finish()
	if app.screen != "page" or str(app.page.title) != "Mile Markers":
		return finish("a card row opens the page (%s)" % app.page.get("title", ""))
	app.show_shelf()
	await frames(4)
	if card_title() != "ROUTINES":
		fail("the shelf comes back with the same book selected")
	await key(KEY_ENTER)
	if app.screen != "page" or str(app.page.title) != "Mile Markers":
		fail("Enter opens the book where you left off (%s)" % app.page.get("title", ""))
	app.show_shelf()
	await frames(4)
	if not await click("Spine_Routines", true): return finish()
	if app.screen != "page" or str(app.page.title) != "Mile Markers":
		fail("double-clicking a book opens it (%s / %s)" % [app.screen, app.page.get("title", "")])
	app.show_shelf()
	await frames(4)
	if not await click("CardOpen"): return finish()
	if app.screen != "page":
		fail("OPEN opens the book")
	app.show_shelf()
	await frames(4)

	# Training / Notes: no DELETE, Delete does nothing. Programs: + makes one, DELETE asks first.
	var case_node: LogBookcase = app.find_child("Bookcase", true, false)
	if case_node.plank_labels.values() != ["PROGRAMS"] or case_node.plank_ys.size() < 2:
		fail("programs stand on their own labelled shelf: %s" % [case_node.plank_labels])
	var prog_spine: Control = app.find_child("Spine_Routines", true, false)
	var train_spine: Control = app.find_child("Spine_Training", true, false)
	if prog_spine.position.y <= train_spine.position.y:
		fail("the PROGRAMS shelf is below Training + Notes")
	if not await click("Spine_Training"): return finish()
	if app.find_child("CardDelete", true, false) != null:
		fail("Training has no DELETE")
	await key(KEY_DELETE)
	if app.store.books.size() != 4 or app.overlay != null and is_instance_valid(app.overlay):
		fail("Delete doesn't delete Training")
	if not await click("AddBook"): return finish()
	var bt: LineEdit = app.find_child("BookTitle", true, false)
	if bt == null:
		return finish("+ opens NEW PROGRAM")
	await type_text("Ring Cycle")
	await key(KEY_ENTER)
	await frames(3)
	var rc := app.current_book()
	if str(rc.get("title", "")) != "Ring Cycle" or str(rc.kind) != "routines":
		return finish("NEW PROGRAM makes a program book: %s" % rc.get("title", ""))
	app.show_shelf()
	await frames(4)
	if not await click("Spine_Ring Cycle"): return finish()
	if not await click("CardDelete"): return finish()
	if not await click("ConfirmDelete"): return finish()
	if not app.store.find_book(rc.id).is_empty():
		fail("DELETE (confirmed) removes the program")
	var lib_name: Label = app.find_child("LibraryName", true, false)
	if lib_name.text != "LOGBOOK":
		fail("the shelf shows the library's name (its folder until named): %s" % lib_name.text)

	# SWITCH LIBRARY: name this one, make a new one for someone else, come back
	if not await click("SwitchLibrary"): return finish()
	var name_edit: LineEdit = app.find_child("LibraryNameEdit", true, false)
	if name_edit == null:
		return finish("SWITCH LIBRARY opens the libraries dialog")
	name_edit.grab_focus()
	await type_text("Isaac")
	if str(app.store.state.get("library_name", "")) != "Isaac":
		fail("naming this library: %s" % app.store.state.get("library_name", ""))
	var who: LineEdit = app.find_child("NewLibraryName", true, false)
	who.grab_focus()
	await type_text("Maya")
	if not await click("NewLibraryCreate"): return finish()
	await frames(4)
	if not app.store.root.ends_with("Logbook - Maya") or app.library_name() != "Maya's Logbook":
		return finish("CREATE opens Maya's new library: %s / %s" % [app.store.root, app.library_name()])
	if app.store.books.map(func(x): return x.title) != ["Training", "Notes", "Progress", "Routines"] or not app.index.sessions(LogParse.key_of("Ring row")).is_empty():
		fail("a new library starts with its own three books and no history")
	if app.find_child("Welcome", true, false) == null:
		fail("a new person's library asks the welcome questions")
	app.close_overlay()
	app.open_library(dir)
	await frames(4)
	if app.store.root != dir or app.library_name() != "Isaac" or app.store.book_of_kind("routines").pages.size() < 3:
		fail("switching back opens the first library again (%s, %s)" % [app.store.root, app.library_name()])

	finish()


func finish(why: String = "") -> void:
	if not why.is_empty():
		fail(why)
	print("LOG_SHELF_FAIL" if failed else "LOG_SHELF_PASS")
	quit(1 if failed else 0)
