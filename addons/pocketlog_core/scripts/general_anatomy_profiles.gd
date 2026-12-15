class_name PocketGeneralAnatomyProfiles
extends RefCounted

# Movement profiles for general strength / gym / bodyweight-leg / core exercises that the rings
# and barbell profile sets don't cover (machines, cables, dumbbell isolation, single-leg and
# trunk work). Same shape and the same caveat as those files: weights are ordinal planning
# heuristics from the movement's joint actions (prime mover ~1.0, major synergists 0.5-0.75,
# stabilisers below 0.5), NOT EMG percentages or measured tissue strain.
const EVIDENCE := "Anatomical inference from the movement's joint actions. Numerical weights are unvalidated."

const PROFILES := {
	"single_leg_squat":{
		"muscle_load":{"quadriceps":1.0,"gluteus_maximus":0.6,"gluteus_medius":0.6,"adductors":0.5,"hamstrings":0.35,"gastrocnemius":0.35,"trunk_stabilizers":0.5},
		"tendon_load":{"patellar_tendon":0.8,"quadriceps_tendon":0.6,"achilles_tendon":0.4},
		"movement":"Single-leg knee and hip flexion to depth (pistol, shrimp, skater); balance on one foot."},
	"sissy_squat":{
		"muscle_load":{"quadriceps":1.0,"hip_flexors":0.35,"trunk_stabilizers":0.4},
		"tendon_load":{"patellar_tendon":0.9,"quadriceps_tendon":0.7},
		"movement":"Knee flexion with the hips extended - long-length quadriceps loading."},
	"leg_press":{
		"muscle_load":{"quadriceps":1.0,"gluteus_maximus":0.7,"adductors":0.5,"hamstrings":0.3},
		"tendon_load":{"patellar_tendon":0.7,"quadriceps_tendon":0.5},
		"movement":"Machine knee and hip extension with the trunk supported (also hack / smith squat)."},
	"leg_extension":{
		"muscle_load":{"quadriceps":1.0},
		"tendon_load":{"patellar_tendon":0.8,"quadriceps_tendon":0.6},
		"movement":"Isolated knee extension."},
	"leg_curl":{
		"muscle_load":{"hamstrings":1.0,"gastrocnemius":0.4},
		"tendon_load":{"proximal_hamstring_tendon":0.4},
		"movement":"Isolated knee flexion."},
	"nordic_curl":{
		"muscle_load":{"hamstrings":1.0,"gastrocnemius":0.35,"gluteus_maximus":0.3,"trunk_stabilizers":0.4},
		"tendon_load":{"proximal_hamstring_tendon":0.6},
		"movement":"Eccentric knee flexion against bodyweight (also sliding hamstring curl)."},
	"tibialis_raise":{
		"muscle_load":{"tibialis_anterior":1.0},
		"tendon_load":{},
		"movement":"Ankle dorsiflexion."},
	"wall_sit":{
		"muscle_load":{"quadriceps":1.0,"gluteus_maximus":0.4,"adductors":0.3},
		"tendon_load":{"patellar_tendon":0.6,"quadriceps_tendon":0.4},
		"movement":"Isometric knee flexion near 90 degrees."},
	"plyometric":{
		"muscle_load":{"quadriceps":0.8,"gluteus_maximus":0.7,"gastrocnemius":0.7,"soleus":0.6,"hamstrings":0.4},
		"tendon_load":{"achilles_tendon":0.8,"patellar_tendon":0.8},
		"movement":"Jumps and landings - fast stretch-shortening loading of the knee and ankle."},
	"copenhagen":{
		"muscle_load":{"adductors":1.0,"obliques":0.6,"gluteus_medius":0.5,"trunk_stabilizers":0.6},
		"tendon_load":{},
		"movement":"Side plank with the top leg supported - adductor isometric."},
	"hip_abduction":{
		"muscle_load":{"gluteus_medius":1.0,"gluteus_maximus":0.4},
		"tendon_load":{"gluteal_tendon":0.5},
		"movement":"Hip abduction against a machine or band."},
	"hip_adduction":{
		"muscle_load":{"adductors":1.0},
		"tendon_load":{},
		"movement":"Hip adduction against a machine or band."},
	"back_extension":{
		"muscle_load":{"erector_spinae":0.9,"hamstrings":0.7,"gluteus_maximus":0.6},
		"tendon_load":{"proximal_hamstring_tendon":0.4},
		"movement":"Hip and spinal extension over a pad (hyperextension, reverse hyper)."},
	"lateral_raise":{
		"muscle_load":{"lateral_deltoid":1.0,"upper_trapezius":0.5,"anterior_deltoid":0.35},
		"tendon_load":{"rotator_cuff_tendons":0.6},
		"movement":"Shoulder abduction with straight-ish arms."},
	"rear_delt_fly":{
		"muscle_load":{"posterior_deltoid":1.0,"rhomboids":0.6,"lower_trapezius":0.5},
		"tendon_load":{"rotator_cuff_tendons":0.5},
		"movement":"Horizontal shoulder abduction (reverse fly, rear-delt machine)."},
	"face_pull":{
		"muscle_load":{"posterior_deltoid":0.9,"rhomboids":0.7,"lower_trapezius":0.6,"upper_trapezius":0.4,"biceps_brachii":0.3},
		"tendon_load":{"rotator_cuff_tendons":0.5},
		"movement":"Rope pull to the face with external rotation."},
	"chest_fly":{
		"muscle_load":{"pectoralis_major":1.0,"anterior_deltoid":0.6,"biceps_brachii":0.25},
		"tendon_load":{"pectoralis_tendon":0.6,"biceps_long_head_tendon":0.45},
		"movement":"Horizontal shoulder adduction with nearly straight arms (fly, pec deck, cable crossover)."},
	"triceps_extension":{
		"muscle_load":{"triceps_brachii":1.0},
		"tendon_load":{"distal_triceps_tendon":0.7},
		"movement":"Isolated elbow extension (pushdown, overhead extension)."},
	"hanging_leg_raise":{
		"muscle_load":{"hip_flexors":1.0,"rectus_abdominis":0.8,"obliques":0.5,"forearm_flexors":0.5,"latissimus_dorsi":0.3},
		"tendon_load":{"common_flexor_tendon":0.3},
		"movement":"Hip flexion and posterior pelvic tilt from a hang (knee raise, toes-to-bar)."},
	"anti_extension":{
		"muscle_load":{"rectus_abdominis":1.0,"obliques":0.6,"trunk_stabilizers":0.8,"hip_flexors":0.4},
		"tendon_load":{},
		"movement":"Holding the trunk against extension (plank, hollow hold, dragon flag)."},
	"spinal_flexion":{
		"muscle_load":{"rectus_abdominis":1.0,"obliques":0.5},
		"tendon_load":{},
		"movement":"Loaded trunk flexion (cable crunch)."},
	"arch_hold":{
		"muscle_load":{"erector_spinae":1.0,"gluteus_maximus":0.5,"hamstrings":0.4,"lower_trapezius":0.3},
		"tendon_load":{},
		"movement":"Prone isometric spinal and hip extension (arch / superman hold)."},
}


## A profile by id with the same extra fields the rings/barbell sets return.
## Share of body weight moved when done without equipment load (segment-mass estimates,
## Dempster/Winter); machine and barbell entries add their load on top and ignore this.
const BODYWEIGHT_FRACTION := {"single_leg_squat":0.94, "sissy_squat":0.88, "wall_sit":0.6,
	"back_extension":0.6, "arch_hold":0.45, "nordic_curl":0.7,
	"anti_extension":0.6, "copenhagen":0.5, "hanging_leg_raise":0.35, "plyometric":1.0, "tibialis_raise":0.1}


static func by_id(key: String) -> Dictionary:
	if not PROFILES.has(key):
		return {}
	var result: Dictionary = PROFILES[key].duplicate(true)
	result["profile_id"] = key
	result["evidence"] = EVIDENCE
	result["bodyweight_fraction"] = float(BODYWEIGHT_FRACTION.get(key, 0.0))
	result["seconds_per_rep"] = 4.0
	return result
