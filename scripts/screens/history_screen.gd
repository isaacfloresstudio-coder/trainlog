class_name LogHistoryScreen
extends RefCounted

## HISTORY: snapshots of the page (newest first) on the left; on the right, what changed since the
## selected version - lines you've removed since (struck through) and lines you've added since
## (green). RESTORE brings that version back; the current text is snapshotted first.


static func build(app: LogApp, root: VBoxContainer) -> void:
	var book := app.current_book()
	var back := LogUI.button("BACK TO PAGE", "dark", "ESC")
	back.pressed.connect(func(): app.open_page(book.id, str(app.page.id)))
	root.add_child(app.top_bar([["SHELF", app.show_shelf], [str(book.title).to_upper(), func(): app.open_book(book.id)],
		[str(app.page.title).to_upper(), func(): app.open_page(book.id, str(app.page.id))], ["HISTORY"]], [back]))

	var phone := AppPhone.is_phone()
	var main: BoxContainer = LogUI.hbox(16) if not phone else LogUI.vbox(8)   # phone: versions above the text
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(LogUI.margin(main, 16 if not phone else 6, 16 if not phone else 6, 16 if not phone else 6, 16 if not phone else 6))
	main.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL

	var current := LogStore.read_text(app.store.page_path(book, app.store.page_entry(book, str(app.page.id))))
	var now_body := str(LogStore._parse_page(current).body)
	var snaps := app.store.history(book, str(app.page.id))

	var left := LogUI.panel(LogUI.PAPER, 14)
	left.custom_minimum_size = Vector2(330, 0) if not phone else Vector2(0, 170)
	main.add_child(left)
	if not phone:
		LogUI.on_width(main, func(w: float): left.custom_minimum_size.x = clampf(w * 0.3, 200.0, 330.0))
	var lv := LogUI.vbox(4)
	left.add_child(lv)
	lv.add_child(LogUI.px("VERSIONS (LAST %d)" % LogStore.HISTORY_KEEP, 8, LogUI.MUTED))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(scroll)
	var list := LogUI.vbox(2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	var right := LogUI.panel(LogUI.PAPER, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(right)
	var rv := LogUI.vbox(0)
	right.add_child(rv)
	var head := LogUI.hbox(10)
	var title := LogUI.px("", 16)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	var restore := LogUI.button("RESTORE THIS VERSION" if not phone else "RESTORE", "gold")
	head.add_child(restore)
	rv.add_child(LogUI.margin(head, 18, 14, 18, 10))
	var diff := RichTextLabel.new()
	diff.name = "Diff"
	diff.bbcode_enabled = true
	diff.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diff.selection_enabled = true
	diff.add_theme_font_override("normal_font", LogUI.write_font(str(app.setting("font"))))
	diff.add_theme_font_size_override("normal_font_size", int(app.setting("size")))
	diff.add_theme_color_override("default_color", LogUI.TEXT)
	diff.add_theme_constant_override("line_separation", 8)
	rv.add_child(LogUI.margin(diff, 22, 4, 22, 10))
	diff.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var foot := LogUI.label("", 14, LogUI.MUTED)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(LogUI.margin(foot, 18, 8, 18, 12))

	if snaps.is_empty():
		list.add_child(LogUI.label("No earlier versions yet. A version is kept each time you open or leave a page, and every 10 minutes while you write.", 14, LogUI.MUTED))
		list.get_child(0).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.text = "NOW"
		diff.text = _escape(now_body)
		restore.disabled = true
		return

	# Versions saved in the same minute get seconds so they can be told apart.
	var labels: Array = snaps.map(func(sn): return _label(str(sn.when)))
	for i in labels.size():
		if labels.count(labels[i]) > 1:
			labels[i] = _label(str(snaps[i].when)) + str(snaps[i].when).substr(16, 3)
	var rows: Array = []
	var show := func(i: int) -> void:
		var snap: Dictionary = snaps[i]
		var old := LogStore._parse_page(LogStore.read_text(snap.path))
		title.text = str(labels[i]).to_upper()
		var lines := PackedStringArray()
		var removed := 0
		var added := 0
		for d in LogStore.diff_lines(str(old.body), now_body):
			var text := _escape(str(d[1])) if not str(d[1]).is_empty() else " "
			match d[0]:
				" ": lines.append(text)
				"-":
					lines.append("[bgcolor=#cfe0a8]%s[/bgcolor]" % text)
					removed += 1
				"+":
					lines.append("[bgcolor=#f3b8ab][s]%s[/s][/bgcolor]" % text)
					added += 1
		diff.text = "\n".join(lines)
		if removed == 0 and added == 0:
			foot.text = "Same text as now."
		else:
			foot.text = "Green lines come back and struck lines go if you restore this version (%d back, %d removed). The current text is kept as a version first, so nothing is lost." % [removed, added]
		restore.disabled = removed == 0 and added == 0 and str(old.title) == str(app.page.title)
		for j in rows.size():
			rows[j].add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.GOLD_LIGHT if j == i else Color(0, 0, 0, 0), LogUI.INK if j == i else Color(0, 0, 0, 0), 10, 8))
		restore.set_meta("path", snap.path)
	for i in snaps.size():
		var snap: Dictionary = snaps[i]
		var b := Button.new()
		b.text = str(labels[i])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", LogUI.HEADING)
		b.add_theme_color_override("font_hover_color", LogUI.INK)
		b.add_theme_stylebox_override("hover", LogUI.pad_box(LogUI.PAPER_HI, LogUI.BORDER, 10, 8))
		b.add_theme_stylebox_override("pressed", LogUI.pad_box(LogUI.GOLD, LogUI.INK, 10, 8))
		b.pressed.connect(func(): show.call(i))
		rows.append(b)
		list.add_child(b)
	restore.pressed.connect(func():
		app.page = app.store.restore(book, str(app.page.id), str(restore.get_meta("path")))
		app.open_page(book.id, str(app.page.id))
		app.flash("Restored the version from " + title.text.to_lower()))
	show.call(0)


## "today 14:32" / "yesterday 22:47" / "Dec 3 21:10"
static func _label(when: String) -> String:
	var w := LogUI.when(when)
	return w if w.begins_with("today") else "%s %s" % [w, when.substr(11, 5)]


static func _escape(t: String) -> String:
	return t.replace("[", "[lb]")
