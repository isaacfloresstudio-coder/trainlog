class_name PocketExerciseCatalogService
extends RefCounted

const RINGS_ANATOMY := preload("res://addons/pocketlog_core/scripts/rings_anatomy_profiles.gd")
const BARBELL_ANATOMY := preload("res://addons/pocketlog_core/scripts/barbell_anatomy_profiles.gd")
const ID_REDIRECTS := preload("res://addons/pocketlog_core/scripts/exercise_id_redirects.gd")
## Text fields a legacy base record lacks (it shows a generated placeholder)
## and inherits from the duplicate expansion record it absorbs.
const INHERITED_TEXT_FIELDS := ["description", "setup", "execution", "technique_cues", "common_errors", "safety_notes"]
const CURRENT_CATALOG_VERSION := "1.2.0"
const VALID_DISCIPLINES := ["rings", "barbell", "bodyweight", "calisthenics"]
const DEFAULT_STATS := {
	"strength":1, "power":1, "endurance":1, "tendon":1,
	"mobility":1, "balance":1, "control":1, "skill":1
}


## Base JSON + generated expansion -> one catalog with no duplicate
## movements. A redirected expansion record is dropped, but first lends its
## authored text to the surviving record (base records only carry a name and
## stats) and its display name becomes a searchable alias there.
static func combine_catalog(base_records: Array, expansion_records: Array) -> Array:
	var combined: Array = []
	var by_id := {}
	for record_variant in base_records + expansion_records:
		if not record_variant is Dictionary:
			continue
		var record: Dictionary = (record_variant as Dictionary).duplicate(true)
		var record_id := str(record.get("id", ""))
		if ID_REDIRECTS.REDIRECTS.has(record_id):
			continue
		by_id[record_id] = record
		combined.append(record)
	for record_variant in expansion_records:
		var duplicate: Dictionary = record_variant
		var duplicate_id := str(duplicate.get("id", ""))
		if not ID_REDIRECTS.REDIRECTS.has(duplicate_id):
			continue
		var target: Dictionary = by_id.get(ID_REDIRECTS.canonical(duplicate_id), {})
		if target.is_empty():
			continue
		for field in INHERITED_TEXT_FIELDS:
			if not target.has(field) and duplicate.has(field):
				target[field] = duplicate[field]
		for field in ["family", "variation", "tags", "equipment"]:
			if not target.has(field) and duplicate.has(field):
				target[field] = duplicate[field]
		var aliases: Array = target.get("aliases", [])
		var duplicate_name := str(duplicate.get("display_name", duplicate.get("name", "")))
		var target_name := str(target.get("display_name", target.get("name", "")))
		if not duplicate_name.is_empty() and duplicate_name.to_lower() != target_name.to_lower() and not aliases.has(duplicate_name):
			aliases.append(duplicate_name)
		target["aliases"] = aliases
	return combined


static func normalize_catalog(raw_exercises: Array) -> Array:
	var normalized: Array[Dictionary] = []
	for value in raw_exercises:
		if value is Dictionary:
			normalized.append(normalize_exercise(value))
	return normalized


static func normalize_exercise(source: Dictionary) -> Dictionary:
	var exercise := source.duplicate(true)
	var exercise_id := str(exercise.get("id", "")).strip_edges()
	var display_name := str(exercise.get("display_name", exercise.get("name", "Exercise"))).strip_edges()
	var category := str(exercise.get("category", "uncategorized")).strip_edges()
	var discipline := str(exercise.get("discipline", "rings" if category.begins_with("rings_") else "barbell")).strip_edges()
	if discipline == "rings" and category.begins_with("rings_"):
		exercise["legacy_category"] = category
		category = _modern_rings_category(exercise_id, category)
	exercise["id"] = exercise_id
	exercise["name"] = display_name
	exercise["display_name"] = display_name
	exercise["discipline"] = discipline
	exercise["category"] = category
	exercise["family"] = str(exercise.get("family", exercise.get("progression_family", category))).strip_edges()
	exercise["variation"] = str(exercise.get("variation", "standard")).strip_edges()
	exercise["aliases"] = _string_array(exercise.get("aliases", []))
	exercise["tags"] = _string_array(exercise.get("tags", []))
	exercise["equipment"] = _string_array(exercise.get("equipment", ["rings"] if discipline == "rings" else ["barbell"]))
	exercise["measurement_mode"] = str(exercise.get("measurement_mode", "reps"))
	exercise["log_fields"] = _string_array(exercise.get("log_fields", _default_log_fields(exercise)))
	exercise["description"] = str(exercise.get("description", "Track %s practice with repeatable form and controlled progression." % display_name))
	exercise["setup"] = str(exercise.get("setup", "Prepare the listed equipment and begin from a stable start position."))
	exercise["execution"] = str(exercise.get("execution", "Perform each repetition or hold with deliberate control and consistent range of motion."))
	exercise["technique_cues"] = _string_array(exercise.get("technique_cues", exercise.get("cues", ["Use controlled tempo", "Keep the working position stable"])))
	exercise["cues"] = exercise["technique_cues"]
	exercise["common_errors"] = _string_array(exercise.get("common_errors", ["Rushing the movement", "Losing the intended position"]))
	exercise["safety_notes"] = _string_array(exercise.get("safety_notes", exercise.get("safety", ["Stop if pain changes the movement", "Use an appropriate progression and assistance"])))
	exercise["safety"] = exercise["safety_notes"]
	var anatomy := _default_anatomy(exercise)
	exercise["anatomy_profile_id"] = anatomy.get("profile_id", "legacy_heuristic")
	exercise["anatomy_evidence"] = anatomy.get("evidence", "Legacy heuristic; movement-specific review pending.")
	exercise["anatomy_sources"] = anatomy.get("sources", [])
	exercise["anatomy_limitations"] = anatomy.get("limitations", "Planning estimates only; no measured tissue strain.")
	exercise["muscle_load"] = _weight_dictionary(exercise.get("muscle_load", anatomy.muscle_load))
	exercise["tendon_load"] = _weight_dictionary(exercise.get("tendon_load", anatomy.tendon_load))
	exercise["bodyweight_fraction"] = clampf(float(exercise.get("bodyweight_fraction", anatomy.bodyweight_fraction)), 0.0, 1.5)
	exercise["default_seconds_per_rep"] = maxf(float(exercise.get("default_seconds_per_rep", anatomy.seconds_per_rep)), 0.5)
	exercise["supports_external_load"] = bool(exercise.get("supports_external_load", true))
	exercise["primary_muscles"] = _string_array(exercise.get("primary_muscles", exercise.get("muscles", [])))
	exercise["secondary_muscles"] = _string_array(exercise.get("secondary_muscles", []))
	if exercise["primary_muscles"].is_empty() or exercise["primary_muscles"].has("upper_body") or exercise["primary_muscles"].has("compound_strength"):
		exercise["primary_muscles"] = _top_weight_keys(exercise["muscle_load"], 3)
	if exercise["secondary_muscles"].is_empty() or exercise["secondary_muscles"] == ["trunk_stabilizers"] or exercise["secondary_muscles"] == ["scapular_stabilizers"]:
		exercise["secondary_muscles"] = _top_weight_keys(exercise["muscle_load"], 7).slice(mini(3, exercise["muscle_load"].size()))
	exercise["muscles"] = exercise["primary_muscles"] + exercise["secondary_muscles"]
	exercise["relationships"] = Dictionary(exercise.get("relationships", {})).duplicate(true)
	exercise["is_builtin"] = bool(exercise.get("is_builtin", true))
	var stats: Dictionary = DEFAULT_STATS.duplicate(true)
	stats.merge(Dictionary(exercise.get("rpg_stats", {})), true)
	exercise["rpg_stats"] = stats
	return exercise


static func validate_catalog(exercises: Array) -> Array[String]:
	var errors: Array[String] = []
	var seen_ids := {}
	for value in exercises:
		if not value is Dictionary:
			errors.append("Catalog entry is not an object")
			continue
		var exercise: Dictionary = value
		var exercise_id := str(exercise.get("id", "")).strip_edges()
		if exercise_id.is_empty():
			errors.append("Exercise has no stable ID")
		elif seen_ids.has(exercise_id):
			errors.append("Duplicate exercise ID: %s" % exercise_id)
		else:
			seen_ids[exercise_id] = true
		if str(exercise.get("display_name", exercise.get("name", ""))).strip_edges().is_empty():
			errors.append("%s has no display name" % exercise_id)
		if not VALID_DISCIPLINES.has(str(exercise.get("discipline", ""))):
			errors.append("%s has an unsupported discipline" % exercise_id)
		if str(exercise.get("category", "")).strip_edges().is_empty():
			errors.append("%s has no category" % exercise_id)
	return errors


static func matches_query(exercise: Dictionary, query: String) -> bool:
	var needle := query.strip_edges().to_lower()
	if needle.is_empty():
		return true
	return searchable_text(exercise).contains(needle)


static func searchable_text(exercise: Dictionary) -> String:
	var terms: Array[String] = []
	for key in ["name", "display_name", "discipline", "category", "legacy_category", "family", "variation"]:
		terms.append(str(exercise.get(key, "")))
	for key in ["aliases", "tags", "equipment", "muscles", "primary_muscles", "secondary_muscles"]:
		for value in exercise.get(key, []):
			terms.append(str(value))
	return " ".join(terms).to_lower()


## Exact ID first; failing that, the surviving record of a merged duplicate
## (exercise_id_redirects.gd), so old saves and exports still resolve.
static func by_id(exercises: Array, exercise_id: String) -> Dictionary:
	var canonical_id := ID_REDIRECTS.canonical(exercise_id)
	var fallback: Dictionary = {}
	for value in exercises:
		if not value is Dictionary:
			continue
		var value_id := str(value.get("id", ""))
		if value_id == exercise_id:
			return value
		if value_id == canonical_id and fallback.is_empty():
			fallback = value
	return fallback


static func custom_id(discipline: String, display_name: String, nonce: int = -1) -> String:
	var slug := display_name.strip_edges().to_lower()
	for character in [" ", "-", "/", "\\", ".", ":", "(", ")"]:
		slug = slug.replace(character, "_")
	while slug.contains("__"):
		slug = slug.replace("__", "_")
	slug = slug.strip_edges().trim_prefix("_").trim_suffix("_")
	if slug.is_empty():
		slug = "exercise"
	var suffix := nonce if nonce >= 0 else Time.get_ticks_usec()
	return "custom.%s.%s.%d" % [discipline, slug, suffix]


static func kg_to_lb(kilograms: float) -> float:
	return kilograms * 2.2046226218


static func lb_to_kg(pounds: float) -> float:
	return pounds / 2.2046226218


static func display_load(kilograms: float, unit: String) -> Dictionary:
	if unit.to_lower() == "lb":
		return {"value":snappedf(kg_to_lb(kilograms), 0.1), "unit":"lb"}
	return {"value":snappedf(kilograms, 0.1), "unit":"kg"}


static func _default_log_fields(exercise: Dictionary) -> Array[String]:
	var fields: Array[String] = ["sets"]
	if str(exercise.get("measurement_mode", "reps")) == "hold_seconds":
		fields.append("hold_seconds")
	else:
		fields.append("reps")
	fields.append_array(["external_load_kg", "rpe", "rir", "notes", "tags"])
	return fields


static func _modern_rings_category(exercise_id: String, legacy_category: String) -> String:
	if legacy_category.ends_with("_dynamic") or legacy_category in ["rings_swing", "rings_transition", "rings_dismount"] or exercise_id == "skin_the_cat":
		return "straight_arm_dynamic"
	if legacy_category in ["rings_push", "rings_pull", "rings_muscle_up"]:
		return "bent_arm_strength"
	return "straight_arm_static"


static func _string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for item in value:
			var rendered := str(item).strip_edges()
			if not rendered.is_empty():
				result.append(rendered)
	elif not str(value).strip_edges().is_empty():
		result.append(str(value).strip_edges())
	return result


static func _weight_dictionary(value: Variant) -> Dictionary:
	var result := {}
	if value is Dictionary:
		for key in value:
			result[str(key)] = clampf(float(value[key]), 0.0, 1.5)
	return result


static func _top_weight_keys(weights: Dictionary, limit: int) -> Array[String]:
	var entries: Array[Dictionary] = []
	for key in weights:
		entries.append({"id":str(key), "weight":float(weights[key])})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.weight) > float(b.weight))
	var result: Array[String] = []
	for entry in entries.slice(0, mini(limit, entries.size())):
		result.append(str(entry.id))
	return result


## Lower-case words with simple plurals removed ("pull-ups" -> "pull up").
static func _singular_words(text: String) -> PackedStringArray:
	var words := text.to_lower().replace("-", " ").replace("/", " ").split(" ", false)
	for index in range(words.size()):
		var word := words[index]
		if word.length() > 3 and word.ends_with("s") and not word.ends_with("ss") and not word in ["biceps", "triceps"]:
			words[index] = word.left(-1)
		elif word == "ups":
			words[index] = "up"
	return words


static func _default_anatomy(exercise: Dictionary) -> Dictionary:
	var specific := RINGS_ANATOMY.for_exercise(exercise)
	if specific.is_empty():
		specific = BARBELL_ANATOMY.for_exercise(exercise)
	if not specific.is_empty():
		return specific
	# Fallback for custom exercises, matched on whole words so that e.g.
	# "compression" or "scapular depression" never reads as a press.
	var text := " %s %s %s %s " % [exercise.get("display_name", exercise.get("name", "")), exercise.get("family", ""), exercise.get("category", ""), exercise.get("discipline", "")]
	text = " %s " % " ".join(_singular_words(text))
	var muscle := {"trunk_stabilizers":0.45}
	var tendon := {}
	var fraction := 0.0
	var seconds := 4.0
	# Specific movements precede broad name matches. These weights are ordinal
	# planning heuristics, not measured activation percentages or tissue forces.
	if text.contains(" jerk ") or text.contains(" snatch ") or text.contains(" clean ") or text.contains(" push press "):
		muscle = {"quadriceps":0.9,"gluteus_maximus":0.85,"upper_trapezius":0.65,"anterior_deltoid":0.55,"hamstrings":0.55,"trunk_stabilizers":0.65,"gastrocnemius":0.4}
		tendon = {"patellar_tendon":0.65,"achilles_tendon":0.45,"rotator_cuff_tendons":0.45}
	elif text.contains(" l sit ") or text.contains(" v sit ") or text.contains(" compression ") or text.contains(" leg raise ") or text.contains(" toes to bar "):
		muscle = {"hip_flexors":1.0,"rectus_abdominis":0.85,"quadriceps":0.45,"trunk_stabilizers":0.5,"forearm_flexors":0.35}
		tendon = {"rotator_cuff_tendons":0.35,"common_flexor_tendon":0.35}
		fraction = 1.0 if str(exercise.get("discipline", "")) != "barbell" else 0.0
	elif text.contains(" upright row ") or text.contains(" lateral raise "):
		muscle = {"lateral_deltoid":1.0,"upper_trapezius":0.8,"anterior_deltoid":0.5}
		tendon = {"rotator_cuff_tendons":0.7}
	elif text.contains(" shrug "):
		muscle = {"upper_trapezius":1.0,"forearm_flexors":0.6}
		tendon = {"common_flexor_tendon":0.5}
	elif text.contains(" hip thrust ") or text.contains(" glute bridge "):
		muscle = {"gluteus_maximus":1.0,"hamstrings":0.5,"quadriceps":0.45,"adductors":0.45,"trunk_stabilizers":0.35}
		tendon = {"gluteal_tendon":0.55,"proximal_hamstring_tendon":0.35}
	elif str(exercise.get("discipline", "")) == "rings" and text.contains(" inverted deadlift "):
		muscle = {"latissimus_dorsi":1.0,"posterior_deltoid":0.65,"scapular_stabilizers":0.65,"rectus_abdominis":0.55,"trunk_stabilizers":0.5}
		tendon = {"rotator_cuff_tendons":0.6,"biceps_long_head_tendon":0.45,"common_flexor_tendon":0.35}
		fraction = 1.0
	elif text.contains(" handstand push up "):
		muscle = {"anterior_deltoid":1.0, "lateral_deltoid":0.75, "triceps_brachii":0.85, "serratus_anterior":0.65, "upper_trapezius":0.6, "trunk_stabilizers":0.45}
		tendon = {"rotator_cuff_tendons":0.65,"distal_triceps_tendon":0.65,"common_flexor_tendon":0.3}
		fraction = 0.95
	elif text.contains(" biceps curl ") or text.contains(" pelican curl ") or text.contains(" barbell curl ") or text.contains(" reverse curl "):
		muscle = {"biceps_brachii":1.0,"brachialis":0.85,"brachioradialis":0.65,"forearm_flexors":0.35}
		tendon = {"distal_biceps_tendon":0.75,"biceps_long_head_tendon":0.5,"common_flexor_tendon":0.35}
		fraction = 0.5 if str(exercise.get("discipline", "")) == "rings" else 0.0
	elif text.contains(" triceps extension ") or text.contains(" skull crusher "):
		muscle = {"triceps_brachii":1.0,"trunk_stabilizers":0.3,"serratus_anterior":0.25}
		tendon = {"distal_triceps_tendon":0.8,"rotator_cuff_tendons":0.25}
		fraction = 0.5 if str(exercise.get("discipline", "")) == "rings" else 0.0
	elif text.contains(" calf raise "):
		muscle = {"gastrocnemius":1.0,"soleus":0.85}
		tendon = {"achilles_tendon":0.85}
		fraction = 0.95
	elif text.contains(" squat ") or text.contains(" lunge "):
		muscle = {"quadriceps":1.0,"gluteus_maximus":0.9,"adductors":0.55,"hamstrings":0.35,"trunk_stabilizers":0.45}
		tendon = {"patellar_tendon":0.9,"quadriceps_tendon":0.75,"achilles_tendon":0.35}
		fraction = 0.85 if str(exercise.get("discipline", "")) == "bodyweight" else 0.0
	elif text.contains(" deadlift ") or text.contains(" rdl ") or text.contains(" good morning ") or text.contains(" back extension ") or text.contains(" hyperextension "):
		muscle = {"gluteus_maximus":1.0,"hamstrings":0.85,"erector_spinae":0.75,"adductors":0.35,"trunk_stabilizers":0.45}
		tendon = {"proximal_hamstring_tendon":0.8,"gluteal_tendon":0.55,"achilles_tendon":0.2}
		fraction = 0.45 if str(exercise.get("discipline", "")) == "bodyweight" else 0.0
	elif text.contains(" bench ") or text.contains(" floor press ") or text.contains(" push up ") or text.contains(" dip ") or text.contains(" triceps "):
		muscle = {"pectoralis_major":1.0,"triceps_brachii":0.85,"anterior_deltoid":0.7,"serratus_anterior":0.35,"trunk_stabilizers":0.3}
		tendon = {"distal_triceps_tendon":0.75,"pectoralis_tendon":0.65,"rotator_cuff_tendons":0.45}
		fraction = 0.72 if text.contains(" push up ") else (0.9 if text.contains(" dip ") else 0.0)
	elif text.contains(" pull up ") or text.contains(" chin up ") or text.contains(" row ") or text.contains(" biceps ") or text.contains(" curl "):
		muscle = {"latissimus_dorsi":1.0,"biceps_brachii":0.8,"brachialis":0.65,"rhomboids":0.55,"lower_trapezius":0.5,"forearm_flexors":0.4}
		tendon = {"distal_biceps_tendon":0.75,"common_flexor_tendon":0.45,"rotator_cuff_tendons":0.5}
		fraction = 0.95 if not text.contains(" barbell ") else 0.0
	elif text.contains(" overhead ") or text.contains(" handstand ") or text.contains(" press ") or text.contains(" jerk "):
		muscle = {"anterior_deltoid":1.0,"lateral_deltoid":0.65,"triceps_brachii":0.8,"upper_trapezius":0.6,"serratus_anterior":0.45,"trunk_stabilizers":0.5}
		tendon = {"rotator_cuff_tendons":0.75,"distal_triceps_tendon":0.6,"biceps_long_head_tendon":0.35}
		fraction = 0.9 if text.contains(" handstand ") else 0.0
	elif text.contains(" lever "):
		muscle = {"latissimus_dorsi":1.0,"posterior_deltoid":0.7,"pectoralis_major":0.55,"rectus_abdominis":0.75,"gluteus_maximus":0.45,"scapular_stabilizers":0.65}
		tendon = {"biceps_long_head_tendon":0.8,"distal_biceps_tendon":0.65,"rotator_cuff_tendons":0.65}
		fraction = 1.0
	elif text.contains(" cross ") or text.contains(" maltese ") or text.contains(" victorian "):
		muscle = {"pectoralis_major":1.0,"latissimus_dorsi":0.9,"biceps_brachii":0.85,"anterior_deltoid":0.65,"scapular_stabilizers":0.7}
		tendon = {"distal_biceps_tendon":1.0,"pectoralis_tendon":0.8,"biceps_long_head_tendon":0.8,"rotator_cuff_tendons":0.7}
		fraction = 1.0
	elif str(exercise.get("discipline", "")) == "rings":
		muscle = {"lower_trapezius":0.8,"serratus_anterior":0.7,"infraspinatus":0.55,"trunk_stabilizers":0.65,"forearm_flexors":0.45}
		tendon = {"rotator_cuff_tendons":0.6,"common_flexor_tendon":0.4}
		fraction = 0.8
	return {"muscle_load":muscle,"tendon_load":tendon,"bodyweight_fraction":fraction,"seconds_per_rep":seconds}
