class_name LogIndex
extends RefCounted

## Every exercise you've logged, read from the pages of your training books (kind "journal" =
## TRAINING: one page per day, titled yyyy-mm-dd). Nothing is stored: pages are re-read when their
## file changes (mtime), so editing the text is the only truth.
## A session = one exercise on one day (lines of the same exercise on a page are merged).

var store: LogStore
var _pages := {}     # path -> {mtime, date, page_id, book_id, lines: [parsed]}
## Sync conflict copies of a day that is still there ("2026-12-18 (conflict PC ...).md" next to
## "2026-12-18.md"): shown in the calendar, but never counted in stats or history, so the day's
## sets aren't counted twice while both versions are kept.
var _copies := {}
var _scanned_ms := -100000


## Forget the cache (after saving / moving / deleting pages). File times only have 1 s
## resolution, so a page saved twice within a second must be dropped, not just re-stat'ed.
func invalidate(page_id := "") -> void:
	_scanned_ms = -100000
	for p in _pages.keys():
		if page_id.is_empty() or _pages[p].page_id == page_id:
			_pages.erase(p)
	_copies.clear()


func _init(s: LogStore) -> void:
	store = s


## Planned lines (copied from last time / a routine, not done yet) - front matter "planned".
static func planned_of(page: Dictionary) -> Array:
	var raw := str(page.get("planned", ""))
	if raw.is_empty():
		return []
	var v = JSON.parse_string(raw)
	return v if v is Array else []


static func page_date(page: Dictionary) -> String:
	var t := str(page.get("title", ""))
	if t.length() == 10 and t[4] == "-" and t[7] == "-":
		return t
	return str(page.get("created", "")).left(10)


func _scan() -> void:
	# Typing re-reads the margins on every key: don't stat every file each time.
	if Time.get_ticks_msec() - _scanned_ms < 1500:
		return
	_scanned_ms = Time.get_ticks_msec()
	var seen := {}
	for b in store.books:
		if str(b.kind) != "journal":
			continue
		var files := {}
		for e in b.pages:
			files[str(e.file)] = true
		for e in b.pages:
			var path := store.page_path(b, e)
			var cf := LogStore.conflict_of(str(e.file))
			var copy := not cf.is_empty() and files.has(str(cf.original))
			var into := _copies if copy else _pages
			seen[path] = "copy" if copy else "page"
			var mt := FileAccess.get_modified_time(path)
			if into.has(path) and int(into[path].mtime) == mt:
				continue
			_pages.erase(path)
			_copies.erase(path)
			var page := store.load_page(b, str(e.id))
			if page.is_empty():
				continue
			into[path] = {"mtime": mt, "date": page_date(page), "page_id": str(e.id), "book_id": str(b.id),
				"book_title": str(b.title), "routine": str(page.get("routine", "")),
				"lines": parse_body(str(page.body), planned_of(page)), "raw": parse_lines(str(page.body), planned_of(page)),
				"notes": notes_of(str(page.body)), "bw": weighin_of(str(page.body), planned_of(page))}
	for p in _pages.keys():
		if seen.get(p, "") != "page":
			_pages.erase(p)
	for p in _copies.keys():
		if seen.get(p, "") != "copy":
			_copies.erase(p)


## The page's weigh-in ("Bodyweight 76.4kg"; the last one if there are several), 0 if none.
static func weighin_of(body: String, planned: Array = []) -> float:
	var kg := 0.0
	for line in body.split("\n"):
		if planned.has(line.strip_edges()):
			continue   # a weigh-in copied from a routine isn't one until you confirm it
		var e := LogParse.parse_line(line)
		if e.type == "bodyweight":
			kg = float(e.kg)
	return kg


# ---------------------------------------------------------------- profile + bodyweight

func setting(key: String, fallback = null):
	return store.state.get("settings", {}).get(key, fallback)


func ratio_mode() -> String:
	return str(setting("ratio", "exact"))


## Bodyweight on a date: the last weigh-in on or before it, else the PROFILE's (0 = unknown).
## Ratios use the weight you were that day, so old ones don't change when you do.
func bodyweight_on(date: String) -> float:
	_scan()
	var best_date := ""
	var kg := 0.0
	for p in _pages.values():
		if float(p.get("bw", 0.0)) > 0.0 and str(p.date) <= date and str(p.date) >= best_date:
			best_date = p.date
			kg = float(p.bw)
	return kg if kg > 0.0 else float(setting("bw_kg", 0.0))


## Every weigh-in, oldest first: [{date, kg}]
func weighins() -> Array:
	_scan()
	var out: Array = []
	for p in _pages.values():
		if float(p.get("bw", 0.0)) > 0.0:
			out.append({"date": p.date, "kg": float(p.bw)})
	out.sort_custom(func(a, b): return str(a.date) < str(b.date))
	return out


## Best estimated 1RM of an exercise from sessions before `date` (kg; 0 if none).
func e1rm_before(key: String, date: String) -> float:
	_scan()
	var best := 0.0
	for p in _pages.values():
		if str(p.date) >= date:
			continue
		for e in p.lines:
			if e.key == key and float(e.get("pct", 0.0)) <= 0.0:
				var x := LogParse.e1rm(e, LogParse.best_set(e), bodyweight_on(str(p.date)))
				if not x.is_empty():
					best = maxf(best, float(x.kg))
	return best


## "@ 80%": the load from your estimated max before that day (rounded to 2.5 kg / 5 lb).
func resolve_pct(e: Dictionary, date: String) -> void:
	if float(e.get("pct", 0.0)) <= 0.0 or absf(float(e.get("load_kg", 0.0))) > 0.01:
		return
	var max_kg := e1rm_before(str(e.key), date)
	if max_kg <= 0.0:
		return
	var step := 5.0 * LogParse.LB_TO_KG if LogParse.default_unit == "lb" else 2.5
	e.load_kg = roundf(max_kg * float(e.pct) / 100.0 / step) * step
	e.load_text = "@ %s%% ≈ %s" % [("%.1f" % e.pct).trim_suffix(".0"), LogParse.fmt_kg(e.load_kg, LogParse.default_unit)]


## Powerlifting: heaviest weight lifted and best e1RM for squat / bench / deadlift, the total of
## the heaviest, and DOTS (needs bodyweight + sex). {} until one of the three is logged.
const LIFTS := {"squat": ["Back Squat"], "bench": ["Bench Press"], "deadlift": ["Deadlift", "Sumo Deadlift"]}
func powerlifting() -> Dictionary:
	_scan()
	var out := {}
	for lift in LIFTS:
		var keys: Array = LIFTS[lift].map(func(n): return LogParse.key_of(n))
		var x := {"heaviest": 0.0, "e1rm": 0.0, "date": ""}
		for p in _pages.values():
			for e in p.lines:
				if not keys.has(e.key):
					continue
				var line_load := float(e.load_kg)
				for s in e.sets:
					if not bool(s.fail) and float(s.get("load_kg", line_load)) > float(x.heaviest):
						x.heaviest = float(s.get("load_kg", line_load))
						x.date = p.date
				var m := LogParse.e1rm(e, LogParse.best_set(e), 0.0)
				if not m.is_empty():
					x.e1rm = maxf(float(x.e1rm), float(m.kg))
		if float(x.heaviest) > 0.0:
			out[lift] = x
	if out.is_empty():
		return {}
	var today := Time.get_date_string_from_system()
	var bw := bodyweight_on(today)
	var total := 0.0
	var est := 0.0
	for lift in LIFTS:
		total += float(out.get(lift, {}).get("heaviest", 0.0))
		est += float(out.get(lift, {}).get("e1rm", 0.0))
	var all := out.size() == 3
	out["total"] = total if all else 0.0
	out["est_total"] = est if all else 0.0
	out["bw"] = bw
	out["dots"] = LogParse.dots(total, bw, str(setting("sex", ""))) if all else 0.0
	out["est_dots"] = LogParse.dots(est, bw, str(setting("sex", ""))) if all else 0.0
	return out


## "Quoted notes" on a page: whole lines as they are, exercise lines as "Name: note".
static func notes_of(body: String) -> Array:
	var out: Array = []
	for line in body.split("\n"):
		var e := LogParse.parse_line(line)
		if str(e.get("quote", "")).is_empty():
			continue
		out.append(str(e.quote) if e.type == "note" else "%s: %s" % [e.name, e.quote])
	return out


## Exercise lines with sets that are done (not planned), one per line, with their line number.
## Read as a whole page (LogParse.parse_page), so a counted [Compound]'s lines carry every chain.
static func parse_lines(body: String, planned: Array = []) -> Array:
	var skip := {}
	for t in planned:
		skip[str(t).strip_edges()] = true
	var out: Array = []
	var page := LogParse.parse_page(Array(body.split("\n")), skip)
	var block := ""
	var block_line := -1
	for i in page.size():
		var e: Dictionary = page[i]
		if bool(e.planned):
			continue
		if e.type == "tag":
			block = str(e.name)
			block_line = i
		if e.type == "exercise" and not e.sets.is_empty():
			e["line"] = i
			e["block"] = block
			e["block_line"] = block_line
			out.append(e)
	return out


## Exercise lines of a page body that are done (not planned), merged per exercise.
static func parse_body(body: String, planned: Array = []) -> Array:
	var by_key := {}
	var order: Array = []
	var skip := {}
	for t in planned:
		skip[str(t).strip_edges()] = true
	for e in LogParse.parse_page(Array(body.split("\n")), skip):
		if bool(e.planned) or e.type != "exercise" or e.sets.is_empty():
			continue
		if not e.has("hard_sets"):
			e["hard_sets"] = (e.sets as Array).size()
		if not by_key.has(e.key):
			by_key[e.key] = e.duplicate(true)
			order.append(e.key)
		else:
			var m: Dictionary = by_key[e.key]
			m.sets.append_array(e.sets)
			m.total = int(m.total) + int(e.total)
			m.set_count = int(m.set_count) + int(e.set_count)
			m.hard_sets = int(m.hard_sets) + int(e.hard_sets)
			m.erase("shown")
			if float(e.load_kg) > float(m.load_kg):
				m.load_kg = e.load_kg
				m.load_text = e.load_text
	return order.map(func(k): return by_key[k])


## Sessions of one exercise, newest first, from pages other than `exclude_page`, dated on or
## before `before` ("" = any date): [{date, page_id, book_id, name, numbers, total, unit, load_kg, load_text, sets, best}]
func sessions(key: String, exclude_page := "", before := "") -> Array:
	_scan()
	var out: Array = []
	for p in _pages.values():
		if p.page_id == exclude_page or (not before.is_empty() and str(p.date) > before):
			continue
		for e in p.lines:
			if e.key == key:
				var s: Dictionary = e.duplicate()
				s["date"] = p.date
				s["page_id"] = p.page_id
				s["book_id"] = p.book_id
				resolve_pct(s, str(p.date))
				s["best"] = LogParse.best_set(s)
				s["bw_kg"] = bodyweight_on(str(p.date))
				s["ratio"] = LogParse.ratio(s, s.best, s.bw_kg, ratio_mode())
				s["e1rm"] = LogParse.e1rm(s, s.best, s.bw_kg)
				out.append(s)
	out.sort_custom(func(a, b): return str(a.date) > str(b.date))
	return out


## Best set across sessions ([] if none).
static func best_of(list: Array) -> Array:
	var best: Array = []
	for s in list:
		if best.is_empty() or LogParse.better(s.best, best):
			best = s.best
	return best


## Names you've written, most recent first (as you wrote them last).
func my_names() -> Array:
	_scan()
	var latest := {}
	for p in _pages.values():
		for e in p.lines:
			if not latest.has(e.key) or str(p.date) > str(latest[e.key][0]):
				latest[e.key] = [p.date, e.name]
	var keys := latest.keys()
	keys.sort_custom(func(a, b): return str(latest[a][0]) > str(latest[b][0]))
	return keys.map(func(k): return latest[k][1])


## What Tab fills in after a name: the numbers you wrote last time ("" if never).
func last_numbers(key: String, exclude_page := "", before := "") -> String:
	var s := sessions(key, exclude_page, before)
	return "" if s.is_empty() else str(s[0].numbers)


## Every exercise you've logged, most recently done first:
## [{key, name, sessions, first, last, unit, best: [load_kg, value], best_text}]
func exercises() -> Array:
	_scan()
	var by := {}
	for p in _pages.values():
		for e in p.lines:
			var x: Dictionary = by.get(e.key, {"key": e.key, "name": e.name, "sessions": 0, "first": p.date, "last": "", "unit": e.unit, "best": [], "best_text": "",
				"ratio": {}, "e1rm": {}, "kind": e.get("kind", "")})
			x.sessions += 1
			if str(p.date) >= str(x.last):
				x.last = p.date
				x.name = e.name
			if str(p.date) < str(x.first):
				x.first = p.date
			var r: Dictionary = e.duplicate()
			resolve_pct(r, str(p.date))
			var b := LogParse.best_set(r)
			if x.best.is_empty() or LogParse.better(b, x.best):
				x.best = b
				x.best_text = best_text(b, r)
			var bw := bodyweight_on(str(p.date))
			var ra := LogParse.ratio(r, b, bw, ratio_mode())
			if not ra.is_empty() and (x.ratio.is_empty() or float(ra.value) > float(x.ratio.value)):
				x.ratio = ra   # (the strongest ratio - your weight can change between sessions)
			var m := LogParse.e1rm(r, b, bw)
			if not m.is_empty() and (x.e1rm.is_empty() or float(m.kg) > float(x.e1rm.kg)):
				x.e1rm = m
			by[e.key] = x
	var out := by.values()
	out.sort_custom(func(a, b): return str(a.last) > str(b.last) or (str(a.last) == str(b.last) and str(a.name) < str(b.name)))
	return out


## "12 reps @ +10kg" / "15 s"
static func best_text(best: Array, e: Dictionary) -> String:
	var t := ("%d s" % best[1]) if str(e.get("unit", "reps")) == "s" else ("%d rep%s" % [best[1], "" if int(best[1]) == 1 else "s"])
	if bool(e.get("per_side", false)):
		t += "/side"
	if absf(float(best[0])) > 0.01 or str(e.get("load_text", "")).begins_with("@"):
		var lt := str(e.load_text).trim_prefix("@ ")
		if LogParse._per_set(e) or lt.is_empty():   # a weight per set: the best set's own
			lt = LogParse.fmt_kg(float(best[0]), LogParse.default_unit)
		t += " @ " + lt
	if best.size() > 2 and int(best[2]) > 0:
		t += " · %ds hold" % int(best[2])
	return t


## Sets of each counted compound on a page (its exercises add none themselves): one per compound.
static func _compound_sets(raw: Array) -> Array:
	var seen := {}
	for e in raw:
		if bool(e.get("in_compound", false)):
			seen[str(e.get("block_line", ""))] = int(e.hard_sets)
	return seen.values()


## Monday of the week a date (yyyy-mm-dd) is in.
static func week_start(date: String) -> String:
	var u := Time.get_unix_time_from_datetime_string(date + "T12:00:00")
	var wd := int(Time.get_datetime_dict_from_unix_time(u).weekday)   # 0 = Sunday
	return Time.get_date_string_from_unix_time(u - ((wd + 6) % 7) * 86400)


static func add_days(date: String, days: int) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(date + "T12:00:00") + days * 86400)


## Totals for the week starting `monday` (all training books): {sessions, sets, reps, seconds}.
## One-sided exercises count both sides, like the page footer.
func week_totals(monday: String) -> Dictionary:
	_scan()
	var end := add_days(monday, 7)
	var t := {"sessions": 0, "sets": 0, "reps": 0, "seconds": 0}
	for p in _pages.values():
		if str(p.date) < monday or str(p.date) >= end or p.lines.is_empty():
			continue
		t.sessions += 1
		for s in _compound_sets(p.raw):
			t.sets += s
		for e in p.lines:
			t.sets += int(e.get("set_count", e.sets.size()))
			t.seconds += LogParse.held_seconds(e)   # holds + the pause on every rep
			if e.unit != "s":
				t.reps += int(e.total) * (2 if e.per_side else 1)
	return t


## Volume (reps or seconds) of one exercise per week, oldest -> newest, `weeks` weeks ending
## with the week of `today`: [{week, total, sessions}]
func weekly(key: String, weeks: int, today: String) -> Array:
	var list := sessions(key)
	var first := add_days(week_start(today), -7 * (weeks - 1))
	var out: Array = []
	for i in weeks:
		out.append({"week": add_days(first, 7 * i), "total": 0, "sessions": 0})
	for s in list:
		var ws := week_start(str(s.date))
		if ws < first:
			continue
		var i := 0
		while i < out.size() and str(out[i].week) != ws:
			i += 1
		if i < out.size():
			out[i].total += int(s.total) * (2 if s.per_side else 1)
			out[i].sessions += 1
	return out


## Every set ever logged as CSV (one row per set), oldest first.
func csv() -> String:
	_scan()
	var rows: PackedStringArray = ["date,book,routine,exercise,set,value,unit,failed,load_kg,load,hold_s,tempo,per_side,rest_s,rpe,bodyweight_kg,x_bw,e1rm_kg"]
	var mode := ratio_mode()
	var pages := _pages.values()
	pages.sort_custom(func(a, b): return str(a.date) < str(b.date))
	for p in pages:
		var bw := bodyweight_on(str(p.date))
		for e0 in p.raw:
			var e: Dictionary = e0.duplicate()
			resolve_pct(e, str(p.date))
			for i in e.sets.size():
				var s: Dictionary = e.sets[i]
				var load := float(s.get("load_kg", e.load_kg))
				var one := [load, int(s.v), int(e.get("hold_s", 0))]
				var ra := LogParse.ratio(e, one, bw, mode)
				var m := LogParse.e1rm(e, one, bw)
				rows.append(",".join(PackedStringArray([p.date, _csv(p.book_title), _csv(p.routine), _csv(e.name), str(i + 1), str(s.v),
					"seconds" if e.unit == "s" else "reps", "yes" if s.fail else "", _num(load) if absf(load) > 0.01 else "",
					_csv(LogParse.fmt_kg(load, LogParse.default_unit) if s.has("load_kg") else str(e.load_text).trim_prefix("@ ")),
					str(e.hold_s) if int(e.get("hold_s", 0)) > 0 else "", e.tempo, "yes" if e.per_side else "", str(e.rest_s) if int(e.rest_s) > 0 else "",
					_num(float(e.rpe)) if float(e.get("rpe", 0.0)) > 0.0 else "", _num(bw) if bw > 0.0 else "",
					_num(float(ra.value) / (100.0 if ra.what == "added" else 1.0)) if not ra.is_empty() else "",
					_num(float(m.kg)) if not m.is_empty() else ""])))
	return "\n".join(rows) + "\n"


static func _num(v: float) -> String:
	return ("%.2f" % v).trim_suffix("0").trim_suffix("0").trim_suffix(".")


static func _csv(s: String) -> String:
	if s.contains(",") or s.contains("\"") or s.contains("\n"):
		return "\"" + s.replace("\"", "\"\"") + "\""
	return s


## Training pages with their totals (for the shelf card / sidebar): [{date, page_id, tag, sets}]
func day_summaries(book: Dictionary) -> Dictionary:
	_scan()
	var out := {}
	for p in _pages.values() + _copies.values():
		if p.book_id != str(book.id):
			continue
		var sets := 0
		for s in _compound_sets(p.raw):
			sets += s
		for e in p.lines:
			sets += int(e.get("set_count", e.sets.size()))
		out[p.page_id] = {"sets": sets, "exercises": p.lines.size(), "notes": p.get("notes", []), "date": p.date,
			"lines": p.lines.map(func(e): return {"name": e.name, "text": LogParse.total_text(e)})}
	return out


## Compare one completed working set with strictly earlier dates. Use raw lines:
## merged sessions lose individual loads, pauses and effort. Never feed this into PRs.
func personal_comparison(key: String, through: String) -> Dictionary:
	_scan()
	var latest := ""
	var current := {}
	var records := {}
	# Walk dates once to avoid scanning the whole journal for every weigh-in.
	var pages := _pages.values()
	pages.sort_custom(func(a, b): return str(a.date) < str(b.date))
	var masses := {}
	for page in pages:
		if float(page.bw) > 0:
			masses[str(page.date)] = float(page.bw)
	var mass := float(setting("bw_kg", 0.0))
	for page in pages:
		var day := str(page.date)
		if day > through:
			break
		mass = float(masses.get(day, mass))
		for e in page.raw:
			if e.key != key or str(e.block).to_lower().begins_with("warm"):
				continue
			if day > latest:
				latest = day
				current = {}
			var entry := LogParse.lookup(str(e.name))
			if entry.is_empty() or entry.kind == "skill" or "assist" in str(entry.name).to_lower() or float(e.pct) > 0:
				continue
			var external := str(entry.kind) in LogParse.EXTERNAL
			var held := str(e.unit) == "s"
			var bw := 0.0 if external else mass
			if not external and bw <= 0:
				continue
			var share := LogBody.load_share(entry, LogBody.adjusted(LogBody.profile(entry.profile), entry))
			for bout in e.sets:
				var kg := float(bout.get("load_kg", e.load_kg)) * (2 if e.pair else 1)
				if bout.fail or bout.v <= 0 or kg < 0 or (external and kg <= 0):
					continue
				var resistance := kg + bw * share
				if not held and resistance <= 0:
					continue
				var signature := str([entry.name, e.unit, e.per_side, e.pair, e.tempo, e.hold_s,
					snappedf(kg, 0.01) if held else int(bout.v), snappedf(bw, 0.01) if held else 0.0])
				var value := float(bout.v) if held else resistance
				var row := {"date": day, "value": value, "signature": signature, "held": held,
					"per_side": bool(e.per_side), "external": external, "reps": int(bout.v), "pause": int(e.hold_s), "tempo": str(e.tempo),
					"rpe": float(e.rpe), "rir": int(e.rir), "kg": kg, "bw": bw}
				if not records.has(signature):
					records[signature] = []
				records[signature].append(row)
				if day == latest and (current.is_empty() or kg > current.kg or (kg == current.kg and bout.v > current.reps)):
					current = row
	if current.is_empty():
		return {}
	var prior := {}
	for row in records[current.signature]:
		if row.date < latest and (prior.is_empty() or row.value > prior.value or (row.value == prior.value and row.date > prior.date)):
			prior = row
	return {"current": current, "prior": prior}
