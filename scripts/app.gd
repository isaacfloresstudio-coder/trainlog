class_name LogApp
extends Control

## TrainLog main window: SHELF -> BOOK -> PAGE with a sidebar of books/pages on book and page
## screens (Ctrl+\\), the New/Edit Book dialog and the Ctrl+K find box.
## Opens on the page you were last writing. Saves automatically (0.4 s after typing stops, and
## whenever you leave a page, the window loses focus or closes).
##
## Shortcuts: Ctrl+N new page (in Training: today's workout), Ctrl+K find anything,
## Ctrl+J jot in Scratch, Ctrl+R LAST TIME panel, Alt+Up/Down rest time, Ctrl+, settings,
## Ctrl+H page history, Ctrl+Shift+F search every book, F11 focus mode, Esc back, Ctrl+S save now.
## Opening an .logbook file with TrainLog imports it.
## Dev args (after --): --log-root=<dir>  --screen=shelf|book|book:<title>|page|newbook|jump|settings|settings-sync|focus  --shot=<png>
##   --sync-local (sync only on 127.0.0.1, any free port: screenshots)  --sync-user=<dir> (pair files there, not user://)

const SAVE_DELAY := 0.4
const SNAPSHOT_EVERY_MS := 10 * 60 * 1000
## rest_auto: start the rest timer by itself after each set (default: on for phones, off on desktop).
const UPDATE_REPO := "trainlog"   # GitHub repo checked by Settings > ABOUT > UPDATES
const DEFAULT_SETTINGS := {"check_updates": false, "font": "sans", "size": 20, "units": "kg", "rest_auto": false, "rest_default": 120, "ui_scale": 0.0, "sidebar": true,
	"bw_kg": 0.0, "height_cm": 0.0, "sex": "", "ratio": "exact", "style": ""}
const STYLES := {"rings": "RINGS / CALISTHENICS", "gym": "GYM", "power": "POWERLIFTING", "mix": "A MIX"}
const REST_STEP := 15
## Display sizes offered (0 = AUTO: follow Windows' display scaling, e.g. 200% on a 4K/QHD+ laptop).
const UI_SCALES := [1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
const BASE_SIZE := Vector2(1280, 800)   # logical window size at 100%
const MIN_SIZE := Vector2(640, 480)    # small enough to snap TrainLog to half a 200% screen
## Tests set this before adding the app so it never touches the real Documents/Logbook.
static var root_override := ""

var store: LogStore
var index: LogIndex            # every exercise you've logged (LAST TIME, margins, Tab)
var screen := "shelf"
var book_id := ""
var page: Dictionary = {}      # the open page (LogStore.load_page) while screen == "page"
var dirty := false
var focus_writing := false
var show_last := true          # the LAST TIME panel beside the page (Ctrl+R)
var side_tab := "last"         # what that panel shows: "last" (LAST TIME) or "ref" (REFERENCE, Ctrl+E)
var delete_armed := ""         # "page" / "book" while a delete waits for its second click
var drag_page := ""
var shelf_book := ""           # the book selected on the shelf (its card shows on the right)
var shelf_card: VBoxContainer  # the shelf's card holder while screen == "shelf"
var last_snapshot_ms := 0
var journal_month := ""       # "yyyy-mm" shown in a training book's calendar
var journal_pick := ""        # "book_id|yyyy-mm-dd": the logged day previewed under the calendar
var exercise_key := ""         # the stats screen's exercise ("" = all exercises)
var exercise_from := {}        # where Esc goes back to from stats
var exercise_via_list := false # this exercise was opened from the list (Esc = the list)
var progress_days := 7         # PROGRESS window: 7 or 28 days
var progress_notes := false    # a weekly Progress page is open for writing notes (else read-only)
# Rest timer (top bar on workout pages). Rest is remembered per exercise (state.rest[key]).
var rest_key := ""             # the exercise the chip is showing
var rest_left := 0             # seconds left while counting down
var rest_end := 0.0            # wall-clock time (unix s) the countdown ends: survives a sleeping phone
var rest_clock_offset := 0.0   # tests move the clock forward
var rest_running := false
var rest_fresh := false        # a new exercise just started: the chip is highlighted
var rest_timer := Timer.new()

var save_timer := Timer.new()
var root_box: VBoxContainer
var overlay: Control
var editor: LogWorkoutEdit
var title_edit: LineEdit
var last_box: VBoxContainer
var status_label: Label
var saved_label: Label
var ui_scale := 1.0
var scale_forced := 0.0        # --ui-scale=<f> (screenshots/tests)
var forced_size := BASE_SIZE   # --size=<w>x<h> logical window size with --ui-scale
var sync: LogSync              # Wi-Fi sync with the phone / the PC (scripts/app_sync.gd)
var _rebuild_pending := false  # a sync changed files while a dialog was open: rebuild once it closes


func _ready() -> void:
	if AppPhone.is_phone():
		get_tree().node_added.connect(func(n: Node): _touch_scroll_through.call_deferred(n))
	LogUI.init_fonts()
	theme = Theme.new()
	theme.default_font = LogUI.body_font
	LogUI.style_menus(theme)
	get_window().title = "TrainLog"
	get_tree().set_auto_accept_quit(false)
	var bg := ColorRect.new()
	bg.color = LogUI.WOOD_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	root_box = LogUI.vbox(0)
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root_box)
	save_timer.one_shot = true
	save_timer.wait_time = SAVE_DELAY
	save_timer.timeout.connect(save_now)
	add_child(save_timer)
	rest_timer.wait_time = 1.0
	rest_timer.timeout.connect(_rest_tick)
	add_child(rest_timer)

	var root_dir := root_override if not root_override.is_empty() else last_library()
	var start := ""
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--log-root="):
			root_dir = a.trim_prefix("--log-root=")
		elif a.begins_with("--screen="):
			start = a.trim_prefix("--screen=")
		elif a.begins_with("--shot="):
			shot = a.trim_prefix("--shot=")
		elif a == "--phone":
			AppPhone.simulate = true
		elif a.begins_with("--ui-scale="):
			scale_forced = a.trim_prefix("--ui-scale=").to_float()
		elif a.begins_with("--size="):
			var wh := a.trim_prefix("--size=").split("x")
			forced_size = Vector2(wh[0].to_float(), wh[1].to_float())
		elif a == "--sync-local":
			LogSync.bind_override = "127.0.0.1"
			LogSync.port_override = 0
			LogSync.discovery_port_override = 48000 + randi() % 900
			LogSync.discovery_targets = ["127.0.0.1"]
		elif a.begins_with("--sync-user="):
			LogSync.user_dir_override = a.trim_prefix("--sync-user=")
	if AppPhone.is_phone():
		LogUI.style_menus(theme)   # (again: --phone is only known now; menu rows get taller)
	# Phone: Documents/Logbook needs "All files access"; ask once where the library should live.
	if root_override.is_empty() and shot.is_empty() and AppPhone.is_android():
		get_tree().quit_on_go_back = false
		var phone_root := AppPhone.resolve_root(root_dir, "Logbook")
		if phone_root.is_empty():
			get_window().content_scale_factor = AppPhone.phone_scale()
			phone_root = await AppPhone.ask_storage(root_box, root_dir, "Logbook", "TrainLog", AppPhone.phone_scale())
		root_dir = phone_root
	store = LogStore.new(root_dir)
	store.load_all()
	index = LogIndex.new(store)
	sync_parse_settings()
	sync = LogSync.new()
	sync.name = "Sync"
	add_child(sync)
	sync.setup(self)
	if AppPhone.is_phone():
		show_last = false   # phone: LAST TIME is a sheet you open from the key bar
	if root_override.is_empty() and shot.is_empty():
		_remember_library(store.root)
	apply_ui_scale(true, shot.is_empty() and root_override.is_empty())

	# Reopen where you left off - except a training day from before today: a new day opens TODAY.
	_day_seen = Time.get_date_string_from_system()
	var last := store.find_book(str(store.state.get("last_book", "")))
	var reopen := not last.is_empty() and not store.page_entry(last, str(store.state.get("last_page", ""))).is_empty() and start in ["", "page", "history"]
	if reopen and start.is_empty() and str(last.kind) == "journal" and _page_day(last, str(store.state.last_page)) < _day_seen:
		open_book(last.id)
		open_today()
	elif reopen:
		open_page(last.id, str(store.state.last_page))
	elif start == "book" and store.books.size() > 1:
		open_book(store.books[1].id)
	elif start.begins_with("book:"):   # --screen=book:<title> (screenshots)
		for b in store.books:
			if str(b.title) == start.trim_prefix("book:"):
				open_book(b.id)
	else:
		show_shelf()
	if start == "newbook":
		book_dialog({})
	elif start == "jump":
		jump_dialog()
	elif start == "settings":
		settings_dialog()
	elif start == "settings-sync":   # (screenshots: Settings scrolled to SYNC WITH PHONE)
		settings_dialog()
		var sec: Control = overlay.find_child("SyncSection", true, false)
		get_tree().create_timer(0.2).timeout.connect(func():
			if is_instance_valid(sec):
				(overlay.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).ensure_control_visible(sec))
	elif start == "licenses":
		licenses_dialog()
	elif start == "welcome" or (str(setting("style")).is_empty() and root_override.is_empty() and shot.is_empty() and start.is_empty() and DisplayServer.get_name() != "headless"):
		welcome_dialog()
	elif start == "focus":
		toggle_focus()
	for a in OS.get_cmdline_args():
		if a.to_lower().ends_with(".logbook") and FileAccess.file_exists(a):
			import_pack.call_deferred(a)
	if start == "history" and screen == "page":
		open_history()
	elif start == "search":
		search_dialog()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--query="):
				var q: LineEdit = find_children("FindQuery", "LineEdit", true, false)[0]
				q.text = a.trim_prefix("--query=")
				q.text_changed.emit(q.text)
	elif start.begins_with("exercise"):
		var want := start.trim_prefix("exercise").trim_prefix(":")
		open_exercise(LogParse.key_of(want) if not want.is_empty() else "")
	elif start == "progress":
		open_book(LogStore.PROGRESS_ID)
	elif start == "newworkout":
		for b in store.books:
			if str(b.kind) == "journal":
				new_workout_dialog(b, Time.get_date_string_from_system())
				break
	elif start == "journal":
		for b in store.books:
			if str(b.kind) == "journal":
				open_book(b.id)
				break
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--press="):   # screenshots: press a named button first (e.g. TopMore)
			var target := a.trim_prefix("--press=")
			get_tree().create_timer(0.3).timeout.connect(func():
				var b := find_child(target, true, false)
				if b is BaseButton:
					b.pressed.emit())
	if not shot.is_empty():
		_shot.call_deferred(shot)
	elif root_override.is_empty() and setting("check_updates") and DisplayServer.get_name() != "headless":
		check_updates.call_deferred(true)


func _shot(path: String) -> void:
	if scale_forced <= 0.0:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	for i in 8:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path)
	get_tree().quit()


func _process(_delta: float) -> void:
	# Phone: keep everything above the on-screen keyboard.
	if AppPhone.is_phone() and root_box != null:
		var kb := AppPhone.keyboard_height(ui_scale)
		if not is_equal_approx(root_box.offset_bottom, -kb):
			root_box.offset_bottom = -kb
			_keyboard_changed(kb > 0.0)
		if overlay != null and is_instance_valid(overlay) and not is_equal_approx(overlay.offset_bottom, -kb):
			overlay.offset_bottom = -kb   # dialogs too
			if overlay.has_meta("fit"):
				(overlay.get_meta("fit") as Callable).call_deferred()


## Phone keyboard up / down: while typing, the page heading and the totals step aside so more of
## the page shows, and the view follows the caret into the smaller space.
func _keyboard_changed(up: bool) -> void:
	for n in ["PageHead", "PageFoot"]:
		var c: Control = root_box.find_child(n, true, false)
		if c != null:
			c.visible = not up
	if editor != null and is_instance_valid(editor):
		var ed := editor
		get_tree().process_frame.connect(func():
			if is_instance_valid(ed):
				ed.adjust_viewport_to_caret(), CONNECT_ONE_SHOT)


func _notification(what: int) -> void:
	if store == null:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back gesture: step back; on the shelf, leave the app (saved).
		if screen == "shelf" and overlay == null and not focus_writing:
			notification(NOTIFICATION_WM_CLOSE_REQUEST)
		else:
			back()
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		# Phone: the app may be closed at any time once it's in the background.
		save_now()
		if editor != null and not page.is_empty():
			store.remember_caret(str(page.id), editor.get_caret_line(), editor.get_caret_column())
		store.save_state()
		return
	if what == NOTIFICATION_WM_DPI_CHANGE:
		# Dragged onto a monitor with different scaling: follow it (when on AUTO).
		apply_ui_scale.call_deferred()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_remember_window()
		save_now()
		if editor != null and not page.is_empty():
			store.remember_caret(str(page.id), editor.get_caret_line(), editor.get_caret_column())
			store.save_state()
			if not current_book().is_empty():
				store.snapshot(current_book(), str(page.id))
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_now()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_reload_if_changed_outside()
		_rest_tick()   # (the phone may have slept: the rest timer catches up from the clock)
		_new_day_check()


# ------------------------------------------------------------------ navigation

func current_book() -> Dictionary:
	return store.find_book(book_id)


## TODAY: today's workout in Training (asks how to start it while it's still blank).
func open_today() -> void:
	var book := store.book_of_kind("journal")
	if book.is_empty():
		return
	shelf_book = str(book.id)
	open_training_day(book, Time.get_date_string_from_system())


## The add button's one name in each kind of book: TODAY in Training, + ROUTINE in a program.
static func add_label(book: Dictionary) -> String:
	return {"journal": "TODAY", "routines": "+ ROUTINE"}.get(str(book.get("kind", "")), "+ PAGE")


## yyyy-mm-dd of a training page ("" if it isn't one).
func _page_day(book: Dictionary, p_id: String) -> String:
	var e := store.page_entry(book, p_id)
	var f := str(e.get("file", "")).get_basename()
	return f if f.length() == 10 and f[4] == "-" else ""


var _day_seen := ""   # the date when TrainLog was opened / last came back to the front


## Back in front on a new day (a phone left open overnight) on an old training day: go to TODAY.
func _new_day_check() -> void:
	var today := Time.get_date_string_from_system()
	if _day_seen.is_empty() or today == _day_seen:
		_day_seen = today
		return
	_day_seen = today
	if overlay == null and screen == "page" and str(current_book().get("kind", "")) == "journal" \
			and _page_day(current_book(), str(page.get("id", ""))) < today:
		save_now()
		open_book(book_id)
		open_today()


func _clear() -> void:
	if editor != null and is_instance_valid(editor) and not page.is_empty():
		store.remember_caret(str(page.id), editor.get_caret_line(), editor.get_caret_column())
		store.save_state()
		var book := current_book()
		if not book.is_empty():
			if str(book.kind) == "journal" and editor.text.strip_edges().is_empty():
				store.discard_if_empty(book, str(page.id))
			else:
				store.snapshot(book, str(page.id))   # this session's text, if it changed
	overlay = null
	shelf_card = null
	for c in root_box.get_children():
		c.queue_free()
	for c in get_children():
		if c.has_meta("overlay"):
			c.queue_free()
	editor = null
	title_edit = null
	last_box = null
	delete_armed = ""


func show_shelf() -> void:
	save_now()
	journal_month = ""
	_clear()
	screen = "shelf"
	page = {}
	LogShelfScreen.build(self, root_box)


# ------------------------------------------------------------------ shelf (like TapeDeck's library)

## The selected book on the shelf: the one picked, else the last one written in, else the first.
func shelf_selection() -> String:
	if store.find_book(shelf_book).is_empty():
		shelf_book = str(store.state.get("last_book", ""))
	if store.find_book(shelf_book).is_empty() and not store.books.is_empty():
		shelf_book = str(store.books[0].id)
	return shelf_book


## Click a book: select it and show its card (a narrow window has no card, so it opens).
func shelf_select(id: String) -> void:
	if shelf_card == null or not is_instance_valid(shelf_card) or not shelf_card.visible:
		shelf_open(id)
		return
	shelf_book = id
	for s in root_box.find_children("Spine_*", "Button", true, false):
		if s is LogSpine:
			s.selected = str(s.book.id) == id
	LogShelfScreen.fill_card(self)


## Double-click / Enter / OPEN: the page you were last on in that book; a journal opens today;
## otherwise its first page (an empty book shows its page list).
func shelf_open(id: String) -> void:
	var book := store.find_book(id)
	if book.is_empty():
		return
	shelf_book = id
	var last := last_page_in(book)
	if not last.is_empty():
		open_page(id, last)
	elif str(book.kind) == "journal":
		open_training_day(book, Time.get_date_string_from_system())
	elif not book.pages.is_empty():
		open_page(id, str(book.pages[0].id))
	else:
		open_book(id)


## The page most recently opened in this book ("" if none is still there).
func last_page_in(book: Dictionary) -> String:
	for r in store.state.get("recent", []):
		if str(r.book) == str(book.id) and not store.page_entry(book, str(r.page)).is_empty():
			return str(r.page)
	return ""


func delete_book_dialog(book: Dictionary) -> void:
	if book.is_empty() or str(book.kind) != "routines":
		return   # only programs can be deleted
	var v := _overlay(480)
	v.add_child(LogUI.px("DELETE PROGRAM?", 16))
	var msg := LogUI.label("\"%s\" and its %d routine%s move to the .trash folder in your library - nothing is erased." \
		% [str(book.title), book.pages.size(), "" if book.pages.size() == 1 else "s"], 16, LogUI.TEXT)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(msg)
	var row := LogUI.hbox(10)
	row.add_child(LogUI.spacer())
	var cancel := LogUI.button("CANCEL")
	cancel.pressed.connect(close_overlay)
	row.add_child(cancel)
	var del := LogUI.button("DELETE PROGRAM", "red")
	del.name = "ConfirmDelete"
	del.pressed.connect(func():
		close_overlay()
		store.trash_book(book)
		shelf_book = ""
		show_shelf())
	row.add_child(del)
	v.add_child(row)


func _shelf_key(k: int) -> bool:
	var ids: Array = store.books.map(func(b): return str(b.id))
	var at := ids.find(shelf_selection())
	if k in [KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN] and not ids.is_empty():
		shelf_select(ids[clampi(at + (1 if k in [KEY_RIGHT, KEY_DOWN] else -1), 0, ids.size() - 1)])
		return true
	if k in [KEY_ENTER, KEY_KP_ENTER]:
		shelf_open(shelf_selection())
		return true
	if k == KEY_F2:
		book_dialog(store.find_book(shelf_selection()))
		return true
	if k == KEY_DELETE:
		if str(store.find_book(shelf_selection()).get("kind", "")) == "routines":
			delete_book_dialog(store.find_book(shelf_selection()))
		return true
	if k >= KEY_1 and k <= KEY_9:
		var book := store.find_book(shelf_selection())
		if k - KEY_1 < book.pages.size():
			open_page(book.id, str(book.pages[k - KEY_1].id))
		return true
	return false


func open_book(id: String) -> void:
	save_now()
	if store.find_book(id).is_empty():
		show_shelf()
		return
	_clear()
	screen = "book"
	book_id = id
	page = {}
	LogBookScreen.build(self, root_box)
	_attach_sidebar()


func open_page(b_id: String, p_id: String) -> void:
	save_now()
	if p_id != str(page.get("id", "")):
		progress_notes = false   # (a weekly page always opens to read)
	var book := store.find_book(b_id)
	var loaded := store.load_page(book, p_id) if not book.is_empty() else {}
	if loaded.is_empty():
		show_shelf()
		return
	_clear()
	screen = "page"
	book_id = b_id
	page = loaded
	dirty = false
	store.touch_recent(b_id, p_id)
	store.snapshot(book, p_id)   # the text as it was before this session (skipped if unchanged)
	last_snapshot_ms = Time.get_ticks_msec()
	LogPageScreen.build(self, root_box)
	_attach_sidebar()
	var caret := store.caret_of(p_id)
	if caret.x >= 0 and caret.x < editor.get_line_count():
		editor.set_caret_line(caret.x)
		editor.set_caret_column(caret.y, false)
	elif not editor.text.is_empty():
		editor.set_caret_line(editor.get_line_count() - 1)
		editor.set_caret_column(editor.get_line(editor.get_line_count() - 1).length(), false)
	# Open at the left edge even when the caret ends a long line: otherwise the start of every other
	# line is cut off. The first key or click scrolls to the caret as usual.
	editor.hold_left_edge()
	if str(book.kind) == "progress" and not progress_notes:   # a weekly page reads from the top
		editor.set_caret_line(0)
		editor.set_caret_column(0)
		editor.set_deferred("scroll_vertical", 0)
	LogPageScreen._refresh_last(self)


## Stats: one exercise (its key), or "" for the list of every exercise.
func open_exercise(key: String) -> void:
	save_now()
	if screen != "exercise":
		exercise_from = {"screen": screen, "book": book_id, "page": str(page.get("id", ""))}
		exercise_via_list = false
	else:
		exercise_via_list = not key.is_empty() and exercise_key.is_empty()
	_clear()
	screen = "exercise"
	exercise_key = key
	page = {}
	LogExerciseScreen.build(self, root_box)


## A session row on the stats screen: that day, caret at the end of the exercise's line.
func open_page_at_exercise(b_id: String, p_id: String, key: String) -> void:
	open_page(b_id, p_id)
	if editor == null:
		return
	for i in editor.get_line_count():
		if str(editor.line_info(i).get("key", "")) == key:
			editor.set_caret_line(i)
			editor.set_caret_column(editor.get_line(i).length())
			break


func export_csv(path: String) -> bool:
	save_now()
	index.invalidate()
	var ok := LogStore.write_atomic(path, index.csv())
	flash(("Saved " + path.get_file()) if ok else "Couldn't write " + path)
	return ok


func export_csv_dialog() -> void:
	_file_dialog("Export every set as CSV", "TrainLog sets.csv", DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, func(path: String):
		if not path.to_lower().ends_with(".csv"):
			path += ".csv"
		export_csv(path), "*.csv ; CSV spreadsheet")


func open_history() -> void:
	if page.is_empty():
		return
	save_now()
	var book := current_book()
	if editor != null:
		store.remember_caret(str(page.id), editor.get_caret_line(), editor.get_caret_column())
	store.snapshot(book, str(page.id))
	var keep := page
	_clear()
	page = keep
	screen = "history"
	LogHistoryScreen.build(self, root_box)


## A short message in the top bar area (bottom-right toast).
func flash(text: String, seconds: float = 4.0) -> void:
	var old := get_node_or_null("Flash")
	if old != null:
		old.free()   # one toast at a time (a new one replaces it, keeping the name)
	var l := LogUI.label(text, 14, LogUI.INK)
	l.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.GOLD_LIGHT, LogUI.INK, 12, 8))
	l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.offset_right = -24
	l.offset_bottom = -24
	l.name = "Flash"
	add_child(l)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.length() > 60 else TextServer.AUTOWRAP_OFF
	if text.length() > 60:
		l.custom_minimum_size.x = minf(520.0, get_viewport_rect().size.x - 48.0)
	var t := Timer.new()   # (a child of the toast: a replaced toast takes its timer with it)
	t.one_shot = true
	t.wait_time = seconds
	t.autostart = true
	t.timeout.connect(l.queue_free)
	l.add_child(t)
	print("FLASH ", text)


func rebuild() -> void:
	match screen:
		"shelf": show_shelf()
		"book": open_book(book_id)
		"page": open_page(book_id, str(page.id))
		"history": open_history()
		"exercise": open_exercise(exercise_key)


func back() -> void:
	if overlay != null:
		close_overlay()
	elif focus_writing:
		toggle_focus()
	elif screen == "history":
		open_page(book_id, str(page.id))
	elif screen == "exercise":
		if not exercise_key.is_empty() and exercise_via_list:
			open_exercise("")
		elif str(exercise_from.get("screen", "")) == "page" and not store.find_book(str(exercise_from.book)).is_empty():
			open_page(str(exercise_from.book), str(exercise_from.page))
		elif str(exercise_from.get("screen", "")) == "book" and not store.find_book(str(exercise_from.book)).is_empty():
			open_book(str(exercise_from.book))
		else:
			show_shelf()
	elif screen == "page":
		open_book(book_id)
	elif screen == "book":
		show_shelf()


## Ctrl+N: a new page in the open book (else the last book, else Scratch), title ready to type.
func new_page() -> void:
	save_now()
	# On the shelf: the selected book (its card's + PAGE). Elsewhere: the open book.
	var book := current_book() if screen != "shelf" else store.find_book(shelf_selection())
	if book.is_empty():
		book = store.find_book(str(store.state.get("last_book", "")))
	if book.is_empty() or str(book.kind) == "progress":   # (Progress writes its own pages)
		book = store.find_book(LogStore.SCRAPS_ID)
	if str(book.kind) == "journal":
		open_training_day(book, Time.get_date_string_from_system())
		return
	var p := store.create_page(book, "Untitled")
	open_page(book.id, p.id)
	if title_edit != null:
		title_edit.grab_focus.call_deferred()
		title_edit.select_all.call_deferred()


## Ctrl+J: the quick page in Notes ("Scratch"), caret on a fresh line at the end.
func jot() -> void:
	var scraps := store.find_book(LogStore.SCRAPS_ID)
	var quick := ""
	for e in scraps.pages:
		if str(e.file) == LogStore.SCRATCH_TITLE + ".md":
			quick = str(e.id)
	if quick.is_empty():
		quick = str(store.create_page(scraps, LogStore.SCRATCH_TITLE, 0).id)
	open_page(scraps.id, quick)
	if editor != null:
		var last := editor.get_line_count() - 1
		if not editor.get_line(last).strip_edges().is_empty():
			editor.set_caret_line(last)
			editor.set_caret_column(editor.get_line(last).length())
			editor.insert_text_at_caret("\n")
		editor.set_caret_line(editor.get_line_count() - 1)
		editor.grab_focus.call_deferred()


func toggle_focus() -> void:
	if screen != "page":
		return
	focus_writing = not focus_writing
	get_window().mode = Window.MODE_FULLSCREEN if focus_writing else Window.MODE_WINDOWED
	_save_caret_then(func(): open_page(book_id, str(page.id)))


## Book/page screens: the sidebar goes to the left of everything below the top bar.
func _attach_sidebar() -> void:
	# (The previous screen's nodes are still children until they're freed at the end of the frame.)
	var live: Array = root_box.get_children().filter(func(c): return not c.is_queued_for_deletion())
	if focus_writing or live.size() < 2 or not bool(setting("sidebar")):
		return
	var body: Array = live.slice(1)
	var row := LogUI.hbox(0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var side := LogSidebar.build(self)
	row.add_child(side)
	var inner := LogUI.vbox(0)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(inner)
	for c in body:
		root_box.remove_child(c)
		inner.add_child(c)
	root_box.add_child(row)
	side.visible = sidebar_visible()
	LogUI.on_width(side, func(_w): side.visible = sidebar_visible())


func sidebar_visible() -> bool:
	if not bool(setting("sidebar")) or focus_writing or not screen in ["page", "book"]:
		return false
	# On a workout page with LAST TIME on, the panel wins over the sidebar when there isn't room
	# for paper + panel + sidebar side by side.
	var need := LogSidebar.MIN_WINDOW
	if screen == "page" and show_last and editor != null and editor.workout_tools:
		need = 480.0 + 300.0 + 16.0 + LogSidebar.WIDTH + 32.0
	return get_viewport_rect().size.x >= need


## Room for the page (window minus margins and the sidebar when it shows).
func content_width() -> float:
	return get_viewport_rect().size.x - 32.0 - (LogSidebar.WIDTH if sidebar_visible() else 0.0)


## Ctrl+\: show/hide the sidebar (remembered).
func toggle_sidebar() -> void:
	set_setting("sidebar", not bool(setting("sidebar")))
	if bool(setting("sidebar")) and get_viewport_rect().size.x < LogSidebar.MIN_WINDOW:
		flash("The window is too narrow for the sidebar - make it wider")
	if screen == "page":
		_save_caret_then(func(): open_page(book_id, str(page.id)))
	elif screen == "book":
		open_book(book_id)


## Training and routines pages read workouts (margins, Tab, LAST TIME); notes are plain paper.
static func workout_tools_on(book: Dictionary) -> bool:
	return str(book.get("kind", "notes")) in ["journal", "routines"]


func set_page_status(status: String) -> void:
	if page.is_empty():
		return
	page.status = status
	mark_dirty()
	save_now()


func move_page_to(target: Dictionary) -> void:
	save_now()
	var from := current_book()
	var id := str(page.id)
	if store.move_page_to_book(from, id, target):
		flash("Moved to " + str(target.title))
		open_page(target.id, id)


func delete_page_dialog() -> void:
	if page.is_empty():
		return
	var v := _overlay(480)
	v.add_child(LogUI.px("DELETE PAGE?", 16))
	var msg := LogUI.label("\"%s\" moves to the .trash folder in your library - nothing is erased." % str(page.title), 16, LogUI.TEXT)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(msg)
	var row := LogUI.hbox(10)
	row.add_child(LogUI.spacer())
	var cancel := LogUI.button("CANCEL")
	cancel.pressed.connect(close_overlay)
	row.add_child(cancel)
	var del := LogUI.button("DELETE PAGE", "red")
	del.pressed.connect(func():
		var book := current_book()
		dirty = false
		close_overlay()
		store.trash_page(book, str(page.id))
		open_book(book.id))
	row.add_child(del)
	v.add_child(row)


## Switch the side panel between LAST TIME and REFERENCE (showing it if it was hidden).
func set_side_tab(which: String) -> void:
	if screen != "page" or editor == null or not editor.workout_tools:
		return
	if which == side_tab and show_last:
		return
	side_tab = which
	show_last = true
	_save_caret_then(func(): open_page(book_id, str(page.id)))


func toggle_last() -> void:
	if screen != "page":
		return
	show_last = not show_last
	_save_caret_then(func(): open_page(book_id, str(page.id)))


func _save_caret_then(rebuild_fn: Callable) -> void:
	var line := editor.get_caret_line() if editor != null else 0
	var col := editor.get_caret_column() if editor != null else 0
	var typing := editor != null and editor.has_focus()
	rebuild_fn.call()
	if editor != null:
		editor.set_caret_line(line)
		editor.set_caret_column(col)
		if typing or not AppPhone.is_phone():   # (a phone: keep the keyboard as it was)
			editor.grab_focus.call_deferred()


# ------------------------------------------------------------------ saving

func mark_dirty() -> void:
	dirty = true
	if saved_label != null:
		saved_label.text = "..."
	save_timer.start()


func save_now() -> void:
	save_timer.stop()
	if not dirty or page.is_empty():
		return
	var book := current_book()
	if book.is_empty():
		return
	if editor != null:
		page.body = editor.text
		var left := editor.planned_left()
		if left.is_empty():
			page.erase("planned")
		else:
			page["planned"] = JSON.stringify(left)
	if title_edit != null:
		page.title = title_edit.text
	var ok := store.save_page(book, page)
	dirty = not ok
	index.invalidate(str(page.id))
	if ok and Time.get_ticks_msec() - last_snapshot_ms > SNAPSHOT_EVERY_MS:
		store.snapshot(book, str(page.id))
		last_snapshot_ms = Time.get_ticks_msec()
	if saved_label != null and is_instance_valid(saved_label):
		saved_label.text = "SAVED" if ok else "NOT SAVED - CHECK DISK"
		saved_label.add_theme_color_override("font_color", LogUI.LEAF if ok else LogUI.REC)


# ------------------------------------------------------------------ after a sync

## The open page as a library-relative path ("Training/2026-12-18.md"), "" if no page is open.
func open_page_rel() -> String:
	if not screen in ["page", "history"] or page.is_empty() or store == null:
		return ""
	var book := current_book()
	var e := store.page_entry(book, str(page.get("id", "")))
	if e.is_empty():
		return ""
	return str(book.folder).get_file() + "/" + str(e.file)


## A sync wrote `changed` (library-relative paths): books, settings and every cache come back from
## disk. The open page reopens if it changed and has no unsaved edits (unsaved edits are saved
## before the PC answers a sync, so this is the normal case); other screens are rebuilt - after
## the open dialog closes, if there is one (rebuilding frees dialogs).
func reload_from_disk(changed: Array) -> void:
	var rel := open_page_rel()
	store = LogStore.new(store.root)
	store.load_all()
	index = LogIndex.new(store)
	sync_parse_settings()
	if screen == "page" and not rel.is_empty() and not rel in changed and not store.page_entry(current_book(), str(page.id)).is_empty():
		return   # (the page you're on didn't change: leave it, caret and all)
	if screen == "history":
		return
	if overlay != null and is_instance_valid(overlay):
		_rebuild_pending = true
		return
	_rebuild_after_sync()


func _rebuild_after_sync() -> void:
	if screen == "page" or screen == "history":
		if store.page_entry(current_book(), str(page.get("id", ""))).is_empty():
			dirty = false
			page = {}
			if current_book().is_empty():
				show_shelf()
			else:
				open_book(book_id)
		elif not dirty:
			var pid := str(page.id)
			_save_caret_then(func(): open_page(book_id, pid))
		return
	rebuild()


## state.json arrived from the phone: take its settings now, so a later save can't write the old
## ones back (this device's own keys - last page, window, display size - were kept by the sync).
func reload_state_from_disk() -> void:
	var s = JSON.parse_string(LogStore.read_text(store.root.path_join(".logbook/state.json")))
	if s is Dictionary:
		store.state = {"last_book": "", "last_page": "", "recent": []}.merged(s, true)
		sync_parse_settings()
		index.invalidate()


## A sync conflict copy's banner. keep_copy: its text goes into the original page (the text it
## replaces stays in that page's history); else the copy moves to .trash.
func resolve_conflict(keep_copy: bool) -> void:
	var book := current_book()
	var cf := LogStore.conflict_of(str(page.get("file", "")))
	if book.is_empty() or cf.is_empty():
		return
	save_now()
	var copy_id := str(page.id)
	var orig := {}
	for e in book.pages:
		if str(e.file) == str(cf.original):
			orig = e
	var mine := store.load_page(book, copy_id)
	dirty = false
	page = {}
	editor = null
	if keep_copy and orig.is_empty():
		# the other version is gone: this copy simply becomes the page
		var entry := store.page_entry(book, copy_id)
		if DirAccess.rename_absolute(store.page_path(book, entry), str(book.folder).path_join(str(cf.original))) == OK:
			entry.file = str(cf.original)
			store.save_book(book)
		index.invalidate()
		open_page(book.id, copy_id)
		flash("Kept this version")
		return
	if keep_copy:
		var op := store.load_page(book, str(orig.id))
		store.snapshot(book, str(orig.id))   # (the version you didn't keep: in its history)
		op.body = mine.body
		for k in ["planned", "routine"]:
			if mine.has(k):
				op[k] = mine[k]
			else:
				op.erase(k)
		store.save_page(book, op)
	store.trash_page(book, copy_id)
	index.invalidate()
	if orig.is_empty():
		open_book(book.id)
	else:
		open_page(book.id, str(orig.id))
	flash("Kept this version. The other one is in this page's history." if keep_copy else "Deleted that version. This one stays.")


## The file changed on disk (edited in Obsidian/Notepad) while TrainLog was in the background.
func _reload_if_changed_outside() -> void:
	if screen != "page" or page.is_empty() or dirty:
		return
	var book := current_book()
	var entry := store.page_entry(book, str(page.id))
	if entry.is_empty():
		return
	if FileAccess.get_modified_time(store.page_path(book, entry)) != int(page.mtime):
		_save_caret_then(func(): open_page(book_id, str(page.id)))


# ------------------------------------------------------------------ keys

func _unhandled_key_input(event: InputEvent) -> void:
	_handle_key(event)


## Phone: a drag that starts on a button inside a scroll area scrolls it (buttons swallow the
## touch, so the ScrollContainer never sees the drag). Once the finger has moved, the button's
## press is cancelled (a release far off-screen) and the scroll takes over.
var _btn_drag_press: InputEventMouseButton
var _btn_drag_scroll: ScrollContainer
var _btn_drag_active := false
var _btn_drag_replaying := false


func _button_drag_scroll(event: InputEvent) -> void:
	if _btn_drag_replaying:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_btn_drag_press = event.duplicate()
			_btn_drag_active = false
			_btn_drag_scroll = null
			var c := get_viewport().gui_get_hovered_control()
			var on_button := false
			while c != null:
				if c is BaseButton:
					on_button = true
				if c is ScrollContainer and on_button and c.get_v_scroll_bar().max_value > c.size.y + 1.0:
					_btn_drag_scroll = c
					break
				c = c.get_parent() as Control
		else:
			if _btn_drag_active:
				get_viewport().set_input_as_handled()
			_btn_drag_press = null
			_btn_drag_scroll = null
			_btn_drag_active = false
	elif event is InputEventMouseMotion and _btn_drag_press != null and is_instance_valid(_btn_drag_scroll):
		if not _btn_drag_active and absf(event.position.y - _btn_drag_press.position.y) > 14.0:
			_btn_drag_active = true
			# Buttons fire on release if the finger is still "inside" - which only a move updates.
			var away := InputEventMouseMotion.new()
			away.button_mask = MOUSE_BUTTON_MASK_LEFT
			away.position = Vector2(-10000, -10000)
			away.global_position = away.position
			var cancel := InputEventMouseButton.new()
			cancel.button_index = MOUSE_BUTTON_LEFT
			cancel.pressed = false
			cancel.position = away.position
			cancel.global_position = away.position
			_btn_drag_replaying = true
			get_viewport().push_input(away, true)
			get_viewport().push_input(cancel, true)
			_btn_drag_replaying = false
		if _btn_drag_active:
			_btn_drag_scroll.scroll_vertical -= int(round(event.relative.y))
			get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if AppPhone.is_phone() and (event is InputEventMouseButton or event is InputEventMouseMotion):
		_button_drag_scroll(event)
		if get_viewport().is_input_handled():
			return
	# Shortcuts must work while the editor has focus, so catch Ctrl/F11/Esc here.
	if event is InputEventKey and event.pressed and not event.echo and (event.ctrl_pressed or event.keycode in [KEY_F11, KEY_ESCAPE] \
			or (event.alt_pressed and event.keycode in [KEY_UP, KEY_DOWN])):
		if _handle_key(event):
			get_viewport().set_input_as_handled()


func _handle_key(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return false
	var k: int = event.keycode
	if event.ctrl_pressed and event.shift_pressed and k == KEY_F:
		search_dialog()
		return true
	if event.ctrl_pressed:
		match k:
			KEY_H:
				if screen == "page":
					open_history()
					return true
				return false
			KEY_N: new_page(); return true
			KEY_K: find_dialog(); return true
			KEY_BACKSLASH: toggle_sidebar(); return true
			KEY_J: jot(); return true
			KEY_R: toggle_last(); return true
			KEY_E:
				if screen == "page":
					set_side_tab("last" if side_tab == "ref" and show_last else "ref")
					return true
				return false
			KEY_S: save_now(); return true
			KEY_COMMA: settings_dialog(); return true
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: step_ui_scale(1); return true
			KEY_MINUS, KEY_KP_SUBTRACT: step_ui_scale(-1); return true
			KEY_0, KEY_KP_0: step_ui_scale(0); return true
		return false
	if event.alt_pressed and k in [KEY_UP, KEY_DOWN] and screen == "page" and editor != null and editor.workout_tools:
		rest_step(1 if k == KEY_UP else -1)
		return true
	if k == KEY_F11:
		toggle_focus()
		return true
	if k == KEY_ESCAPE:
		back()
		return true
	if k == KEY_F2 and screen in ["book", "page"] and overlay == null and book_id != LogStore.SCRAPS_ID and not current_book().is_empty():
		book_dialog(current_book())   # EDIT BOOK, as on the shelf card
		return true
	if screen == "shelf" and overlay == null and not event.ctrl_pressed and not event.alt_pressed:
		return _shelf_key(k)
	return false


# ------------------------------------------------------------------ display size

## Windows' own display scaling for the screen the window is on (1.0 = 100%, 2.0 = 200%).
func detected_scale() -> float:
	var screen := get_window().current_screen
	var s := maxf(DisplayServer.screen_get_scale(screen), DisplayServer.screen_get_dpi(screen) / 96.0)
	return clampf(snappedf(s, 0.25), 1.0, 3.0)


## Scales the whole UI (text, buttons, paper) so it's the same physical size on any screen.
## first: also size and place the window (restoring last time's size and position if
## remember_window, else a comfortable default for this screen).
func apply_ui_scale(first := false, remember_window := false) -> void:
	var chosen := float(setting("ui_scale"))
	var s := scale_forced if scale_forced > 0.0 else (chosen if chosen > 0.0 else detected_scale())
	if AppPhone.is_phone() and scale_forced > 0.0:
		ui_scale = s
		get_window().content_scale_factor = s
		get_window().min_size = Vector2i(200, 200)
		if first:
			get_window().size = Vector2i(forced_size * s)
		return
	if AppPhone.is_phone() and scale_forced <= 0.0:
		# Phone: always fit a ~400 px-wide layout to the screen (text size is its own setting).
		s = AppPhone.phone_scale()
		ui_scale = s
		get_window().content_scale_factor = s
		return
	var w := get_window()
	var screen_rect := DisplayServer.screen_get_usable_rect(w.current_screen)
	if screen_rect.size.x <= 0:   # headless: no real screen
		screen_rect = Rect2i(0, 0, 100000, 100000)
	# Never so big that the minimum layout can't fit on this screen.
	s = minf(s, maxf(1.0, minf(screen_rect.size.x / MIN_SIZE.x, screen_rect.size.y / MIN_SIZE.y)))
	var changed := not is_equal_approx(s, ui_scale)
	ui_scale = s
	w.content_scale_factor = s
	w.min_size = Vector2i((MIN_SIZE * s).min(Vector2(screen_rect.size)))
	if first and scale_forced > 0.0:
		w.size = Vector2i(forced_size * s)
	elif first and DisplayServer.get_name() == "headless":
		w.size = Vector2i(960, 640)   # tests: a small but not phone-narrow window
	elif first and DisplayServer.get_name() != "headless":
		var saved: Dictionary = store.state.get("window", {}) if remember_window else {}
		var size := Vector2i(Vector2(saved.get("w", 0), saved.get("h", 0)))
		var pos := Vector2i(Vector2(saved.get("x", 0), saved.get("y", 0)))
		if size.x < w.min_size.x or size.y < w.min_size.y or not Rect2i(screen_rect).grow(40).has_point(pos + size / 2):
			# Default: 1280x800 at this scale, but never more than 90% of the screen.
			size = Vector2i((BASE_SIZE * s).min(Vector2(screen_rect.size) * 0.9))
			pos = screen_rect.position + (screen_rect.size - size) / 2
		w.size = size
		w.position = pos
		if bool(saved.get("maximized", false)):
			w.mode = Window.MODE_MAXIMIZED
	elif changed and not first:
		w.size = Vector2i(Vector2(w.size).max(Vector2(w.min_size)))


func _remember_window() -> void:
	var w := get_window()
	if root_override.is_empty() and scale_forced <= 0.0 and DisplayServer.get_name() != "headless":
		var maximized := w.mode == Window.MODE_MAXIMIZED
		store.state["window"] = {"maximized": maximized, "x": w.position.x, "y": w.position.y, "w": w.size.x, "h": w.size.y} if not maximized \
			else store.state.get("window", {}).merged({"maximized": true}, true)
		store.save_state()


## Ctrl+= / Ctrl+- step the display size, Ctrl+0 goes back to AUTO.
func step_ui_scale(direction: int) -> void:
	var next := 0.0
	if direction != 0:
		var i := 0
		for j in UI_SCALES.size():
			if UI_SCALES[j] <= ui_scale + 0.01:
				i = j
		next = UI_SCALES[clampi(i + direction, 0, UI_SCALES.size() - 1)]
	set_setting("ui_scale", next)
	apply_ui_scale()
	flash("Display size %d%%%s" % [roundi(ui_scale * 100.0), "  (auto)" if next == 0.0 else "   Ctrl+0 = auto"])


# ------------------------------------------------------------------ settings

func setting(key: String):
	var fallback = DEFAULT_SETTINGS[key]
	if key == "rest_auto":
		fallback = OS.has_feature("mobile")   # phones: on, desktop: off
	return store.state.get("settings", {}).get(key, fallback)


func set_setting(key: String, value) -> void:
	if not store.state.has("settings"):
		store.state["settings"] = {}
	store.state.settings[key] = value
	store.save_state()
	sync_parse_settings()
	if key in ["bw_kg", "ratio", "sex", "units"] and index != null:
		index.invalidate()


## The parser reads unit-less weights (100x5) in your UNITS, and Tab suggests your style first.
func sync_parse_settings() -> void:
	LogParse.default_unit = str(setting("units"))
	LogParse.style = str(setting("style"))


# ------------------------------------------------------------------ libraries

## One library = one person's logbook (its own Training, programs, Notes and profile). The list
## of libraries you've used lives in this PC's app data, not in any library.
const LIBRARIES_FILE := "user://libraries.json"


static func _libraries() -> Dictionary:
	var d = JSON.parse_string(LogStore.read_text(LIBRARIES_FILE)) if FileAccess.file_exists(LIBRARIES_FILE) else null
	return d if d is Dictionary else {"recent": []}


## The library you used last (if its folder still exists), else Documents/Logbook.
static func last_library() -> String:
	for p in _libraries().get("recent", []):
		if DirAccess.dir_exists_absolute(str(p)):
			return str(p)
	return LogStore.default_root()


func _remember_library(path: String) -> void:
	var d := _libraries()
	var recent: Array = (d.get("recent", []) as Array).filter(func(p): return str(p) != path)
	recent.push_front(path)
	d.recent = recent.slice(0, 10)
	LogStore.write_atomic(ProjectSettings.globalize_path(LIBRARIES_FILE), JSON.stringify(d, "\t"))


## "Sam's logbook" - set in SWITCH LIBRARY; defaults to the folder's name.
func library_name() -> String:
	return library_name_of(store.root, store.state)


static func library_name_of(path: String, state: Dictionary = {}) -> String:
	var n := str(state.get("library_name", ""))
	if n.is_empty():
		var s = JSON.parse_string(LogStore.read_text(path.path_join(".logbook/state.json")))
		n = str(s.get("library_name", "")) if s is Dictionary else ""
	if not n.is_empty():
		return n
	return "TrainLog" if path == LogStore.default_root() else path.get_file()


## Switches to another library (creating it if the folder is new). A new person's first open
## asks the welcome questions (what they train, units, bodyweight).
func open_library(path: String) -> void:
	save_now()
	close_overlay()
	if rest_running:
		rest_running = false
		rest_timer.stop()
	rest_key = ""
	store = LogStore.new(path)
	store.load_all()
	index = LogIndex.new(store)
	sync_parse_settings()
	sync.library_changed()
	if root_override.is_empty():
		_remember_library(store.root)
	shelf_book = ""
	show_shelf()
	flash("Opened " + library_name())
	if str(setting("style")).is_empty():
		welcome_dialog()


## SWITCH LIBRARY: rename this one, open a recent one, start a new one, or open a folder.
func library_dialog() -> void:
	var v := _overlay(600)
	v.name = "Libraries"
	v.add_child(LogUI.px("LIBRARIES", 16))
	var intro := LogUI.label("A library is one person's logbook: Training, programs, Notes and their profile. Use one per person - their history never mixes with yours.", 14, LogUI.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(intro)
	v.add_child(LogUI.px("THIS LIBRARY'S NAME", 8, LogUI.MUTED))
	var name_row := LogUI.hbox(8)
	var name_edit := LogUI.line_edit(str(store.state.get("library_name", "")), 16)
	name_edit.name = "LibraryNameEdit"
	name_edit.placeholder_text = store.root.get_file()
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_changed.connect(func(t):
		store.state["library_name"] = t.strip_edges()
		store.save_state())
	name_row.add_child(name_edit)
	v.add_child(name_row)
	var recent: Array = (_libraries().get("recent", []) as Array).filter(func(p): return str(p) != store.root and DirAccess.dir_exists_absolute(str(p)))
	if not recent.is_empty():
		v.add_child(LogUI.px("OPEN ANOTHER", 8, LogUI.MUTED))
		for i in recent.size():
			var path := str(recent[i])
			var b := LogUI.button(library_name_of(path).to_upper() + "   ·   " + AppPhone.show_path(path), "paper")
			b.name = "Library%d" % i
			b.clip_text = true
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(func(): open_library(path))
			v.add_child(b)
	v.add_child(LogUI.px("NEW LIBRARY", 8, LogUI.MUTED))
	var new_row := LogUI.hbox(8)
	var who := LogUI.line_edit("", 16)
	who.name = "NewLibraryName"
	who.placeholder_text = "whose? e.g. Maya"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_row.add_child(who)
	var create := LogUI.button("CREATE", "gold")
	create.name = "NewLibraryCreate"
	create.pressed.connect(func():
		var n := who.text.strip_edges()
		if n.is_empty():
			flash("Give it a name first")
			return
		var path := new_library_path(n)
		var s := LogStore.new(path)
		s.load_all()
		s.state["library_name"] = n + ("" if n.to_lower().ends_with("logbook") else "'s Logbook")
		s.save_state()
		open_library(path))
	new_row.add_child(create)
	v.add_child(new_row)
	var hint := LogUI.label("New libraries go next to this one (Documents/Logbook - <name>). They're plain folders: copy one to back it up or give it to its person.", 13, LogUI.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)
	var row := LogUI.hbox(10)
	var folder := LogUI.button("OPEN A FOLDER...")
	folder.pressed.connect(func():
		_file_dialog("Open a TrainLog library folder", "", DisplayServer.FILE_DIALOG_MODE_OPEN_DIR, open_library, ""))
	row.add_child(folder)
	row.add_child(LogUI.spacer())
	var done := LogUI.button("DONE", "gold")
	done.pressed.connect(func():
		close_overlay()
		if screen == "shelf":
			show_shelf())
	row.add_child(done)
	v.add_child(row)


## <parent of this library>/Logbook - <name> (numbered if taken).
func new_library_path(n: String) -> String:
	var base := store.root.get_base_dir().path_join("Logbook - " + LogStore.safe_name(n))
	var path := base
	var i := 2
	while DirAccess.dir_exists_absolute(path):
		path = "%s (%d)" % [base, i]
		i += 1
	return path


# ------------------------------------------------------------------ profile

## "76.4" in your units -> kg (0 if empty / not a number).
func parse_weight(t: String) -> float:
	var s := t.strip_edges().to_lower().replace(",", ".")
	var lb := s.ends_with("lb") or s.ends_with("lbs") or (str(setting("units")) == "lb" and not s.ends_with("kg"))
	s = s.trim_suffix("lbs").trim_suffix("lb").trim_suffix("kg").strip_edges()
	return s.to_float() * (LogParse.LB_TO_KG if lb else 1.0) if s.is_valid_float() and s.to_float() > 0.0 else 0.0


## "178" / "178cm" / "5'10" / "5 ft 10" / "70in" -> cm (0 if not understood).
func parse_height(t: String) -> float:
	var s := t.strip_edges().to_lower().replace("\"", "").replace("”", "")
	var m := RegEx.create_from_string("^(\\d+)\\s*(?:'|’|ft|feet)\\s*(\\d+(?:\\.\\d+)?)?\\s*(?:in)?$").search(s)
	if m != null:
		return (int(m.get_string(1)) * 12 + m.get_string(2).to_float()) * 2.54
	if s.ends_with("in") and s.trim_suffix("in").strip_edges().is_valid_float():
		return s.trim_suffix("in").strip_edges().to_float() * 2.54
	s = s.trim_suffix("cm").strip_edges()
	return s.to_float() if s.is_valid_float() and s.to_float() > 50.0 else 0.0


func weight_text(kg: float) -> String:
	return "" if kg <= 0.0 else LogParse.fmt_kg(kg, str(setting("units"))).trim_suffix("kg").trim_suffix("lb")


func height_text(cm: float) -> String:
	if cm <= 0.0:
		return ""
	if str(setting("units")) == "lb":
		var inches := roundi(cm / 2.54)
		return "%d'%d" % [inches / 12, inches % 12]
	return str(roundi(cm))


## A labelled text field that saves on every edit (bad input just isn't saved).
func _profile_field(label: String, value: String, hint: String, node_name: String, on_text: Callable) -> Control:
	var col := LogUI.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(LogUI.px(label, 8, LogUI.MUTED))
	var le := LineEdit.new()
	le.name = node_name
	le.text = value
	le.placeholder_text = hint
	le.add_theme_font_size_override("font_size", 16)
	le.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.PAPER_HI, LogUI.BORDER, 8, 6))
	le.add_theme_stylebox_override("focus", LogUI.pad_box(LogUI.PAPER_HI, LogUI.INK, 8, 6))
	le.add_theme_color_override("font_color", LogUI.TEXT)
	le.add_theme_color_override("font_placeholder_color", Color(LogUI.MUTED, 0.7))
	le.text_changed.connect(on_text)
	col.add_child(le)
	return col


## PROFILE: bodyweight, height, sex (DOTS only), how ratios are counted, what you train.
func profile_section(v: VBoxContainer, compact := false) -> void:
	var u := str(setting("units"))
	var row := LogUI.hbox(12)
	row.add_child(_profile_field("BODYWEIGHT (%s)" % u.to_upper(), weight_text(float(setting("bw_kg"))), "e.g. 76.4" if u == "kg" else "e.g. 168",
		"ProfileWeight", func(t): set_setting("bw_kg", parse_weight(t))))
	row.add_child(_profile_field("HEIGHT (%s)" % ("FT'IN" if u == "lb" else "CM"), height_text(float(setting("height_cm"))), "e.g. 5'10" if u == "lb" else "e.g. 178",
		"ProfileHeight", func(t): set_setting("height_cm", parse_height(t))))
	v.add_child(row)
	var bh := LogUI.label("Ratios use the weight you were that day: write \"Bodyweight 76.4kg\" on a training page to log a weigh-in. This one is used until your first.", 14, LogUI.MUTED)
	bh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(bh)
	if compact:
		return
	v.add_child(LogUI.px("STRENGTH VS BODYWEIGHT", 8, LogUI.MUTED))
	v.add_child(_choice_row(["exact", "effective"], ["EXACT", "EFFECTIVE ≈"], "ratio", func(): index.invalidate()))
	var rh := LogUI.label("EXACT: load ÷ bodyweight (bench 100 kg at 75 kg = 1.33×BW; pistol +28 kg = (75+28)÷75 = 1.37×BW). EFFECTIVE also leaves out the body parts that don't move (pistol ≈1.31×BW, push-up ≈0.64×BW) - estimates from body-segment tables, shown with ≈. Levers and planches show added weight as % of bodyweight.", 13, LogUI.MUTED)
	rh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(rh)
	v.add_child(LogUI.px("SEX (OPTIONAL - ONLY FOR DOTS)", 8, LogUI.MUTED))
	v.add_child(_choice_row(["", "m", "f"], ["NOT SET", "MALE", "FEMALE"], "sex", func(): index.invalidate()))
	v.add_child(LogUI.px("WHAT YOU TRAIN", 8, LogUI.MUTED))
	v.add_child(_choice_row(STYLES.keys(), STYLES.values(), "style", func(): store.add_style_routines(str(setting("style")))))
	var sh := LogUI.label("Tab suggests these exercises first and an example program joins the PROGRAMS shelf. Everything else is still there.", 13, LogUI.MUTED)
	sh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sh)


## First run: what do you train, units, bodyweight + height (all optional, all in SETTINGS later).
func welcome_dialog() -> void:
	var v := _overlay(620)
	v.name = "Welcome"
	v.add_child(LogUI.px("WELCOME TO TRAINLOG", 16))
	var intro := LogUI.label("Write workouts like on paper. Two questions so it fits how you train - you can change them any time in SETTINGS.", 15, LogUI.TEXT)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(intro)
	v.add_child(LogUI.px("WHAT DO YOU TRAIN?", 8, LogUI.MUTED))
	if str(setting("style")).is_empty():
		set_setting("style", "mix")
	v.add_child(_choice_row(STYLES.keys(), STYLES.values(), "style", func(): pass))
	v.add_child(LogUI.px("UNITS", 8, LogUI.MUTED))
	var prof := LogUI.vbox(10)
	v.add_child(_choice_row(["kg", "lb"], ["KG", "LB"], "units", func():
		for c in prof.get_children():
			c.queue_free()
		profile_section(prof, true)))
	profile_section(prof, true)
	v.add_child(prof)
	var go := LogUI.button("START", "gold")
	go.name = "WelcomeStart"
	go.pressed.connect(func():
		store.add_style_routines(str(setting("style")))
		close_overlay()
		if screen == "shelf":
			show_shelf())
	var end := LogUI.hbox(0)
	end.add_child(LogUI.spacer())
	end.add_child(go)
	v.add_child(end)


## Applies the writing font/size to the open editor.
func style_editor(e: LogWorkoutEdit) -> void:
	e.add_theme_font_override("font", LogUI.write_font(str(setting("font"))))
	e.add_theme_font_size_override("font_size", int(setting("size")))


func settings_dialog() -> void:
	var v := _overlay(560)
	v.add_child(LogUI.px("SETTINGS", 16))
	var preview := LogUI.label("Ring row  3x12 @ +10kg  t3-1-1", int(setting("size")), LogUI.TEXT)
	preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview.add_theme_font_override("font", LogUI.write_font(str(setting("font"))))
	var refresh := func():
		preview.add_theme_font_override("font", LogUI.write_font(str(setting("font"))))
		preview.add_theme_font_size_override("font_size", int(setting("size")))
		if editor != null:
			style_editor(editor)
			editor.units = str(setting("units"))
			editor.refresh()
			if has_meta("page_fit"):
				get_meta("page_fit").call()
	v.add_child(LogUI.px("WRITING FONT", 8, LogUI.MUTED))
	v.add_child(_choice_row(LogUI.WRITE_FONTS.keys(), LogUI.WRITE_FONTS.keys().map(func(k): return LogUI.WRITE_FONTS[k][0]), "font", refresh))
	v.add_child(LogUI.px("TEXT SIZE", 8, LogUI.MUTED))
	v.add_child(_choice_row([18, 20, 22, 24], ["18", "20", "22", "24"], "size", refresh))
	var pv := LogUI.panel(LogUI.PAPER_HI, 12)
	pv.add_child(preview)
	v.add_child(pv)
	if not AppPhone.is_phone():   # (a phone always fits the screen; TEXT SIZE still applies)
		v.add_child(LogUI.px("DISPLAY SIZE", 8, LogUI.MUTED))
		var labels := ["AUTO %d%%" % roundi(detected_scale() * 100.0)]
		for f in [1.0, 1.5, 2.0, 2.5]:
			labels.append("%d%%" % roundi(f * 100.0))
		v.add_child(_choice_row([0.0, 1.0, 1.5, 2.0, 2.5], labels, "ui_scale", func(): apply_ui_scale()))
		var hint := LogUI.label("Everything, menus included. AUTO follows Windows' display scaling. Ctrl+= / Ctrl+- / Ctrl+0 anywhere.", 14, LogUI.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hint)
	v.add_child(LogUI.px("UNITS", 8, LogUI.MUTED))
	v.add_child(_choice_row(["kg", "lb"], ["KG", "LB"], "units", refresh))
	var uh := LogUI.label("Write either on any line (@ +10kg, @ 25lb). This is how changes and stats are shown.", 14, LogUI.MUTED)
	uh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(uh)
	v.add_child(LogUI.px("REST TIMER", 8, LogUI.MUTED))
	v.add_child(_choice_row([true, false], ["START AFTER EACH SET", "ONLY WHEN I CLICK IT"], "rest_auto", func(): _rest_show()))
	v.add_child(LogUI.px("DEFAULT REST (NEW EXERCISES)", 8, LogUI.MUTED))
	v.add_child(_choice_row([60, 90, 120, 180, 240], ["1:00", "1:30", "2:00", "3:00", "4:00"], "rest_default", func(): _rest_show()))
	var rh := LogUI.label("Each exercise remembers its own rest. Starting an exercise shows it on the key bar: - / + change it." if AppPhone.is_phone() \
		else "Each exercise remembers its own rest. Starting an exercise shows it in the top bar: - / + or Alt+Up / Alt+Down change it.", 14, LogUI.MUTED)
	rh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(rh)
	var rule := ColorRect.new()
	rule.color = LogUI.BORDER
	rule.custom_minimum_size.y = 2
	v.add_child(rule)
	var pt := LogUI.px("PROFILE  ·  %s" % library_name().to_upper(), 16)
	pt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(pt)
	var ph := LogUI.label("For everything in this library. Someone else's training? SWITCH LIBRARY on the shelf gives them their own.", 13, LogUI.MUTED)
	ph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ph)
	profile_section(v)
	v.add_child(LogUI.px("LIBRARY FOLDER", 8, LogUI.MUTED))
	var row := LogUI.hbox(10)
	var path := LogUI.label(AppPhone.show_path(store.root), 14, LogUI.TEXT)
	path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path.clip_text = true
	row.add_child(path)
	var open := LogUI.button("OPEN FOLDER")
	open.visible = not AppPhone.is_phone()   # (no file manager to open on a phone)
	open.pressed.connect(func(): OS.shell_open(store.root))
	row.add_child(open)
	v.add_child(row)
	sync.settings_section(v)
	about_section(v)
	var done := LogUI.button("DONE", "gold")
	done.name = "SettingsDone"
	done.pressed.connect(close_overlay)
	var end := overlay_foot()   # (sticky: DONE without scrolling to the bottom)
	end.add_child(LogUI.spacer())
	end.add_child(done)


## Bottom of Settings: version, licence, privacy, and the LICENSES viewer.
func about_section(v: VBoxContainer) -> void:
	var rule := ColorRect.new()
	rule.color = LogUI.BORDER
	rule.custom_minimum_size.y = 2
	v.add_child(rule)
	v.add_child(LogUI.px("ABOUT", 8, LogUI.MUTED))
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	var about := LogUI.label("%s%s  ·  © 2026 Isaac Flores  ·  free and open source (MIT licence). No accounts and no tracking; the only internet use is the optional update check below (SYNC WITH PHONE stays on your own Wi-Fi)." % ["TrainLog", (" " + version) if not version.is_empty() else ""], 14, LogUI.TEXT)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(about)
	if not OS.has_feature("mobile"):   # (updates are Windows downloads)
		v.add_child(LogUI.px("UPDATES", 8, LogUI.MUTED))
		v.add_child(_choice_row([true, false], ["CHECK WHEN TRAINLOG STARTS", "DON'T CHECK"], "check_updates", func(): pass))
		var uh := LogUI.label("Asks GitHub for the latest version number, and tells you when there's a newer one. Nothing else is sent.", 14, LogUI.MUTED)
		uh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(uh)
	var row := LogUI.hbox(10)
	var lic := LogUI.button("LICENSES")
	lic.name = "AboutLicenses"
	lic.pressed.connect(licenses_dialog)
	row.add_child(lic)
	if not OS.has_feature("mobile"):
		var now := LogUI.button("CHECK NOW")
		now.name = "AboutCheckUpdates"
		now.pressed.connect(func(): check_updates(false))
		row.add_child(now)
	row.add_child(LogUI.spacer())
	v.add_child(row)


## Ask GitHub for the latest release (Settings > ABOUT > UPDATES). quiet: say nothing unless there
## is a newer version (the check at start); otherwise also report "up to date" or the problem.
func check_updates(quiet: bool) -> void:
	var u: AppUpdate = get_node_or_null("AppUpdate")
	if u == null:
		u = AppUpdate.new(UPDATE_REPO)
		add_child(u)
	if not quiet:
		flash("Checking for updates...")
	u.checked.connect(func(latest: String, url: String, newer: bool, error: String):
		if newer:
			show_update_notice(latest, url)
		elif quiet:
			return
		elif not error.is_empty():
			flash("Couldn't check for updates: %s." % error)
		else:
			flash("TrainLog %s is the latest version." % AppUpdate.current_version()), CONNECT_ONE_SHOT)
	u.check()


## Bottom-right card: "<App> 0.2.0 is available" with DOWNLOAD (opens the release page) and LATER.
func show_update_notice(latest: String, url: String) -> void:
	var old := get_node_or_null("UpdateNotice")
	if old != null:
		old.free()
	var card := LogUI.panel(LogUI.GOLD_LIGHT, 12)
	card.name = "UpdateNotice"
	card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_right = -24
	card.offset_bottom = -24
	var row := LogUI.hbox(12)
	var text := LogUI.label("TrainLog %s is available (you have %s)." % [latest, AppUpdate.current_version()], 14, LogUI.INK)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)
	var get_it := LogUI.button("DOWNLOAD", "gold")
	get_it.name = "UpdateDownload"
	get_it.pressed.connect(func():
		OS.shell_open(url)
		card.queue_free())
	row.add_child(get_it)
	var later := LogUI.button("LATER")
	later.pressed.connect(card.queue_free)
	row.add_child(later)
	card.add_child(row)
	add_child(card)


## The app's licence and every third-party notice: LICENSE.txt + THIRD_PARTY_NOTICES.txt, shipped
## inside the export by the *.txt include filter (regenerate the notices with tools/make_notices.gd).
func licenses_dialog() -> void:
	var v := _overlay(760)
	v.add_child(LogUI.px("LICENSES", 16))
	var intro := LogUI.label("TrainLog is free software under the MIT licence. It is built with the Godot Engine and includes the fonts and libraries below, each under its own licence.", 14, LogUI.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(intro)
	var text := TextEdit.new()
	text.name = "LicenseText"
	text.editable = false
	text.context_menu_enabled = false
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.text = legal_text()
	text.custom_minimum_size.y = list_height(300)
	text.add_theme_font_size_override("font_size", 13)
	text.add_theme_color_override("font_readonly_color", LogUI.TEXT)
	var box := LogUI.pad_box(LogUI.PAPER_HI, LogUI.INK, 10, 8)
	for s in ["normal", "read_only", "focus"]:
		text.add_theme_stylebox_override(s, box)
	v.add_child(text)
	var back := LogUI.button("BACK")
	back.pressed.connect(settings_dialog)
	var done := LogUI.button("DONE", "gold")
	done.pressed.connect(close_overlay)
	var end := LogUI.hbox(10)
	end.add_child(back)
	end.add_child(LogUI.spacer())
	end.add_child(done)
	v.add_child(end)


static func legal_text() -> String:
	var parts := PackedStringArray()
	for f in ["res://LICENSE.txt", "res://THIRD_PARTY_NOTICES.txt"]:
		if FileAccess.file_exists(f):
			parts.append(FileAccess.get_file_as_string(f).strip_edges())
	return "\n\n\n".join(parts)


func _choice_row(values: Array, labels: Array, key: String, on_change: Callable) -> Container:
	# phone: the choices wrap onto more lines instead of running off the screen
	var row: Container = LogUI.hbox(8) if not AppPhone.is_phone() else HFlowContainer.new()
	if row is HFlowContainer:
		row.add_theme_constant_override("h_separation", 6)
		row.add_theme_constant_override("v_separation", 6)
	var buttons: Array = []
	for i in values.size():
		var b := LogUI.button(str(labels[i]), "gold" if setting(key) == values[i] else "paper")
		b.name = "Setting_%s_%s" % [key, labels[i]]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value = values[i]
		b.pressed.connect(func():
			set_setting(key, value)
			for j in buttons.size():
				buttons[j].add_theme_stylebox_override("normal", LogUI._bevel(LogUI.GOLD if j == i else LogUI.PAPER, 12, 14 if AppPhone.is_phone() else 9))
			on_change.call())
		buttons.append(b)
		row.add_child(b)
	return row


# ------------------------------------------------------------------ overlays

func _overlay(width: int) -> VBoxContainer:
	close_overlay()
	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, 0.55)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.set_meta("overlay", true)
	# Only a real click outside closes it. The mouse wheel is a "button" too: once the dialog has
	# scrolled to its end, wheel events fall through to the scrim and used to close it.
	scrim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if not scrim.has_meta("sticky"):   # (a running sync's progress stays up)
				close_overlay()
		elif e is InputEventMouseButton:
			scrim.accept_event())
	add_child(scrim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.add_child(center)
	var p := LogUI.panel(LogUI.PAPER, 22 if not AppPhone.is_phone() else 12)
	var view := get_viewport_rect().size
	p.custom_minimum_size.x = minf(width, view.x - (64.0 if not AppPhone.is_phone() else 12.0))
	center.add_child(p)
	# Tall dialogs (settings on a small window) scroll instead of running off the screen; a row put
	# in overlay_foot() (DONE) stays under the scroll, always in reach.
	var pv := LogUI.vbox(12)
	p.add_child(pv)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(scroll)
	var foot := LogUI.hbox(10)
	foot.name = "OverlayFoot"
	foot.visible = false
	foot.child_entered_tree.connect(func(_c): foot.visible = true)
	pv.add_child(foot)
	var v := LogUI.vbox(16)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# a gutter on the right so the scrollbar never sits on top of the buttons
	var gutter := LogUI.margin(v, 0, 0, 16, 0)
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(gutter)
	var fit := func():
		if is_instance_valid(scroll):
			var foot_h := (foot.get_combined_minimum_size().y + 12.0) if foot.visible else 0.0
			scroll.custom_minimum_size.y = minf(v.get_combined_minimum_size().y,
				get_viewport_rect().size.y - (96.0 if not AppPhone.is_phone() else 24.0) - AppPhone.keyboard_height(ui_scale) - foot_h)
	scrim.set_meta("fit", fit)
	v.minimum_size_changed.connect(fit)
	foot.minimum_size_changed.connect(fit)
	fit.call_deferred()
	overlay = scrim
	return v


## The open dialog's sticky bottom row (outside its scroll): put DONE / CANCEL here.
func overlay_foot() -> HBoxContainer:
	return overlay.find_child("OverlayFoot", true, false) if overlay != null and is_instance_valid(overlay) else null


## Height for a result list inside a dialog: as much as the window allows.
func list_height(reserved: float) -> float:
	return clampf(get_viewport_rect().size.y - reserved, 180.0, 620.0)


func close_overlay() -> void:
	if overlay != null and is_instance_valid(overlay):
		if overlay.has_meta("on_close"):
			(overlay.get_meta("on_close") as Callable).call()
		overlay.queue_free()
	overlay = null
	if _rebuild_pending:
		_rebuild_pending = false
		(func():
			if overlay == null:
				_rebuild_after_sync()
			else:
				_rebuild_pending = true).call_deferred()
	if editor != null and not AppPhone.is_phone():   # (a phone: no keyboard popping up after a dialog)
		editor.grab_focus.call_deferred()


## A new PROGRAM (book = {}) or EDIT BOOK (title, colour, note). Training and Notes are one each -
## only programs are created and deleted (another person = another library: SWITCH LIBRARY).
## No DELETE or SEND here: those live on the shelf card, its right-click menu and the Delete key.
func book_dialog(book: Dictionary) -> void:
	var editing := not book.is_empty()
	var v := _overlay(540)
	v.add_child(LogUI.px("EDIT BOOK" if editing else "NEW PROGRAM", 16))
	v.add_child(LogUI.px("TITLE", 8, LogUI.MUTED))
	var title := LogUI.line_edit(str(book.get("title", "")))
	title.placeholder_text = "e.g. Upper/Lower split"
	title.name = "BookTitle"
	v.add_child(title)
	title.grab_focus.call_deferred()
	var kind := [str(book.get("kind", "routines"))]
	var colour := [int(book.get("colour", (store.books.size() - 1) % LogUI.BOOK_COLOURS.size()))]
	var what := LogUI.label({"journal": "Your workouts - one page per day.", "routines": "A program: its routines are pages (e.g. Upper Body, Lower Body). TODAY in Training can start from any of them. They never count as training themselves.", "notes": "Anything that isn't a workout." + LogUI.keys(" Ctrl+J opens its quick page.")}.get(kind[0], ""), 14, LogUI.MUTED)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(what)
	if book.get("id", "") != LogStore.SCRAPS_ID:
		v.add_child(LogUI.px("COLOUR", 8, LogUI.MUTED))
		var cols: Container = LogUI.hbox(10) if not AppPhone.is_phone() else HFlowContainer.new()   # (phone: 44 px swatches wrap)
		var swatches: Array = []
		for i in LogUI.BOOK_COLOURS.size():
			var s := Button.new()
			s.custom_minimum_size = Vector2(36, 36) if not AppPhone.is_phone() else Vector2(LogUI.TOUCH, LogUI.TOUCH)
			s.focus_mode = Control.FOCUS_NONE
			s.add_theme_stylebox_override("normal", LogUI.box(LogUI.BOOK_COLOURS[i], LogUI.GOLD_LIGHT if i == colour[0] else LogUI.INK, 4 if i == colour[0] else 2))
			s.add_theme_stylebox_override("hover", LogUI.box(LogUI.BOOK_COLOURS[i], LogUI.GOLD_LIGHT, 4))
			s.pressed.connect(func():
				colour[0] = i
				for j in swatches.size():
					swatches[j].add_theme_stylebox_override("normal", LogUI.box(LogUI.BOOK_COLOURS[j], LogUI.GOLD_LIGHT if j == i else LogUI.INK, 4 if j == i else 2)))
			swatches.append(s)
			cols.add_child(s)
		v.add_child(cols)
	v.add_child(LogUI.px("NOTE", 8, LogUI.MUTED))
	var note := LogUI.line_edit(str(book.get("note", "")), 16)
	note.placeholder_text = "optional - e.g. Jan-Mar strength block"
	v.add_child(note)
	var row := LogUI.hbox(10)
	row.add_child(LogUI.spacer())
	var cancel := LogUI.button("CANCEL")
	cancel.pressed.connect(close_overlay)
	row.add_child(cancel)
	var ok := LogUI.button("SAVE" if editing else "CREATE", "gold")
	var submit := func():
		if editing:
			store.update_book(book, title.text, kind[0], colour[0], note.text)
			close_overlay()
			rebuild()
		else:
			var b := store.create_book(title.text, kind[0], colour[0], note.text)
			close_overlay()
			open_book(b.id)
	ok.pressed.connect(submit)
	title.text_submitted.connect(func(_t): submit.call())
	row.add_child(ok)
	v.add_child(row)


## Ctrl+K: type part of a title, Enter opens the first match.
## Ctrl+K (also Ctrl+Shift+F): one box for everything - page titles, words inside any page, and
## actions. Up/Down picks, Enter opens. Empty: recent pages + actions.
func find_dialog() -> void:
	save_now()
	var v := _overlay(760)
	var q := LogUI.line_edit("")
	q.placeholder_text = "find a page, a line you wrote, or an action..."
	q.name = "FindQuery"
	v.add_child(q)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = list_height(250.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := LogUI.vbox(1)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var rows: Array = []
	var sel := [0]
	var all := store.all_pages()
	var highlight := func():
		for i in rows.size():
			var on: bool = i == sel[0]
			rows[i].add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.GOLD_LIGHT if on else Color(0, 0, 0, 0), LogUI.INK if on else Color(0, 0, 0, 0), 12, 7))
		if not rows.is_empty():
			scroll.ensure_control_visible(rows[sel[0]])
	var add_group := func(name: String):
		var l := LogUI.px(name, 8, LogUI.MUTED)
		list.add_child(LogUI.margin(l, 12, 10, 12, 3))
	var add_row := func(left_bb: String, right: String, act: Callable):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size.y = 38 if not AppPhone.is_phone() else LogUI.TOUCH
		b.add_theme_stylebox_override("hover", LogUI.pad_box(LogUI.PAPER_HI, LogUI.BORDER, 12, 7))
		b.add_theme_stylebox_override("pressed", LogUI.pad_box(LogUI.GOLD, LogUI.INK, 12, 7))
		var h := LogUI.hbox(12)
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 12
		h.offset_right = -12
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := RichTextLabel.new()
		t.bbcode_enabled = true
		# Not fit_content: its width would be the whole text and push the right-hand label (the
		# book name) out of the row on a phone. The text clips instead.
		t.fit_content = false
		t.custom_minimum_size.y = 24
		t.scroll_active = false
		t.autowrap_mode = TextServer.AUTOWRAP_OFF
		t.clip_contents = true
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_theme_color_override("default_color", LogUI.TEXT)
		t.add_theme_font_size_override("normal_font_size", 16)
		t.text = left_bb
		h.add_child(t)
		var r := LogUI.label(right, 14 if not AppPhone.is_phone() else 13, LogUI.MUTED)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(r)
		b.add_child(h)
		b.set_meta("act", act)
		b.pressed.connect(func(): close_overlay(); act.call())
		b.mouse_entered.connect(func(): sel[0] = rows.find(b); highlight.call())
		rows.append(b)
		list.add_child(b)
	var esc := func(s: String) -> String: return LogHistoryScreen._escape(s)
	var mark := func(s: String, needle: String) -> String:
		var at := s.to_lower().find(needle)
		if needle.is_empty() or at < 0:
			return esc.call(s)
		return esc.call(s.left(at)) + "[bgcolor=#f4d58a][color=#211810]" + esc.call(s.substr(at, needle.length())) + "[/color][/bgcolor]" + esc.call(s.substr(at + needle.length()))
	var fill := func(text: String) -> void:
		for c in list.get_children():
			c.queue_free()
		rows.clear()
		sel[0] = 0
		var needle := text.strip_edges().to_lower()
		var pages: Array = []
		if needle.is_empty():
			for r in store.state.get("recent", []):
				for p in all:
					if p.book == str(r.book) and p.page == str(r.page):
						pages.append(p)
		else:
			pages = all.filter(func(p): return str(p.title).to_lower().contains(needle) or LogJournal.long_date(str(p.title)).to_lower().contains(needle))
		if not pages.is_empty():
			add_group.call("RECENT" if needle.is_empty() else "PAGES")
			for p in pages.slice(0, 6):
				var title := LogJournal.short_date(str(p.title))
				var target: Dictionary = p
				add_row.call("[b]" + mark.call(title, needle) + "[/b]", str(p.book_title), func(): open_page(target.book, target.page))
		if needle.length() >= 2:
			var exs: Array = index.exercises().filter(func(x): return str(x.name).to_lower().contains(needle) or LogParse.normalize(str(x.name)).contains(LogParse.normalize(needle)))
			if not exs.is_empty():
				add_group.call("EXERCISES")
				for x in exs.slice(0, 5):
					var k: String = x.key
					add_row.call("[b]" + mark.call(str(x.name), needle) + "[/b]", "%d sessions - stats" % x.sessions, func(): open_exercise(k))
			var hits: Array = store.search(needle, 12).filter(func(h): return str(h.text) != "")
			if not hits.is_empty():
				add_group.call("IN YOUR WORDS")
				for h in hits.slice(0, 8):
					var hit: Dictionary = h
					var query := needle
					add_row.call(mark.call(str(h.text), needle), "%s - %s" % [LogJournal.short_date(str(h.title)), h.book_title], func(): _open_hit(hit, query))
		var acts: Array = _find_actions().filter(func(a): return needle.is_empty() or str(a[0]).to_lower().contains(needle))
		if not acts.is_empty():
			add_group.call("ACTIONS")
			for a in acts:
				add_row.call(mark.call(str(a[0]), needle), str(a[1]), a[2])
		if rows.is_empty():
			list.add_child(LogUI.margin(LogUI.label("Nothing matches. Ctrl+N makes a new page.", 14, LogUI.MUTED), 12, 10, 12, 0))
		highlight.call()
	fill.call("")
	q.text_changed.connect(fill)
	q.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.keycode in [KEY_DOWN, KEY_UP] and not rows.is_empty():
			sel[0] = clampi(sel[0] + (1 if e.keycode == KEY_DOWN else -1), 0, rows.size() - 1)
			highlight.call()
			q.accept_event())
	q.text_submitted.connect(func(_t):
		if not rows.is_empty() and sel[0] < rows.size():
			var act: Callable = rows[sel[0]].get_meta("act")
			close_overlay()
			act.call())
	q.grab_focus.call_deferred()


## [name, key hint, action] for the find box.
func _find_actions() -> Array:
	var here := current_book() if screen != "shelf" else store.find_book(shelf_selection())
	var acts: Array = [
		[{"journal": "Today's workout", "routines": "New routine"}.get(str(here.get("kind", "")), "New page"), "Ctrl+N", new_page],
		["Quick note (Notes)", "Ctrl+J", jot],
		["Progress - muscles and tendons", "", func(): open_book(LogStore.PROGRESS_ID)],
		["New program", "", func(): book_dialog({})],
		["Shelf", "", show_shelf],
		["Settings", "Ctrl+,", settings_dialog],
		["Show / hide the sidebar", "Ctrl+\\", toggle_sidebar],
		["Import a .logbook", "", import_pack_dialog],
		["Send a book (.logbook file)", "", send_dialog],
		["Exercises - stats and charts", "", func(): open_exercise("")],
		["Export every set as CSV", "", export_csv_dialog],
	]
	if screen == "page":
		acts.insert(1, ["History of this page", "Ctrl+H", open_history])
		acts.insert(2, ["Focus", "F11", toggle_focus])
		if editor != null and editor.workout_tools:
			acts.insert(3, ["LAST TIME panel on / off", "Ctrl+R", toggle_last])
			acts.insert(4, ["Exercise reference (side panel)", "Ctrl+E", func(): set_side_tab("ref")])
			acts.insert(4, ["Start / stop the rest timer", "", rest_toggle])
	if screen in ["page", "book"] and book_id != LogStore.SCRAPS_ID:
		acts.append(["Edit book", "F2", func(): book_dialog(current_book())])
	return acts


## Old entry points (shortcuts, shelf rows, tests) all open the one find box.
func jump_dialog() -> void:
	find_dialog()


func search_dialog() -> void:
	find_dialog()


func _open_hit(hit: Dictionary, query: String) -> void:
	close_overlay()
	open_page(str(hit.book), str(hit.page))
	if editor != null and str(hit.text) != "":
		var line := int(hit.line)
		var col := int(hit.column)
		editor.set_caret_line(line)
		editor.select(line, col, line, col + query.length())
		editor.set_caret_column(col + query.length())
		editor.center_viewport_to_caret()


# ------------------------------------------------------------------ training days

## TODAY / Ctrl+N in a training book: today's page if it has anything, else ask how to start it.
func open_training_day(book: Dictionary, date: String) -> void:
	var e := store.journal_entry(book, date)
	if not e.is_empty():
		var p := store.load_page(book, str(e.id))
		if not str(p.get("body", "")).strip_edges().is_empty():
			open_page(book.id, str(e.id))
			return
	new_workout_dialog(book, date)


## Last training day before `date` (any training book): {book, page} or {}.
func last_workout(before: String) -> Dictionary:
	var best := {}
	for b in store.books:
		if str(b.kind) != "journal":
			continue
		for e in b.pages:
			var p := store.load_page(b, str(e.id))
			var d := LogIndex.page_date(p)
			if d < before and not str(p.body).strip_edges().is_empty() and (best.is_empty() or d > str(best.date)):
				best = {"book": b, "page": p, "date": d}
	return best


## Exercise lines get last time's numbers (where there are any); tags / notes as written.
func _with_last_numbers(body: String, before: String) -> String:
	var out: PackedStringArray = []
	for line in body.split("\n"):
		var e := LogParse.parse_line(line)
		var key := str(e.get("key", ""))
		if e.type in ["exercise", "note"] and not key.is_empty() and e.get("name", "") != "":
			var nums := index.last_numbers(key, "", before)
			if not nums.is_empty():
				out.append(str(e.name) + "  " + nums)
				continue
		out.append(line)
	return "\n".join(out)


## C on the board: start today's workout from last time, a routine, or a blank page.
## Copied lines are "planned" (greyed, not counted) until you change them or press Tab on them.
func new_workout_dialog(book: Dictionary, date: String) -> void:
	var v := _overlay(560)
	v.name = "NewWorkout"
	var dt := LogUI.px(LogJournal.long_date(date).to_upper(), 16)
	dt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dt)
	v.add_child(LogUI.px("START FROM", 8, LogUI.MUTED))
	var start := func(body: String, routine: String):
		close_overlay()
		var p := store.open_journal_day(book, date)
		p = store.load_page(book, str(p.id))
		var planned: Array = []
		for line in body.split("\n"):
			var e := LogParse.parse_line(line)
			if e.type == "exercise" or (e.type == "note" and e.has("name")):
				planned.append(line.strip_edges())
		p.body = body
		if not planned.is_empty():
			p["planned"] = JSON.stringify(planned)
		if not routine.is_empty():
			p["routine"] = routine
		store.save_page(book, p)
		index.invalidate()
		open_page(book.id, str(p.id))
	var option := func(name: String, title: String, sub: String, act: Callable):
		var b := Button.new()
		b.name = name
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size.y = 60
		b.add_theme_stylebox_override("normal", LogUI.box(LogUI.PAPER_HI, LogUI.INK, 2))
		b.add_theme_stylebox_override("hover", LogUI.box(LogUI.GOLD_LIGHT, LogUI.INK, 2))
		b.add_theme_stylebox_override("pressed", LogUI.box(LogUI.GOLD, LogUI.INK, 2))
		var col := LogUI.vbox(2)
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.offset_left = 12
		col.offset_top = 8
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := LogUI.label(title, 16, LogUI.HEADING)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(t)
		var s := LogUI.label(sub, 13, LogUI.MUTED)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.clip_text = true
		s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(s)
		b.add_child(col)
		b.pressed.connect(act)
		v.add_child(b)
	var last := last_workout(date)
	if not last.is_empty():
		var lp: Dictionary = last.page
		var n := LogIndex.parse_body(str(lp.body), LogIndex.planned_of(lp)).size()
		var label := str(lp.get("routine", ""))
		option.call("StartSameAsLast", "Same as last time" + (" - " + label if not label.is_empty() else ""),
			"%s  -  %d exercise%s, last time's numbers greyed until you do them" % [LogJournal.short_date(str(last.date)), n, "" if n == 1 else "s"],
			func(): start.call(_with_last_numbers(str(lp.body), date), label))
	for b in store.books:
		if str(b.kind) != "routines":
			continue
		for e in b.pages:
			var rp := store.load_page(b, str(e.id))
			var rtitle := str(rp.title)
			var ex := LogIndex.parse_body(str(rp.body)).size()
			var names: Array = []
			for line in str(rp.body).split("\n"):
				var pe := LogParse.parse_line(line)
				if pe.type == "exercise":
					names.append(pe.name)
			option.call("StartRoutine_" + rtitle, str(b.title) + "  ›  " + rtitle, ", ".join(names.slice(0, 4)) + ("..." if names.size() > 4 else ""),
				func(): start.call(_with_last_numbers(str(rp.body), date), rtitle))
	option.call("StartBlank", "Blank page", "Just write", func(): start.call("", ""))
	var row := LogUI.hbox(10)
	row.add_child(LogUI.spacer())
	var cancel := LogUI.button("CANCEL")
	cancel.pressed.connect(close_overlay)
	row.add_child(cancel)
	v.add_child(row)


# ------------------------------------------------------------------ rest timer

func rest_for(key: String) -> int:
	var r: Dictionary = store.state.get("rest", {})
	return int(r.get(key, setting("rest_default")))


func set_rest(key: String, seconds: int) -> void:
	if key.is_empty():
		return
	if not store.state.has("rest"):
		store.state["rest"] = {}
	store.state.rest[key] = clampi(seconds, REST_STEP, 15 * 60)
	store.save_state()


## A new exercise line starts: show its rest (highlighted) so it can be changed right away.
func rest_exercise_started(key: String) -> void:
	rest_key = key
	rest_fresh = true
	if not rest_running:
		rest_left = rest_for(key)
	_rest_show()


## The caret moved onto an exercise / compound that's under way: the chip shows its rest
## (no highlight; a running countdown keeps going).
func rest_focus(key: String) -> void:
	if rest_running:
		return
	rest_key = key
	rest_fresh = false
	_rest_show()


## Enter after a set: the highlight calms down; with auto-start the countdown begins.
func rest_set_logged(key: String) -> void:
	rest_key = key
	rest_fresh = false
	var e := editor.line_info(maxi(0, editor.get_caret_line() - 1)) if editor != null else {}
	if int(e.get("rest_s", -1)) > 0 and str(e.get("rest_key", "")) == key:
		set_rest(key, int(e.rest_s))   # "rest 1:30" written on the line (in a compound: on its last line)
	if bool(setting("rest_auto")):
		rest_start()
	else:
		_rest_show()


## The countdown runs on the wall clock (rest_end), not on timer ticks: a phone that locks or
## sleeps mid-rest shows the right time when it wakes, and the end still buzzes.
func rest_now() -> float:
	return Time.get_unix_time_from_system() + rest_clock_offset


func rest_start() -> void:
	rest_left = rest_for(rest_key) if not rest_key.is_empty() else int(setting("rest_default"))
	rest_end = rest_now() + rest_left
	rest_running = true
	rest_timer.start()
	_rest_show()


func rest_toggle() -> void:
	if rest_running:
		rest_running = false
		rest_timer.stop()
		rest_left = rest_for(rest_key)
		_rest_show()
	else:
		rest_start()


## - / + (or Alt+Down / Alt+Up): change this exercise's rest by 15 s (remembered).
func rest_step(direction: int) -> void:
	if rest_key.is_empty() and editor != null:
		rest_key = str(editor.current_exercise().get("rest_key", ""))
	var now := rest_for(rest_key) if not rest_key.is_empty() else int(setting("rest_default"))
	var next := clampi(now + direction * REST_STEP, REST_STEP, 15 * 60)
	if rest_key.is_empty():
		set_setting("rest_default", next)
	else:
		set_rest(rest_key, next)
	if rest_running:
		rest_end += direction * REST_STEP
		rest_left = maxi(0, ceili(rest_end - rest_now()))
	else:
		rest_left = next
	_rest_show()


func _rest_tick() -> void:
	if not rest_running:
		return
	rest_left = maxi(0, ceili(rest_end - rest_now()))
	if rest_left <= 0:
		rest_running = false
		rest_timer.stop()
		rest_left = 0
		_rest_done()
	_rest_show()


## Rest's over: a buzz on a phone; on a PC a quiet toast, and the taskbar flashes if TrainLog is
## behind another window. (No sound - a gym or a shared room doesn't want beeps.)
func _rest_done() -> void:
	flash("Rest's up - next set")
	if AppPhone.is_phone():
		Input.vibrate_handheld(600)
	elif DisplayServer.get_name() != "headless" and not get_window().has_focus():
		DisplayServer.window_request_attention()


## Updates the chip in the top bar (if this screen has one).
func _rest_show() -> void:
	var chip: Button = find_child("RestChip", true, false)
	if chip == null:
		return
	var name := ""
	if editor != null and not rest_key.is_empty():
		for e in editor.info:
			if str(e.get("rest_key", "")) == rest_key:
				name = str(e.rest_name)
				break
	var secs := rest_left if rest_running else (rest_for(rest_key) if not rest_key.is_empty() else int(setting("rest_default")))
	chip.text = ("REST %s" % LogParse.format_time(secs).replace(" s", "s")) if not (rest_running and rest_left == 0) else "GO"
	chip.set_meta("rest_name", name)
	chip.tooltip_text = ("Rest after %s" % name if not name.is_empty() else "Rest") + " - click to %s. - / + or Alt+Up / Alt+Down change it (remembered per exercise)." % ("stop" if rest_running else "start")
	var fill := LogUI.REC if rest_running and rest_left <= 5 else (LogUI.GOLD_LIGHT if rest_fresh or rest_running else LogUI.PAPER)
	for st in ["normal", "hover"]:
		chip.add_theme_stylebox_override(st, LogUI._bevel(fill if st == "normal" else LogUI.GOLD, 10, 9))
	var label: Label = find_child("RestFor", true, false)
	if label != null:
		label.text = name.to_upper() if rest_fresh and not name.is_empty() else ""


# ------------------------------------------------------------------ SEND / IMPORT

## Tests point SEND here so they never write to the real Documents/TrainLog Exports.
static var send_dir_override := ""


## Where SEND puts its file: Documents/TrainLog Exports on a PC; Download on a phone (where Quick
## Share, email and the Files app look).
static func send_dir() -> String:
	if not send_dir_override.is_empty():
		return send_dir_override
	if AppPhone.is_android():
		return "/storage/emulated/0/Download"
	return OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join("TrainLog Exports")


## SEND: the book packed into one .logbook file (every page and its history), named after the book.
## A second SEND of the same book replaces the old file. A PC opens the folder; a phone says where
## it went. Returns the file's path ("" if it couldn't be written).
func send_book(book: Dictionary) -> String:
	if book.is_empty():
		return ""
	save_now()
	var dir := send_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join(LogStore.safe_name(str(book.title)) + ".logbook")
	var tmp := path + ".part"   # the old file is only replaced once the new one is complete
	var ok := store.export_book(book, tmp)
	if ok:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		ok = DirAccess.rename_absolute(tmp, path) == OK
	elif FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	if not ok:
		flash("Couldn't write " + AppPhone.show_path(path))
		return ""
	if AppPhone.is_phone():
		flash("Saved to Download: " + path.get_file() if AppPhone.is_android() else "Saved " + AppPhone.show_path(path))
	else:
		flash("Sent %s to %s" % [str(book.title), AppPhone.show_path(path)])
		if send_dir_override.is_empty() and DisplayServer.get_name() != "headless":
			OS.shell_open(dir)
	return path


## SEND on a phone's shelf (no card to say which book): pick the book.
func send_dialog() -> void:
	var v := _overlay(480)
	v.name = "SendDialog"
	v.add_child(LogUI.px("SEND A BOOK", 16))
	var hint := LogUI.label("Packs the book into one .logbook file in %s - share it from there, then IMPORT it on the other device." % ("Download" if AppPhone.is_phone() else AppPhone.show_path(send_dir())), 14, LogUI.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)
	for b in store.books:
		var book: Dictionary = b
		var btn := LogUI.button(str(b.title).to_upper(), "paper")
		btn.name = "Send_" + str(b.title)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func():
			close_overlay()
			send_book(book))
		v.add_child(btn)
	var row := LogUI.hbox(10)
	row.add_child(LogUI.spacer())
	var cancel := LogUI.button("CANCEL")
	cancel.pressed.connect(close_overlay)
	row.add_child(cancel)
	v.add_child(row)


## IMPORT starts in Downloads when there is one (Quick Share, browsers and email put files there).
static func import_start_dir() -> String:
	if AppPhone.is_android() and DirAccess.dir_exists_absolute("/storage/emulated/0/Download"):
		return "/storage/emulated/0/Download"
	var dl := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	return dl if not dl.is_empty() and DirAccess.dir_exists_absolute(dl) else OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)


func import_pack_dialog() -> void:
	_file_dialog("Import a TrainLog book (merges into yours)", "", DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, import_pack, "*.logbook ; TrainLog book", import_start_dir())


func export_pack(book: Dictionary, path: String) -> bool:
	save_now()
	var ok := store.export_book(book, path)
	flash(("Exported %s to %s" % [book.title, path.get_file()]) if ok else "Couldn't write " + path)
	return ok


func import_pack(path: String) -> Dictionary:
	save_now()
	var r := store.import_book(path)
	flash(str(r.message))
	if r.ok:
		open_book(str(r.book_id))
	return r


func _file_dialog(title: String, file_name: String, mode: int, done: Callable, filter := "*.logbook ; TrainLog book", start_dir := "") -> void:
	var start := start_dir if not start_dir.is_empty() else OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE) and not AppPhone.is_android():   # (Android's picker hands back content:// links, not files)
		DisplayServer.file_dialog_show(title, start, file_name, false, mode, PackedStringArray([filter]) if not filter.is_empty() else PackedStringArray(),
			func(ok: bool, paths: PackedStringArray, _filter: int):
				if ok and paths.size() > 0:
					done.call(paths[0]))
		return
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.file_mode = FileDialog.FILE_MODE_SAVE_FILE if mode == DisplayServer.FILE_DIALOG_MODE_SAVE_FILE else \
		(FileDialog.FILE_MODE_OPEN_DIR if mode == DisplayServer.FILE_DIALOG_MODE_OPEN_DIR else FileDialog.FILE_MODE_OPEN_FILE)
	if not filter.is_empty():
		fd.filters = PackedStringArray([filter])
	fd.dir_selected.connect(func(p): done.call(p); fd.queue_free())
	fd.current_dir = start
	fd.current_file = file_name
	fd.title = title
	fd.file_selected.connect(func(p): done.call(p); fd.queue_free())
	fd.canceled.connect(fd.queue_free)
	add_child(fd)
	fd.popup_centered(Vector2i(800, 560)) if not AppPhone.is_phone() else fd.popup_centered_ratio(0.96)


# ------------------------------------------------------------------ shared bars

## Wooden top bar: TRAINLOG, breadcrumbs (clickable), then the given buttons.
func top_bar(crumbs: Array, buttons: Array) -> Control:
	var bar := PanelContainer.new()
	var s := LogUI.box(LogUI.WOOD, LogUI.INK, 0)
	s.border_width_bottom = 2
	s.content_margin_left = 16 if not AppPhone.is_phone() else 8
	s.content_margin_right = 16 if not AppPhone.is_phone() else 8
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	bar.add_theme_stylebox_override("panel", s)
	var row := LogUI.hbox(14)
	bar.add_child(row)
	# Placeholder wordmark (text) until the art arrives.
	var logo := LogUI.px("TRAINLOG", 16, LogUI.GOLD_LIGHT)
	logo.name = "Wordmark"
	logo.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.WOOD_SHADE, LogUI.INK, 10, 7))
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.tooltip_text = "TrainLog"
	row.add_child(logo)
	# Phone: the wordmark only on the shelf; elsewhere the crumbs need the room.
	logo.visible = not AppPhone.is_phone() or crumbs.size() <= 1
	var middle: Array = []   # [slash, crumb] pairs that can go when the window is very narrow
	if AppPhone.is_phone() and crumbs.size() == 1:
		crumbs = []   # phone shelf: the wordmark is home; its buttons need the room
	for i in crumbs.size():
		var slash := LogUI.px("/", 8, LogUI.ON_WOOD)
		row.add_child(slash)
		var c: Array = crumbs[i]
		var last := i == crumbs.size() - 1
		if c.size() > 1 and not last:
			var b := Button.new()
			b.text = str(c[0])
			b.flat = true
			b.focus_mode = Control.FOCUS_NONE
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.add_theme_font_override("font", LogUI.pixel_font)
			b.add_theme_font_size_override("font_size", 8)
			b.add_theme_color_override("font_color", LogUI.ON_WOOD)
			b.add_theme_color_override("font_hover_color", LogUI.GOLD_LIGHT)
			b.pressed.connect(c[1])
			b.clip_text = i > 0
			if i > 0:
				b.custom_minimum_size.x = mini(int(LogUI.pixel_font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 8, 180)
				middle.append([slash, b])
			row.add_child(b)
		else:
			var l := LogUI.px(str(c[0]), 8, LogUI.GOLD_LIGHT if last else LogUI.ON_WOOD)
			if last:
				# The page/book title gives way (clips) before any button does.
				l.clip_text = true
				l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				l.custom_minimum_size.x = 40
			row.add_child(l)
	if crumbs.is_empty() or crumbs[crumbs.size() - 1].size() > 1:
		row.add_child(LogUI.spacer())
	for b in buttons:
		row.add_child(b)
	# Narrow window: buttons that don't fit (leftmost first - the main action on the right stays)
	# move into a MORE menu instead of pushing the window wider.
	var more := LogUI.button("MORE", "dark")
	more.name = "TopMore"
	more.tooltip_text = "More actions"
	var menu := PopupMenu.new()
	more.add_child(menu)
	row.add_child(more)
	row.move_child(more, row.get_child_count() - buttons.size() - 1)
	# A last button that is itself a menu (the page's "..."): once anything overflows, its items join
	# MORE (ids 1000+) rather than showing two overflow buttons side by side.
	var merge: Control = buttons[buttons.size() - 1] if not buttons.is_empty() and buttons[buttons.size() - 1].has_meta("overflow_fill") else null
	menu.id_pressed.connect(func(id):
		if id >= 1000 and merge != null:
			merge.get_meta("overflow_act").call(id)
		elif buttons[id] is BaseButton:
			buttons[id].pressed.emit()
		elif buttons[id].has_meta("menu_action"):
			buttons[id].get_meta("menu_action").call())
	more.pressed.connect(func():
		menu.clear(true)
		for i in buttons.size():
			if not buttons[i].visible and buttons[i] != merge:
				menu.add_item(buttons[i].text if buttons[i] is Button else str(buttons[i].get_meta("menu_text", "...")), i)
		if merge != null and not merge.visible:
			if menu.item_count > 0:
				menu.add_separator()
			merge.get_meta("overflow_fill").call(menu)
		menu.reset_size()
		var x := minf(more.global_position.x, get_viewport_rect().size.x - menu.get_contents_minimum_size().x - 8.0)
		menu.position = Vector2i(Vector2(x, more.global_position.y + more.size.y + 2))
		menu.popup())
	LogUI.on_width(bar, func(_width: float):
		# Measure against the window, not the bar: an over-wide bar is exactly what we prevent.
		for pair in middle:
			pair[0].visible = true
			pair[1].visible = true
		var fixed_w := 0.0
		for c in row.get_children():
			if not c in buttons and c != more and c is Control:
				fixed_w += (c as Control).get_combined_minimum_size().x + 14.0
		var room := get_viewport_rect().size.x - 32.0 - fixed_w - 24.0   # a little slack
		var need := 0.0
		for b in buttons:
			need += (b as Control).get_combined_minimum_size().x + 14.0
		var hidden := 0
		var more_w := more.get_combined_minimum_size().x + 14.0
		for b in buttons:
			b.visible = true
		var pool: Array = buttons.filter(func(b): return b != merge and not b.has_meta("keep_visible"))
		var keep := 0 if AppPhone.is_phone() and buttons.size() > 1 else 1
		while need > room and hidden < pool.size() - keep:
			need -= (pool[hidden] as Control).get_combined_minimum_size().x + 14.0
			pool[hidden].visible = false
			hidden += 1
			if hidden == 1:
				need += more_w
				if merge != null and merge.visible:
					need -= merge.get_combined_minimum_size().x + 14.0
					merge.visible = false
		more.visible = hidden > 0 or (merge != null and not merge.visible)
		# Still too tight: drop the middle crumbs (book name); Esc / SHELF still go back.
		for pair in middle:
			if need <= room:
				break
			need -= pair[0].get_combined_minimum_size().x + pair[1].get_combined_minimum_size().x + 28.0
			pair[0].visible = false
			pair[1].visible = false)
	return bar

## Phone: a drag that starts on a card (panel, colour block) inside a scroll area scrolls it. Those
## controls stop touches by default, so the ScrollContainer never saw the drag. Anything that
## handles its own taps (gui_input connected), and dialog panels (not inside a scroll), keep STOP.
func _touch_scroll_through(n: Node) -> void:
	if not is_instance_valid(n) or not (n is PanelContainer or n is Panel or n is ColorRect or n is TextureRect):
		return
	var c := n as Control
	if c.mouse_filter != Control.MOUSE_FILTER_STOP or not c.get_signal_connection_list("gui_input").is_empty():
		return
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		if p.has_meta("overlay"):
			return
		p = p.get_parent()
