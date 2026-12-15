class_name PocketRingsAnatomyProfiles
extends RefCounted

# Movement-specific planning profiles. Numbers are ordinal heuristics, not EMG
# percentages or measured tissue strain. Sources support movement interpretation;
# see docs/EXERCISE_BIOMECHANICS_RESEARCH_FINDINGS.md.
const FAMILY_PROFILE := {
	"Front Lever":"front_pull", "Front Lever Raise":"front_pull",
	"Front Lever Pull to Inverted Hang":"front_pull", "Front Lever Negative":"front_pull",
	"Front Lever Pull-through":"front_pull", "Inverted Deadlift":"front_pull",
	"Back Lever":"back_lever", "Back Lever Raise":"back_lever",
	"Back Lever Pull to Inverted Hang":"back_lever", "Back Lever Negative":"back_lever",
	"Planche":"planche", "Planche Raise":"planche", "Planche Negative":"planche",
	"Iron Cross":"cross", "Cross Press to Support":"cross", "Cross Lower from Support":"cross",
	"Ring Muscle-up":"muscle_up",
	"Maltese / Swallow":"maltese", "Maltese Press / Lower":"maltese",
	"Victorian":"victorian",
	"Inverted Cross":"inverted_cross", "Inverted Cross Press / Lower":"inverted_cross",
	"Lever Transition":"lever_transition",
	"Front Lever Row":"front_lever_row",
	"Back Lever Bent-Arm Pull":"back_lever_bent_arm",
	"Planche Push-up":"planche_push_up",
	"Ring Push-up":"ring_push_up", "Ring Dip":"ring_dip",
	"Ring Pull-up":"vertical_pull", "Ring Chin-up":"chin_up", "Ring Row":"ring_row",
	"Ring Handstand Push-up":"handstand_push_up", "Handstand":"handstand",
	"Pelican Curl":"pelican_curl",
	"Foundational Support":"support", "Compression Support":"compression",
	"Skin the Cat":"skin_the_cat", "German Hang Pullout":"german_pullout",
	"Straight-Arm Scapular Pull":"scapular_hang"
}
const LEGACY_PROFILE := {
	"front_lever":"front_pull", "front_lever_raise":"front_pull",
	"back_lever":"back_lever", "planche":"planche", "iron_cross":"cross"
}
# Legacy records in data/exercise_catalog.json that carry no family.
const LEGACY_ID_PROFILE := {
	"basic_ring_support":"support", "rto_support":"support", "inverted_hang":"inverted_hang",
	"german_hang":"german_hang", "skin_the_cat":"skin_the_cat", "ring_push_up":"ring_push_up",
	"ring_dip":"ring_dip", "bulgarian_ring_dip":"ring_dip", "ring_row":"ring_row",
	"ring_pull_up":"vertical_pull", "strict_ring_muscle_up":"muscle_up", "ring_l_sit":"compression"
}
# Foundational Hang variations are different positions, not difficulty steps.
const VARIATION_PROFILE := {
	"Foundational Hang/Passive Hang":"hang", "Foundational Hang/Active Hang":"hang",
	"Foundational Hang/Inverted Hang":"inverted_hang", "Foundational Hang/German Hang":"german_hang",
	"Straight-Arm Scapular Pull/Support Scapular Depression":"scapular_support"
}
# Variation-specific changes merged over the family profile.
const VARIATION_ADJUSTMENTS := {
	"Foundational Support/RTO Support":{"muscle_load":{"biceps_brachii":0.65}, "tendon_load":{"distal_biceps_tendon":0.7}},
	"Foundational Support/Wide RTO Support":{"muscle_load":{"biceps_brachii":0.75,"pectoralis_major":0.7}, "tendon_load":{"distal_biceps_tendon":0.8,"biceps_long_head_tendon":0.5}},
	"rto_support":{"muscle_load":{"biceps_brachii":0.65}, "tendon_load":{"distal_biceps_tendon":0.7}},
	"Ring Push-up/Feet-Elevated":{"bodyweight_fraction":0.75},
	"Ring Push-up/Pseudo-Planche":{"bodyweight_fraction":0.75, "muscle_load":{"anterior_deltoid":0.95,"serratus_anterior":0.7,"biceps_brachii":0.45}, "tendon_load":{"biceps_long_head_tendon":0.5,"distal_biceps_tendon":0.45}},
	"Ring Push-up/RTO":{"muscle_load":{"biceps_brachii":0.4}, "tendon_load":{"distal_biceps_tendon":0.45}},
	"Ring Dip/RTO":{"muscle_load":{"biceps_brachii":0.5}, "tendon_load":{"distal_biceps_tendon":0.55}},
	"Ring Dip/Deep":{"tendon_load":{"biceps_long_head_tendon":0.6,"pectoralis_tendon":0.8}},
	"Ring Dip/Bulgarian":{"muscle_load":{"pectoralis_major":1.0,"anterior_deltoid":0.8,"biceps_brachii":0.45}, "tendon_load":{"biceps_long_head_tendon":0.65,"pectoralis_tendon":0.85}},
	"Ring Row/Feet-Elevated":{"bodyweight_fraction":0.75},
	"Ring Row/Wide":{"muscle_load":{"posterior_deltoid":0.85,"rhomboids":0.85}},
	"Ring Pull-up/L-Sit":{"muscle_load":{"hip_flexors":0.6,"rectus_abdominis":0.55}},
	"Ring Pull-up/False-Grip":{"muscle_load":{"forearm_flexors":0.75}, "tendon_load":{"common_flexor_tendon":0.7}},
	"Ring Muscle-up/L-Sit":{"muscle_load":{"hip_flexors":0.55,"rectus_abdominis":0.5}},
	"Handstand/RTO Ring Handstand":{"muscle_load":{"biceps_brachii":0.4}, "tendon_load":{"distal_biceps_tendon":0.45}}
}
const PROFILES := {
	"front_pull":{
		"muscle_load":{"latissimus_dorsi":1.0,"posterior_deltoid":0.65,"triceps_brachii":0.5,"lower_trapezius":0.55,"rhomboids":0.5,"scapular_stabilizers":0.65,"rectus_abdominis":0.7,"hip_flexors":0.45,"trunk_stabilizers":0.5},
		"tendon_load":{"rotator_cuff_tendons":0.6,"biceps_long_head_tendon":0.45,"common_flexor_tendon":0.35},
		"movement":"Straight-arm shoulder extension through the front-lever-side route; trunk stabilization.",
		"sources":["https://www.gymnasticbodies.com/exercises/front-pull"],
		"evidence":"Movement definition; anatomical inference (triceps long head assists shoulder extension; face-up body line needs abs and hip flexors). Numerical weights are unvalidated."
	},
	"back_lever":{
		"muscle_load":{"anterior_deltoid":0.9,"pectoralis_major":0.85,"biceps_brachii":0.65,"scapular_stabilizers":0.6,"erector_spinae":0.5,"gluteus_maximus":0.45,"hamstrings":0.35,"trunk_stabilizers":0.5},
		"tendon_load":{"biceps_long_head_tendon":0.65,"distal_biceps_tendon":0.6,"rotator_cuff_tendons":0.55},
		"movement":"Face-down straight-arm lever with the arms behind the torso; resist further shoulder extension. Face-down body line held by the posterior chain.",
		"sources":[],
		"evidence":"Anatomical inference only; grip, shoulder position and assistance require review. Numerical weights are unvalidated."
	},
	"planche":{
		"muscle_load":{"anterior_deltoid":1.0,"serratus_anterior":0.85,"pectoralis_major":0.7,"biceps_brachii":0.6,"triceps_brachii":0.5,"trunk_stabilizers":0.6},
		"tendon_load":{"rotator_cuff_tendons":0.6,"biceps_long_head_tendon":0.55,"distal_biceps_tendon":0.5},
		"movement":"Straight-arm support scale with forward shoulder lean and scapular protraction.",
		"sources":["https://doi.org/10.1519/JSC.0000000000005074"],
		"evidence":"Support-scale EMG informs muscle selection, not numeric weights or tendon forces."
	},
	"cross":{
		"muscle_load":{"pectoralis_major":1.0,"latissimus_dorsi":0.9,"biceps_brachii":0.65,"scapular_stabilizers":0.6,"trunk_stabilizers":0.4},
		"tendon_load":{"pectoralis_tendon":0.65,"distal_biceps_tendon":0.6,"rotator_cuff_tendons":0.6},
		"movement":"Upright straight-arm shoulder adduction; hold or move between cross and support.",
		"sources":["https://pmc.ncbi.nlm.nih.gov/articles/PMC3778705/"],
		"evidence":"Cross-specific strength study supports movement classification. Numeric weights and tendon distribution are unvalidated."
	},
	"muscle_up":{
		"muscle_load":{"latissimus_dorsi":0.9,"pectoralis_major":0.85,"triceps_brachii":0.85,"biceps_brachii":0.8,"forearm_flexors":0.65,"anterior_deltoid":0.5,"serratus_anterior":0.5,"scapular_stabilizers":0.6},
		"tendon_load":{"distal_biceps_tendon":0.55,"distal_triceps_tendon":0.55,"rotator_cuff_tendons":0.5,"common_flexor_tendon":0.45},
		"movement":"Combined pull, transition and dip; whole-repetition estimate, not phase-resolved analysis.",
		"sources":["https://pubmed.ncbi.nlm.nih.gov/38288256/"],
		"evidence":"Ring/bar muscle-up EMG supports pull/push distinction; study is not a strict-variation or tendon calibration."
	},
	"maltese":{
		"muscle_load":{"pectoralis_major":1.0,"anterior_deltoid":0.9,"biceps_brachii":0.8,"serratus_anterior":0.7,"trunk_stabilizers":0.6,"erector_spinae":0.4},
		"tendon_load":{"distal_biceps_tendon":0.85,"biceps_long_head_tendon":0.8,"pectoralis_tendon":0.75,"rotator_cuff_tendons":0.65},
		"movement":"Face-down horizontal body with straight arms wide; planche-side shoulder flexion combined with cross-like adduction.",
		"sources":[],
		"evidence":"Anatomical inference from planche and cross mechanics; no Maltese-specific study found. Numerical weights are unvalidated."
	},
	"victorian":{
		"muscle_load":{"latissimus_dorsi":1.0,"pectoralis_major":0.7,"posterior_deltoid":0.7,"biceps_brachii":0.6,"rectus_abdominis":0.6,"scapular_stabilizers":0.6,"trunk_stabilizers":0.5},
		"tendon_load":{"distal_biceps_tendon":0.75,"biceps_long_head_tendon":0.7,"rotator_cuff_tendons":0.65,"pectoralis_tendon":0.55},
		"movement":"Face-up horizontal body with straight arms wide; front-lever-side shoulder extension combined with adduction.",
		"sources":[],
		"evidence":"Anatomical inference from front lever and cross mechanics; no Victorian-specific study found. Numerical weights are unvalidated."
	},
	"inverted_cross":{
		"muscle_load":{"lateral_deltoid":1.0,"anterior_deltoid":0.8,"upper_trapezius":0.75,"serratus_anterior":0.6,"biceps_brachii":0.5,"trunk_stabilizers":0.5},
		"tendon_load":{"rotator_cuff_tendons":0.85,"distal_biceps_tendon":0.55,"biceps_long_head_tendon":0.55},
		"movement":"Inverted body with straight arms lateral; shoulder abduction against body weight rather than adduction.",
		"sources":[],
		"evidence":"Anatomical inference; no inverted-cross study found. Numerical weights are unvalidated."
	},
	"lever_transition":{
		"muscle_load":{"latissimus_dorsi":0.8,"anterior_deltoid":0.7,"pectoralis_major":0.6,"rectus_abdominis":0.6,"scapular_stabilizers":0.6,"posterior_deltoid":0.55,"biceps_brachii":0.55,"trunk_stabilizers":0.5},
		"tendon_load":{"biceps_long_head_tendon":0.75,"rotator_cuff_tendons":0.6,"distal_biceps_tendon":0.5},
		"movement":"Front-lever-side and back-lever-side straight-arm positions connected in one set.",
		"sources":[],
		"evidence":"Blend of the front-pull and back-lever profiles. Numerical weights are unvalidated."
	},
	"front_lever_row":{
		"muscle_load":{"latissimus_dorsi":1.0,"posterior_deltoid":0.75,"rhomboids":0.65,"biceps_brachii":0.6,"rectus_abdominis":0.55,"scapular_stabilizers":0.55,"brachialis":0.5,"trunk_stabilizers":0.5},
		"tendon_load":{"distal_biceps_tendon":0.6,"rotator_cuff_tendons":0.55,"biceps_long_head_tendon":0.45,"common_flexor_tendon":0.4},
		"movement":"Horizontal row from a front-lever body shape; front-lever trunk demand plus elbow flexion.",
		"sources":[],
		"evidence":"Anatomical inference combining front lever and row mechanics. Numerical weights are unvalidated."
	},
	"back_lever_bent_arm":{
		"muscle_load":{"biceps_brachii":0.9,"anterior_deltoid":0.8,"pectoralis_major":0.75,"brachialis":0.6,"scapular_stabilizers":0.55,"trunk_stabilizers":0.5},
		"tendon_load":{"distal_biceps_tendon":0.8,"biceps_long_head_tendon":0.75,"rotator_cuff_tendons":0.55},
		"movement":"Bent-arm pull in a back-lever shape; shoulders extended behind the torso while the elbows flex.",
		"sources":[],
		"evidence":"Anatomical inference from back-lever position plus elbow flexion. Numerical weights are unvalidated."
	},
	"planche_push_up":{
		"muscle_load":{"anterior_deltoid":1.0,"triceps_brachii":0.85,"serratus_anterior":0.8,"pectoralis_major":0.7,"trunk_stabilizers":0.6,"biceps_brachii":0.4},
		"tendon_load":{"distal_triceps_tendon":0.65,"rotator_cuff_tendons":0.6,"biceps_long_head_tendon":0.5,"distal_biceps_tendon":0.4},
		"movement":"Push-up performed in a planche lean; full body weight on the hands with forward shoulder lean.",
		"sources":["https://doi.org/10.1519/JSC.0000000000005074"],
		"evidence":"Planche EMG informs muscle selection; elbow-extension component is inference. Numerical weights are unvalidated."
	},
	"ring_push_up":{
		"muscle_load":{"pectoralis_major":0.9,"triceps_brachii":0.9,"anterior_deltoid":0.65,"serratus_anterior":0.8,"rectus_abdominis":0.5,"trunk_stabilizers":0.45},
		"tendon_load":{"distal_triceps_tendon":0.7,"pectoralis_tendon":0.55,"rotator_cuff_tendons":0.45},
		"movement":"Push-up between freely moving rings; roughly two-thirds of body weight on the hands.",
		"sources":["https://revistas.rcaap.pt/motricidade/article/view/3395", "https://dau.url.edu/handle/20.500.14342/4391"],
		"evidence":"Suspension push-up EMG: higher triceps, trapezius and core than floor push-ups; pectoralis similar or lower. Push-ups (esp. with protraction at lockout) are among the highest-serratus exercises in EMG reviews. Weights are ordinal."
	},
	"ring_dip":{
		"muscle_load":{"triceps_brachii":1.0,"pectoralis_major":0.9,"anterior_deltoid":0.7,"latissimus_dorsi":0.45,"serratus_anterior":0.4,"biceps_brachii":0.35,"lower_trapezius":0.35,"trunk_stabilizers":0.35},
		"tendon_load":{"distal_triceps_tendon":0.8,"pectoralis_tendon":0.7,"rotator_cuff_tendons":0.55,"biceps_long_head_tendon":0.45},
		"movement":"Dip between rings from support; elbow extension with shoulder extension at the bottom.",
		"sources":["https://pmc.ncbi.nlm.nih.gov/articles/PMC9603242/"],
		"evidence":"Bench/bar/ring dip study: ring dips raise pectoralis, latissimus and biceps activity and use less shoulder extension than bar dips. Weights are ordinal."
	},
	"vertical_pull":{
		"muscle_load":{"latissimus_dorsi":1.0,"biceps_brachii":0.75,"brachialis":0.65,"lower_trapezius":0.55,"forearm_flexors":0.55,"rhomboids":0.5,"posterior_deltoid":0.45,"trunk_stabilizers":0.4},
		"tendon_load":{"distal_biceps_tendon":0.7,"common_flexor_tendon":0.55,"rotator_cuff_tendons":0.5},
		"movement":"Vertical pull from hang toward the rings.",
		"sources":["https://doi.org/10.1519/JSC.0b013e3181f1598c", "https://pmc.ncbi.nlm.nih.gov/articles/PMC5548150"],
		"evidence":"Pull-up EMG: suspension and bar pull-ups activate lats, biceps and posterior deltoid similarly; pull-ups favour lower trapezius. Weights are ordinal."
	},
	"chin_up":{
		"muscle_load":{"latissimus_dorsi":1.0,"biceps_brachii":0.9,"brachialis":0.65,"pectoralis_major":0.45,"forearm_flexors":0.5,"lower_trapezius":0.4,"rhomboids":0.4,"trunk_stabilizers":0.4},
		"tendon_load":{"distal_biceps_tendon":0.8,"common_flexor_tendon":0.5,"rotator_cuff_tendons":0.45},
		"movement":"Supinated-grip vertical pull.",
		"sources":["https://doi.org/10.1519/JSC.0b013e3181f1598c"],
		"evidence":"Chin-up EMG: higher biceps and pectoralis than pull-ups. Weights are ordinal."
	},
	"ring_row":{
		"muscle_load":{"latissimus_dorsi":0.9,"rhomboids":0.8,"posterior_deltoid":0.75,"biceps_brachii":0.7,"brachialis":0.55,"lower_trapezius":0.5,"forearm_flexors":0.45,"trunk_stabilizers":0.4},
		"tendon_load":{"distal_biceps_tendon":0.6,"rotator_cuff_tendons":0.45,"common_flexor_tendon":0.45},
		"movement":"Inclined horizontal pull; the body angle sets the share of body weight lifted.",
		"sources":["https://www.asep.org/asep/asep/JEPonlineDecember2013_Snarr_Esco.pdf"],
		"evidence":"Suspension vs fixed-bar inverted row EMG: similar lats, mid-trapezius and posterior deltoid, lower biceps. Weights are ordinal."
	},
	"handstand_push_up":{
		"muscle_load":{"anterior_deltoid":1.0,"triceps_brachii":0.9,"lateral_deltoid":0.6,"upper_trapezius":0.6,"serratus_anterior":0.6,"trunk_stabilizers":0.45},
		"tendon_load":{"distal_triceps_tendon":0.7,"rotator_cuff_tendons":0.65,"common_flexor_tendon":0.3},
		"movement":"Inverted vertical press on rings.",
		"sources":[],
		"evidence":"Anatomical inference from overhead pressing. Numerical weights are unvalidated."
	},
	"handstand":{
		"muscle_load":{"anterior_deltoid":0.8,"upper_trapezius":0.75,"serratus_anterior":0.7,"triceps_brachii":0.6,"trunk_stabilizers":0.6,"forearm_flexors":0.5,"lateral_deltoid":0.5},
		"tendon_load":{"rotator_cuff_tendons":0.6,"common_flexor_tendon":0.4,"distal_triceps_tendon":0.35},
		"movement":"Straight-arm inverted balance with full shoulder flexion and elevation.",
		"sources":[],
		"evidence":"Anatomical inference. Numerical weights are unvalidated."
	},
	"pelican_curl":{
		"muscle_load":{"biceps_brachii":1.0,"brachialis":0.8,"brachioradialis":0.55,"anterior_deltoid":0.45,"forearm_flexors":0.35},
		"tendon_load":{"distal_biceps_tendon":0.85,"biceps_long_head_tendon":0.8,"common_flexor_tendon":0.35},
		"movement":"Elbow flexion with the shoulders extended behind the torso, lengthening the biceps long head.",
		"sources":[],
		"evidence":"Anatomical inference; biceps long head crosses the shoulder and is stretched in this position. Numerical weights are unvalidated."
	},
	"support":{
		"muscle_load":{"triceps_brachii":0.8,"serratus_anterior":0.75,"forearm_flexors":0.6,"anterior_deltoid":0.6,"pectoralis_major":0.6,"lower_trapezius":0.55,"latissimus_dorsi":0.5,"trunk_stabilizers":0.4,"biceps_brachii":0.4},
		"tendon_load":{"rotator_cuff_tendons":0.5,"distal_biceps_tendon":0.5,"common_flexor_tendon":0.45,"distal_triceps_tendon":0.35},
		"movement":"Straight-arm support above the rings with depressed, protracted shoulders (serratus holds the scapula against the ribcage); turnout adds elbow-flexor and biceps demand.",
		"sources":[],
		"evidence":"Anatomical inference. Numerical weights are unvalidated."
	},
	"hang":{
		"muscle_load":{"forearm_flexors":1.0,"latissimus_dorsi":0.6,"lower_trapezius":0.55,"trunk_stabilizers":0.3},
		"tendon_load":{"common_flexor_tendon":0.8,"rotator_cuff_tendons":0.4,"biceps_long_head_tendon":0.3},
		"movement":"Hanging below the rings; grip carries body weight, active hang adds scapular depression.",
		"sources":[],
		"evidence":"Anatomical inference. Numerical weights are unvalidated."
	},
	"inverted_hang":{
		"muscle_load":{"forearm_flexors":0.7,"latissimus_dorsi":0.5,"rectus_abdominis":0.5,"trunk_stabilizers":0.5,"scapular_stabilizers":0.4},
		"tendon_load":{"common_flexor_tendon":0.6,"rotator_cuff_tendons":0.4},
		"movement":"Vertical upside-down hang with straight arms.",
		"sources":[],
		"evidence":"Anatomical inference. Numerical weights are unvalidated."
	},
	"german_hang":{
		"muscle_load":{"anterior_deltoid":0.7,"pectoralis_major":0.6,"biceps_brachii":0.6,"forearm_flexors":0.5,"trunk_stabilizers":0.35},
		"tendon_load":{"biceps_long_head_tendon":0.9,"rotator_cuff_tendons":0.6,"distal_biceps_tendon":0.5,"pectoralis_tendon":0.5},
		"movement":"Hang with the shoulders in deep extension behind the body; a loaded end-range stretch.",
		"sources":[],
		"evidence":"Anatomical inference; the anterior shoulder and biceps long head are lengthened. Numerical weights are unvalidated."
	},
	"skin_the_cat":{
		"muscle_load":{"latissimus_dorsi":0.7,"rectus_abdominis":0.7,"anterior_deltoid":0.5,"biceps_brachii":0.5,"forearm_flexors":0.5,"trunk_stabilizers":0.5},
		"tendon_load":{"biceps_long_head_tendon":0.8,"rotator_cuff_tendons":0.6,"common_flexor_tendon":0.4},
		"movement":"Rotation from hang through inverted hang toward German hang and back.",
		"sources":[],
		"evidence":"Anatomical inference. Numerical weights are unvalidated."
	},
	"german_pullout":{
		"muscle_load":{"anterior_deltoid":0.9,"pectoralis_major":0.75,"biceps_brachii":0.7,"rectus_abdominis":0.6,"trunk_stabilizers":0.5},
		"tendon_load":{"biceps_long_head_tendon":0.85,"rotator_cuff_tendons":0.6,"distal_biceps_tendon":0.55},
		"movement":"Straight-arm shoulder flexion out of German hang toward inverted hang.",
		"sources":[],
		"evidence":"Anatomical inference; same shoulder side as back-lever work. Numerical weights are unvalidated."
	},
	"compression":{
		"muscle_load":{"hip_flexors":1.0,"rectus_abdominis":0.85,"triceps_brachii":0.6,"quadriceps":0.5,"lower_trapezius":0.5,"latissimus_dorsi":0.45,"serratus_anterior":0.4,"anterior_deltoid":0.4,"forearm_flexors":0.4},
		"tendon_load":{"distal_triceps_tendon":0.4,"rotator_cuff_tendons":0.4,"common_flexor_tendon":0.35},
		"movement":"Straight-arm support with the legs raised (tuck, L, straddle or V); hip flexion held against gravity.",
		"sources":[],
		"evidence":"Anatomical inference; hip-flexor demand from leg mass ahead of the hips. Numerical weights are unvalidated."
	},
	"scapular_hang":{
		"muscle_load":{"lower_trapezius":1.0,"latissimus_dorsi":0.8,"forearm_flexors":0.7,"serratus_anterior":0.3,"trunk_stabilizers":0.3},
		"tendon_load":{"common_flexor_tendon":0.6,"rotator_cuff_tendons":0.4},
		"movement":"Small-range scapular depression from a straight-arm hang.",
		"sources":[],
		"evidence":"Anatomical inference. Numerical weights are unvalidated."
	},
	"scapular_support":{
		"muscle_load":{"lower_trapezius":1.0,"latissimus_dorsi":0.7,"scapular_stabilizers":0.6,"triceps_brachii":0.5,"forearm_flexors":0.4},
		"tendon_load":{"rotator_cuff_tendons":0.45,"common_flexor_tendon":0.35,"distal_triceps_tendon":0.3},
		"movement":"Small-range scapular depression from straight-arm support.",
		"sources":[],
		"evidence":"Anatomical inference. Numerical weights are unvalidated."
	}
}
# Share of body weight carried, for profiles that do not lift the whole body.
const BODYWEIGHT_FRACTION := {"ring_push_up":0.66, "ring_row":0.6, "pelican_curl":0.55}


static func for_exercise(exercise: Dictionary) -> Dictionary:
	if str(exercise.get("discipline", "")) != "rings": return {}
	var family := str(exercise.get("family", ""))
	var variation_key := "%s/%s" % [family, exercise.get("variation", "")]
	var exercise_id := str(exercise.get("id", ""))
	var key := str(VARIATION_PROFILE.get(variation_key, FAMILY_PROFILE.get(family, "")))
	if key.is_empty():
		key = str(LEGACY_PROFILE.get(str(exercise.get("progression_family", "")), ""))
	if key.is_empty():
		key = str(LEGACY_ID_PROFILE.get(exercise_id, ""))
	if key.is_empty(): return {}
	var result: Dictionary = PROFILES[key].duplicate(true)
	result["profile_id"] = key
	result["bodyweight_fraction"] = float(BODYWEIGHT_FRACTION.get(key, 1.0))
	result["seconds_per_rep"] = 4.0
	result["limitations"] = "Assistance, body shape, load placement and movement phase are not quantified; do not compare this score as a difficulty or injury-risk rating."
	return apply_adjustment(result, VARIATION_ADJUSTMENTS.get(variation_key, VARIATION_ADJUSTMENTS.get(exercise_id, {})))


## Merges a variation's weight changes and body-weight share over a profile.
static func apply_adjustment(profile: Dictionary, adjustment: Dictionary) -> Dictionary:
	for field in ["muscle_load", "tendon_load"]:
		var weights: Dictionary = profile[field]
		weights.merge(Dictionary(adjustment.get(field, {})), true)
		# A zero removes a tissue the variation does not load (e.g. grip on a good morning).
		for key in weights.keys():
			if float(weights[key]) <= 0.0:
				weights.erase(key)
	if adjustment.has("bodyweight_fraction"):
		profile["bodyweight_fraction"] = float(adjustment.bodyweight_fraction)
	return profile
