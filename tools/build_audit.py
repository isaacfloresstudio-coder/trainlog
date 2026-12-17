"""Builds docs/audit/push_audit.html (the push/press audit sheet Isaac reviews row by row).

Data below is the DRAFT: rungs, prerequisites, rank sources, external load, tissue profile.
Every number has a grade: M = measured (study), Mo = model (tools/lever_model.py), I = inference,
S = sourced ranking (FIG CoP 2025-2028 / Overcoming Gravity 2nd ed. charts), - = nothing found.
Run: python tools/build_audit.py   (needs the exported matrix: tools/export_load_matrix.gd)
"""
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import lever_model as LM  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parent.parent
MATRIX = json.loads(pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / "docs/audit/load_matrix.json").read_text(encoding="utf-8"))
CAT = {e["name"]: e for e in MATRIX["exercises"]}

# model values (N m per kg, both shoulders) computed here, not typed in
PL = {k: LM.planche(p)[0] for k, p in {"tuck": ("tuck", 0), "adv": ("adv_tuck", 0), "half": ("half_lay", 0),
                                         "str": ("straddle", 45), "full": ("line", 0)}.items()}
CR = {a: LM.cross(a) for a in (45, 60, 75, 90)}
PU = {k: LM.plank(*v) for k, v in {"flat": (0.0,), "fe30": (0.0, 1.741, 0.3), "fe60": (0.0, 1.741, 0.6), "pp20": (0.2,)}.items()}


def mo(v):
    return "%.2f N·m/kg" % v


# Sources (short keys used in rows)
SRC = {
    "FIG": "FIG Men's Artistic Gymnastics Code of Points 2025-2028 (14 Apr 2025), rings pp. 63-76",
    "OG": "Low S. Overcoming Gravity, 2nd ed. - progression charts pp. 30-33 (print PDF) and the author's Google Sheet",
    "OGs": "Overcoming Gravity Google Sheet, extra columns 'not in the book'",
    "Ebben": "Ebben WP et al. 2011. Kinetic analysis of several variations of push-ups. J Strength Cond Res 25(10):2891-4 (ISBS 2010 full text)",
    "Suprak": "Suprak DN, Dawes J, Stephenson MD 2011. J Strength Cond Res 25(2):497-503 (values via secondary sources)",
    "Mier": "Mier C et al. 2014. Int J Exerc Sci 7(2):161-168",
    "Snarr": "Snarr RL, Esco MR 2013. Electromyographic comparison of traditional and suspension push-ups. J Hum Kinet 39:75-83",
    "Calatayud": "Calatayud J, Borreani S et al. 2014-2015 (suspended vs floor push-up EMG; TRX)",
    "McKenzie": "McKenzie A et al. 2022. Bench, bar and ring dips: EMG and kinematics (raw mV)",
    "Bernasconi": "Bernasconi SM et al. (iron cross EMG/force, abstracts)",
    "Scharer": "Schärer C et al. (ring strength elements: required device force, regression model)",
    "deLeva": "de Leva P 1996. J Biomech 29(9):1223-1230 (segment parameters used by the lever model)",
    "blogs": "Coaching blogs/vendors only (Berg Movement, calisthenics.com, Coach Bachmann) - disagree",
    "Melrose": "Melrose D, Dawes J 2015. Resistance characteristics of the TRX Suspension Training System at different angles. J Athl Enhancement 4(1) (kg tables read from secondary text)",
    "Vural": "Vural F et al. 2023. Can different variations of suspension exercises provide adequate loads...? PLoS One 18(9):e0291608",
    "Emerson": "Emerson T et al. 2014. Peak force during assisted and unassisted pull-ups. ISBS Proceedings 32:633-636",
    "Snarr17": "Snarr RL et al. 2017. EMG of traditional, suspension device and towel pull-ups. J Hum Kinet 58:5-13",
    "Urbanczyk": "Urbanczyk CA et al. 2020. Rotator cuff loading in three pull-up techniques (musculoskeletal model). Scand J Med Sci Sports 30(11):2205-14",
    "Walker": "Walker CW et al. 2023. Muscle activity in ring vs bar muscle-ups. Int J Exerc Sci 16(1):1451-60 (n=10, kipped)",
    "Jukes": "Jukes C et al. 2022. Mechanism of distal biceps tendon rupture: video analysis of 57 ruptures. Bone Jt Open 3(10):826-31",
    "Takeuchi": "Takeuchi/Gendre case series: rings were the onset for 10 of 27 SLAP lesions; 12 of 30 operated shoulders",
    "MunozLopez": "Munoz-Lopez M et al. 2017. Load-, force-, and power-velocity relationships in the prone pull-up. Int J Sports Physiol Perform 12(9):1249-55 (abstract only)",
    "NAIGC": "NAIGC Introduction to Men's Artistic Gymnastics: Foundations, Skill Progressions, and Basic Routines",
    "FIGage": "FIG MAG Age Group Development and Competition Program, ed. 1 (2021)",
    "USAG": "USA Gymnastics Men's Development Program, Junior Competition Manual 2025-2028 (Aug 2026)",
    "GymCan": "Gymnastics Canada, Provincial 1-2 MAG Coaches and Judges Manual (Oct 2024)",
}

# family, rows: (name, catalog name or None, prereqs, OG level, FIG, load text, load grade, load src, tissue note, proposal)
FAM = []    # push / press (approved Dec 17)
PULL = []   # pull (draft)


def fam(key, title, why, rows, into=None):
    (FAM if into is None else into).append({"key": key, "title": title, "why": why, "rows": rows})


fam("pushup", "Ring push-ups", "Harder by: less stable support (rings), rings turned out (more biceps/elbow flexor work, inference), feet raised (more weight on the hands), hands further back (longer lever at the shoulder).", [
    ("Push-up (floor)", "Push-up", [], "OG L1", "", "67-69% BW static top; 64% peak (Ebben)", "M", "Suprak, Mier, Ebben", "", ""),
    ("Ring push-up", "Ring Push-up", ["Push-up (floor)"], "OG L4 (wide L3)", "", "≈ floor push-up hand load (statics); EMG: triceps/serratus/core up on straps", "M", "Snarr, Calatayud", "", "TRX studies, not rings: grade as M (straps)"),
    ("RTO ring push-up", None, ["Ring push-up"], "OG L5", "", "hand load as ring push-up", "I", "", "variation 'Ring Push-up/RTO' adds biceps 0.40, distal biceps tendon 0.45 - no study varies hand rotation", "add as its own exercise (today only a variation key)"),
    ("Feet-elevated ring push-up (30 cm)", None, ["Ring push-up"], "-", "", "70%% BW peak (Ebben, floor); model %d%% static" % round(PU["fe30"][0] * 100), "M", "Ebben", "variation sets bodyweight 0.75 for any height", "make height a modifier: 30 cm 0.70, 60 cm 0.74 (measured), not one 0.75"),
    ("Feet-elevated ring push-up (60 cm)", None, ["Feet-elevated ring push-up (30 cm)"], "-", "", "74%% BW peak (Ebben); model %d%% static" % round(PU["fe60"][0] * 100), "M", "Ebben", "", ""),
    ("RTO archer push-up", None, ["RTO ring push-up"], "OG L6", "", "-", "-", "", "", "add"),
    ("RTO pseudo-planche push-up (40°)", None, ["RTO ring push-up"], "OG L7", "", "model %s at the top with hands 0.2 m back (%d%% BW on hands)" % (mo(PU["pp20"][1]), round(PU["pp20"][0] * 100)), "Mo", "deLeva", "variation 'Pseudo-Planche' raises anterior deltoid 0.95, serratus 0.70", "add 40° and 60° lean as a modifier"),
    ("RTO pseudo-planche push-up (60°)", None, ["RTO pseudo-planche push-up (40°)"], "OG L8", "", "longer lever than 40° (model needs the lean as input)", "Mo", "deLeva", "", ""),
    ("RTO Maltese push-up", None, ["RTO pseudo-planche push-up (60°)"], "OG L9", "", "-", "-", "", "", "add"),
    ("Bulgarian ring push-up", None, ["Ring push-up"], "-", "", "-", "-", "", "", "add, unranked (no source)"),
    ("Tuck planche push-up (rings)", None, ["Planche (Tuck)", "RTO pseudo-planche push-up (40°)"], "OG L8", "", "top = tuck planche: model " + mo(PL["tuck"]), "Mo", "deLeva", "uses profile planche_push_up (one set for every lever)", "split by lever"),
    ("Advanced tuck planche push-up (rings)", None, ["Tuck planche push-up (rings)", "Planche (Advanced Tuck)"], "OG L10", "", "model " + mo(PL["adv"]), "Mo", "deLeva", "", ""),
    ("Straddle planche push-up (rings)", None, ["Advanced tuck planche push-up (rings)", "Planche (Straddle)"], "OG L12", "", "model " + mo(PL["str"]), "Mo", "deLeva", "", ""),
    ("Full planche push-up (rings)", None, ["Straddle planche push-up (rings)", "Planche (Full)"], "OG L16", "", "model " + mo(PL["full"]), "Mo", "deLeva", "", ""),
])
fam("dip", "Dips", "Harder by: rings (instability), rings turned out at the top (OG: RTO 45° → 90°, then the forearm angle at the bottom, '90+30' → '90+88'), depth (Bulgarian), weight, and finally the impossible dip (shoulders travel behind the elbows).", [
    ("Ring support", "Basic Ring Support", [], "OG L1", "", "100% BW (only contact)", "Mo", "", "profile support", ""),
    ("RTO support", "RTO Support", ["Ring support"], "OG L2", "", "100% BW", "Mo", "", "variation adds biceps 0.65, distal biceps tendon 0.70", ""),
    ("Bar dip", "Bar Dip", ["Ring support"], "OG L3 (PB dips)", "", "EMG vs bench/ring dips (raw mV)", "M", "McKenzie", "shares profile ring_dip", "own profile (no instability)"),
    ("Ring dip", "Ring Dip", ["Ring support", "Bar dip"], "OG L4", "", "ring vs bar: more pec, lats, biceps; less shoulder extension (61.7°)", "M", "McKenzie", "", ""),
    ("L-sit ring dip", None, ["Ring dip"], "OG L5", "", "-", "-", "", "", "add"),
    ("Wide ring dip", None, ["Ring dip"], "OG L6", "", "-", "-", "", "", "add"),
    ("Turned-out ring dip (RTO 45° → 90°)", "Turned-Out Ring Dip", ["Ring dip", "RTO support"], "OG L7-L9", "", "-", "-", "", "same weights as Ring Dip (no variation key)", "add 'Ring Dip/RTO' adjustment; OG angle as a modifier"),
    ("RTO dip, forearm angle at the bottom (90+30 → 90+88)", None, ["Turned-out ring dip (RTO 45° → 90°)"], "OG L10-L16", "", "-", "-", "", "", "add, angle as a modifier"),
    ("Bulgarian ring dip", "Bulgarian Ring Dip", ["Ring dip"], "-", "", "-", "-", "", "variation raises pec 1.0, long-head biceps tendon 0.65", "unranked: no source"),
    ("Weighted dip (1.2 → 2.25× BW)", None, ["Bar dip"], "OG L4-L11", "", "added load is the number written", "M", "", "", "rank by the ratio written"),
    ("Korean dip", None, ["Bar dip"], "-", "", "-", "-", "", "", "add, unranked"),
    ("Impossible dip", None, ["RTO dip, forearm angle at the bottom (90+30 → 90+88)", "Planche Lean"], "OG sheet L4-L15 (by shoulder position)", "", "-", "-", "OGs", "", "add with OG's 4 stages: shoulder in front of wrist L4, behind wrist L7, above elbow L8, behind elbow L10"),
])
fam("vertical", "Handstand push-ups and presses", "Harder by: more of the body over the hands (pike → wall → free), rings (instability), range (deficit), and the 90° push-up (body horizontal at the bottom).", [
    ("Pike push-up (head)", "Pike Push-up", ["Push-up (floor)"], "OG L1", "", "no force study", "-", "", "", ""),
    ("Wall headstand push-up", None, ["Pike push-up (head)"], "OG L4", "", "≈100% BW on hands at the top", "Mo", "", "", "add"),
    ("Wall handstand push-up", "Handstand Push-up", ["Wall headstand push-up"], "OG L5", "", "≈100% BW", "Mo", "", "", ""),
    ("Freestanding handstand push-up", None, ["Wall handstand push-up"], "OG L7", "", "≈100% BW", "Mo", "", "", "add"),
    ("Deficit handstand push-up", None, ["Wall handstand push-up"], "-", "", "-", "-", "", "", "add, unranked"),
    ("Ring strap handstand push-up", "Strap-Assisted Handstand Push-Up", ["Wall handstand push-up", "Feet-in-Straps Handstand"], "OG L8 (wide L7)", "", "≈100% BW", "Mo", "", "", ""),
    ("Freestanding ring handstand push-up", None, ["Ring strap handstand push-up", "Independent Ring Handstand"], "OG L9", "", "≈100% BW", "Mo", "", "", "add"),
    ("Bent-arm bent-body press (rings)", "Bent-Arm Bent-Body Press", ["Ring dip", "Shoulder Stand"], "OG L8", "FIG II.25 A", "-", "S", "FIG", "", ""),
    ("Bent-arm straight-body press (rings)", None, ["Bent-arm bent-body press (rings)"], "OG L10", "FIG II.26 B", "-", "S", "FIG", "", "add"),
    ("90° push-up", None, ["Freestanding handstand push-up", "Straddle planche push-up (rings)"], "-", "", "-", "-", "blogs", "", "add; prerequisites disputed (blogs: none → straddle planche) - your call"),
])
fam("planche", "Planche (rings)", "Harder by lever: the shoulders must carry the body's weight at a longer horizontal distance. Model shoulder moment rises tuck %.2f → adv. tuck %.2f → straddle %.2f → half-lay %.2f → full %.2f N·m/kg." % (PL["tuck"], PL["adv"], PL["str"], PL["half"], PL["full"]), [
    ("Planche Lean", "Planche Lean", ["RTO support", "Ring push-up"], "- (OG: frog stand L4)", "", "depends on lean; feet carry the rest", "Mo", "", "same weights as Full Planche", "scale by a lean-dependent load factor"),
    ("Planche (Tuck)", "Planche (Tuck)", ["Planche Lean", "Ring L-Sit"], "OG L6", "", "model " + mo(PL["tuck"]), "Mo", "deLeva", "same weights as Full Planche", "load factor %.2f of full" % (PL["tuck"] / PL["full"])),
    ("Planche (Advanced Tuck)", "Planche (Advanced Tuck)", ["Planche (Tuck)"], "OG L8", "", "model " + mo(PL["adv"]), "Mo", "deLeva", "same weights as Full Planche", "load factor %.2f" % (PL["adv"] / PL["full"])),
    ("Planche (Straddle)", "Planche (Straddle)", ["Planche (Advanced Tuck)"], "OG L10", "FIG II.19 A", "model " + mo(PL["str"]) + " (legs 45° each)", "Mo", "deLeva", "same weights as Full Planche", "load factor %.2f" % (PL["str"] / PL["full"])),
    ("Planche (Half-Lay)", None, ["Planche (Straddle)"], "OG L12", "", "model " + mo(PL["half"]), "Mo", "deLeva", "", "add"),
    ("Planche (Full)", "Planche (Full)", ["Planche (Half-Lay)"], "OG L14", "FIG II.9 C", "model " + mo(PL["full"]), "Mo", "deLeva", "", "reference rung (factor 1.00)"),
    ("Planche press to handstand", None, ["Planche (Full)", "Independent Ring Handstand"], "OG L14-L16", "FIG II.27 C", "-", "S", "FIG", "", "add"),
])
fam("straight", "Cross, Maltese, Victorian", "Harder by arm angle (cross: model moment ∝ sin of the arm angle) and by which muscles must make the moment: in this model Maltese and Victorian need the same net shoulder moment as a full cross (%.2f N·m/kg); FIG still values them higher (D, E) because of the direction of that moment. Maltese ≈ FIG 'swallow'; Victorian ≈ 'inverted swallow' (mapping is an inference)." % CR[90], [
    ("Wide RTO support", "Wide RTO Support", ["RTO support"], "OG L2 (RTO support)", "", "100% BW", "Mo", "", "", ""),
    ("Iron Cross (arms 45°)", "Iron Cross (Arms 45°)", ["Wide RTO support", "Ring dip"], "OG L9 (cross progressions)", "", "model " + mo(CR[45]), "Mo", "deLeva", "same weights as full cross", "load factor %.2f" % (CR[45] / CR[90])),
    ("Iron Cross (arms 60°)", "Iron Cross (Arms 60°)", ["Iron Cross (arms 45°)"], "OG L9", "", "model " + mo(CR[60]), "Mo", "deLeva", "same weights as full cross", "load factor %.2f" % (CR[60] / CR[90])),
    ("Iron Cross (arms 75°)", "Iron Cross (Arms 75°)", ["Iron Cross (arms 60°)"], "OG L9", "", "model " + mo(CR[75]), "Mo", "deLeva", "same weights as full cross", "load factor %.2f" % (CR[75] / CR[90])),
    ("Iron Cross (full)", "Iron Cross (Full / 90°)", ["Iron Cross (arms 75°)", "Back Lever (Full)", "Front Lever (Half-Lay)", "Planche (Advanced Tuck)"], "OG L10", "FIG II.15 C", "model " + mo(CR[90]) + "; measured max cross force 67.9 ± 14.2% BW on a device (52 gymnasts)", "M", "Bernasconi, deLeva", "", ""),
    ("Inverted cross", None, ["Iron Cross (full)", "Independent Ring Handstand"], "OG L16", "FIG II.4 D", "model as cross (arms horizontal, body inverted)", "Mo", "FIG", "", "add"),
    ("Maltese (feet / band assisted)", "Maltese (Band-Assisted)", ["Planche (Full)", "Iron Cross (full)"], "-", "", "assistance removes an unknown share", "I", "", "same weights as full Maltese", "PocketLog's two trees disagree on the prerequisite (cross vs full planche): your call"),
    ("Maltese (straddle)", "Maltese (Straddle)", ["Maltese (feet / band assisted)"], "-", "", "shorter lever than full (model needs a straddle Maltese pose)", "Mo", "", "same weights as full Maltese", ""),
    ("Maltese (full)", "Maltese (Full)", ["Maltese (straddle)"], "OG L17 (weighted-dips chart)", "FIG II.10 D", "model " + mo(CR[90]) + " net shoulder moment; Schärer: device force 63% / 94% BW (concentric / eccentric)", "Mo", "Scharer, deLeva", "", ""),
    ("Cross to Maltese", None, ["Maltese (full)", "Iron Cross (full)"], "-", "FIG II.89 E", "-", "S", "FIG", "", "add"),
    ("Maltese press to handstand", None, ["Maltese (full)", "Planche press to handstand"], "-", "FIG II.28 D", "-", "S", "FIG", "", "add"),
    ("Victorian (assisted / straddle)", "Victorian (Straddle)", ["Back Lever (Full)", "Maltese (straddle)"], "OG sheet L9-L13 (bars)", "", "-", "I", "OGs", "same weights as full Victorian", "PocketLog: prerequisite Maltese only; vendor blog: front lever + straddle planche. Add the back lever?"),
    ("Victorian (full, rings)", "Victorian (Full)", ["Victorian (assisted / straddle)"], "OG sheet L15", "FIG II.11 E", "model " + mo(CR[90]) + " (as Maltese, moment in extension)", "Mo", "FIG, deLeva", "", "FIG E vs calisthenics sources rating Maltese harder: your call on order"),
    ("Maltese to inverted cross", None, ["Maltese (full)", "Inverted cross"], "-", "FIG II.84 F", "-", "S", "FIG", "", "add"),
])


# ------------------------------------------------------------------ PULL (draft for Isaac's review)
LV = {k: LM.lever(p)[0] for k, p in {"tuck": ("tuck", 0), "adv": ("adv_tuck", 0), "open": ("open_tuck", 0), "one": ("one_leg", 0),
                                     "str": ("straddle", 45), "half": ("half_lay", 0), "full": ("line", 0)}.items()}


def lv(k):
    return "model %s (%.2f of full)" % (mo(LV[k]), LV[k] / LV["full"])


fam("rows", "Rows", "Harder by: a lower body angle (more of you on the hands: measured 37% of body mass at 30° from vertical up to 79% at 75°), then a wider grip, then one arm.", [
    ("Ring Row", "Ring Row", [], "OG L2", "", "37 / 53 / 68 / 79% body mass at 30 / 45 / 60 / 75° from vertical (straight arms, TRX)", "M", "Melrose", "", "write the body angle as a modifier"),
    ("Ring Row (Feet Elevated)", "Ring Row (Feet Elevated)", ["Ring Row"], "-", "", "69-76% BW with the body horizontal, feet on the floor or in straps", "M", "Vural", "load 0.75 BW (inside the measured range)", "keep 0.75"),
    ("Wide Ring Row", None, ["Ring Row (Feet Elevated)"], "OG L3", "", "-", "-", "", "variation 'Ring Row/Wide' raises rear delt, rhomboids 0.85", "add"),
    ("Archer Ring Row", None, ["Wide Ring Row"], "OG L4", "", "-", "-", "", "", "add"),
    ("One-Arm Ring Row", None, ["Archer Ring Row"], "OG L7 (straddle one-arm L6)", "", "the whole row load on one arm (statics)", "Mo", "", "", "add"),
], PULL)
fam("pullups", "Pull-ups and the one-arm chin-up", "Harder by: grip (chin-up → pull-up), rings, an L-sit, a wide grip, one arm doing most of the work (archer), added weight, then one arm.", [
    ("Chin-up", "Chin-up", [], "-", "", "100% BW at rest; peak 154% BW with acceleration (supinated)", "M", "Emerson", "", ""),
    ("Pull-up", "Pull-up", ["Chin-up", "Ring Row"], "OG L3", "", "peak 148% BW (pronated)", "M", "Emerson", "", ""),
    ("Ring Pull-up", "Ring Pull-up", ["Pull-up"], "-", "", "EMG: bar vs strap handles vs towel (straps, not rings)", "M", "Snarr17", "", ""),
    ("L-Sit Ring Pull-up", None, ["Ring Pull-up", "Ring L-Sit"], "OG L4", "", "-", "-", "", "variation 'Ring Pull-up/L-Sit' adds hip flexors 0.60, abs 0.55", "add"),
    ("Wide Ring Pull-up", None, ["L-Sit Ring Pull-up"], "OG L5", "", "model: rotator cuff share of muscle stress 20% (wide) vs 25% (pronated) vs 30% (supinated)", "Mo", "Urbanczyk", "", "add"),
    ("Archer Ring Pull-up", None, ["Wide Ring Pull-up"], "OG L7", "", "-", "-", "", "", "add"),
    ("Weighted Pull-up", None, ["Pull-up"], "OG L3-L11 (1x → 2.1x BW)", "", "1RM 1.5x body mass in 82 trained men; rank by (BW + added) / BW", "M", "MunozLopez", "", "add"),
    ("One-Arm Chin-up (Eccentric)", None, ["Archer Ring Pull-up", "Weighted Pull-up"], "OG L8", "", "-", "-", "", "", "add"),
    ("One-Arm Chin-up", None, ["One-Arm Chin-up (Eccentric)"], "OG L9 (+15 lb L10, +25 lb L11)", "", "100% BW on one arm (statics); no study", "Mo", "", "", "add"),
], PULL)
fam("muscleup", "False grip and muscle-ups", "Harder by: the false grip, pulling higher, the transition, then strict, a bar (no false-grip help), and an L-sit. FIG has no muscle-up element; its nearest is II.57 'vertical pull up to L-sit' (C).", [
    ("Ring False-Grip Hold", "Ring False-Grip Hold", ["Active Ring Hang"], "NAIGC foundation", "", "-", "-", "NAIGC", "", ""),
    ("False Grip Pull-up", "False Grip Pull-up", ["Ring False-Grip Hold", "Ring Pull-up"], "NAIGC foundation", "", "-", "-", "NAIGC", "variation adds forearm flexors 0.75, common flexor tendon 0.70", ""),
    ("Chest-High False-Grip Pull", "Chest-High False-Grip Pull", ["False Grip Pull-up"], "-", "", "-", "-", "", "", ""),
    ("Muscle-Up Transition Drill", "Muscle-Up Transition Drill", ["Chest-High False-Grip Pull", "Ring Dip"], "-", "", "-", "-", "", "", ""),
    ("Assisted Muscle-Up Transition", "Assisted Muscle-Up Transition", ["Muscle-Up Transition Drill"], "OG L3 (negatives)", "", "-", "-", "GymCan", "Gymnastics Canada: assisted 0.5 → muscle-up 1.0", ""),
    ("Strict Ring Muscle-Up", "Strict Ring Muscle-Up", ["Assisted Muscle-Up Transition"], "OG L5", "", "EMG ring vs bar (n=10, kipped; ratios to a manual test, not %MVIC)", "M", "Walker", "", ""),
    ("Bar Muscle-up", None, ["Strict Ring Muscle-Up", "Pull-up"], "OG L7 (strict)", "", "EMG ring vs bar", "M", "Walker", "", "add; OG puts the strict bar muscle-up 2 levels above the ring one - your call"),
    ("L-Sit Ring Muscle-up", None, ["Strict Ring Muscle-Up", "Ring L-Sit"], "OG L8", "FIG II.57 C (interp.)", "-", "S", "FIG", "variation 'Ring Muscle-up/L-Sit' adds hip flexors 0.55, abs 0.50", "add"),
], PULL)
fam("backlever", "Back lever", "Harder by lever (shoulder flexion moment with the arms behind the trunk): tuck %.2f → advanced tuck %.2f → straddle %.2f → half-lay %.2f → full %.2f N·m/kg (lever model, same statics as the planche). FIG recognises only the full back lever (II.7, A); straddled levers are not senior elements. Distal biceps: 98%% of 57 filmed ruptures happened with the forearm supinated near full elbow extension (Jukes 2022) - the position of every straight-arm ring hold." % (LV["tuck"], LV["adv"], LV["str"], LV["half"], LV["full"]), [
    ("German Hang", "German Hang", ["Inverted Hang"], "OG L1", "", "-", "-", "", "", ""),
    ("Skin the Cat", "Skin the Cat", ["German Hang"], "OG L2", "", "-", "-", "", "", ""),
    ("Back Lever (Tuck)", "Back Lever (Tuck)", ["Skin the Cat"], "OG L3", "", lv("tuck"), "Mo", "deLeva", "same weights as the full back lever", "load factor %.2f" % (LV["tuck"] / LV["full"])),
    ("Back Lever (Advanced Tuck)", "Back Lever (Advanced Tuck)", ["Back Lever (Tuck)"], "OG L4", "", lv("adv"), "Mo", "deLeva", "same weights as the full back lever", "load factor %.2f" % (LV["adv"] / LV["full"])),
    ("Back Lever (Straddle)", "Back Lever (Straddle)", ["Back Lever (Advanced Tuck)"], "OG L5", "FIG age group: A part", lv("str"), "Mo", "deLeva, FIGage", "same weights as the full back lever", "load factor %.2f" % (LV["str"] / LV["full"])),
    ("Back Lever (Half-Lay)", None, ["Back Lever (Straddle)"], "OG L6", "", lv("half"), "Mo", "deLeva", "", "add"),
    ("Back Lever (Full)", "Back Lever (Full)", ["Back Lever (Half-Lay)"], "OG L7 (cross prerequisite)", "FIG II.7 A", lv("full"), "Mo", "deLeva, FIG", "", "reference rung"),
    ("Back Lever Pull-out", None, ["Back Lever (Full)"], "OG L8", "", "-", "-", "", "", "add"),
    ("German Hang Pull-out", None, ["Back Lever Pull-out"], "OG L9", "", "-", "-", "", "", "add"),
    ("Bent-Arm Pull to Back Lever", None, ["Back Lever (Full)", "Ring Pull-up"], "OG L10", "FIG II.50 B", "-", "S", "FIG", "", "add"),
    ("Handstand Lower to Back Lever", None, ["Back Lever (Full)", "Independent Ring Handstand"], "OG L11", "FIG II.62 B", "-", "S", "FIG", "", "add"),
], PULL)
fam("frontlever", "Front lever", "Harder by lever (shoulder extension moment): tuck %.2f → adv. tuck %.2f → one leg %.2f → open tuck %.2f → straddle %.2f → half-lay %.2f → full %.2f N·m/kg. Cross-check: the researcher's own statics give 0.42 m × BW for the full lever (4.1 N·m/kg), within 2%% of this model. FIG recognises only the full front lever (II.13, A). Overcoming Gravity puts straddle (L6) before one-leg / half-lay (L7); the model puts one-leg and open tuck before straddle (straddle at 45° per leg) - your call." % (LV["tuck"], LV["adv"], LV["one"], LV["open"], LV["str"], LV["half"], LV["full"]), [
    ("Front Lever (Tuck)", "Front Lever (Tuck)", ["Inverted Hang", "Ring Row"], "OG L4", "", lv("tuck"), "Mo", "deLeva", "same weights as the full front lever", "load factor %.2f" % (LV["tuck"] / LV["full"])),
    ("Front Lever (Advanced Tuck)", "Front Lever (Advanced Tuck)", ["Front Lever (Tuck)"], "OG L5", "", lv("adv"), "Mo", "deLeva", "same weights as the full front lever", "load factor %.2f" % (LV["adv"] / LV["full"])),
    ("Front Lever (One Leg)", None, ["Front Lever (Advanced Tuck)"], "OG L7 ('Half lay / 1 Leg')", "", lv("one"), "Mo", "deLeva", "", "add; FIG doesn't recognise split-leg levers"),
    ("Front Lever (Open Tuck)", "Front Lever (Open Tuck)", ["Front Lever (One Leg)"], "-", "", lv("open"), "Mo", "deLeva", "same weights as the full front lever", "load factor %.2f" % (LV["open"] / LV["full"])),
    ("Front Lever (Straddle)", "Front Lever (Straddle)", ["Front Lever (Open Tuck)"], "OG L6", "FIG age group: A part", lv("str"), "Mo", "deLeva, FIGage", "same weights as the full front lever", "load factor %.2f" % (LV["str"] / LV["full"])),
    ("Front Lever (Half-Lay)", None, ["Front Lever (Straddle)"], "OG L7 (cross prerequisite)", "", lv("half"), "Mo", "deLeva", "", "add"),
    ("Front Lever (Full)", "Front Lever (Full)", ["Front Lever (Half-Lay)"], "OG L8", "FIG II.13 A", lv("full"), "Mo", "deLeva, FIG", "", "reference rung"),
    ("Front Lever to Inverted Hang", None, ["Front Lever (Full)"], "OG L9", "", "-", "-", "", "", "add"),
], PULL)
fam("flraise", "Front lever raises", "Each raise needs its hold first; load as the hold at the top.", [
    ("Front Lever Raise (Tuck)", "Front Lever Raise (Tuck)", ["Front Lever (Tuck)"], "-", "", lv("tuck"), "Mo", "deLeva", "", "load factor %.2f" % (LV["tuck"] / LV["full"])),
    ("Front Lever Raise (Advanced Tuck)", "Front Lever Raise (Advanced Tuck)", ["Front Lever (Advanced Tuck)", "Front Lever Raise (Tuck)"], "-", "", lv("adv"), "Mo", "deLeva", "", "load factor %.2f" % (LV["adv"] / LV["full"])),
    ("Front Lever Raise (Straddle)", "Front Lever Raise (Straddle)", ["Front Lever (Straddle)", "Front Lever Raise (Advanced Tuck)"], "-", "", lv("str"), "Mo", "deLeva", "", "load factor %.2f" % (LV["str"] / LV["full"])),
    ("Front Lever Raise (Full)", "Front Lever Raise (Full)", ["Front Lever (Full)", "Front Lever Raise (Straddle)"], "-", "", lv("full"), "Mo", "deLeva", "", "reference rung"),
], PULL)
fam("flrow", "Front lever rows", "A row from the lever position: needs the hold at that lever first.", [
    ("Front Lever Row (Tuck)", "Front Lever Row (Tuck)", ["Front Lever (Tuck)"], "OG L5", "", lv("tuck"), "Mo", "deLeva", "", "load factor %.2f" % (LV["tuck"] / LV["full"])),
    ("Front Lever Row (L-Sit)", "Front Lever Row (L-Sit)", ["Front Lever Row (Tuck)"], "-", "", "-", "-", "", "", "keep (TrainLog's own rung)"),
    ("Front Lever Row (Advanced Tuck)", "Front Lever Row (Advanced Tuck)", ["Front Lever (Advanced Tuck)", "Front Lever Row (L-Sit)"], "OG L6", "", lv("adv"), "Mo", "deLeva", "", "load factor %.2f" % (LV["adv"] / LV["full"])),
    ("Front Lever Row (Straddle)", None, ["Front Lever (Straddle)", "Front Lever Row (Advanced Tuck)"], "OG L8", "", lv("str"), "Mo", "deLeva", "", "add"),
    ("Front Lever Row (Full)", "Front Lever Row (Full)", ["Front Lever (Full)", "Front Lever Row (Straddle)"], "OG L10", "", lv("full"), "Mo", "deLeva", "", "reference rung"),
], PULL)
fam("crosspull", "Pulls into the cross and back lever", "Strength pulls between hang, back lever and cross (all FIG Element Group II). Overcoming Gravity shades the full back lever and the half-lay / one-leg front lever as recommended before cross work; the approved push ladder already needs the back lever for the full cross - proposal: add Front Lever (Half-Lay) too. No kinetics exist for a strength pull into the cross (only swings: Honma peaks at 120% BW on the cables).", [
    ("Cross to Back Lever", None, ["Iron Cross (Full / 90°)", "Back Lever (Full)"], "OG L11", "FIG II.56 B", "-", "S", "FIG", "", "add; above the full cross (Isaac: each position held 2 s, so harder than the cross alone)"),
    ("Straight-Arm Pull to Back Lever", None, ["Back Lever (Full)", "German Hang Pull-out"], "OG L14 ('Hang Pull to Back Lever')", "FIG II.51 C", "-", "S", "FIG", "", "add"),
    ("Hang Pull to Cross", None, ["Iron Cross (Full / 90°)", "Straight-Arm Pull to Back Lever"], "OG L13 ('Iron Cross Pullouts', interp.)", "FIG II.64 D", "-", "S", "FIG", "", "add"),
    ("Azarian", None, ["Iron Cross (Full / 90°)", "Back Lever (Full)"], "-", "FIG II.52 D", "slow roll backward from support to cross", "S", "FIG", "", "add"),
    ("Nakayama", None, ["Hang Pull to Cross", "Back Lever (Full)"], "-", "FIG II.58 D", "from back lever, pull to cross", "S", "FIG", "", "add"),
    ("Butterfly Mount", None, ["Hang Pull to Cross"], "OG L15", "", "not a FIG element", "S", "", "", "add"),
], PULL)


def tissue(cat_name):
    e = CAT.get(cat_name or "")
    if not e:
        return "", "not in TrainLog"
    top = sorted(e["muscle"].items(), key=lambda kv: -kv[1])[:4]
    tt = sorted(e["tendon"].items(), key=lambda kv: -kv[1])[:3]
    same = [n for n, x in CAT.items() if n != e["name"] and x["profile"] == e["profile"] and x["muscle"] == e["muscle"] and x["tendon"] == e["tendon"]]
    txt = ", ".join("%s %.2f" % (k.replace("_", " "), v) for k, v in top) + " | " + ", ".join("%s %.2f" % (k.replace("_", " ").replace(" tendons", "").replace(" tendon", ""), v) for k, v in tt)
    return txt, ("identical to: " + ", ".join(same[:4]) + (" +%d" % (len(same) - 4) if len(same) > 4 else "")) if same else ""


APPROVED = "2026-12-17: Isaac approved every row and proposal as drafted (\"aligned with all\")"

GRADE = {"M": ("MEASURED", "#5f7a3a"), "Mo": ("MODEL", "#3f6a8a"), "I": ("INFERENCE", "#c0853e"), "S": ("SOURCED RANK", "#68452f"), "-": ("NOTHING", "#a89878")}

out = []
for f in FAM:
    rows = []
    for (name, cat, pre, og, fig, load, gr, src, note, prop) in f["rows"]:
        t, same = tissue(cat)
        rows.append({"id": f["key"] + ":" + name, "name": name, "catalog": cat or "", "pre": pre, "og": og, "fig": fig,
                     "load": load, "grade": gr, "src": src, "tissue": t, "same": same, "note": note, "proposal": prop})
    out.append({**f, "rows": rows})

def write_sheet(fams=None, out_name="push_audit.html", title="PUSH / PRESS", key="trainlog-push-audit", check=None, approved=None):
    fams = FAM if fams is None else fams
    out = []
    for f in fams:
        rows = []
        for (name, cat, pre, og, fig, load, gr, src, note, prop) in f["rows"]:
            t, same = tissue(cat)
            rows.append({"id": f["key"] + ":" + name, "name": name, "catalog": cat or "", "pre": pre, "og": og, "fig": fig,
                         "load": load, "grade": gr, "src": src, "tissue": t, "same": same, "note": note, "proposal": prop})
        out.append({**f, "rows": rows})
    if check is None:
        check = "for a standard push-up top the lever model gives %d%% of body weight on the hands; studies measured 65-69%% in a static hold (Suprak 2011, Mier 2014). The model runs about 4-6 points high there." % round(PU["flat"][0] * 100)
    data = json.dumps({"approved": approved if approved is not None else APPROVED, "fam": out, "grade": GRADE, "src": SRC, "check": check}, ensure_ascii=False)
    html = (ROOT / "tools/audit_template.html").read_text(encoding="utf-8").replace("__DATA__", data).replace("__TITLE__", title).replace("__KEY__", key)
    (ROOT / "docs/audit").mkdir(parents=True, exist_ok=True)
    (ROOT / "docs/audit" / out_name).write_text(html, encoding="utf-8")
    print("wrote docs/audit/%s: %d rows in %d families" % (out_name, sum(len(f["rows"]) for f in out), len(out)))


APPROVED_PULL = "2026-12-17: Isaac approved the pull sheet: front lever order as drafted (model), bar muscle-up after ring, cross to back lever above the full cross, and a half-lay front lever before the full cross"


if __name__ == "__main__":
    write_sheet()
    write_sheet(PULL, "pull_audit.html", "PULL", "trainlog-pull-audit",
                "for the full front lever the lever model gives %.2f N·m/kg; the researcher's independent statics give 0.42 m x BW (4.1 N·m/kg). No measured front-lever torque exists." % LV["full"],
                APPROVED_PULL or "draft - not approved yet")
