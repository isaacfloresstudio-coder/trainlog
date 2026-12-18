"""What changed in the exercise load table between two TrainLog versions.

    python tools/matrix_changes.py <old.json> <new.json> [out.json]

Inputs are exports of tools/export_load_matrix.gd (one per release, kept in docs/audit/history/).
Every change gets a reason: the exercise's evidence note, its variation or catalog adjustment, or
the audit step that added it. Writes the list (and prints a summary)."""
import json
import sys


def load(p):
    return json.load(open(p, encoding="utf-8"))


def reason(e):
    a = e.get("audit") or {}
    bits = []
    if e.get("variation"):
        bits.append("variation %s" % e["variation"])
    if a.get("load") and a["load"] != "-":
        bits.append("%s (%s)" % (a["load"], {"M": "measured", "Mo": "lever model", "I": "inference", "S": "sourced rank", "-": "no evidence"}.get(a.get("grade", ""), "")))
    if a.get("sources"):
        bits.append("sources: " + ", ".join(a["sources"]))
    if e.get("adjust_note"):
        bits.append(e["adjust_note"])
    return "; ".join(bits)


def main():
    old, new = load(sys.argv[1]), load(sys.argv[2])
    out_path = sys.argv[3] if len(sys.argv) > 3 else None
    o = {e["name"]: e for e in old["exercises"]}
    n = {e["name"]: e for e in new["exercises"]}
    ch = []
    for name, e in n.items():
        if name not in o:
            ch.append({"exercise": name, "what": "added", "ladder": e.get("ladder", ""), "reason": reason(e) or "new exercise"})
            continue
        p = o[name]
        for part in ("muscle", "tendon"):
            for k in sorted(set(p[part]) | set(e[part])):
                a, b = p[part].get(k, 0.0), e[part].get(k, 0.0)
                if abs(a - b) > 1e-9:
                    ch.append({"exercise": name, "what": part, "tissue": k, "from": a, "to": b, "reason": reason(e) or "profile or variation changed"})
        if "bodyweight_fraction" in p and abs(p.get("bodyweight_fraction", 0.0) - e.get("bodyweight_fraction", 0.0)) > 1e-9:
            ch.append({"exercise": name, "what": "bodyweight share", "from": p["bodyweight_fraction"], "to": e.get("bodyweight_fraction", 0.0),
                       "reason": "the table now shows the share Progress uses: the exercise's own (catalog load_bw) before the profile's"
                       + ("; " + reason(e) if reason(e) else "")})
        if abs(p.get("load_factor", 1.0) - e.get("load_factor", 1.0)) > 1e-9:
            ch.append({"exercise": name, "what": "load factor", "from": p.get("load_factor", 1.0), "to": e["load_factor"], "reason": reason(e)})
        if e.get("ladder") and e.get("ladder") != p.get("ladder"):
            ch.append({"exercise": name, "what": "placed on a ladder", "ladder": e["ladder"], "step": e.get("step"), "needs": e.get("needs", []), "reason": reason(e)})
    for name in o:
        if name not in n:
            ch.append({"exercise": name, "what": "removed", "reason": ""})
    doc = {"from": old.get("version", ""), "to": new.get("version", ""), "changes": ch,
           "method": new.get("method", "")}
    if out_path:
        json.dump(doc, open(out_path, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    kinds = {}
    for c in ch:
        kinds[c["what"]] = kinds.get(c["what"], 0) + 1
    print("%s -> %s: %d changes %s" % (doc["from"], doc["to"], len(ch), kinds))
    missing = [c for c in ch if c["what"] in ("muscle", "tendon", "load factor") and not c["reason"]]
    if missing:
        print("NO REASON:", missing[:5])
        sys.exit(1)


if __name__ == "__main__":
    main()
