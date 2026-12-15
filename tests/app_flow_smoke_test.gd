extends SceneTree

## End-to-end with real input (mouse clicks + typed keys pushed into the viewport):
## new book -> Ctrl+N page -> type title + a workout -> margins/totals -> autosave -> back -> Ctrl+K jump ->
## caret restored -> Ctrl+J scratch -> delete page to .trash -> everything still on disk.

var app: LogApp
var failed := false
var root_dir := ""


func fail(what: String) -> void:
	failed = true
	push_error("FAIL: " + what)
	print("FAIL: ", what)


func _initialize() -> void:
	run.call_deferred()


func frames(n: int = 3) -> void:
	for i in n:
		await process_frame


func visible_buttons() -> Array:
	return app.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion())


func click_at(pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e, true)
		await process_frame
	await frames(2)


func click_node(node_name: String) -> bool:
	var n: Control = app.find_child(node_name, true, false)
	if n == null or not n.is_visible_in_tree():
		fail("no visible %s" % node_name)
		return false
	await click_at(n.get_global_rect().get_center())
	await frames(2)
	return true


func click(text: String) -> bool:
	for b in visible_buttons():
		if b is Button and (b.text == text or b.text.begins_with(text + "   ")):
			await click_at(b.get_global_rect().get_center())
			return true
	fail("no visible button '%s' (have: %s)" % [text, visible_buttons().map(func(b): return b.text if b is Button else b.name)])
	return false



## Opens the page's "..." menu with a real click and picks the item whose text starts with `text`.
func menu_pick(text: String) -> bool:
	if not await click_node("PageMenu"):
		return false
	var menu: PopupMenu = app.find_child("PageMenuPopup", true, false)
	for i in menu.item_count:
		if menu.get_item_text(i).begins_with(text):
			var id := menu.get_item_id(i)
			menu.hide()
			menu.id_pressed.emit(id)
			await frames(3)
			return true
	fail("no '%s' in the page menu" % text)
	return false

func key(code: int, ctrl := false, unicode := 0) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = unicode if pressed else 0
		e.ctrl_pressed = ctrl
		e.pressed = pressed
		root.push_input(e)
	await process_frame


func type_text(text: String) -> void:
	for ch in text:
		if ch == "\n":
			await key(KEY_ENTER)
		else:
			var code := OS.find_keycode_from_string(ch.to_upper()) if ch != " " else KEY_SPACE
			await key(code, false, ch.unicode_at(0))
	await frames(2)


func run() -> void:
	root_dir = OS.get_user_data_dir().path_join("app_flow_%d" % Time.get_ticks_usec())
	LogApp.root_override = root_dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(4)
	if app.screen != "shelf":
		return finish("fresh library opens on the shelf (got %s)" % app.screen)

	# Training and Notes are one each (no DELETE); + makes a new PROGRAM
	if not await click_node("Spine_Training"): return finish()
	if app.find_child("CardDelete", true, false) != null:
		fail("Training can't be deleted")
	if not await click_node("AddBook"): return finish()   # the dashed + on the PROGRAMS shelf
	await type_text("Night Drive")
	await key(KEY_ENTER)
	await frames(3)
	var book := app.current_book()
	if app.screen != "book" or str(book.get("title", "")) != "Night Drive" or str(book.kind) != "routines":
		return finish("+ -> typed title -> Enter opens the new program (screen %s, %s)" % [app.screen, book.get("kind", "")])

	# Ctrl+N -> page with the title selected; type it, Enter -> editor
	await key(KEY_N, true)
	await frames(3)
	if app.screen != "page" or not app.title_edit.has_focus():
		return finish("Ctrl+N opens a new page with the title focused")
	await type_text("Streetlights")
	await key(KEY_ENTER)
	await frames(3)
	if not app.editor.has_focus():
		fail("Enter in the title moves to the page")
	if not FileAccess.file_exists(str(book.folder).path_join("Streetlights.md")):
		fail("title rename saved the file as Streetlights.md: %s" % DirAccess.get_files_at(str(book.folder)))

	await type_text("[Pull]\nRing row 3x12 @ +10kg\nL-sit 12s, 10s")
	await frames(2)
	var row: Dictionary = app.editor.line_info(1)
	if row.get("total", 0) != 36 or LogParse.total_text(row) != "36 · +10kg":
		fail("left margin for 'Ring row 3x12 @ +10kg' = 36 · +10kg: %s" % LogParse.total_text(row))
	if app.editor.line_info(0).get("block_sets", 0) != 5:
		fail("the [Pull] tag counts its block's sets (5): %s" % app.editor.line_info(0))
	if not app.status_label.text.begins_with("2 exercises  ·  5 sets  ·  36 reps  ·  22 s held"):
		fail("footer totals: %s" % app.status_label.text)
	var last_name: Label = app.find_child("LastName", true, false)
	if last_name == null or last_name.text != "L-SIT":
		fail("LAST TIME follows the exercise on the caret line: %s" % (last_name.text if last_name != null else "none"))
	await create_timer(0.7).timeout
	var text := LogStore.read_text(str(book.folder).path_join("Streetlights.md"))
	if not text.contains("[Pull]\nRing row 3x12 @ +10kg\nL-sit 12s, 10s"):
		fail("autosave wrote the workout: %s" % text.right(60))
	if app.saved_label.text != "SAVED":
		fail("status shows SAVED")

	# Settings: typewriter font applies now and persists
	await key(KEY_COMMA, true)
	await frames(2)
	if not await click("TYPEWRITER"): return finish()
	await key(KEY_ESCAPE)
	await frames(2)
	if app.editor.get_theme_font("font").resource_path != LogUI.WRITE_FONTS.typewriter[1]:
		fail("typewriter font applied to the page")
	if not LogStore.read_text(root_dir.path_join(".logbook/state.json")).contains("\"font\": \"typewriter\""):
		fail("font setting saved")
	await create_timer(0.6).timeout

	# Esc -> book (row visible) -> shelf
	await key(KEY_ESCAPE)
	await frames(3)
	if app.screen != "book" or app.find_children("Page_Streetlights", "", true, false).is_empty():
		fail("Esc returns to the book listing the page")
	await key(KEY_ESCAPE)
	await frames(3)
	if app.screen != "shelf":
		fail("Esc again returns to the shelf")

	# Ctrl+K jump, caret restored at the end of the text
	await key(KEY_K, true)
	await frames(2)
	await type_text("street")
	await key(KEY_ENTER)
	await frames(4)
	if app.screen != "page" or str(app.page.title) != "Streetlights":
		return finish("Ctrl+K 'street' Enter opens Streetlights")
	if app.editor.get_caret_line() != app.editor.get_line_count() - 1:
		fail("caret restored to where you left it (last line): %d" % app.editor.get_caret_line())
	if app.editor.get_theme_font("font").resource_path != LogUI.WRITE_FONTS.typewriter[1]:
		fail("font setting survives reopening the page")

	# Ctrl+J -> the quick page in Notes
	await key(KEY_J, true)
	await frames(3)
	if str(app.current_book().get("id", "")) != LogStore.SCRAPS_ID or str(app.current_book().title) != "Notes":
		fail("Ctrl+J opens Notes' quick page")
	await type_text("buy chalk")
	await key(KEY_S, true)
	if not LogStore.read_text(str(app.current_book().folder).path_join("Scratch.md")).contains("buy chalk"):
		fail("Ctrl+S saves Scratch")

	# Delete a page: two clicks, file moves to .trash
	var n_before: int = book.pages.size()
	var sl_id: String = book.pages.filter(func(e): return str(e.file) == "Streetlights.md")[0].id
	app.open_page(book.id, sl_id)
	await frames(3)
	if not await menu_pick("Delete page"): return finish()
	if not await click("DELETE PAGE"): return finish()
	await frames(3)
	if app.screen != "book" or book.pages.size() != n_before - 1:
		fail("delete returns to the book, one page fewer")
	if DirAccess.get_files_at(root_dir.path_join(".trash/Night Drive")).size() != 1:
		fail("deleted page is in .trash")

	# Reload from disk: books + quick-page text survive
	var again := LogStore.new(root_dir)
	again.load_all()
	if again.books.map(func(b): return b.title) != ["Training", "Notes", "Progress", "Routines", "Night Drive"]:
		fail("shelf on disk: %s" % [again.books.map(func(b): return b.title)])
	finish()


func finish(why: String = "") -> void:
	if not why.is_empty():
		fail(why)
	print("LOG_APP_FLOW_FAIL" if failed else "LOG_APP_FLOW_PASS")
	quit(1 if failed else 0)
