class_name LogBodyMap
extends Control

## A pixel front/back figure, each muscle region tinted by its hard sets (the max of the muscles
## drawn in it), ink outlines, whole-pixel cells. Hover a region for its muscles and numbers.

const CELL := 6.0
const GRID := Vector2(22, 48)
const GAP := 4.0   # cells between the figures
## Tint steps by hard sets in the window (per week when the window is longer than a week).
const STEPS := [0.01, 2.0, 5.0, 10.0, 20.0]

## region -> [front?, rects in cells, muscles]
const REGIONS := {
	"Traps": [true, [[7, 6, 8, 2]], ["upper_trapezius"]],
	"Front delts": [true, [[3, 8, 4, 4], [15, 8, 4, 4]], ["anterior_deltoid", "lateral_deltoid"]],
	"Chest": [true, [[7, 8, 8, 5]], ["pectoralis_major"]],
	"Biceps": [true, [[2, 12, 3, 6], [17, 12, 3, 6]], ["biceps_brachii", "brachialis"]],
	"Forearms": [true, [[1, 18, 3, 7], [18, 18, 3, 7]], ["forearm_flexors", "brachioradialis"]],
	"Abs": [true, [[8, 13, 6, 9]], ["rectus_abdominis"]],
	"Obliques / serratus": [true, [[6, 13, 2, 9], [14, 13, 2, 9]], ["obliques", "serratus_anterior", "trunk_stabilizers"]],
	"Hip flexors": [true, [[7, 22, 8, 2]], ["hip_flexors"]],
	"Quads": [true, [[6, 24, 4, 13], [12, 24, 4, 13]], ["quadriceps"]],
	"Adductors": [true, [[10, 24, 2, 10]], ["adductors"]],
	"Shins": [true, [[6, 38, 4, 9], [12, 38, 4, 9]], ["tibialis_anterior"]],
	"Upper back (traps)": [false, [[7, 6, 8, 3]], ["upper_trapezius"]],
	"Rear delts": [false, [[3, 8, 4, 4], [15, 8, 4, 4]], ["posterior_deltoid"]],
	"Mid back": [false, [[8, 9, 6, 4]], ["rhomboids", "lower_trapezius", "scapular_stabilizers"]],
	"Lats": [false, [[5, 12, 4, 8], [13, 12, 4, 8]], ["latissimus_dorsi"]],
	"Triceps": [false, [[2, 12, 3, 6], [17, 12, 3, 6]], ["triceps_brachii"]],
	"Grip": [false, [[1, 18, 3, 7], [18, 18, 3, 7]], ["forearm_flexors", "brachioradialis"]],
	"Lower back": [false, [[9, 13, 4, 9]], ["erector_spinae"]],
	"Glutes": [false, [[6, 22, 10, 5]], ["gluteus_maximus", "gluteus_medius"]],
	"Hamstrings": [false, [[6, 27, 4, 10], [12, 27, 4, 10]], ["hamstrings"]],
	"Calves": [false, [[6, 38, 4, 9], [12, 38, 4, 9]], ["gastrocnemius", "soleus"]],
}
## The outline both figures share (head, torso, arms, legs) - drawn in paper under the regions.
const SILHOUETTE := [[8, 0, 6, 6], [6, 6, 10, 18], [3, 8, 16, 4], [1, 12, 4, 13], [17, 12, 4, 13], [6, 22, 10, 6],
	[6, 24, 4, 23], [12, 24, 4, 23]]

var sets := {}       # muscle -> hard sets (already per week)
var load := {}       # muscle -> load index


func _init() -> void:
	custom_minimum_size = Vector2((GRID.x * 2.0 + GAP) * CELL, GRID.y * CELL + 18.0)
	tooltip_text = " "   # enables _get_tooltip
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_data(muscle_sets: Dictionary, muscle_load: Dictionary) -> void:
	sets = muscle_sets
	load = muscle_load
	queue_redraw()


static func value_of(region: String, muscle_sets: Dictionary) -> float:
	var v := 0.0
	for m in REGIONS[region][2]:
		v = maxf(v, float(muscle_sets.get(m, 0.0)))
	return v


static func tint(v: float) -> Color:
	if v < STEPS[0]:
		return LogUI.PAPER_HI
	var cols := [Color("f3dfa2"), LogUI.GOLD_LIGHT, LogUI.GOLD, Color("d9822b"), Color("b6452c")]
	var i := 0
	while i < STEPS.size() - 1 and v >= STEPS[i + 1]:
		i += 1
	return cols[i]


func _origin(front: bool) -> Vector2:
	return Vector2(0.0 if front else (GRID.x + GAP) * CELL, 0.0)


func _draw() -> void:
	LogUI.init_fonts()
	for front in [true, false]:
		var o := _origin(front)
		# ink outline: the silhouette grown by one pixel, then paper
		for r in SILHOUETTE:
			draw_rect(Rect2(o + Vector2(r[0], r[1]) * CELL - Vector2(2, 2), Vector2(r[2], r[3]) * CELL + Vector2(4, 4)), LogUI.INK)
		for r in SILHOUETTE:
			draw_rect(Rect2(o + Vector2(r[0], r[1]) * CELL, Vector2(r[2], r[3]) * CELL), Color("e8d7ad"))
		for name in REGIONS:
			if bool(REGIONS[name][0]) != front:
				continue
			var c := tint(value_of(name, sets))
			for r in REGIONS[name][1]:
				var rect := Rect2(o + Vector2(r[0], r[1]) * CELL, Vector2(r[2], r[3]) * CELL)
				draw_rect(rect, Color(LogUI.INK, 0.55))
				draw_rect(rect.grow(-1), c)
				draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(rect.size.x - 2, 1)), Color(1, 1, 1, 0.25))
		var label := "FRONT" if front else "BACK"
		var tw := LogUI.pixel_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string(LogUI.pixel_font, o + Vector2((GRID.x * CELL - tw) / 2.0, GRID.y * CELL + 14.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, LogUI.MUTED)


## The region under a point ("" if none).
func region_at(p: Vector2) -> String:
	for name in REGIONS:
		var o := _origin(bool(REGIONS[name][0]))
		for r in REGIONS[name][1]:
			if Rect2(o + Vector2(r[0], r[1]) * CELL, Vector2(r[2], r[3]) * CELL).has_point(p):
				return name
	return ""


func _get_tooltip(at: Vector2) -> String:
	var name := region_at(at)
	if name.is_empty():
		return ""
	var lines: PackedStringArray = [name]
	for m in REGIONS[name][2]:
		lines.append("%s: %s hard sets · load %d" % [LogBody.label(m), LogBody.fmt_sets(float(sets.get(m, 0.0))), roundi(float(load.get(m, 0.0)))])
	return "\n".join(lines)
