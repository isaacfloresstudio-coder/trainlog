extends RefCounted

# Barbell movement profiles. Like the rings profiles, numbers are ordinal
# planning heuristics, not EMG percentages or tissue forces. Where a study
# compares variations, the variation adjustments follow its direction only.
# See docs/EXERCISE_BIOMECHANICS_RESEARCH_FINDINGS.md.
const RINGS := preload("res://addons/pocketlog_core/scripts/rings_anatomy_profiles.gd")

const FAMILY_PROFILE := {
	"Back Squat":"back_squat", "Front Squat":"front_squat", "Bench Press":"bench_press",
	"Standing Press":"overhead_press", "Conventional Deadlift":"conventional_deadlift",
	"Sumo Deadlift":"sumo_deadlift", "Romanian / Good Morning":"hip_hinge",
	"Barbell Row":"barbell_row", "Barbell Pull":"high_pull",
	"Snatch":"olympic_full", "Clean":"olympic_full", "Jerk":"jerk"
}
# Families whose members are different movements, plus exceptions inside families.
const VARIATION_PROFILE := {
	"Other Squat/Zercher":"zercher_squat", "Other Squat/Overhead":"overhead_squat",
	"Other Squat/Landmine":"front_squat", "Other Squat/Split Squat":"split_squat",
	"Other Squat/Bulgarian Split Squat":"split_squat",
	"Standing Press/Push Press":"jerk", "Standing Press/Push Jerk":"jerk", "Standing Press/Split Jerk":"jerk",
	"Barbell Pull/Upright Row":"upright_row",
	"Snatch/Power Snatch":"olympic_power", "Snatch/Hang Power Snatch":"olympic_power",
	"Snatch/Snatch Pull":"olympic_pull", "Snatch/Muscle Snatch":"muscle_snatch",
	"Snatch/Snatch Balance":"overhead_squat", "Snatch/Overhead Squat":"overhead_squat",
	"Clean/Power Clean":"olympic_power", "Clean/Hang Power Clean":"olympic_power",
	"Clean/Clean Pull":"olympic_pull", "Clean/Clean Deadlift":"conventional_deadlift",
	"Jerk/Jerk Dip":"jerk_dip",
	"Upper Body Accessory/Barbell Curl":"curl", "Upper Body Accessory/Reverse Curl":"reverse_curl",
	"Upper Body Accessory/Skull Crusher":"skull_crusher", "Upper Body Accessory/Close-Grip Floor Press":"bench_press",
	"Upper Body Accessory/Barbell Shrug":"shrug", "Upper Body Accessory/Barbell Pullover":"pullover",
	"Lower Body Accessory/Barbell Hip Thrust":"hip_thrust", "Lower Body Accessory/Barbell Glute Bridge":"hip_thrust",
	"Lower Body Accessory/Barbell Lunge":"split_squat", "Lower Body Accessory/Reverse Lunge":"split_squat",
	"Lower Body Accessory/Walking Lunge":"split_squat", "Lower Body Accessory/Calf Raise":"calf_raise",
	"Core / Carries/Barbell Rollout":"rollout", "Core / Carries/Landmine Rotation":"landmine_rotation",
	"Core / Carries/Landmine Press":"landmine_press", "Core / Carries/Barbell Suitcase Hold":"suitcase_hold"
}
const VARIATION_ADJUSTMENTS := {
	"Back Squat/Low-Bar":{"muscle_load":{"gluteus_maximus":0.95,"erector_spinae":0.65,"quadriceps":0.9}},
	"Back Squat/Wide-Stance":{"muscle_load":{"adductors":0.9,"gluteus_maximus":0.95}},
	"Back Squat/Pin":{"tendon_load":{"patellar_tendon":0.95}},
	"Back Squat/Anderson":{"tendon_load":{"patellar_tendon":0.95}},
	"Other Squat/Bulgarian Split Squat":{"muscle_load":{"gluteus_medius":0.6}},
	"Bench Press/Close-Grip":{"muscle_load":{"triceps_brachii":1.0,"pectoralis_major":0.8,"anterior_deltoid":0.75}, "tendon_load":{"distal_triceps_tendon":0.8,"pectoralis_tendon":0.55}},
	"Upper Body Accessory/Close-Grip Floor Press":{"muscle_load":{"triceps_brachii":1.0,"pectoralis_major":0.75,"anterior_deltoid":0.7}, "tendon_load":{"distal_triceps_tendon":0.8,"pectoralis_tendon":0.5}},
	"Bench Press/Floor Press":{"muscle_load":{"triceps_brachii":0.95,"pectoralis_major":0.85}, "tendon_load":{"pectoralis_tendon":0.55}},
	"Bench Press/Wide-Grip":{"muscle_load":{"triceps_brachii":0.65}, "tendon_load":{"pectoralis_tendon":0.8,"rotator_cuff_tendons":0.55}},
	"Bench Press/Incline":{"muscle_load":{"anterior_deltoid":0.9,"pectoralis_major":0.9,"triceps_brachii":0.75}},
	"Bench Press/Decline":{"muscle_load":{"anterior_deltoid":0.55}},
	"Bench Press/Larsen":{"muscle_load":{"trunk_stabilizers":0.4}},
	"Standing Press/Seated Barbell Press":{"muscle_load":{"trunk_stabilizers":0.3,"triceps_brachii":0.75}},
	"Standing Press/Z Press":{"muscle_load":{"trunk_stabilizers":0.75}},
	"Standing Press/Behind-the-Neck Press":{"muscle_load":{"lateral_deltoid":0.75}, "tendon_load":{"rotator_cuff_tendons":0.85}},
	"Conventional Deadlift/Deficit":{"muscle_load":{"quadriceps":0.65}, "tendon_load":{"patellar_tendon":0.4}},
	"Conventional Deadlift/Block Pull":{"muscle_load":{"quadriceps":0.25,"upper_trapezius":0.5}, "tendon_load":{"patellar_tendon":0.1}},
	"Conventional Deadlift/Rack Pull":{"muscle_load":{"quadriceps":0.2,"upper_trapezius":0.55}, "tendon_load":{"patellar_tendon":0.1}},
	"Conventional Deadlift/Stiff-Leg":{"muscle_load":{"hamstrings":1.0,"quadriceps":0.2}, "tendon_load":{"proximal_hamstring_tendon":0.9,"patellar_tendon":0.1}},
	"Conventional Deadlift/Snatch-Grip":{"muscle_load":{"upper_trapezius":0.6,"rhomboids":0.45,"quadriceps":0.6}},
	"Sumo Deadlift/Block Pull":{"muscle_load":{"quadriceps":0.45}},
	"Sumo Deadlift/Deficit":{"muscle_load":{"quadriceps":0.8}},
	"Romanian / Good Morning/Single-Leg RDL":{"muscle_load":{"gluteus_medius":0.6}},
	"Romanian / Good Morning/Good Morning":{"muscle_load":{"erector_spinae":0.95,"forearm_flexors":0.0}, "tendon_load":{"common_flexor_tendon":0.0}},
	"Romanian / Good Morning/Seated Good Morning":{"muscle_load":{"erector_spinae":1.0,"hamstrings":0.6,"forearm_flexors":0.0}, "tendon_load":{"common_flexor_tendon":0.0,"proximal_hamstring_tendon":0.6}},
	"Barbell Row/Underhand Row":{"muscle_load":{"biceps_brachii":0.8}, "tendon_load":{"distal_biceps_tendon":0.7}},
	"Barbell Row/Yates Row":{"muscle_load":{"erector_spinae":0.45,"biceps_brachii":0.7}},
	"Barbell Row/Seal Row":{"muscle_load":{"erector_spinae":0.1,"trunk_stabilizers":0.2}, "tendon_load":{"proximal_hamstring_tendon":0.0}},
	"Barbell Row/Chest-Supported Barbell Row":{"muscle_load":{"erector_spinae":0.1,"trunk_stabilizers":0.2}, "tendon_load":{"proximal_hamstring_tendon":0.0}},
	"Barbell Row/Wide-Grip Row":{"muscle_load":{"posterior_deltoid":0.85,"rhomboids":0.9,"latissimus_dorsi":0.8}},
	"Snatch/Hang Snatch":{"muscle_load":{"hamstrings":0.75,"anterior_deltoid":0.5,"triceps_brachii":0.35}, "tendon_load":{"rotator_cuff_tendons":0.55}},
	"Clean/Hang Clean":{"muscle_load":{"hamstrings":0.75}},
	"Clean/Tall Clean":{"muscle_load":{"upper_trapezius":0.9,"gluteus_maximus":0.5,"hamstrings":0.3,"erector_spinae":0.45}, "tendon_load":{"proximal_hamstring_tendon":0.15}},
	"Snatch/Snatch":{"muscle_load":{"anterior_deltoid":0.5,"triceps_brachii":0.35}, "tendon_load":{"rotator_cuff_tendons":0.55}},
	"Snatch/Power Snatch":{"muscle_load":{"anterior_deltoid":0.5,"triceps_brachii":0.35}, "tendon_load":{"rotator_cuff_tendons":0.55}},
	"Snatch/Hang Power Snatch":{"muscle_load":{"anterior_deltoid":0.5,"triceps_brachii":0.35}, "tendon_load":{"rotator_cuff_tendons":0.55}},
	"Jerk/Squat Jerk":{"muscle_load":{"quadriceps":1.0}, "tendon_load":{"patellar_tendon":0.75}},
	"Standing Press/Push Press":{"muscle_load":{"quadriceps":0.6,"gluteus_maximus":0.45}, "tendon_load":{"patellar_tendon":0.5}}
}
const PROFILES := {
	"back_squat":{
		"muscle_load":{"quadriceps":1.0,"gluteus_maximus":0.85,"adductors":0.7,"erector_spinae":0.55,"trunk_stabilizers":0.55,"hamstrings":0.35},
		"tendon_load":{"patellar_tendon":0.9,"quadriceps_tendon":0.7,"achilles_tendon":0.3,"gluteal_tendon":0.3},
		"sources":["https://era.library.ualberta.ca/items/8562bc34-0ecf-4d8c-92b0-6ace198be6b1"],
		"evidence":"Squat joint-moment studies: load mainly raises hip-extensor effort, depth mainly raises knee-extensor effort. Weights are ordinal."
	},
	"front_squat":{
		"muscle_load":{"quadriceps":1.0,"gluteus_maximus":0.75,"trunk_stabilizers":0.65,"erector_spinae":0.6,"adductors":0.6,"upper_trapezius":0.35,"hamstrings":0.25},
		"tendon_load":{"patellar_tendon":0.85,"quadriceps_tendon":0.7,"achilles_tendon":0.3},
		"sources":["https://doi.org/10.1519/JSC.0b013e31818546bb"],
		"evidence":"Front vs back squat: similar muscle activity with lower knee compressive force and extensor moment in the front squat. Weights are ordinal."
	},
	"zercher_squat":{
		"muscle_load":{"quadriceps":1.0,"gluteus_maximus":0.8,"trunk_stabilizers":0.7,"erector_spinae":0.6,"adductors":0.6,"biceps_brachii":0.4,"upper_trapezius":0.4},
		"tendon_load":{"patellar_tendon":0.85,"quadriceps_tendon":0.7,"distal_biceps_tendon":0.35,"achilles_tendon":0.3},
		"sources":[], "evidence":"Anatomical inference from front squat with the bar held in the elbows. Numerical weights are unvalidated."
	},
	"overhead_squat":{
		"muscle_load":{"quadriceps":1.0,"gluteus_maximus":0.8,"trunk_stabilizers":0.75,"upper_trapezius":0.6,"adductors":0.55,"anterior_deltoid":0.5,"serratus_anterior":0.5,"triceps_brachii":0.35},
		"tendon_load":{"patellar_tendon":0.85,"quadriceps_tendon":0.65,"rotator_cuff_tendons":0.6,"achilles_tendon":0.3},
		"sources":[], "evidence":"Anatomical inference: squat with the bar locked overhead. Numerical weights are unvalidated."
	},
	"split_squat":{
		"muscle_load":{"quadriceps":1.0,"gluteus_maximus":0.9,"adductors":0.6,"gluteus_medius":0.5,"trunk_stabilizers":0.45,"hamstrings":0.3},
		"tendon_load":{"patellar_tendon":0.85,"quadriceps_tendon":0.7,"gluteal_tendon":0.4,"achilles_tendon":0.35},
		"sources":[], "evidence":"Anatomical inference for split-stance squats and lunges. Numerical weights are unvalidated."
	},
	"bench_press":{
		"muscle_load":{"pectoralis_major":1.0,"triceps_brachii":0.8,"anterior_deltoid":0.7,"serratus_anterior":0.3,"trunk_stabilizers":0.25},
		"tendon_load":{"pectoralis_tendon":0.7,"distal_triceps_tendon":0.7,"rotator_cuff_tendons":0.45},
		"sources":["https://pmc.ncbi.nlm.nih.gov/articles/PMC7862765", "https://www.frontiersin.org/journals/physiology/articles/10.3389/fphys.2024.1393235/pdf"],
		"evidence":"Grip-width studies: narrow grips shift load to elbow extensors, wide grips to shoulder horizontal adductors and raise AC/cuff loading. Weights are ordinal."
	},
	"overhead_press":{
		"muscle_load":{"anterior_deltoid":1.0,"triceps_brachii":0.85,"lateral_deltoid":0.65,"upper_trapezius":0.6,"serratus_anterior":0.55,"trunk_stabilizers":0.55},
		"tendon_load":{"rotator_cuff_tendons":0.7,"distal_triceps_tendon":0.6,"biceps_long_head_tendon":0.3},
		"sources":["https://www.bisp-surf.de/Record/PU201311007613"],
		"evidence":"Shoulder-press EMG: standing barbell pressing raises triceps and posterior deltoid activity over seated. Weights are ordinal."
	},
	"jerk":{
		"muscle_load":{"anterior_deltoid":0.85,"quadriceps":0.8,"triceps_brachii":0.8,"trunk_stabilizers":0.65,"gluteus_maximus":0.6,"upper_trapezius":0.6,"lateral_deltoid":0.5,"gastrocnemius":0.4},
		"tendon_load":{"patellar_tendon":0.65,"rotator_cuff_tendons":0.6,"distal_triceps_tendon":0.55,"achilles_tendon":0.45},
		"sources":[], "evidence":"Anatomical inference: leg dip-and-drive followed by an overhead lockout. Numerical weights are unvalidated."
	},
	"jerk_dip":{
		"muscle_load":{"quadriceps":1.0,"trunk_stabilizers":0.7,"gluteus_maximus":0.6,"upper_trapezius":0.35,"gastrocnemius":0.3},
		"tendon_load":{"patellar_tendon":0.8,"quadriceps_tendon":0.6,"achilles_tendon":0.4},
		"sources":[], "evidence":"Anatomical inference: a short loaded knee bend with the bar in the front rack. Numerical weights are unvalidated."
	},
	"conventional_deadlift":{
		"muscle_load":{"gluteus_maximus":1.0,"erector_spinae":0.85,"hamstrings":0.8,"trunk_stabilizers":0.6,"adductors":0.55,"forearm_flexors":0.55,"quadriceps":0.5,"latissimus_dorsi":0.35,"upper_trapezius":0.35},
		"tendon_load":{"proximal_hamstring_tendon":0.7,"gluteal_tendon":0.5,"common_flexor_tendon":0.45,"patellar_tendon":0.3,"achilles_tendon":0.2},
		"sources":["https://pubmed.ncbi.nlm.nih.gov/10912892/", "https://www.frontiersin.org/journals/bioengineering-and-biotechnology/articles/10.3389/fbioe.2025.1597209/full"],
		"evidence":"Conventional vs sumo studies: conventional produces higher hip-extension moment; sumo larger frontal-plane hip and knee moments. Weights are ordinal."
	},
	"sumo_deadlift":{
		"muscle_load":{"gluteus_maximus":1.0,"adductors":0.85,"quadriceps":0.7,"hamstrings":0.65,"erector_spinae":0.65,"forearm_flexors":0.55,"trunk_stabilizers":0.55},
		"tendon_load":{"proximal_hamstring_tendon":0.6,"gluteal_tendon":0.55,"patellar_tendon":0.45,"common_flexor_tendon":0.45},
		"sources":["https://pubmed.ncbi.nlm.nih.gov/10912892/", "https://www.frontiersin.org/journals/bioengineering-and-biotechnology/articles/10.3389/fbioe.2025.1597209/full"],
		"evidence":"Sumo uses a more upright trunk with larger knee and frontal-plane hip demands than conventional. Weights are ordinal."
	},
	"hip_hinge":{
		"muscle_load":{"hamstrings":1.0,"gluteus_maximus":0.85,"erector_spinae":0.8,"trunk_stabilizers":0.55,"adductors":0.5,"forearm_flexors":0.4},
		"tendon_load":{"proximal_hamstring_tendon":0.9,"gluteal_tendon":0.45,"common_flexor_tendon":0.3},
		"sources":[], "evidence":"Anatomical inference: knee-soft hip hinge that lengthens the hamstrings. Numerical weights are unvalidated."
	},
	"barbell_row":{
		"muscle_load":{"latissimus_dorsi":0.9,"rhomboids":0.85,"posterior_deltoid":0.75,"biceps_brachii":0.6,"erector_spinae":0.6,"lower_trapezius":0.55,"brachialis":0.5,"forearm_flexors":0.5,"trunk_stabilizers":0.5},
		"tendon_load":{"distal_biceps_tendon":0.6,"common_flexor_tendon":0.5,"rotator_cuff_tendons":0.45,"proximal_hamstring_tendon":0.3},
		"sources":[], "evidence":"Anatomical inference: horizontal pull with the torso held in a hinge. Numerical weights are unvalidated."
	},
	"upright_row":{
		"muscle_load":{"lateral_deltoid":1.0,"upper_trapezius":0.9,"anterior_deltoid":0.6,"biceps_brachii":0.45,"forearm_flexors":0.45},
		"tendon_load":{"rotator_cuff_tendons":0.75,"distal_biceps_tendon":0.35,"common_flexor_tendon":0.35},
		"sources":[], "evidence":"Anatomical inference: shoulder abduction with internal rotation; a known impingement-prone position. Numerical weights are unvalidated."
	},
	"high_pull":{
		"muscle_load":{"upper_trapezius":1.0,"gluteus_maximus":0.8,"hamstrings":0.6,"quadriceps":0.6,"erector_spinae":0.6,"lateral_deltoid":0.6,"posterior_deltoid":0.5,"forearm_flexors":0.5,"trunk_stabilizers":0.5,"gastrocnemius":0.4},
		"tendon_load":{"rotator_cuff_tendons":0.5,"common_flexor_tendon":0.45,"patellar_tendon":0.45,"achilles_tendon":0.45,"proximal_hamstring_tendon":0.4},
		"sources":["https://jssm.org/jssm-18-663.xml%3Eabst"], "evidence":"Weightlifting-derivative kinetics: explosive hip, knee and ankle extension; arm pull is inference. Weights are ordinal."
	},
	"olympic_full":{
		"muscle_load":{"quadriceps":1.0,"gluteus_maximus":0.9,"erector_spinae":0.7,"upper_trapezius":0.7,"hamstrings":0.65,"trunk_stabilizers":0.65,"adductors":0.5,"gastrocnemius":0.45},
		"tendon_load":{"patellar_tendon":0.75,"quadriceps_tendon":0.55,"achilles_tendon":0.5,"proximal_hamstring_tendon":0.35,"common_flexor_tendon":0.35,"rotator_cuff_tendons":0.3},
		"sources":["https://researchconnect.stonybrook.edu/en/publications/3-dimensional-kinematics-and-kinetics-of-the-snatch-in-elite-and-/"],
		"evidence":"Weightlifting kinetics: large hip extensor moments in the pull and a deep squat receive. Weights are ordinal."
	},
	"olympic_power":{
		"muscle_load":{"gluteus_maximus":0.9,"quadriceps":0.8,"upper_trapezius":0.75,"hamstrings":0.7,"erector_spinae":0.7,"trunk_stabilizers":0.6,"gastrocnemius":0.45,"adductors":0.4},
		"tendon_load":{"patellar_tendon":0.6,"achilles_tendon":0.5,"proximal_hamstring_tendon":0.4,"common_flexor_tendon":0.35,"rotator_cuff_tendons":0.3},
		"sources":["https://jssm.org/jssm-18-663.xml%3Eabst"], "evidence":"Hang power clean kinetics: joint moments at least as large as a countermovement jump at 30-70% 1RM; partial-squat receive. Weights are ordinal."
	},
	"olympic_pull":{
		"muscle_load":{"gluteus_maximus":1.0,"upper_trapezius":0.8,"hamstrings":0.75,"erector_spinae":0.75,"quadriceps":0.7,"forearm_flexors":0.55,"trunk_stabilizers":0.55,"gastrocnemius":0.4},
		"tendon_load":{"common_flexor_tendon":0.5,"proximal_hamstring_tendon":0.45,"patellar_tendon":0.45,"achilles_tendon":0.45},
		"sources":["https://jssm.org/jssm-18-663.xml%3Eabst"], "evidence":"Explosive triple extension without a receive. Weights are ordinal."
	},
	"muscle_snatch":{
		"muscle_load":{"upper_trapezius":0.8,"anterior_deltoid":0.8,"lateral_deltoid":0.7,"gluteus_maximus":0.6,"erector_spinae":0.6,"triceps_brachii":0.5,"hamstrings":0.5,"trunk_stabilizers":0.55},
		"tendon_load":{"rotator_cuff_tendons":0.65,"proximal_hamstring_tendon":0.3,"distal_triceps_tendon":0.35},
		"sources":[], "evidence":"Anatomical inference: snatch pull finished by pressing the bar overhead without re-bending the knees. Numerical weights are unvalidated."
	},
	"curl":{
		"muscle_load":{"biceps_brachii":1.0,"brachialis":0.85,"brachioradialis":0.65,"forearm_flexors":0.35},
		"tendon_load":{"distal_biceps_tendon":0.75,"biceps_long_head_tendon":0.5,"common_flexor_tendon":0.35},
		"sources":[], "evidence":"Anatomical inference. Numerical weights are unvalidated."
	},
	"reverse_curl":{
		"muscle_load":{"brachioradialis":1.0,"brachialis":0.9,"biceps_brachii":0.6,"forearm_flexors":0.3},
		"tendon_load":{"distal_biceps_tendon":0.5,"common_flexor_tendon":0.3},
		"sources":[], "evidence":"Anatomical inference: pronated grip reduces biceps leverage. Numerical weights are unvalidated."
	},
	"skull_crusher":{
		"muscle_load":{"triceps_brachii":1.0,"trunk_stabilizers":0.2},
		"tendon_load":{"distal_triceps_tendon":0.85,"rotator_cuff_tendons":0.2},
		"sources":[], "evidence":"Anatomical inference: isolated elbow extension with the shoulder flexed. Numerical weights are unvalidated."
	},
	"shrug":{
		"muscle_load":{"upper_trapezius":1.0,"forearm_flexors":0.7,"rhomboids":0.3,"trunk_stabilizers":0.3},
		"tendon_load":{"common_flexor_tendon":0.55},
		"sources":[], "evidence":"Anatomical inference: scapular elevation holding a barbell. Numerical weights are unvalidated."
	},
	"pullover":{
		"muscle_load":{"latissimus_dorsi":1.0,"pectoralis_major":0.8,"triceps_brachii":0.5,"serratus_anterior":0.5,"trunk_stabilizers":0.3},
		"tendon_load":{"rotator_cuff_tendons":0.5,"pectoralis_tendon":0.5,"distal_triceps_tendon":0.4},
		"sources":[], "evidence":"Anatomical inference: shoulder extension from overhead with the elbows nearly straight. Numerical weights are unvalidated."
	},
	"hip_thrust":{
		"muscle_load":{"gluteus_maximus":1.0,"hamstrings":0.5,"quadriceps":0.45,"adductors":0.45,"trunk_stabilizers":0.35,"erector_spinae":0.3},
		"tendon_load":{"gluteal_tendon":0.55,"proximal_hamstring_tendon":0.35,"patellar_tendon":0.25},
		"sources":["https://pubmed.ncbi.nlm.nih.gov/26214739/"],
		"evidence":"Hip thrust EMG: higher gluteus maximus activity than the back squat; similar glute growth in training studies. Weights are ordinal."
	},
	"calf_raise":{
		"muscle_load":{"gastrocnemius":1.0,"soleus":0.85},
		"tendon_load":{"achilles_tendon":0.85},
		"sources":["https://nata.kglmeridian.com/view/journals/attr/52/2/article-p89.xml"],
		"evidence":"Heel-raise modelling: Achilles load is lowest seated and highest single-leg. Weights are ordinal."
	},
	"rollout":{
		"muscle_load":{"rectus_abdominis":1.0,"trunk_stabilizers":0.7,"latissimus_dorsi":0.7,"obliques":0.6,"serratus_anterior":0.5,"hip_flexors":0.4,"triceps_brachii":0.3},
		"tendon_load":{"rotator_cuff_tendons":0.45},
		"sources":[], "evidence":"Anatomical inference: anti-extension with shoulder flexion as the bar rolls out. Numerical weights are unvalidated."
	},
	"landmine_rotation":{
		"muscle_load":{"obliques":1.0,"trunk_stabilizers":0.8,"rectus_abdominis":0.5,"anterior_deltoid":0.45,"gluteus_maximus":0.4},
		"tendon_load":{"rotator_cuff_tendons":0.35},
		"sources":[], "evidence":"Anatomical inference: trunk rotation against a lever. Numerical weights are unvalidated."
	},
	"landmine_press":{
		"muscle_load":{"anterior_deltoid":1.0,"triceps_brachii":0.8,"serratus_anterior":0.65,"pectoralis_major":0.6,"trunk_stabilizers":0.5},
		"tendon_load":{"rotator_cuff_tendons":0.55,"distal_triceps_tendon":0.55},
		"sources":[], "evidence":"Anatomical inference: angled press between bench and overhead pressing. Numerical weights are unvalidated."
	},
	"suitcase_hold":{
		"muscle_load":{"obliques":1.0,"trunk_stabilizers":0.9,"forearm_flexors":0.9,"upper_trapezius":0.6,"gluteus_medius":0.5,"erector_spinae":0.4},
		"tendon_load":{"common_flexor_tendon":0.7},
		"sources":[], "evidence":"Anatomical inference: one-sided load resisted by lateral trunk muscles. Numerical weights are unvalidated."
	}
}
# Barbell exercises count only the bar; a few move a meaningful part of the body too.
const BODYWEIGHT_FRACTION := {"rollout":0.5}


static func for_exercise(exercise: Dictionary) -> Dictionary:
	if str(exercise.get("discipline", "")) != "barbell": return {}
	var family := str(exercise.get("family", ""))
	var variation_key := "%s/%s" % [family, exercise.get("variation", "")]
	var key := str(VARIATION_PROFILE.get(variation_key, FAMILY_PROFILE.get(family, "")))
	if key.is_empty(): return {}
	var result: Dictionary = PROFILES[key].duplicate(true)
	result["profile_id"] = key
	result["bodyweight_fraction"] = float(BODYWEIGHT_FRACTION.get(key, 0.0))
	result["seconds_per_rep"] = 4.0
	result["limitations"] = "Grip, stance, depth, bar position and individual technique change demands; weights are planning estimates, not measured tissue strain."
	return RINGS.apply_adjustment(result, VARIATION_ADJUSTMENTS.get(variation_key, {}))
