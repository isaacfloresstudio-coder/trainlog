extends SceneTree
## Screenshot of the REFERENCE side panel on a line of a sample page (sandboxed library).
##   godot --path . -s res://tools/ref_shot.gd -- <dir> <png> "<page text>" <line> [WxH]

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var a := OS.get_cmdline_user_args()
	var dir := a[0]
	var s := LogStore.new(dir)
	s.load_all()
	var tb := s.book_of_kind("journal")
	var d := s.open_journal_day(tb, "2026-12-17")
	d.body = a[2].replace("\\n", "\n")
	s.save_page(tb, d)
	s.state["settings"] = {"bw_kg": 75.0, "style": "rings"}
	s.save_state()
	LogApp.root_override = dir
	var app: LogApp = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	var wh := (a[4] if a.size() > 4 else "1400x860").split("x")
	root.size = Vector2i(int(wh[0]), int(wh[1]))
	for i in 6:
		await process_frame
	app.open_page(tb.id, str(d.id))
	for i in 4:
		await process_frame
	app.set_side_tab("ref")
	for i in 4:
		await process_frame
	app.editor.set_caret_line(int(a[3]))
	for i in 8:
		await process_frame
	# scroll the side panel so the progression part (RANK...) is in view
	var rk: Control = app.find_child("RefRank", true, false)
	if rk != null:
		var sc: Node = rk.get_parent()
		while sc != null and not sc is ScrollContainer:
			sc = sc.get_parent()
		if sc != null:
			(sc as ScrollContainer).ensure_control_visible(app.find_child("RefLoad", true, false))
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[1])
	print("shot ", a[1])
	quit()
