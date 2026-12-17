"""Applies the approved push/press audit (tools/build_audit.py's data) to data/exercises.json.

For every rung: its ladder (the family) and step (order), `rank` (Overcoming Gravity level, FIG
value), `needs` (prerequisite exercise names), `load_factor` (lever model, share of the family's
reference rung) and `evidence` (grade, text, sources). New rungs are added with the specs below.
Idempotent: re-running gives the same file.  python tools/apply_audit.py
"""
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import build_audit as A  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parent.parent
PATH = ROOT / "data/exercises.json"

# audit rung name -> catalog name (when they differ) for rungs already in the catalog or added below
NAME = {
    "Push-up (floor)": "Push-up", "Ring push-up": "Ring Push-up", "RTO ring push-up": "RTO Ring Push-up",
    "Feet-elevated ring push-up (30 cm)": "Feet-Elevated Ring Push-up (30 cm)",
    "Feet-elevated ring push-up (60 cm)": "Feet-Elevated Ring Push-up (60 cm)",
    "RTO archer push-up": "RTO Archer Ring Push-up",
    "RTO pseudo-planche push-up (40°)": "RTO Pseudo-Planche Push-up (40°)",
    "RTO pseudo-planche push-up (60°)": "RTO Pseudo-Planche Push-up (60°)",
    "RTO Maltese push-up": "RTO Maltese Push-up", "Bulgarian ring push-up": "Bulgarian Ring Push-up",
    "Tuck planche push-up (rings)": "Planche Push-up (Tuck)",
    "Advanced tuck planche push-up (rings)": "Planche Push-up (Advanced Tuck)",
    "Straddle planche push-up (rings)": "Planche Push-up (Straddle)",
    "Full planche push-up (rings)": "Planche Push-up (Full)",
    "Ring support": "Basic Ring Support", "RTO support": "RTO Support", "Bar dip": "Bar Dip", "Ring dip": "Ring Dip",
    "L-sit ring dip": "L-Sit Ring Dip", "Wide ring dip": "Wide Ring Dip",
    "Turned-out ring dip (RTO 45° → 90°)": "Turned-Out Ring Dip",
    "RTO dip, forearm angle at the bottom (90+30 → 90+88)": "RTO Ring Dip (90° + Lean)",
    "Bulgarian ring dip": "Bulgarian Ring Dip", "Weighted dip (1.2 → 2.25× BW)": "Weighted Dip",
    "Korean dip": "Korean Dip", "Impossible dip": "Impossible Dip",
    "Pike push-up (head)": "Pike Push-up", "Wall headstand push-up": "Wall Headstand Push-up",
    "Wall handstand push-up": "Handstand Push-up", "Freestanding handstand push-up": "Freestanding Handstand Push-up",
    "Deficit handstand push-up": "Deficit Handstand Push-up",
    "Ring strap handstand push-up": "Strap-Assisted Handstand Push-Up",
    "Freestanding ring handstand push-up": "Ring Handstand Push-up (Freestanding)",
    "Bent-arm bent-body press (rings)": "Bent-Arm Bent-Body Press",
    "Bent-arm straight-body press (rings)": "Bent-Arm Straight-Body Press", "90° push-up": "90° Push-up",
    "Planche (Half-Lay)": "Planche (Half-Lay)", "Planche press to handstand": "Planche Press to Handstand",
    "Wide RTO support": "Wide RTO Support", "Iron Cross (arms 45°)": "Iron Cross (Arms 45°)",
    "Iron Cross (arms 60°)": "Iron Cross (Arms 60°)", "Iron Cross (arms 75°)": "Iron Cross (Arms 75°)",
    "Iron Cross (full)": "Iron Cross (Full / 90°)", "Inverted cross": "Inverted Cross",
    "Maltese (feet / band assisted)": "Maltese (Band-Assisted)", "Maltese (straddle)": "Maltese (Straddle)",
    "Maltese (full)": "Maltese (Full)", "Cross to Maltese": "Cross to Maltese",
    "Maltese press to handstand": "Maltese Press to Handstand",
    "Victorian (assisted / straddle)": "Victorian (Straddle)", "Victorian (full, rings)": "Victorian (Full)",
    "Maltese to inverted cross": "Maltese to Inverted Cross",
}

R = {"group": "rings", "measure": "reps", "kind": "bodyweight"}
H = {"group": "rings", "measure": "seconds", "kind": "hold"}
# New catalog entries. Profiles reuse the core's; "note" says what is inference.
NEW = {
    "RTO Ring Push-up": {**R, "bw": 0.64, "profile": "ring_push_up", "variation": "Ring Push-up/RTO", "aliases": ["RTO Push-up", "Turned-Out Ring Push-up", "RTO Pushup"]},
    "Feet-Elevated Ring Push-up (30 cm)": {**R, "bw": 0.7, "load_bw": 0.7, "profile": "ring_push_up", "aliases": ["Feet-Elevated Ring Push-up", "Feet Elevated Push-up"],
                                           "note": "Hand load 0.70 BW measured on the floor at 30 cm (Ebben 2011, peak)."},
    "Feet-Elevated Ring Push-up (60 cm)": {**R, "bw": 0.74, "load_bw": 0.74, "profile": "ring_push_up",
                                           "note": "Hand load 0.74 BW measured on the floor at 61 cm (Ebben 2011, peak)."},
    "RTO Archer Ring Push-up": {**R, "bw": 0.64, "profile": "ring_push_up", "variation": "Ring Push-up/RTO", "aliases": ["Archer Ring Push-up", "RTO Archer Push-up"]},
    "RTO Pseudo-Planche Push-up (40°)": {**R, "profile": "ring_push_up", "variation": "Ring Push-up/Pseudo-Planche", "aliases": ["Pseudo-Planche Push-up", "PPPU", "RTO PPPU"]},
    "RTO Pseudo-Planche Push-up (60°)": {**R, "profile": "ring_push_up", "variation": "Ring Push-up/Pseudo-Planche"},
    "RTO Maltese Push-up": {**R, "profile": "ring_push_up", "variation": "Ring Push-up/Pseudo-Planche", "aliases": ["Maltese Push-up"]},
    "Bulgarian Ring Push-up": {**R, "bw": 0.64, "profile": "ring_push_up", "note": "No published ladder: unranked."},
    "Planche Push-up (Tuck)": {**R, "profile": "planche_push_up", "aliases": ["Tuck Planche Push-up"]},
    "Planche Push-up (Advanced Tuck)": {**R, "profile": "planche_push_up", "aliases": ["Advanced Tuck Planche Push-up"]},
    "Planche Push-up (Straddle)": {**R, "profile": "planche_push_up", "aliases": ["Straddle Planche Push-up"]},
    "Planche Push-up (Full)": {**R, "profile": "planche_push_up", "aliases": ["Full Planche Push-up", "Planche Push-up"]},
    "L-Sit Ring Dip": {**R, "bw": 0.95, "profile": "ring_dip", "adjust": {"muscle_load": {"hip_flexors": 0.55, "rectus_abdominis": 0.5}}, "aliases": ["L-Sit Dip", "L Dip"],
                       "note": "Hip flexor / abs weights copied from the L-sit pull-up variation (inference)."},
    "Wide Ring Dip": {**R, "bw": 0.95, "profile": "ring_dip"},
    "RTO Ring Dip (90° + Lean)": {**R, "bw": 0.95, "profile": "ring_dip", "variation": "Ring Dip/RTO",
                                  "note": "Overcoming Gravity's 'RTO 90 + 30' ... '90 + 88' dips: write the forearm lean in a note."},
    "Weighted Dip": {"group": "strength", "measure": "reps", "kind": "bodyweight", "bw": 0.95, "profile": "ring_dip",
                     "adjust": {"muscle_load": {"latissimus_dorsi": 0.35, "biceps_brachii": 0.25}}, "aliases": ["Weighted Dips"],
                     "note": "Bar dip with added weight: rank it by (body weight + added) / body weight."},
    "Korean Dip": {"group": "strength", "measure": "reps", "kind": "bodyweight", "bw": 0.95, "profile": "ring_dip", "note": "No published ladder: unranked; profile is an inference."},
    "Impossible Dip": {"group": "strength", "measure": "reps", "kind": "bodyweight", "bw": 0.95, "profile": "ring_dip",
                       "note": "Overcoming Gravity sheet stages: shoulder in front of the wrist (L4), behind the wrist (L7), above the elbow (L8), behind the elbow (L10). Profile is an inference."},
    "Wall Headstand Push-up": {"group": "strength", "measure": "reps", "kind": "bodyweight", "profile": "handstand_push_up", "aliases": ["Headstand Push-up", "HeSPU"]},
    "Freestanding Handstand Push-up": {"group": "strength", "measure": "reps", "kind": "bodyweight", "profile": "handstand_push_up", "aliases": ["Freestanding HSPU", "Free HSPU"]},
    "Deficit Handstand Push-up": {"group": "strength", "measure": "reps", "kind": "bodyweight", "profile": "handstand_push_up", "aliases": ["Deficit HSPU", "Deep HSPU"], "note": "No published ladder: unranked."},
    "Ring Handstand Push-up (Freestanding)": {**R, "profile": "handstand_push_up", "aliases": ["Ring HSPU", "Free Ring HSPU"]},
    "Bent-Arm Straight-Body Press": {**R, "profile": "handstand_push_up"},
    "90° Push-up": {"group": "strength", "measure": "reps", "kind": "bodyweight", "profile": "planche_push_up", "aliases": ["90 Degree Push-up", "90 Degree Pushup"],
                    "note": "Coaching sources only; prerequisites disputed. Profile is an inference."},
    "Planche (Half-Lay)": {**H, "profile": "planche", "aliases": ["Half Lay Planche", "Half-Lay Planche"]},
    "Planche Press to Handstand": {**R, "kind": "skill", "profile": "planche"},
    "Inverted Cross": {**H, "profile": "inverted_cross"},
    "Cross to Maltese": {**R, "kind": "skill", "profile": "maltese"},
    "Maltese Press to Handstand": {**R, "kind": "skill", "profile": "maltese"},
    "Maltese to Inverted Cross": {**R, "kind": "skill", "profile": "maltese"},
}
# pull family (approved): new entries
NEW.update({
    "Wide Ring Row": {**R, "profile": "ring_row", "variation": "Ring Row/Wide", "aliases": ["Wide Row", "Wide Ring Rows"]},
    "Archer Ring Row": {**R, "profile": "ring_row", "aliases": ["Archer Row", "Archer Rows"]},
    "One-Arm Ring Row": {**R, "profile": "ring_row", "per_side": True, "aliases": ["One Arm Row", "One-Arm Row", "OA Row"]},
    "L-Sit Ring Pull-up": {**R, "bw": 0.95, "profile": "vertical_pull", "variation": "Ring Pull-up/L-Sit", "aliases": ["L-Sit Pull-up", "L Pull-up", "L-Pull-up"]},
    "Wide Ring Pull-up": {**R, "bw": 0.95, "profile": "vertical_pull", "aliases": ["Wide Pull-up", "Wide Grip Pull-up"]},
    "Archer Ring Pull-up": {**R, "bw": 0.95, "profile": "vertical_pull", "aliases": ["Archer Pull-up", "Archer Pull-ups"]},
    "Weighted Pull-up": {"group": "strength", "measure": "reps", "kind": "bodyweight", "bw": 0.95, "profile": "vertical_pull", "aliases": ["Weighted Pull-ups"],
                         "note": "Rank it by (body weight + added) / body weight: Overcoming Gravity levels 1.18x (L4) to 2.1x (L11)."},
    "One-Arm Chin-up (Eccentric)": {"group": "strength", "measure": "reps", "kind": "bodyweight", "bw": 0.95, "profile": "chin_up", "per_side": True,
                                    "aliases": ["OAC Negative", "OAC Eccentric", "One-Arm Chin-up Negative"]},
    "One-Arm Chin-up": {"group": "strength", "measure": "reps", "kind": "bodyweight", "bw": 0.95, "profile": "chin_up", "per_side": True, "aliases": ["OAC", "One Arm Chin-up", "One-Arm Chin"]},
    "Bar Muscle-up": {"group": "strength", "measure": "reps", "kind": "bodyweight", "bw": 0.95, "profile": "muscle_up", "aliases": ["Bar Muscle-Up", "Strict Bar Muscle-up"]},
    "L-Sit Ring Muscle-up": {**R, "bw": 0.95, "profile": "muscle_up", "variation": "Ring Muscle-up/L-Sit", "aliases": ["L-Sit Muscle-up"]},
    "Back Lever (Half-Lay)": {**H, "profile": "back_lever", "aliases": ["Half Lay Back Lever", "Half-Lay Back Lever"]},
    "Back Lever Pull-out": {**R, "profile": "back_lever", "aliases": ["BL Pullout", "Back Lever Pullout"]},
    "German Hang Pull-out": {**R, "profile": "german_pullout", "aliases": ["GH Pullout", "German Hang Pullout"]},
    "Bent-Arm Pull to Back Lever": {**R, "profile": "back_lever_bent_arm", "aliases": ["Bent Arm Pull to Back Lever"]},
    "Handstand Lower to Back Lever": {**R, "kind": "skill", "profile": "back_lever"},
    "Front Lever (One Leg)": {**H, "profile": "front_pull", "aliases": ["One Leg Front Lever", "One-Leg Front Lever"]},
    "Front Lever (Half-Lay)": {**H, "profile": "front_pull", "aliases": ["Half Lay Front Lever", "Half-Lay Front Lever"]},
    "Front Lever to Inverted Hang": {**R, "profile": "front_pull"},
    "Front Lever Row (Straddle)": {**R, "profile": "front_lever_row", "ladder": "Front Lever Row", "aliases": ["Straddle Front Lever Row", "Straddle Lever Row"]},
    "Cross to Back Lever": {**R, "kind": "skill", "profile": "cross"},
    "Straight-Arm Pull to Back Lever": {**R, "kind": "skill", "profile": "back_lever", "aliases": ["Hang Pull to Back Lever"]},
    "Hang Pull to Cross": {**R, "kind": "skill", "profile": "cross", "aliases": ["Iron Cross Pull-out", "Iron Cross Pullout", "Cross Pull-out"]},
    "Azarian": {**R, "kind": "skill", "profile": "cross"},
    "Nakayama": {**R, "kind": "skill", "profile": "cross"},
    "Butterfly Mount": {**R, "kind": "skill", "profile": "cross"},
})

# existing entries that get a correction from the audit
FIX = {
    "Turned-Out Ring Dip": {"variation": "Ring Dip/RTO"},
    "Bar Dip": {"adjust": {"muscle_load": {"pectoralis_major": 0.8, "latissimus_dorsi": 0.35, "biceps_brachii": 0.25}},
                "note": "Ring dips raised pec, lats and biceps above bar dips (McKenzie 2022, raw EMG); bar values lowered by an inferred 0.1."},
}
LADDER = {"pushup": "Ring Push-ups", "dip": "Dips", "vertical": "Handstand Push-ups & Presses", "planche": "Planche", "straight": "Cross, Maltese & Victorian",
          "rows": "Rows", "pullups": "Pull-ups & One-Arm Chin-up", "muscleup": "Muscle-ups", "backlever": "Back Lever", "frontlever": "Front Lever",
          "flraise": "Front Lever Raises", "flrow": "Front Lever Row", "crosspull": "Cross & Back Lever Pulls"}
# load factor: share of the family's reference rung (lever model), only where the model covers the rung
FACTOR = {
    "Planche (Tuck)": A.PL["tuck"] / A.PL["full"], "Planche (Advanced Tuck)": A.PL["adv"] / A.PL["full"],
    "Planche (Straddle)": A.PL["str"] / A.PL["full"], "Planche (Half-Lay)": A.PL["half"] / A.PL["full"], "Planche (Full)": 1.0,
    "Planche Push-up (Tuck)": A.PL["tuck"] / A.PL["full"], "Planche Push-up (Advanced Tuck)": A.PL["adv"] / A.PL["full"],
    "Planche Push-up (Straddle)": A.PL["str"] / A.PL["full"], "Planche Push-up (Full)": 1.0,
    "Iron Cross (Arms 45°)": A.CR[45] / A.CR[90], "Iron Cross (Arms 60°)": A.CR[60] / A.CR[90],
    "Iron Cross (Arms 75°)": A.CR[75] / A.CR[90], "Iron Cross (Full / 90°)": 1.0,
}
for _pre, _k in [("Back Lever (", {"Tuck": "tuck", "Advanced Tuck": "adv", "Straddle": "str", "Half-Lay": "half", "Full": "full"}),
                 ("Front Lever (", {"Tuck": "tuck", "Advanced Tuck": "adv", "One Leg": "one", "Open Tuck": "open", "Straddle": "str", "Half-Lay": "half", "Full": "full"}),
                 ("Front Lever Raise (", {"Tuck": "tuck", "Advanced Tuck": "adv", "Straddle": "str", "Full": "full"}),
                 ("Front Lever Row (", {"Tuck": "tuck", "Advanced Tuck": "adv", "Straddle": "str", "Full": "full"})]:
    for _n, _key in _k.items():
        FACTOR[_pre + _n + ")"] = A.LV[_key] / A.LV["full"]


def cat_name(rung):
    return NAME.get(rung, rung)


def main():
    raw = PATH.read_text(encoding="utf-8")
    d = json.loads(raw)
    by = {e["name"]: e for e in d["exercises"]}
    for n, spec in NEW.items():
        if n not in by:
            e = {"name": n, **spec}
            d["exercises"].append(e)
            by[n] = e
        else:
            by[n].update(spec)   # re-running applies corrected specs too
    for n, fx in FIX.items():
        by[n].update(fx)
    rungs = 0
    fams = A.FAM + (A.PULL if A.APPROVED_PULL else [])
    for f in fams:
        for i, row in enumerate(f["rows"]):
            name, cat, pre, og, fig, load, gr, src = row[:8]
            n = cat_name(name)
            assert n in by, "rung not in the catalog: %s -> %s" % (name, n)
            e = by[n]
            e["ladder"] = LADDER[f["key"]]
            e["step"] = i + 1
            rank = {}
            if og and og != "-":
                rank["og"] = og
            if fig:
                rank["fig"] = fig
            if rank:
                e["rank"] = rank
            else:
                e.pop("rank", None)
            needs = [cat_name(p) for p in pre]
            for p in needs:
                assert p in by, "%s needs %s, which isn't in the catalog" % (n, p)
            e["needs"] = needs
            if n in FACTOR:
                e["load_factor"] = round(FACTOR[n], 2)
            e["evidence"] = {"grade": gr, "load": load, "sources": [s.strip() for s in src.split(",") if s.strip()]}
            rungs += 1
    d["audit"] = {"push": A.APPROVED, "pull": A.APPROVED_PULL, "sources": A.SRC}
    out = json.dumps(d, indent="\t", ensure_ascii=False) + "\n"
    PATH.write_text(out, encoding="utf-8")
    print("applied: %d rungs, %d new exercises, catalog now %d" % (rungs, len(NEW), len(d["exercises"])))


if __name__ == "__main__":
    main()
