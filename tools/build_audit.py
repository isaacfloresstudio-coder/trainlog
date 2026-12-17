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
}

# family, rows: (name, catalog name or None, prereqs, OG level, FIG, load text, load grade, load src, tissue note, proposal)
FAM = []


def fam(key, title, why, rows):
    FAM.append({"key": key, "title": title, "why": why, "rows": rows})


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
    ("Iron Cross (full)", "Iron Cross (Full / 90°)", ["Iron Cross (arms 75°)", "Back Lever (Full)", "Planche (Advanced Tuck)"], "OG L10", "FIG II.15 C", "model " + mo(CR[90]) + "; measured max cross force 67.9 ± 14.2% BW on a device (52 gymnasts)", "M", "Bernasconi, deLeva", "", ""),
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

def write_sheet():
    data = json.dumps({"approved": APPROVED, "fam": out, "grade": GRADE, "src": SRC, "pu_check": {"model_flat": round(PU["flat"][0], 3), "measured_static_up": "0.65-0.69"}}, ensure_ascii=False)
    html = (ROOT / "tools/audit_template.html").read_text(encoding="utf-8").replace("__DATA__", data)
    (ROOT / "docs/audit").mkdir(parents=True, exist_ok=True)
    (ROOT / "docs/audit/push_audit.html").write_text(html, encoding="utf-8")
    print("wrote docs/audit/push_audit.html:", sum(len(f["rows"]) for f in out), "rows in", len(out), "families")


if __name__ == "__main__":
    write_sheet()
