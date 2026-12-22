class_name LogWorkoutEdit
extends TextEdit

## The workout page: ruled paper with a red margin line. Lines are read as you type
## (LogParse) and the margins do the math:
##   left  - the line's total ("36", "50 s", "18/side", "36 · +10kg"); a [Block] tag shows its sets
##   right - vs the last time you did that exercise: ▲ more, = same, ▼ less, ★ new best, "new"
## Tab: finishes a [Block] tag, finishes an exercise name, fills last time's numbers after a
## name, or confirms a planned line (copied from last time / a routine, greyed until done).
## [Compound] (or [Superset]): the exercises written right under it, one after another, are done
## back to back - a blank line or a new tag ends it (lines after a blank are ordinary again; give
## another compound its own [Compound] tag). A bracket in the margin ties each group, and
## the rest timer runs once after the group's last exercise (with the group's own rest).
## Plain pages (notes, Scratch) turn the tools off: just lined paper.

signal exercise_started(key: String)    # a new exercise line begins (rest timer shows its rest)
signal rest_target_changed(key: String) # the caret moved onto another exercise / compound group
signal set_logged(key: String)          # Enter after a line with sets (rest timer can start);
										# in a compound group only after its last exercise, with the group's key

const GUTTER_TOTAL := 0
const RIGHT_W := 92.0
const RIGHT_W_PHONE := 58.0
const PHONE_GUTTER_MIN := 56.0   # phone: the left margin is kept narrow so set lines fit unwrapped
const PHONE_GUTTER_MAX := 84.0
const TAG_NAMES := ["Warm-up", "Skills", "Strength", "Push", "Pull", "Legs", "Core", "Compound", "Conditioning", "Mobility", "Accessories", "Finisher", "Cool-down"]
const MARK_COLOURS := {"short": Color("a0372e"), "up": Color("637947"), "same": Color("9b8a78"), "down": Color("a78a73"), "best": Color("b07a1e"), "new": Color("8c3b5e")}

var index: LogIndex
var page_id := ""
var page_date := ""            # yyyy-mm-dd: "last time" = before this day
var units := "kg"              # how load changes are shown (Settings > UNITS)
var planned := {}              # stripped line text -> true (copied in, not done yet)
var workout_tools := true:
	set(v):
		workout_tools = v
		if is_inside_tree():
			set_gutter_draw(GUTTER_TOTAL, v)
			refresh()
var info: Array = []           # per line: parsed + {cmp, planned}
var _last_caret_key := ""


class Highlighter extends SyntaxHighlighter:
	func _get_line_syntax_highlighting(line: int) -> Dictionary:
		var ed := get_text_edit() as LogWorkoutEdit
		var t := ed.get_line(line)
		if ed.is_planned(line):
			return {0: {"color": Color(LogUI.MUTED, 0.55)}}
		var s := t.strip_edges()
		if s.begins_with("[") or ed.line_info(line).get("type", "") == "count":
			return {0: {"color": LogUI.PLUM}}
		if s.begins_with("-") or s.begins_with("#") or s.begins_with("//"):
			return {0: {"color": LogUI.MUTED}}
		var q := t.find("\"")
		if q < 0:
			q = t.find("“")
		if q >= 0:   # "notes" in quotes
			var out := {q: {"color": LogUI.PLUM.lerp(LogUI.MUTED, 0.45)}}
			if q > 0:
				out[0] = {"color": LogUI.TEXT}
			return out
		return {}


## Workout pages don't wrap (the margin totals line up one per line), so a long line scrolls the
## page sideways. Scroll back to the left edge whenever the caret fits there, so the start of every
## other line is never hidden.
var _holding_left := false


## A page just opened with the caret at its end: keep the view at the left edge while the page is
## laid out and focused (both scroll to the caret), until the first key or click.
func hold_left_edge() -> void:
	_holding_left = true
	set_deferred("scroll_horizontal", 0)


## The page shows whole lines only: the spare few pixels go under the last line. Otherwise a page
## scrolled to its end (caret on the last line) starts with half a line cut off under the heading.
func _whole_rows() -> void:
	var st := get_theme_stylebox("normal") as StyleBoxFlat
	var h := float(get_line_height())
	if st == null or h <= 0.0 or not is_inside_tree():
		return
	var avail := size.y - st.content_margin_top
	var spare := avail - floorf(avail / h) * h
	if absf(st.content_margin_bottom - spare) > 0.5:
		st.content_margin_bottom = spare
		if get_caret_line() == get_line_count() - 1:
			adjust_viewport_to_caret.call_deferred()


func _snap_left() -> void:
	if scroll_horizontal == 0 or wrap_mode != TextEdit.LINE_WRAPPING_NONE:
		return
	var right_edge := size.x - get_v_scroll_bar().size.x - 24.0
	if get_caret_draw_pos().x + scroll_horizontal < right_edge:
		scroll_horizontal = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:   # (text size changed: so did the line height)
		_whole_rows.call_deferred()


func _init(idx: LogIndex = null) -> void:
	index = idx


func _ready() -> void:
	if AppPhone.is_phone():
		_drag.attach(self)
	wrap_mode = TextEdit.LINE_WRAPPING_NONE
	caret_changed.connect(func(): _snap_left.call_deferred())
	resized.connect(func():
		_whole_rows()
		if _holding_left:
			set_deferred("scroll_horizontal", 0))
	focus_entered.connect(func(): if _holding_left: set_deferred("scroll_horizontal", 0))
	gui_input.connect(func(e):
		if (e is InputEventKey or e is InputEventMouseButton) and e.pressed:
			_holding_left = false)
	add_theme_constant_override("line_spacing", 12)
	add_theme_color_override("font_color", LogUI.TEXT)
	add_theme_color_override("font_readonly_color", LogUI.MUTED)
	add_theme_color_override("caret_color", LogUI.INK)
	add_theme_color_override("selection_color", Color(LogUI.GOLD, 0.45))
	add_theme_color_override("current_line_color", Color(LogUI.GOLD_LIGHT, 0.35))
	add_theme_color_override("background_color", Color(0, 0, 0, 0))
	highlight_current_line = true
	caret_blink = true
	var clear := LogUI.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0)
	clear.content_margin_left = 4
	clear.content_margin_top = 6
	clear.content_margin_right = (RIGHT_W if not AppPhone.is_phone() else RIGHT_W_PHONE) + 8.0
	add_theme_stylebox_override("normal", clear)
	add_theme_stylebox_override("focus", clear)
	add_theme_stylebox_override("read_only", clear)
	syntax_highlighter = Highlighter.new()
	add_gutter(GUTTER_TOTAL)
	set_gutter_type(GUTTER_TOTAL, TextEdit.GUTTER_TYPE_CUSTOM)
	set_gutter_custom_draw(GUTTER_TOTAL, _draw_total)
	set_gutter_width(GUTTER_TOTAL, 104 if not AppPhone.is_phone() else int(PHONE_GUTTER_MIN))
	if AppPhone.is_phone():
		caret_changed.connect(func(): if workout_tools: _phone_caret_margin())
	set_gutter_draw(GUTTER_TOTAL, workout_tools)
	text_changed.connect(refresh)
	caret_changed.connect(_on_caret)
	caret_changed.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	refresh()


func is_planned(line: int) -> bool:
	return workout_tools and not planned.is_empty() and planned.has(get_line(line).strip_edges())


## Planned lines still on the page (saved in the page's front matter).
func planned_left() -> Array:
	var out: Array = []
	for i in get_line_count():
		if is_planned(i):
			out.append(get_line(i).strip_edges())
	return out


# ---------------------------------------------------------------- reading the lines

func refresh() -> void:
	var lines: Array = []
	for i in get_line_count():
		lines.append(get_line(i))
	if not workout_tools:
		info = lines.map(func(_l): return {"type": "note", "planned": false, "set_count": 0, "block_sets": 0, "rest_key": "", "rest_name": ""})
		_fit_gutter()
		queue_redraw()
		return
	# The whole page at once: a [Compound] 5x1 multiplies the lines under it (LogParse.parse_page).
	info = LogParse.parse_page(lines, planned, _is_my_name if index != null else Callable())
	var block := -1
	for i in info.size():
		var e: Dictionary = info[i]
		e["block_sets"] = 0
		e["rest_key"] = str(e.get("key", ""))
		e["rest_name"] = str(e.get("name", ""))
		if e.type == "tag":
			block = i
		if e.type == "exercise" and index != null:
			index.resolve_pct(e, page_date)   # "@ 80%" -> a weight from your estimated max
		if e.type == "exercise" and not e.planned and not e.sets.is_empty():
			if block >= 0:
				var bt: Dictionary = info[block]
				if not LogParse.is_compound_tag(str(bt.name)):
					bt.block_sets += e.sets.size()
				elif not bool(bt.get("counted", false)) and (bt.get("members", []) as Array).has(i):
					bt.block_sets += e.sets.size()   # (a compound tag counts only its own group)
			if index != null:
				var prev := index.sessions(e.key, page_id, page_date)
				e["cmp"] = LogParse.compare(e, prev[0] if not prev.is_empty() else {}, LogIndex.best_of(prev), units)
	# A compound group of 2+ shares one rest key (its exercises, in order) and rests after the last.
	for t in info:
		if not bool(t.get("compound", false)):
			continue
		if bool(t.get("counted", false)):
			t.block_sets = int(t.set_count)
		var g: Array = t.members
		if g.size() < 2:
			continue
		var keys: Array = g.map(func(l): return str(info[l].key))
		var names: Array = g.map(func(l): return str(info[l].name))
		for j in g.size():
			var e: Dictionary = info[g[j]]
			e["group"] = g
			e["group_pos"] = j
			e["rest_key"] = "compound:" + "+".join(keys)
			e["rest_name"] = "%s + %d more" % [names[0], g.size() - 1] if g.size() > 2 else " + ".join(names)
	_fit_gutter()
	queue_redraw()


## Margin text for a line: [main, second] (second: rep-equivalents under a line with holds).
## Phone: the margin is narrow so the set lines fit unwrapped - the main total only (the load is on
## the line itself), a hold's pause under it, and the rep-equivalents on the caret line only.
func margin_text(line: int) -> Array:
	var e := line_info(line)
	var ty := str(e.get("type", ""))
	var phone := AppPhone.is_phone()
	if ty == "exercise" and not e.planned and not (e.sets as Array).is_empty():
		var sub := ""
		if LogParse.held_seconds(e) > 0:
			sub = "= %s rep-eq" % LogParse.fmt_eq(LogParse.rep_eq(e))
		elif LogParse.short_hold(e):
			sub = "not counted"
		var total := LogParse.total_text(e)
		if phone and total.contains(" · "):
			var extra := total.get_slice(" · ", 1)
			total = total.get_slice(" · ", 0)
			var is_load := extra.begins_with("+") or extra.begins_with("-") or extra.ends_with("kg") or extra.ends_with("lb")
			if not is_load and (sub.is_empty() or line != get_caret_line()):
				sub = extra
		if phone and sub.ends_with("rep-eq") and line != get_caret_line():
			sub = ""
		return [total, sub]
	if ty == "tag" and bool(e.get("counted", false)):
		var n := int(e.set_count)
		if phone:   # "5 sets" over "5 chains": two short lines instead of one cut-off one
			return ["%d set%s" % [n, "" if n == 1 else "s"], "%d chain%s" % [int(e.chains), "" if int(e.chains) == 1 else "s"]]
		return ["%d set%s · %d chain%s" % [n, "" if n == 1 else "s", int(e.chains), "" if int(e.chains) == 1 else "s"],
			"≈%s a set" % LogParse.format_time(roundi(float(e.longest_s)))]
	if ty == "tag" and int(e.get("block_sets", 0)) > 0:
		return ["%d set%s" % [e.block_sets, "" if e.block_sets == 1 else "s"], ""]
	if ty == "count":
		return ["↑ count", ""]
	return ["", ""]


## The left margin is as wide as its longest total (holds and loads make them long).
func _fit_gutter() -> void:
	var font := get_theme_font("font")
	var fs := maxi(12, get_theme_font_size("font_size") - 6)
	var phone := AppPhone.is_phone()
	var w := 104.0 if not phone else PHONE_GUTTER_MIN
	for i in info.size():
		var mt := margin_text(i)
		if not str(mt[0]).is_empty():
			w = maxf(w, font.get_string_size(str(mt[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + (32.0 if not phone else 22.0))
	w = minf(w, 220.0 if not phone else PHONE_GUTTER_MAX)
	if absf(get_gutter_width(GUTTER_TOTAL) - w) > 1.0:
		set_gutter_width(GUTTER_TOTAL, int(w))


var _margin_caret := -1


## Phone: the rep-equivalents follow the caret, so the margin redraws when it changes lines.
func _phone_caret_margin() -> void:
	if get_caret_line() != _margin_caret:
		_margin_caret = get_caret_line()
		queue_redraw()


func _is_my_name(name: String) -> bool:
	var k := LogParse.key_of(name)
	for n in index.my_names():
		if LogParse.key_of(n) == k:
			return true
	return false


func line_info(line: int) -> Dictionary:
	return info[line] if line >= 0 and line < info.size() else {}


## The exercise the caret is on, else the nearest one above it in the same block ({} if none).
func current_exercise() -> Dictionary:
	var i := get_caret_line()
	while i >= 0 and i < info.size():
		var e: Dictionary = info[i]
		if e.type == "exercise":
			return e
		if e.type == "tag":
			break
		i -= 1
	return {}


## Page totals (LogParse.page_totals): {exercises, sets, reps, seconds, rep_eq, compounds, chains,
## load_s, longest_s}
func totals() -> Dictionary:
	return LogParse.page_totals(info) if workout_tools else {"exercises": 0, "sets": 0, "reps": 0, "seconds": 0,
		"rep_eq": 0.0, "compounds": 0, "chains": 0, "load_s": 0.0, "longest_s": 0.0}


## The compound the caret is in (its tag line, a member, or its count line); {} if none.
func current_compound() -> Dictionary:
	var e := line_info(get_caret_line())
	if e.get("type", "") == "count":
		return line_info(int(e.tag))
	if e.get("type", "") == "tag":
		return e if bool(e.get("compound", false)) else {}
	for t in info:
		if bool(t.get("compound", false)) and (t.get("members", []) as Array).has(get_caret_line()):
			return t
	return {}


func _on_caret() -> void:
	var e := line_info(get_caret_line())
	var key := str(e.get("rest_key", "")) if e.get("type", "") == "exercise" else ""
	# Arriving on an exercise line that has no sets yet = starting it.
	if key != _last_caret_key and not key.is_empty():
		if (e.sets as Array).is_empty():
			exercise_started.emit(key)
		else:
			rest_target_changed.emit(key)
	_last_caret_key = key


# ---------------------------------------------------------------- drawing

func _draw_total(line: int, _gutter: int, area: Rect2) -> void:
	var e := line_info(line)
	var mt := margin_text(line)
	var text := str(mt[0])
	var sub := str(mt[1])
	var col := LogUI.MUTED
	var ty := str(e.get("type", ""))
	if ty == "exercise":
		col = LogUI.HEADING
	elif ty in ["tag", "count"]:
		col = LogUI.PLUM
	elif e.get("planned", false):
		text = "planned"
		col = Color(LogUI.MUTED, 0.6)
	elif ty == "bodyweight":
		text = "weigh-in"
		col = LogUI.LEAF
	if text.is_empty():
		return
	var font := get_theme_font("font")
	var fs := maxi(12, get_theme_font_size("font_size") - 6)
	var sfs := maxi(10, fs - 3)
	var inset := 18.0 if not AppPhone.is_phone() else 15.0   # (room for a compound's bracket)
	text = _fit(font, text, fs, area.size.x - inset - 2.0)
	var mid := area.position.y + (area.size.y + font.get_ascent(fs) - font.get_descent(fs)) / 2.0
	var y := mid if sub.is_empty() else mid - font.get_height(sfs) * 0.5
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2(area.end.x - inset - w, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	if not sub.is_empty():
		sub = _fit(font, sub, sfs, area.size.x - inset - 2.0)
		var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x
		var scol := LogUI.REC if sub == "not counted" else Color(LogUI.MUTED, 0.9)
		draw_string(font, Vector2(area.end.x - inset - sw, y + font.get_height(sfs) + 1), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, scol)


func _fit(font: Font, text: String, fs: int, room: float) -> String:
	while text.length() > 4 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		text = text.left(text.length() - 2) + "."
	return text


func _draw() -> void:
	var h := get_line_height()
	var x := float(get_total_gutter_width()) + 2.0
	draw_line(Vector2(x - 6, 0), Vector2(x - 6, size.y), Color(LogUI.REC, 0.45), 2.0)
	var y0 := 0.0
	if get_line_count() > 0:
		y0 = float(get_rect_at_line_column(get_first_visible_line(), 0).position.y)
	var y := y0 + h - 4.0
	var rule := Color(0.62, 0.45, 0.30, 0.25)
	if workout_tools and wrap_mode != TextEdit.LINE_WRAPPING_NONE and get_line_count() > 0:
		# Wrapped workout pages (phone): one rule under each whole line, so the wrapped end of a long
		# line reads as part of it, not as a line of its own.
		var line := get_first_visible_line()
		while line < get_line_count() and y < size.y:
			y += h * get_line_wrap_count(line)
			draw_line(Vector2(x, y), Vector2(size.x - 12, y), rule, 1.0)
			y += h
			line += 1
	while y < size.y:
		draw_line(Vector2(x, y), Vector2(size.x - 12, y), rule, 1.0)
		y += h
	if not workout_tools or get_line_count() == 0:
		return
	var font := get_theme_font("font")
	var fsize := get_theme_font_size("font_size")
	var mfs := maxi(12, fsize - 6)
	# compound groups: a bracket just left of the red margin line
	var bx := float(get_total_gutter_width()) - 12.0
	for t in info:
		if not bool(t.get("compound", false)) or (t.members as Array).size() < 2:
			continue
		var g: Array = (t.members as Array).duplicate()
		if t.has("count_line"):
			g.append(int(t.count_line))
		if g[g.size() - 1] < get_first_visible_line() or g[0] > get_last_full_visible_line() + 1:
			continue
		var top := get_rect_at_line_column(g[0], 0)
		var bot := get_rect_at_line_column(g[g.size() - 1], 0)
		var y1 := float(top.position.y) + 6.0 if top.position.y >= 0 else 0.0
		var y2 := minf(float(bot.end.y) - 6.0 if bot.position.y >= 0 else size.y, size.y - 2.0)
		var col := Color(LogUI.PLUM, 0.75)
		draw_rect(Rect2(bx, y1, 3, y2 - y1), col)
		draw_rect(Rect2(bx, y1, 7, 3), col)
		draw_rect(Rect2(bx, y2 - 3, 7, 3), col)
	# right margin: vs last time
	for line in range(get_first_visible_line(), mini(get_last_full_visible_line() + 2, get_line_count())):
		var e := line_info(line)
		var short: bool = e.get("type", "") == "exercise" and not (e.get("sets", []) as Array).is_empty() and LogParse.short_hold(e)
		if not e.has("cmp") and not short:
			continue
		var r := get_rect_at_line_column(line, 0)
		if r.position.y < 0:
			continue
		var c: Dictionary = e.get("cmp", {})
		if short:   # a hold under 2 s isn't a hold: say so instead of vs last time
			c = {"mark": "short", "text": "under %d s" % LogParse.HOLD_MIN_S}
		var txt := str(c.text)
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, mfs).x
		var baseline := float(r.position.y) + (float(r.size.y) + font.get_ascent(mfs) - font.get_descent(mfs)) / 2.0
		draw_string(font, Vector2(size.x - 10 - w, baseline), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, mfs, MARK_COLOURS.get(c.mark, LogUI.MUTED))
	_draw_ghost(font, fsize)


# ---------------------------------------------------------------- Tab

var _drag := PhoneDragScroll.new()


func _gui_input(event: InputEvent) -> void:
	if AppPhone.is_phone() and _drag.handle(self, event):
		accept_event()
		return
	if not (event is InputEventKey and event.pressed):
		return
	if event.keycode == KEY_TAB and not (event.shift_pressed or event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
		if workout_tools and accept_suggestion():
			accept_event()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and workout_tools and not event.echo:
		var e := line_info(get_caret_line())
		if e.get("type", "") == "exercise" and not (e.sets as Array).is_empty() and not e.planned:
			# in a compound group: rest only after its last exercise
			if not e.has("group") or int(e.group_pos) == (e.group as Array).size() - 1:
				set_logged.emit.call_deferred(str(e.rest_key))


## What Tab would do here: {kind: "tag" | "name" | "numbers" | "confirm", text, ghost} or {}.
func suggestion() -> Dictionary:
	if not workout_tools or has_selection():
		return {}
	var line := get_caret_line()
	if is_planned(line):
		return {"kind": "confirm", "text": "", "ghost": ""}
	var text := get_line(line)
	var col := get_caret_column()
	var rest := text.substr(col).strip_edges()
	var before := text.left(col)
	var b := before.strip_edges()
	# [tag
	if b.begins_with("[") and not b.contains("]") and (rest.is_empty() or rest == "]") and b.length() <= 24:
		var name := _tag_suggestion(line, b.substr(1).strip_edges(true, false))
		if name.is_empty():
			return {}
		var typed := b.substr(1).strip_edges(true, false)
		var ghost := (name.substr(typed.length()) if name.to_lower().begins_with(typed.to_lower()) else "  -> " + name) + ("" if rest == "]" else "]")
		return {"kind": "tag", "text": name, "ghost": ghost}
	if not rest.is_empty() or b.is_empty() or b.begins_with("-") or b.begins_with("#"):
		return {}
	# a whole known name -> last time's numbers
	var e := line_info(line)
	if e.get("type", "") == "exercise" and (e.sets as Array).is_empty() and index != null:
		var nums := index.last_numbers(str(e.key), page_id, page_date)
		if not nums.is_empty():
			var sep := "" if before.ends_with("  ") else ("  " if not before.ends_with(" ") else " ")
			return {"kind": "numbers", "text": sep + nums, "ghost": sep + nums}
	# part of a name -> the name
	if b.length() >= 2 and not _has_digit(b):
		var name := _name_suggestion(b)
		if not name.is_empty() and LogParse.key_of(name) != LogParse.key_of(b):
			var ghost := name.substr(b.length()) if name.to_lower().begins_with(b.to_lower()) else "  -> " + name
			return {"kind": "name", "text": name, "ghost": ghost}
	return {}


static func _has_digit(s: String) -> bool:
	for ch in s:
		if ch >= "0" and ch <= "9":
			return true
	return false


## Your own names (most recent first), then the built-in list: prefix of the whole name first,
## then a prefix of any word ("lever" -> Front lever...).
func _name_suggestion(typed: String) -> String:
	var t := LogParse.normalize(typed)
	if t.is_empty():
		return ""
	var pool: Array = index.my_names() if index != null else []
	for c in _catalog_by_style():
		pool.append(c.name)
	for n in pool:
		if LogParse.normalize(n).begins_with(t) or str(n).to_lower().begins_with(typed.to_lower()):
			return n
	for n in pool:
		for w in LogParse.normalize(n).split(" "):
			if w.begins_with(t.get_slice(" ", 0)) and LogParse.normalize(n).contains(t):
				return n
	return ""


## The built-in list with what you train first (PROFILE), the rest after in their usual order.
static var _styled := {}
static func _catalog_by_style() -> Array:
	var st := LogParse.style
	if _styled.has(st):
		return _styled[st]
	var order: Array = LogParse.STYLE_GROUPS.get(st, [])
	var list := LogParse.catalog().duplicate()
	var rank := func(c): return order.find(c.group) if order.has(c.group) else order.size()
	var idx := {}
	for i in list.size():
		idx[list[i].name] = i
	list.sort_custom(func(a, b): return rank.call(a) < rank.call(b) or (rank.call(a) == rank.call(b) and idx[a.name] < idx[b.name]))
	_styled[st] = list
	return list


func _tag_suggestion(line: int, typed: String) -> String:
	var low := typed.to_lower()
	var used: Array = []
	for i in get_line_count():
		var t := get_line(i).strip_edges()
		if i != line and t.begins_with("[") and t.contains("]"):
			var n := t.trim_prefix("[").get_slice("]", 0).strip_edges()
			if not used.has(n) and not TAG_NAMES.has(n):
				used.append(n)
	# tags already on the page first (what you use), then the usual ones
	var on_page: Array = []
	for i in get_line_count():
		var t := get_line(i).strip_edges()
		if i != line and t.begins_with("[") and t.contains("]"):
			var n := t.trim_prefix("[").get_slice("]", 0).strip_edges()
			if not on_page.has(n):
				on_page.append(n)
	for n in on_page + TAG_NAMES + used:
		if low.is_empty():
			return n
		if n.to_lower() == low:
			return ""
		if n.to_lower().begins_with(low):
			return n
	return ""


func accept_suggestion() -> bool:
	var s := suggestion()
	if s.is_empty():
		return false
	var line := get_caret_line()
	begin_complex_operation()
	match s.kind:
		"confirm":
			planned.erase(get_line(line).strip_edges())
			# on to the next planned line
			for i in range(line + 1, get_line_count()):
				if is_planned(i):
					set_caret_line(i)
					break
			set_caret_column(get_line(get_caret_line()).length())
		"tag":
			select(line, 0, line, get_line(line).length())
			insert_text_at_caret("[" + s.text + "]")
			if line + 1 < get_line_count() and get_line(line + 1).strip_edges().is_empty():
				set_caret_line(line + 1)
				set_caret_column(0)
			else:
				insert_text_at_caret("\n")
		"name":
			var indent := get_line(line).length() - get_line(line).strip_edges(true, false).length()
			select(line, indent, line, get_line(line).length())
			insert_text_at_caret(s.text)
		"numbers":
			set_caret_column(get_line(line).length())
			insert_text_at_caret(s.text)
	end_complex_operation()
	refresh()
	if s.kind == "name":
		var rk := str(line_info(line).get("rest_key", LogParse.key_of(s.text)))
		if rk != _last_caret_key:
			exercise_started.emit(rk)
		_last_caret_key = rk
	return true


func _draw_ghost(font: Font, fsize: int) -> void:
	if not has_focus():
		return
	var s := suggestion()
	if s.is_empty() or str(s.ghost).is_empty():
		return
	var line := get_caret_line()
	var at := get_rect_at_line_column(line, get_caret_column())
	if at.position.y < 0:
		return
	var x := get_caret_draw_pos().x
	var baseline := float(at.position.y) + (float(at.size.y) + font.get_ascent(fsize) - font.get_descent(fsize)) / 2.0
	var colour := Color(LogUI.PLUM, 0.45) if s.kind == "tag" else Color(LogUI.MUTED, 0.6)
	draw_string(font, Vector2(x + 1, baseline), s.ghost, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, colour)
	var gx := x + 1 + font.get_string_size(s.ghost, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + 10.0
	var hs := maxi(11, fsize - 6)
	var hint := "Tab"
	var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hs).x
	if gx + hw + 10 > size.x - RIGHT_W:
		return
	var box := Rect2(gx, float(at.position.y) + (float(at.size.y) - hs - 8) / 2.0, hw + 10, hs + 8)
	draw_rect(box, Color(LogUI.MUTED, 0.6), false, 1.0)
	draw_string(font, Vector2(gx + 5, box.position.y + 4 + font.get_ascent(hs)), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hs, Color(LogUI.MUTED, 0.85))
