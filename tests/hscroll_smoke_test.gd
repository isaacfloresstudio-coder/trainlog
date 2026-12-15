extends SceneTree

## Workout pages don't wrap. A page whose last line is wider than the paper must still open at the
## left edge (the start of every line visible), and moving the caret to a short line scrolls back.
## The built-in example programs keep every line short enough not to need sideways scrolling.

var app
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


func run() -> void:
	var dir := OS.get_user_data_dir().path_join("hscroll_test_%d" % Time.get_ticks_usec())
	var s := LogStore.new(dir)
	s.load_all()
	var book := s.book_of_kind("routines")
	var p := s.create_page(book, "Day 1")
	p.body = "[Push]\nBench press  3x8 @ 60kg\nIncline dumbbell press  3x10 @ 2x20kg\n\n- " + "A very long note that runs far past the right edge of the paper. ".repeat(4)
	s.save_page(book, p)
	LogApp.root_override = dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(1280, 800)
	await frames(5)

	app.open_page(book.id, p.id)
	await frames(6)
	var ed: TextEdit = app.editor
	if ed.get_h_scroll_bar().max_value <= ed.size.x:
		fail("test setup: the long line should need sideways scrolling")
	if ed.scroll_horizontal != 0:
		fail("page opened scrolled sideways (%d px)" % ed.scroll_horizontal)
	if ed.get_caret_line() != ed.get_line_count() - 1:
		fail("caret should still start at the end of the page")

	# The caret at the far end of the long line scrolls right; going back to a short line snaps left.
	ed.set_caret_column(ed.get_line(ed.get_caret_line()).length())
	await frames(3)
	if ed.scroll_horizontal == 0:
		fail("caret at the end of the long line should scroll the page right")
	ed.set_caret_line(1)
	ed.set_caret_column(5)
	await frames(3)
	if ed.scroll_horizontal != 0:
		fail("moving to a short line should scroll back to the left edge (%d px)" % ed.scroll_horizontal)

	# Example programs: no line long enough to need sideways scrolling at the largest text size.
	var examples: Array = [LogStore.EXAMPLE_ROUTINE]
	for k in LogStore.STYLE_ROUTINES:
		examples.append(LogStore.STYLE_ROUTINES[k][1])
	for body in examples:
		for line in str(body).split("\n"):
			if line.length() > 60:
				fail("example line is %d chars: %s" % [line.length(), line])
	print("HSCROLL TEST ", "FAILED" if failed else "PASSED")
	quit(1 if failed else 0)
