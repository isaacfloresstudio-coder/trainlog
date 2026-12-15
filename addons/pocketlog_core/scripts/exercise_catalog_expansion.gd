class_name PocketExerciseCatalogExpansion
extends RefCounted

# Authoring data stays compact here, while build_records() emits complete,
# searchable exercise records. Legacy records remain in exercise_catalog.json.
const RINGS_FAMILIES := [
	["bent_arm_strength", "Ring Push-up", ["Standard", "RTO", "Bulgarian", "Archer", "Feet-Elevated", "Pseudo-Planche", "Weighted"], "Press between freely moving rings while maintaining a braced body line", "Begin in a stable ring plank", "Lower the chest between the rings, then press to the start"],
	["bent_arm_strength", "Ring Dip", ["Standard", "RTO", "Bulgarian", "Deep", "Archer", "Assisted", "Weighted", "Paused"], "Lower and press between the rings from a supported position", "Begin above the rings in stable support", "Descend with control, then press back to support"],
	["bent_arm_strength", "Ring Pull-up", ["Standard", "False-Grip", "Wide-Grip", "Neutral-Grip", "Archer", "L-Sit", "Assisted", "Weighted", "Paused"], "Perform a vertical pull on freely rotating rings", "Begin from an active straight-arm hang", "Pull until the chosen top position, then lower under control"],
	["bent_arm_strength", "Ring Chin-up", ["Standard", "Weighted", "Assisted"], "Perform a supinated-grip vertical pull on rings", "Begin from a controlled hang with palms rotating toward you", "Pull the chest upward, then return to full controlled extension"],
	["bent_arm_strength", "Ring Row", ["Standard", "Feet-Elevated", "False-Grip", "Archer", "Wide", "Weighted"], "Use body inclination to perform a horizontal ring pull", "Set a rigid body line beneath the rings", "Pull the rings toward the torso and lower without losing body position"],
	["bent_arm_strength", "Ring Muscle-up", ["Assisted", "Transition Drill", "Strict", "Slow Eccentric", "Weighted", "L-Sit"], "Combine a ring pull, transition, and dip into support", "Begin below the rings with the selected grip or assistance", "Pull high, transition over the rings, and finish in support"],
	["bent_arm_strength", "Front Lever Row", ["Tuck", "Advanced Tuck", "Open Tuck", "One-Leg", "Straddle", "Full"], "Row while maintaining the selected front-lever body shape", "Establish the selected front-lever position beneath the rings", "Bend the elbows to bring the torso toward the rings, then extend under control"],
	["bent_arm_strength", "Back Lever Bent-Arm Pull", ["Assisted Tuck", "Tuck", "Advanced Tuck", "Straddle", "Full"], "Perform a bent-arm pull while preserving a back-lever body shape", "Enter the selected back-lever shape with suitable assistance", "Follow the selected bent-arm path and return without dropping body tension"],
	["bent_arm_strength", "Planche Push-up", ["Assisted Tuck", "Tuck", "Advanced Tuck", "Straddle", "Full"], "Press while maintaining a forward planche lean and selected body shape", "Establish a supported planche-like position", "Lower by bending the arms, then press without losing the lean"],
	["bent_arm_strength", "Ring Handstand Push-up", ["Assisted", "Partial ROM", "Full"], "Perform an inverted vertical press on unstable rings", "Establish a spotted or assisted ring handstand", "Lower through the chosen range and press back to the inverted support"],
	["bent_arm_strength", "Pelican Curl", ["Feet-Assisted", "Eccentric", "Standard"], "Train elbow flexion with the shoulders extended behind the torso", "Set the rings behind the body with assistance appropriate to the load", "Control elbow extension and curl back without allowing a sudden shoulder stretch"],
	["bent_arm_strength", "Ring Triceps Extension", ["Upright-Assisted", "Standard", "Feet-Elevated"], "Use body angle to load elbow extension on rings", "Begin with straight arms and the body at the chosen incline", "Bend only as far as controlled, then extend the elbows to return"],
	["bent_arm_strength", "Ring Biceps Curl", ["Standard", "Feet-Elevated", "Archer"], "Use body inclination to perform an elbow-flexion curl", "Begin facing the anchor with arms extended", "Curl the rings toward the head while keeping the upper-arm path controlled"],
	["straight_arm_dynamic", "Front Lever Raise", ["Tuck", "Advanced Tuck", "Open Tuck", "One-Leg", "Straddle", "Full"], "Raise from an active hang toward a horizontal front lever with straight elbows", "Begin in an active hang using the selected body shape", "Drive through the shoulders to horizontal, then lower without swinging"],
	["straight_arm_dynamic", "Front Lever Pull to Inverted Hang", ["Tuck", "Advanced Tuck", "One-Leg", "Straddle", "Full"], "Pull from a horizontal front lever toward inverted hang with straight elbows", "Establish the selected front-lever position", "Continue the straight-arm pull past horizontal until the body reaches inverted hang"],
	["straight_arm_dynamic", "Front Lever Negative", ["Tuck", "Advanced Tuck", "Straddle", "Full"], "Lower from inverted hang through the selected front-lever shape", "Begin in a controlled inverted hang", "Lower toward horizontal and the chosen endpoint without bending the elbows"],
	["straight_arm_dynamic", "Front Lever Pull-through", ["Tuck", "Advanced Tuck", "Straddle", "Full"], "Rotate through a long straight-arm front-lever range", "Begin in an active hang or specified lever endpoint", "Pull through front lever toward inverted hang, then reverse under control"],
	["straight_arm_dynamic", "Back Lever Raise", ["Tuck", "Advanced Tuck", "One-Leg", "Straddle", "Full"], "Raise toward a horizontal back lever with extended elbows", "Begin from the specified German-hang-side position", "Use the shoulders to raise into the selected back-lever shape"],
	["straight_arm_dynamic", "Back Lever Pull to Inverted Hang", ["Tuck", "Advanced Tuck", "Straddle", "Full"], "Pull from back lever toward inverted hang with straight arms", "Establish the selected back-lever position", "Rotate toward inverted hang while maintaining elbow extension and body tension"],
	["straight_arm_dynamic", "Back Lever Negative", ["Tuck", "Advanced Tuck", "Straddle", "Full"], "Lower under control through the selected back-lever position", "Begin from inverted hang or a specified higher endpoint", "Lower toward back lever without collapsing the shoulders or bending the elbows"],
	["straight_arm_dynamic", "Inverted Deadlift", ["Tuck", "Advanced Tuck", "Straddle", "Full", "Eccentric"], "Move with straight arms between a front-lever-side position and inverted hang", "Begin from the selected front-lever-side body shape; use Back Lever Pull to Inverted Hang for the back-side route", "Raise or lower through the specified route while avoiding momentum"],
	["straight_arm_dynamic", "Planche Raise", ["Assisted Tuck", "Tuck", "Advanced Tuck", "Straddle", "Full"], "Raise toward a planche using straight-arm shoulder action", "Begin with the selected assistance and forward lean", "Drive the shoulders forward and lift toward the selected planche shape"],
	["straight_arm_dynamic", "Planche Negative", ["Assisted Tuck", "Tuck", "Advanced Tuck", "Straddle", "Full"], "Lower from a planche-like position while keeping the elbows straight", "Begin in the selected elevated planche shape", "Control the lowering path without losing protraction or elbow extension"],
	["straight_arm_dynamic", "Cross Press to Support", ["Feet-Assisted", "Band-Assisted", "Counterweighted", "Partial ROM", "Full"], "Press from a cross depth toward ring support with straight elbows", "Begin at the logged cross angle and assistance", "Adduct the arms to rise to support while maintaining elbow extension"],
	["straight_arm_dynamic", "Cross Lower from Support", ["Feet-Assisted", "Band-Assisted", "Counterweighted", "Partial ROM", "Full"], "Lower from support toward an iron-cross depth with straight elbows", "Begin in stable ring support with the selected assistance", "Lower laterally to the logged angle, then return or safely exit"],
	["straight_arm_dynamic", "Maltese Press / Lower", ["Feet-Assisted", "Band-Assisted", "Partial ROM", "Full"], "Move between support and a Maltese-like face-down position", "Set the selected assistance and document the start endpoint", "Press or lower through the stated range with straight elbows"],
	["straight_arm_dynamic", "Inverted Cross Press / Lower", ["Assisted", "Partial ROM", "Full"], "Move toward or away from an inverted-cross position under control", "Establish a securely spotted inverted position", "Press or lower through the logged angle with extended elbows"],
	["straight_arm_dynamic", "Skin the Cat", ["Assisted", "Standard", "Controlled Eccentric"], "Rotate through inverted hang toward German hang and return as selected", "Begin from a controlled hang with enough ring clearance", "Tuck or pike through inverted hang, lower only to a comfortable German hang, and reverse"],
	["straight_arm_dynamic", "German Hang Pullout", ["Feet-Assisted", "Standard"], "Pull from German hang toward inverted hang with straight arms", "Enter a comfortable German hang with the selected assistance", "Engage the shoulders and rotate upward without forcing end-range mobility"],
	["straight_arm_dynamic", "Lever Transition", ["Front-to-Back Lever", "Back-to-Front Lever", "Front Lever-to-Inverted Hang-to-Back Lever"], "Connect multiple lever positions as one controlled straight-arm complex", "Begin in the first named position", "Move through each named segment in order and record pauses separately"],
	["straight_arm_dynamic", "Straight-Arm Scapular Pull", ["Hang Scapular Depression", "Support Scapular Depression"], "Train small-range scapular motion while the elbows remain extended", "Begin in the named hang or support position", "Move only through the shoulder girdle, pause, and return with straight arms"],
	["straight_arm_static", "Foundational Support", ["Basic Ring Support", "RTO Support", "Wide RTO Support", "Assisted Support", "Weighted Support"], "Hold a stable straight-arm support with the selected ring spacing and turnout", "Begin above the rings with elbows locked and shoulders organized", "Maintain the named support shape for the logged time"],
	["straight_arm_static", "Foundational Hang", ["Passive Hang", "Active Hang", "Inverted Hang", "German Hang"], "Hold the selected foundational hanging position", "Enter the named position with adequate clearance", "Maintain the defined shoulder and body position for the logged time"],
	["straight_arm_static", "Front Lever", ["Tuck", "Advanced Tuck", "Open Tuck", "One-Leg", "Straddle", "Full"], "Hold a face-up horizontal lever beneath the rings", "Enter the selected lever shape from a controlled hang", "Keep the body horizontal and elbows extended for the logged time"],
	["straight_arm_static", "Back Lever", ["Tuck", "Advanced Tuck", "Open Tuck", "One-Leg", "Straddle", "Full"], "Hold a face-down horizontal lever beneath the rings", "Enter through inverted or German hang using the selected shape", "Maintain shoulder extension, body tension, and straight elbows"],
	["straight_arm_static", "Planche", ["Planche Lean", "Feet-Assisted Tuck", "Tuck", "Advanced Tuck", "One-Leg", "Straddle", "Full"], "Hold a face-down support with the shoulders leaned forward of the hands", "Set the selected assistance and planche body shape", "Maintain straight elbows, protraction, and the chosen lever for time"],
	["straight_arm_static", "Iron Cross", ["Feet-Assisted", "Band-Assisted", "Counterweighted", "Partial 45 Degrees", "Partial 60 Degrees", "Partial 75 Degrees", "Full 90 Degrees"], "Hold the body upright while the straight arms extend laterally toward cross", "Lower from support using the selected assistance", "Hold the logged arm angle; record assistance independently from depth"],
	["straight_arm_static", "Maltese / Swallow", ["Feet-Assisted", "Band-Assisted", "Reduced-Lever", "Straddle", "Full"], "Hold a face-down horizontal body with straight arms extended laterally", "Enter the selected assisted or reduced-lever position", "Maintain the named Maltese shape without bending the elbows"],
	["straight_arm_static", "Inverted Cross", ["Assisted", "Partial 45 Degrees", "Partial 60 Degrees", "Partial 75 Degrees", "Full"], "Hold an inverted body while the straight arms extend laterally", "Establish a securely spotted inverted support", "Lower the arms to the logged angle and maintain the inverted line"],
	["straight_arm_static", "Victorian", ["Assisted", "Reduced-Lever", "Straddle", "Full"], "Hold a face-up horizontal body with arms extended laterally", "Use substantial assistance appropriate to this exceptional skill", "Maintain the selected Victorian lever with straight elbows"],
	["straight_arm_static", "Compression Support", ["Tuck Sit", "One-Leg L-Sit", "L-Sit", "Straddle L-Sit", "V-Sit", "Manna Preparation"], "Support the body above the rings while holding the selected compression shape", "Begin in stable straight-arm support", "Lift and maintain the named leg and hip position for time"],
	["straight_arm_static", "Handstand", ["Assisted Ring Handstand", "Ring Handstand", "RTO Ring Handstand"], "Balance inverted in straight-arm ring support", "Use a spotter or assistance appropriate to ring instability", "Maintain the named handstand and ring orientation for time"]
]

const BARBELL_FAMILIES := [
	["squat", "Back Squat", ["High-Bar", "Low-Bar", "Paused", "Tempo", "Box", "Pin", "Anderson", "Wide-Stance"]],
	["squat", "Front Squat", ["Standard", "Paused", "Tempo", "Clean-Grip", "Cross-Arm Grip"]],
	["squat", "Other Squat", ["Zercher", "Overhead", "Landmine", "Split Squat", "Bulgarian Split Squat"]],
	["bench_press", "Bench Press", ["Flat Competition-Style", "Touch-and-Go", "Paused", "Close-Grip", "Wide-Grip", "Incline", "Decline", "Spoto", "Pin", "Floor Press", "Larsen"]],
	["overhead_press", "Standing Press", ["Strict Overhead Press", "Seated Barbell Press", "Push Press", "Push Jerk", "Split Jerk", "Behind-the-Neck Press", "Z Press"]],
	["deadlift_hinge", "Conventional Deadlift", ["Standard", "Paused", "Deficit", "Block Pull", "Rack Pull", "Tempo", "Snatch-Grip", "Stiff-Leg"]],
	["deadlift_hinge", "Sumo Deadlift", ["Standard", "Paused", "Deficit", "Block Pull"]],
	["deadlift_hinge", "Romanian / Good Morning", ["Romanian Deadlift", "Single-Leg RDL", "Good Morning", "Seated Good Morning"]],
	["rows_pulls", "Barbell Row", ["Bent-Over Row", "Pendlay Row", "Yates Row", "Underhand Row", "Wide-Grip Row", "Meadows Row", "Seal Row", "Chest-Supported Barbell Row"]],
	["rows_pulls", "Barbell Pull", ["Upright Row", "High Pull", "Snatch-Grip High Pull", "Clean High Pull"]],
	["olympic_lifts", "Snatch", ["Snatch", "Power Snatch", "Hang Snatch", "Hang Power Snatch", "Muscle Snatch", "Snatch Pull", "Snatch Balance", "Overhead Squat"]],
	["olympic_lifts", "Clean", ["Clean", "Power Clean", "Hang Clean", "Hang Power Clean", "Clean Pull", "Clean Deadlift", "Tall Clean"]],
	["olympic_lifts", "Jerk", ["Split Jerk", "Power Jerk", "Squat Jerk", "Jerk from Rack", "Jerk Dip", "Jerk Drive"]],
	["accessories", "Upper Body Accessory", ["Barbell Curl", "Reverse Curl", "Skull Crusher", "Close-Grip Floor Press", "Barbell Shrug", "Barbell Pullover"]],
	["accessories", "Lower Body Accessory", ["Barbell Hip Thrust", "Barbell Glute Bridge", "Barbell Lunge", "Reverse Lunge", "Walking Lunge", "Calf Raise"]],
	["accessories", "Core / Carries", ["Barbell Rollout", "Landmine Rotation", "Landmine Press", "Barbell Suitcase Hold"]]
]


## Display-only renames from docs/EXERCISE_CATALOG_AUDIT.md. IDs keep the
## original family slug so saved logs still resolve; the old name stays as a
## search alias. Each pair below is two HALVES of one straight-arm arc, so the
## name now states the start and end position.
const RINGS_DISPLAY_FAMILY := {
	"Back Lever Raise": "German Hang to Back Lever Raise",
	"Back Lever Pull to Inverted Hang": "Back Lever to Inverted Hang Pull",
	"Front Lever Raise": "Hang to Front Lever Raise",
	"Front Lever Pull to Inverted Hang": "Front Lever to Inverted Hang Pull",
}
## Clearer setup/execution text for the same families (start -> end).
const RINGS_FAMILY_TEXT := {
	"Back Lever Raise": ["Start in German hang (or the selected tucked/straddled version of it)", "Lift from German hang UP to the back-lever line with straight arms, pause, then return. Bottom half of the back lever arc"],
	"Back Lever Pull to Inverted Hang": ["Start holding the selected back-lever shape", "Pull from back lever UP to inverted hang with straight arms. Top half of the back lever arc; the full arc is German hang to inverted hang"],
	"Front Lever Raise": ["Start in an active dead hang using the selected body shape", "Raise from hang UP to horizontal with straight arms, then lower without swinging. Bottom half of the front lever arc"],
	"Front Lever Pull to Inverted Hang": ["Start holding the selected front-lever shape (or lower into it from inverted hang)", "Pull from horizontal UP to inverted hang with straight arms. Top half of the front lever arc; also called an inverted deadlift when started from the top"],
}


static func build_records() -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	for definition in RINGS_FAMILIES:
		for variation in definition[2]:
			var family_key := str(definition[1])
			var name := _variation_name(str(RINGS_DISPLAY_FAMILY.get(family_key, family_key)), str(variation))
			var family_text: Array = RINGS_FAMILY_TEXT.get(family_key, [definition[4], definition[5]])
			var rings_aliases: Array[String] = []
			if RINGS_DISPLAY_FAMILY.has(family_key):
				rings_aliases.append(_variation_name(family_key, str(variation)))
			records.append({
				"id":"rings.%s.%s" % [_slug(str(definition[1])), _slug(str(variation))],
				"display_name":name, "discipline":"rings", "category":definition[0],
				"family":definition[1], "variation":variation, "aliases":rings_aliases,
				"description":"%s. The %s variation defines the body shape, grip, assistance, or range used." % [definition[3], variation],
				"setup":family_text[0], "execution":family_text[1],
				"technique_cues":["Keep the intended elbow position", "Maintain deliberate body tension", "Use a controlled range"],
				"common_errors":["Using momentum", "Losing the selected body shape"],
				"safety_notes":["Progress shoulder and elbow loading gradually", "Stop for sharp pain and use appropriate assistance"],
				"primary_muscles":["upper_body", "trunk_stabilizers"], "secondary_muscles":["scapular_stabilizers"],
				"equipment":["rings"], "log_fields":_rings_fields(str(definition[0])),
				# Static positions are logged in seconds, everything else in reps.
				"measurement_mode":"hold_seconds" if definition[0] == "straight_arm_static" else "reps",
				"tags":[definition[0].replace("_", " "), definition[1], variation], "is_builtin":true
			})
	for definition in BARBELL_FAMILIES:
		for variation in definition[2]:
			var name := _barbell_name(str(definition[1]), str(variation))
			var aliases: Array[String] = []
			if name == "Strict Overhead Press": aliases = ["OHP", "overhead press"]
			if name == "Romanian Deadlift": aliases = ["RDL"]
			records.append({
				# The id slug stays pinned to the original pre-"(Variation)" naming
				# scheme so saved workout logs that reference it never break, even
				# though _barbell_name()'s display formatting changed.
				"id":"barbell.%s.%s" % [_slug(str(definition[1])), _slug(_barbell_id_name(str(definition[1]), str(variation)))],
				"display_name":name, "discipline":"barbell", "category":definition[0],
				"family":definition[1], "variation":variation, "aliases":aliases,
				"description":_barbell_description(str(definition[1]), name),
				"setup":"Set the bar, rack, stance, grip, and safety equipment for the %s variation." % name,
				"execution":"Perform the %s through a repeatable range, then return or rack the bar under control." % name,
				"technique_cues":["Brace before each repetition", "Keep the bar path controlled", "Use a repeatable range of motion"],
				"common_errors":["Changing position as fatigue rises", "Loading beyond a controlled technique"],
				"safety_notes":["Use safeties or competent spotting where appropriate", "Progress technical lifts with conservative loads"],
				"primary_muscles":["compound_strength"], "secondary_muscles":["trunk_stabilizers"],
				"equipment":["barbell", "plates"],
				"measurement_mode":"hold_seconds" if name.ends_with("Hold") else "reps",
				"log_fields":["sets", "hold_seconds", "external_load_kg", "rpe", "notes"] if name.ends_with("Hold") else ["sets", "reps", "external_load_kg", "rpe", "rir", "tempo", "pause_seconds", "notes"],
				"tags":[definition[0].replace("_", " "), definition[1], name],
				"collapsed_by_default":definition[0] == "olympic_lifts", "is_builtin":true
			})
	records.append_array(_bodyweight_lower_body_records())
	records.append_array(_bodyweight_upper_body_records())
	records.append_array(_calisthenics_records())
	return records


## Straight-bar and parallette calisthenics: the same lever/planche/compression
## skill families as the Rings catalog, but on a FIXED implement instead of
## freely-rotating rings. No false-grip/turn-out mechanics and generally less
## rotational-stability demand than the ring equivalent, so these are
## authored as their own records rather than reusing RINGS_FAMILIES.
static func _calisthenics_records() -> Array[Dictionary]:
	var definitions := [
		# [id, display_name, category, equipment, description, muscle_load, tendon_load, bodyweight_fraction, measurement_mode, supports_external_load]
		["calisthenics.dead_hang.standard", "Dead Hang (Bar)", "pull", ["pull_up_bar"], "A passive hang from a straight bar, building grip and shoulder-girdle tolerance.", {"forearm_flexors":1.0,"latissimus_dorsi":0.5,"lower_trapezius":0.5,"rhomboids":0.4}, {"flexor_tendons":0.5,"rotator_cuff_tendon":0.35}, 0.9, "hold_seconds", false],
		["calisthenics.chin_up.standard", "Chin-up (Standard)", "pull", ["pull_up_bar"], "A supinated-grip vertical pull on a fixed bar.", {"biceps_brachii":1.0,"latissimus_dorsi":0.9,"teres_major":0.6,"rhomboids":0.5,"lower_trapezius":0.4}, {"distal_biceps_tendon":0.7,"flexor_tendons":0.5}, 1.0, "reps", true],
		["calisthenics.chin_up.weighted", "Chin-up (Weighted)", "pull", ["pull_up_bar"], "A chin-up with external load added via a dip belt or vest.", {"biceps_brachii":1.0,"latissimus_dorsi":0.95,"teres_major":0.65,"rhomboids":0.5,"lower_trapezius":0.45}, {"distal_biceps_tendon":0.85,"flexor_tendons":0.6}, 1.1, "reps", true],
		["calisthenics.pull_up.standard", "Pull-up (Standard)", "pull", ["pull_up_bar"], "A pronated-grip vertical pull on a fixed bar.", {"latissimus_dorsi":1.0,"teres_major":0.65,"rhomboids":0.55,"lower_trapezius":0.5,"biceps_brachii":0.65,"infraspinatus":0.3}, {"flexor_tendons":0.55,"rotator_cuff_tendon":0.4}, 1.0, "reps", true],
		["calisthenics.pull_up.weighted", "Pull-up (Weighted)", "pull", ["pull_up_bar"], "A pull-up with external load added via a dip belt or vest.", {"latissimus_dorsi":1.0,"teres_major":0.7,"rhomboids":0.6,"lower_trapezius":0.55,"biceps_brachii":0.7,"infraspinatus":0.35}, {"flexor_tendons":0.7,"rotator_cuff_tendon":0.5}, 1.1, "reps", true],
		["calisthenics.pull_up.archer", "Pull-up (Archer)", "pull", ["pull_up_bar"], "A pull-up biased almost entirely to one arm while the other stays extended along the bar.", {"latissimus_dorsi":1.0,"teres_major":0.75,"rhomboids":0.6,"biceps_brachii":0.75,"infraspinatus":0.4}, {"flexor_tendons":0.75,"rotator_cuff_tendon":0.55}, 0.9, "reps", false],
		["calisthenics.muscle_up.strict_bar", "Muscle-up (Strict Bar)", "pull", ["pull_up_bar"], "A pull, transition over the bar, and dip into support without kipping.", {"latissimus_dorsi":1.0,"biceps_brachii":0.8,"anterior_deltoid":0.7,"triceps_brachii":0.7,"pectoralis_major":0.5,"rhomboids":0.5}, {"flexor_tendons":0.75,"rotator_cuff_tendon":0.65,"triceps_tendon":0.5}, 1.0, "reps", true],
		["calisthenics.muscle_up.weighted_bar", "Muscle-up (Weighted Bar)", "pull", ["pull_up_bar"], "A strict bar muscle-up with external load added.", {"latissimus_dorsi":1.0,"biceps_brachii":0.85,"anterior_deltoid":0.75,"triceps_brachii":0.75,"pectoralis_major":0.55,"rhomboids":0.55}, {"flexor_tendons":0.9,"rotator_cuff_tendon":0.8,"triceps_tendon":0.65}, 1.1, "reps", true],

		["calisthenics.front_lever.tuck_bar", "Front Lever (Tuck, Bar)", "straight_arm_static", ["pull_up_bar"], "A tucked horizontal face-up hold beneath a fixed bar.", {"latissimus_dorsi":1.0,"lower_trapezius":0.6,"rhomboids":0.55,"trunk_stabilizers":0.6,"posterior_deltoid":0.4}, {"flexor_tendons":0.4,"rotator_cuff_tendon":0.4}, 0.5, "hold_seconds", false],
		["calisthenics.front_lever.advanced_tuck_bar", "Front Lever (Advanced Tuck, Bar)", "straight_arm_static", ["pull_up_bar"], "An advanced-tuck front lever beneath a fixed bar, hips extended further than a basic tuck.", {"latissimus_dorsi":1.0,"lower_trapezius":0.65,"rhomboids":0.6,"trunk_stabilizers":0.7,"posterior_deltoid":0.45}, {"flexor_tendons":0.5,"rotator_cuff_tendon":0.5}, 0.65, "hold_seconds", false],
		["calisthenics.front_lever.straddle_bar", "Front Lever (Straddle, Bar)", "straight_arm_static", ["pull_up_bar"], "A straddled front lever beneath a fixed bar, legs split to shorten the lever arm.", {"latissimus_dorsi":1.0,"lower_trapezius":0.7,"rhomboids":0.65,"trunk_stabilizers":0.75,"posterior_deltoid":0.5,"adductors":0.3}, {"flexor_tendons":0.6,"rotator_cuff_tendon":0.6}, 0.8, "hold_seconds", false],
		["calisthenics.front_lever.full_bar", "Front Lever (Full, Bar)", "straight_arm_static", ["pull_up_bar"], "A full-body horizontal front lever beneath a fixed bar.", {"latissimus_dorsi":1.0,"lower_trapezius":0.75,"rhomboids":0.7,"trunk_stabilizers":0.85,"posterior_deltoid":0.55}, {"flexor_tendons":0.75,"rotator_cuff_tendon":0.7}, 1.0, "hold_seconds", false],
		["calisthenics.front_lever_row.full_bar", "Front Lever Row (Full, Bar)", "bent_arm_strength", ["pull_up_bar"], "A row performed while maintaining a full front-lever body shape beneath a fixed bar.", {"latissimus_dorsi":1.0,"biceps_brachii":0.75,"rhomboids":0.7,"trunk_stabilizers":0.8,"lower_trapezius":0.6}, {"flexor_tendons":0.8,"distal_biceps_tendon":0.6}, 1.0, "reps", false],

		["calisthenics.back_lever.tuck_bar", "Back Lever (Tuck, Bar)", "straight_arm_static", ["pull_up_bar"], "A tucked horizontal face-down hold beneath a fixed bar.", {"posterior_deltoid":0.9,"pectoralis_major":0.6,"trunk_stabilizers":0.55,"biceps_brachii":0.45}, {"rotator_cuff_tendon":0.45,"distal_biceps_tendon":0.35}, 0.5, "hold_seconds", false],
		["calisthenics.back_lever.straddle_bar", "Back Lever (Straddle, Bar)", "straight_arm_static", ["pull_up_bar"], "A straddled back lever beneath a fixed bar.", {"posterior_deltoid":1.0,"pectoralis_major":0.7,"trunk_stabilizers":0.7,"biceps_brachii":0.6,"adductors":0.3}, {"rotator_cuff_tendon":0.65,"distal_biceps_tendon":0.5}, 0.8, "hold_seconds", false],
		["calisthenics.back_lever.full_bar", "Back Lever (Full, Bar)", "straight_arm_static", ["pull_up_bar"], "A full-body horizontal back lever beneath a fixed bar.", {"posterior_deltoid":1.0,"pectoralis_major":0.75,"trunk_stabilizers":0.85,"biceps_brachii":0.7}, {"rotator_cuff_tendon":0.8,"distal_biceps_tendon":0.65}, 1.0, "hold_seconds", false],

		["calisthenics.planche_lean.parallettes", "Planche Lean (Parallettes)", "straight_arm_static", ["parallettes"], "A forward-leaning support on parallettes, building the shoulder protraction needed for planche work.", {"anterior_deltoid":0.9,"serratus_anterior":0.8,"pectoralis_major":0.6,"trunk_stabilizers":0.4}, {"rotator_cuff_tendon":0.3,"triceps_tendon":0.3}, 0.7, "hold_seconds", false],
		["calisthenics.planche.tuck_parallettes", "Planche (Tuck, Parallettes)", "straight_arm_static", ["parallettes"], "A tucked planche on parallettes, knees drawn to the chest with straight elbows.", {"anterior_deltoid":1.0,"serratus_anterior":0.85,"pectoralis_major":0.65,"trunk_stabilizers":0.55}, {"rotator_cuff_tendon":0.5,"triceps_tendon":0.5}, 0.5, "hold_seconds", false],
		["calisthenics.planche.advanced_tuck_parallettes", "Planche (Advanced Tuck, Parallettes)", "straight_arm_static", ["parallettes"], "An advanced-tuck planche on parallettes, hips extended further than a basic tuck.", {"anterior_deltoid":1.0,"serratus_anterior":0.9,"pectoralis_major":0.7,"trunk_stabilizers":0.65}, {"rotator_cuff_tendon":0.6,"triceps_tendon":0.6}, 0.65, "hold_seconds", false],
		["calisthenics.planche.straddle_parallettes", "Planche (Straddle, Parallettes)", "straight_arm_static", ["parallettes"], "A straddled planche on parallettes, legs split to shorten the lever arm.", {"anterior_deltoid":1.0,"serratus_anterior":0.95,"pectoralis_major":0.75,"trunk_stabilizers":0.75,"adductors":0.3}, {"rotator_cuff_tendon":0.75,"triceps_tendon":0.75}, 0.8, "hold_seconds", false],
		["calisthenics.planche.full_parallettes", "Planche (Full, Parallettes)", "straight_arm_static", ["parallettes"], "A full-body horizontal planche on parallettes.", {"anterior_deltoid":1.0,"serratus_anterior":1.0,"pectoralis_major":0.85,"trunk_stabilizers":0.9}, {"rotator_cuff_tendon":0.9,"triceps_tendon":0.9}, 1.0, "hold_seconds", false],
		["calisthenics.planche_push_up.tuck_parallettes", "Planche Push-up (Tuck, Parallettes)", "bent_arm_strength", ["parallettes"], "A push-up performed while maintaining a tucked planche lean on parallettes.", {"anterior_deltoid":1.0,"triceps_brachii":0.8,"serratus_anterior":0.7,"pectoralis_major":0.6}, {"triceps_tendon":0.55,"rotator_cuff_tendon":0.5}, 0.6, "reps", false],

		["calisthenics.compression.l_sit_parallettes", "L-Sit (Parallettes)", "straight_arm_static", ["parallettes"], "A compression hold on parallettes with the legs extended parallel to the ground.", {"hip_flexors":1.0,"quadriceps":0.4,"trunk_stabilizers":0.6,"triceps_brachii":0.3}, {"patellar_tendon":0.3,"triceps_tendon":0.25}, 0.9, "hold_seconds", false],
		["calisthenics.compression.v_sit_parallettes", "V-Sit (Parallettes)", "straight_arm_static", ["parallettes"], "A compression hold on parallettes with the legs raised well above horizontal.", {"hip_flexors":1.0,"quadriceps":0.5,"trunk_stabilizers":0.75,"triceps_brachii":0.35}, {"patellar_tendon":0.35,"triceps_tendon":0.3}, 0.95, "hold_seconds", false],

		["calisthenics.dip.parallettes_standard", "Dip (Parallettes)", "bent_arm_strength", ["parallettes"], "A bent-arm dip between parallettes.", {"triceps_brachii":1.0,"pectoralis_major":0.6,"anterior_deltoid":0.55}, {"triceps_tendon":0.55,"rotator_cuff_tendon":0.35}, 1.0, "reps", true],
		["calisthenics.dip.parallettes_weighted", "Dip (Weighted Parallettes)", "bent_arm_strength", ["parallettes"], "A parallette dip with external load added via a dip belt or vest.", {"triceps_brachii":1.0,"pectoralis_major":0.65,"anterior_deltoid":0.6}, {"triceps_tendon":0.75,"rotator_cuff_tendon":0.45}, 1.1, "reps", true],
		["calisthenics.dip.parallettes_l_sit", "Dip (L-Sit Parallettes)", "bent_arm_strength", ["parallettes"], "A parallette dip performed while holding an L-sit leg position throughout.", {"triceps_brachii":1.0,"pectoralis_major":0.65,"anterior_deltoid":0.55,"hip_flexors":0.7,"trunk_stabilizers":0.5}, {"triceps_tendon":0.6,"patellar_tendon":0.25}, 1.0, "reps", false],
		["calisthenics.dip.parallettes_impossible", "Dip (Impossible, Parallettes)", "bent_arm_strength", ["parallettes"], "A dip performed with the body leaned dramatically forward past a standard planche lean, approaching a planche-like line at the bottom position.", {"anterior_deltoid":1.0,"triceps_brachii":0.9,"serratus_anterior":0.85,"pectoralis_major":0.75}, {"triceps_tendon":0.75,"rotator_cuff_tendon":0.65}, 0.8, "reps", false],

		["calisthenics.maltese.feet_assisted_parallettes", "Maltese (Feet-Assisted, Parallettes)", "straight_arm_static", ["parallettes"], "A feet-assisted preparation for a face-down horizontal hold with the arms extended laterally.", {"pectoralis_major":0.8,"latissimus_dorsi":0.7,"anterior_deltoid":0.6,"serratus_anterior":0.6}, {"rotator_cuff_tendon":0.5,"pectoral_tendon":0.4}, 0.6, "hold_seconds", false],
		["calisthenics.maltese.band_assisted_parallettes", "Maltese (Band-Assisted, Parallettes)", "straight_arm_static", ["parallettes"], "A band-assisted Maltese hold with scalable support.", {"pectoralis_major":0.9,"latissimus_dorsi":0.8,"anterior_deltoid":0.65,"serratus_anterior":0.65}, {"rotator_cuff_tendon":0.6,"pectoral_tendon":0.5}, 0.7, "hold_seconds", false],
		["calisthenics.maltese.reduced_lever_parallettes", "Maltese (Reduced-Lever, Parallettes)", "straight_arm_static", ["parallettes"], "A reduced-lever Maltese preparation, elbows bent slightly less than feet-assisted.", {"pectoralis_major":0.95,"latissimus_dorsi":0.85,"anterior_deltoid":0.7,"serratus_anterior":0.7}, {"rotator_cuff_tendon":0.7,"pectoral_tendon":0.6}, 0.8, "hold_seconds", false],
		["calisthenics.maltese.straddle_parallettes", "Maltese (Straddle, Parallettes)", "straight_arm_static", ["parallettes"], "A straddled Maltese hold, legs split to shorten the lever arm.", {"pectoralis_major":1.0,"latissimus_dorsi":0.9,"anterior_deltoid":0.75,"serratus_anterior":0.75,"adductors":0.25}, {"rotator_cuff_tendon":0.8,"pectoral_tendon":0.7}, 0.9, "hold_seconds", false],
		["calisthenics.maltese.full_parallettes", "Maltese (Full, Parallettes)", "straight_arm_static", ["parallettes"], "A full-body face-down horizontal Maltese hold with the arms extended laterally.", {"pectoralis_major":1.0,"latissimus_dorsi":1.0,"anterior_deltoid":0.8,"serratus_anterior":0.8}, {"rotator_cuff_tendon":0.9,"pectoral_tendon":0.8}, 1.0, "hold_seconds", false],

		["calisthenics.victorian.assisted_parallettes", "Victorian (Assisted, Parallettes)", "straight_arm_static", ["parallettes"], "An assisted face-up horizontal hold with the arms extended laterally.", {"posterior_deltoid":0.8,"lower_trapezius":0.7,"rhomboids":0.6,"trunk_stabilizers":0.5}, {"rotator_cuff_tendon":0.55}, 0.6, "hold_seconds", false],
		["calisthenics.victorian.reduced_lever_parallettes", "Victorian (Reduced-Lever, Parallettes)", "straight_arm_static", ["parallettes"], "A reduced-lever Victorian preparation.", {"posterior_deltoid":0.9,"lower_trapezius":0.8,"rhomboids":0.7,"trunk_stabilizers":0.6}, {"rotator_cuff_tendon":0.65}, 0.75, "hold_seconds", false],
		["calisthenics.victorian.straddle_parallettes", "Victorian (Straddle, Parallettes)", "straight_arm_static", ["parallettes"], "A straddled Victorian hold, legs split to shorten the lever arm.", {"posterior_deltoid":1.0,"lower_trapezius":0.85,"rhomboids":0.75,"trunk_stabilizers":0.7,"adductors":0.25}, {"rotator_cuff_tendon":0.75}, 0.9, "hold_seconds", false],
		["calisthenics.victorian.full_parallettes", "Victorian (Full, Parallettes)", "straight_arm_static", ["parallettes"], "A full-body face-up horizontal Victorian hold with the arms extended laterally.", {"posterior_deltoid":1.0,"lower_trapezius":0.9,"rhomboids":0.8,"trunk_stabilizers":0.85}, {"rotator_cuff_tendon":0.85}, 1.0, "hold_seconds", false]
	]
	var records: Array[Dictionary] = []
	for definition in definitions:
		var category: String = definition[2]
		var is_hold := str(definition[8]) == "hold_seconds"
		var equipment_prefix := "Bar " if "pull_up_bar" in definition[3] else "Parallette "
		var base_family := str(definition[1]).split(" (")[0]
		var family := base_family if base_family.begins_with(equipment_prefix) else equipment_prefix + base_family
		var variation := "standard"
		var paren_start := str(definition[1]).find("(")
		if paren_start != -1:
			var paren_end: int = str(definition[1]).find(")", paren_start)
			variation = str(definition[1]).substr(paren_start + 1, paren_end - paren_start - 1).to_lower().replace(", ", "_").replace(" ", "_")
		records.append({
			"id":definition[0], "display_name":definition[1], "discipline":"calisthenics",
			"category":category, "family":family, "variation":variation,
			"description":definition[4],
			"setup":"Set up the %s and an assistance level that permits a controlled, pain-free position." % str(definition[3][0]).replace("_", " "),
			"execution":"Maintain a tight, deliberate body line through the full logged duration or repetition range." if is_hold else "Move through a repeatable range with deliberate control, avoiding momentum.",
			"technique_cues":["Keep the intended body shape and elbow position", "Maintain deliberate body tension", "Use a controlled range or hold duration"],
			"common_errors":["Using momentum or kipping", "Losing the selected body shape", "Progressing load or lever length before the current step is controlled"],
			"safety_notes":["Progress shoulder, elbow, and wrist loading gradually", "Stop for sharp pain and use an appropriate assistance or regression"],
			"muscle_load":definition[5], "tendon_load":definition[6],
			"bodyweight_fraction":definition[7], "default_seconds_per_rep":4.0,
			"supports_external_load":bool(definition[9]), "equipment":definition[3],
			"measurement_mode":definition[8],
			"log_fields":(["sets", "hold_seconds", "external_load_kg", "assistance", "rpe", "notes"] if is_hold else ["sets", "reps", "external_load_kg", "assistance", "tempo", "rpe", "notes"]),
			"tags":[category.replace("_", " "), "calisthenics", str(definition[3][0]).replace("_", " ")], "is_builtin":true
		})
	return records


## Handstand Push-up progression, floor/wall-based (not ring-specific; see
## RINGS_FAMILIES "Ring Handstand Push-up" for the unstable-rings variant).
## "90-Degree" names the strict full-range-of-motion variant the player asked
## to make sure was represented, distinct from partial/pike-depth versions.
static func _bodyweight_upper_body_records() -> Array[Dictionary]:
	var definitions := [
		["bodyweight.hspu_wall_assisted_pike", "Handstand Push-up (Wall-Assisted Pike)", "A pike handstand push-up with the feet against a wall for balance support.", 0.35, {"anterior_deltoid":1.0,"lateral_deltoid":0.7,"triceps_brachii":0.75,"upper_trapezius":0.4,"serratus_anterior":0.3}, {"rotator_cuff_tendon":0.3,"triceps_tendon":0.35}],
		["bodyweight.hspu_elevated_pike", "Handstand Push-up (Elevated Pike)", "A pike handstand push-up with the feet raised on a box, increasing shoulder loading toward vertical.", 0.55, {"anterior_deltoid":1.0,"lateral_deltoid":0.75,"triceps_brachii":0.8,"upper_trapezius":0.45,"serratus_anterior":0.4}, {"rotator_cuff_tendon":0.45,"triceps_tendon":0.5}],
		["bodyweight.hspu_wall_assisted_freestanding", "Handstand Push-up (Wall-Assisted Freestanding)", "A vertical handstand push-up against a wall for balance, with the full body inverted.", 0.75, {"anterior_deltoid":1.0,"lateral_deltoid":0.85,"triceps_brachii":0.9,"upper_trapezius":0.55,"serratus_anterior":0.55}, {"rotator_cuff_tendon":0.65,"triceps_tendon":0.65}],
		["bodyweight.hspu_freestanding_partial", "Handstand Push-up (Freestanding Partial ROM)", "A balanced freestanding handstand push-up through a controlled partial range.", 0.85, {"anterior_deltoid":1.0,"lateral_deltoid":0.9,"triceps_brachii":0.9,"upper_trapezius":0.6,"serratus_anterior":0.6}, {"rotator_cuff_tendon":0.75,"triceps_tendon":0.7}],
		["bodyweight.hspu_90_degree", "Handstand Push-up (Freestanding 90-Degree)", "A freestanding handstand push-up to full depth, bending the elbows to roughly 90 degrees with the nose or head reaching the floor.", 0.95, {"anterior_deltoid":1.0,"lateral_deltoid":0.95,"triceps_brachii":0.95,"upper_trapezius":0.65,"serratus_anterior":0.65}, {"rotator_cuff_tendon":0.85,"triceps_tendon":0.8}],
		["bodyweight.hspu_deficit", "Handstand Push-up (Deficit)", "A freestanding handstand push-up with the hands elevated on blocks or parallettes, extending the range past the floor.", 1.0, {"anterior_deltoid":1.0,"lateral_deltoid":1.0,"triceps_brachii":1.0,"upper_trapezius":0.7,"serratus_anterior":0.7}, {"rotator_cuff_tendon":0.95,"triceps_tendon":0.9}],
		["bodyweight.hspu_weighted", "Handstand Push-up (Weighted)", "A freestanding handstand push-up with external load added via a weighted vest or ankle weights.", 1.1, {"anterior_deltoid":1.0,"lateral_deltoid":1.0,"triceps_brachii":1.0,"upper_trapezius":0.75,"serratus_anterior":0.75}, {"rotator_cuff_tendon":1.0,"triceps_tendon":0.95}]
	]
	var records: Array[Dictionary] = []
	for definition in definitions:
		records.append({
			"id":definition[0], "display_name":definition[1], "discipline":"bodyweight",
			"category":"upper_body_press", "family":"Handstand Push-up", "variation":"standard",
			"description":definition[2],
			"setup":"Choose a wall, floor, or parallette/block setup and an assistance level that permits a controlled, pain-free range.",
			"execution":"Lower the head toward the floor under control, then press back to the inverted start without losing balance or body line.",
			"technique_cues":["Keep a tight, hollow body line", "Control the descent rather than dropping", "Press through a full, repeatable range"],
			"common_errors":["Flaring the elbows wide", "Losing balance and kicking down early", "Progressing depth before shoulder tightness is controlled"],
			"safety_notes":["Build shoulder and wrist tolerance gradually", "Use a wall or spotter until balance is reliable", "Stop for sharp shoulder or wrist pain"],
			"muscle_load":definition[4], "tendon_load":definition[5],
			"bodyweight_fraction":definition[3], "default_seconds_per_rep":3.0,
			"supports_external_load":definition[1].ends_with("(Weighted)"), "equipment":["bodyweight", "wall or spotter", "optional parallettes"],
			"measurement_mode":"reps", "log_fields":["sets","reps","external_load_kg","rpe","tempo","notes","tags"],
			"tags":["upper body", "handstand", "press", "hspu"], "is_builtin":true
		})
	return records


static func _bodyweight_lower_body_records() -> Array[Dictionary]:
	var definitions := [
		["bodyweight.pistol_squat", "Pistol Squat", "A full-depth single-leg squat with the free leg extended forward.", 0.88, {"quadriceps":1.0,"gluteus_maximus":0.9,"adductors":0.55,"hamstrings":0.35,"gastrocnemius":0.4,"soleus":0.35,"trunk_stabilizers":0.5}, {"patellar_tendon":0.95,"quadriceps_tendon":0.8,"achilles_tendon":0.45}],
		["bodyweight.dragon_squat", "Dragon Squat", "A rotational single-leg squat in which the free leg passes behind and around the working leg.", 0.88, {"quadriceps":1.0,"gluteus_maximus":0.9,"gluteus_medius":0.75,"adductors":0.7,"hamstrings":0.35,"trunk_stabilizers":0.55}, {"patellar_tendon":0.95,"quadriceps_tendon":0.8,"gluteal_tendon":0.6,"achilles_tendon":0.4}],
		["bodyweight.back_extension_30_degree", "30-Degree Back Extension", "Hip extension on a bench positioned approximately 30 degrees from the ground.", 0.38, {"gluteus_maximus":1.0,"hamstrings":0.85,"erector_spinae":0.65,"adductors":0.3}, {"proximal_hamstring_tendon":0.8,"gluteal_tendon":0.55}],
		["bodyweight.back_extension_45_degree", "45-Degree Back Extension", "Hip extension on a 45-degree back-extension bench.", 0.45, {"gluteus_maximus":1.0,"hamstrings":0.9,"erector_spinae":0.7,"adductors":0.3}, {"proximal_hamstring_tendon":0.85,"gluteal_tendon":0.6}],
		["bodyweight.horizontal_hyperextension", "Horizontal Hyperextension", "Hip extension with the torso starting approximately parallel to the ground on a horizontal apparatus.", 0.5, {"gluteus_maximus":1.0,"hamstrings":0.9,"erector_spinae":0.8,"adductors":0.3}, {"proximal_hamstring_tendon":0.85,"gluteal_tendon":0.6}]
	]
	var records: Array[Dictionary] = []
	for definition in definitions:
		records.append({
			"id":definition[0], "display_name":definition[1], "discipline":"bodyweight",
			"category":"lower_body_strength", "family":"Single-Leg & Posterior Chain", "variation":"standard",
			"description":definition[2],
			"setup":"Choose stable equipment and an assistance level that permits a controlled, pain-free range.",
			"execution":"Move through a repeatable range without bouncing; add external load only after the unweighted version is controlled.",
			"technique_cues":["Keep pressure controlled through the working position", "Use a deliberate eccentric", "Finish without momentum"],
			"common_errors":["Adding load before owning the range", "Bouncing out of the bottom position"],
			"safety_notes":["Progress range and load gradually", "Stop for sharp pain or loss of control"],
			"muscle_load":definition[4], "tendon_load":definition[5],
			"bodyweight_fraction":definition[3], "default_seconds_per_rep":4.0,
			"supports_external_load":true, "equipment":["bodyweight", "optional weight"],
			"measurement_mode":"reps", "log_fields":["sets","reps","external_load_kg","rpe","tempo","notes","tags"],
			"tags":["legs", "posterior chain", "weighted optional"], "is_builtin":true
		})
	return records


static func _variation_name(family: String, variation: String) -> String:
	if family in ["Foundational Support", "Foundational Hang", "Compression Support", "Handstand"]:
		return variation
	if variation.to_lower().contains(family.to_lower()):
		return variation
	# "Family (Variation)" keeps every variation of one movement (tuck, advanced
	# tuck, straddle, full, ...) sorted and scrollable together under its base
	# name, instead of scattered across the alphabet by its variation prefix.
	return "%s (%s)" % [family, variation]


static func _rings_fields(category: String) -> Array[String]:
	if category == "straight_arm_static":
		return ["sets", "hold_seconds", "external_load_kg", "assistance", "rom_angle", "rpe", "notes"]
	return ["sets", "reps", "hold_seconds", "external_load_kg", "assistance", "tempo", "rom_angle", "rpe", "notes"]


static func _barbell_description(family: String, variation: String) -> String:
	return "%s is a %s variation. Its logged name preserves the specific stance, grip, start position, pause, or receiving style rather than combining it with other barbell movements." % [variation, family]


static func _barbell_name(family: String, variation: String) -> String:
	if variation == "Standard":
		return family
	if family in ["Back Squat", "Front Squat", "Bench Press"] and not variation.to_lower().contains(family.to_lower()):
		return "%s (%s)" % [family, variation]
	if family in ["Conventional Deadlift", "Sumo Deadlift"] and not variation.to_lower().contains("deadlift") and not variation in ["Block Pull", "Rack Pull"]:
		return "%s (%s)" % [family, variation]
	# Both deadlift families have a Block Pull; the stance is the difference.
	if family == "Sumo Deadlift" and variation in ["Block Pull", "Rack Pull"]:
		return "Sumo %s" % variation
	return variation


## The original "Variation Family" naming, kept only to build id slugs so
## existing saved workout logs keep resolving; _barbell_name() above is the
## current display-text format.
static func _barbell_id_name(family: String, variation: String) -> String:
	if variation == "Standard":
		return family
	if family in ["Back Squat", "Front Squat", "Bench Press"] and not variation.to_lower().contains(family.to_lower()):
		return "%s %s" % [variation, family]
	if family in ["Conventional Deadlift", "Sumo Deadlift"] and not variation.to_lower().contains("deadlift") and not variation in ["Block Pull", "Rack Pull"]:
		return "%s %s" % [variation, family]
	return variation


static func _slug(value: String) -> String:
	var result := value.to_lower()
	for character in [" ", "-", "/", "\\", ".", ":", "(", ")"]:
		result = result.replace(character, "_")
	while result.contains("__"):
		result = result.replace("__", "_")
	return result.trim_prefix("_").trim_suffix("_")
