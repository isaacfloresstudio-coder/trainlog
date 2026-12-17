"""Static lever model for TrainLog's push/press audit (planche, cross, Maltese, Victorian, plank).

A MODEL, not a measurement: rigid segments, static hold, symmetric body, net joint moments only
(it says nothing about which muscles make the moment, or about tendon strain). On rings a strap can
only pull along its own line, so in a still hold the force on each hand is vertical: that's what makes
these holds well-defined statics problems.

Segment data: de Leva (1996), J Biomech 29(9):1223-1230 (Zatsiorsky-Seluyanov adjusted), male.
SEG = (mass fraction of body mass, length m for a 1.741 m man, COM fraction from the proximal end).
Run:  python tools/lever_model.py   (prints a table; --json writes docs/audit/lever_model.json)
"""
import json
import math
import sys

G = 9.81
STATURE_REF = 1.741  # de Leva's male reference stature
# de Leva 1996 Table 4 (male), checked against the full-text table (docs/audit/sources.md):
# head VERT->CERV, trunk MIDS (mid shoulder joint centres) -> MIDH, upper arm SJC->EJC,
# forearm EJC->WJC, hand WJC->MET3, thigh HJC->KJC, shank KJC->LMAL, foot HEEL->TTIP.
SEG = {
    "head": (0.0694, 0.2429, 0.5002),      # vertex -> cervicale; COM from vertex
    "trunk": (0.4346, 0.5155, 0.4310),     # mid-shoulder joint centres -> mid-hip; COM from the shoulders
    "upper_arm": (0.0271, 0.2817, 0.5772),
    "forearm": (0.0162, 0.2689, 0.4574),
    "hand": (0.0061, 0.0862, 0.7900),
    "thigh": (0.1416, 0.4222, 0.4095),
    "shank": (0.0433, 0.4340, 0.4459),
    "foot": (0.0137, 0.2581, 0.4415),
}
SHOULDER_ALONG = 0.0   # the trunk segment starts at the shoulder joint centres (MIDS)
CERV_ABOVE = 0.6033 - 0.5155  # cervicale lies this far beyond the shoulder centres along the body line


def seg(name, stature):
    m, L, c = SEG[name]
    k = stature / STATURE_REF
    return m, L * k, c


def arm_len(st):
    return sum(seg(s, st)[1] for s in ("upper_arm", "forearm")) + seg("hand", st)[1] * 0.5  # to grip centre


def body_points(pose, st):
    """Segment COMs of everything except the arms, in a frame with the shoulder at the origin,
    x along the floor (towards the feet = +x), z up. pose: 'line' (straight), 'straddle' (legs at
    `abd` deg each side: their sagittal reach shrinks by cos), 'tuck', 'adv_tuck', 'half_lay'."""
    name, opt = pose
    pts = []
    s0 = SHOULDER_ALONG * st / STATURE_REF
    m, L, c = seg("head", st)
    pts.append((m, -(CERV_ABOVE * st / STATURE_REF + (1 - c) * L), 0.0))  # head in line with the body
    m, L, c = seg("trunk", st)
    pts.append((m, c * L - s0, 0.0))
    hip = L - s0
    thigh_m, thigh_L, thigh_c = seg("thigh", st)
    shank_m, shank_L, shank_c = seg("shank", st)
    foot_m, foot_L, foot_c = seg("foot", st)
    if name in ("line", "straddle"):
        k = math.cos(math.radians(opt)) if name == "straddle" else 1.0
        pts.append((2 * thigh_m, hip + thigh_c * thigh_L * k, 0.0))
        pts.append((2 * shank_m, hip + (thigh_L + shank_c * shank_L) * k, 0.0))
        pts.append((2 * foot_m, hip + (thigh_L + shank_L + 0.1 * foot_L) * k, 0.0))
    elif name == "one_leg":    # one leg straight, the other tucked (front lever one-leg)
        pts.append((thigh_m, hip + thigh_c * thigh_L, 0.0))
        pts.append((shank_m, hip + thigh_L + shank_c * shank_L, 0.0))
        pts.append((foot_m, hip + thigh_L + shank_L + 0.1 * foot_L, 0.0))
        pts.append((thigh_m, hip - thigh_c * thigh_L * 0.85, -0.12))   # the tucked leg, as in "tuck"
        pts.append((shank_m, hip - thigh_L * 0.85 + 0.12, -0.25))
        pts.append((foot_m, hip - 0.05, -0.35))
    elif name == "open_tuck":  # back flat, hips extended to ~45 deg, knees bent: between adv. tuck and half-lay
        k = math.cos(math.radians(45))
        pts.append((2 * thigh_m, hip + thigh_c * thigh_L * k, -thigh_c * thigh_L * k))
        pts.append((2 * shank_m, hip + thigh_L * k - shank_c * shank_L * 0.3, -thigh_L * k - 0.05))
        pts.append((2 * foot_m, hip + thigh_L * k - shank_L * 0.3, -thigh_L * k - 0.05))
    elif name == "half_lay":   # hips open, knees bent 90 deg: shins hang down
        pts.append((2 * thigh_m, hip + thigh_c * thigh_L, 0.0))
        pts.append((2 * shank_m, hip + thigh_L, -shank_c * shank_L))
        pts.append((2 * foot_m, hip + thigh_L, -shank_L))
    elif name == "adv_tuck":   # back flat, hips 90 deg, knees fully bent: thighs down, shins back
        pts.append((2 * thigh_m, hip, -thigh_c * thigh_L))
        pts.append((2 * shank_m, hip - shank_c * shank_L * 0.3, -thigh_L))   # shins tucked under, near-level
        pts.append((2 * foot_m, hip - shank_L * 0.3, -thigh_L))
    elif name == "tuck":       # hips deeply flexed (knees to chest), back rounded: hips ~0.15 m short
        hip_t = hip - 0.15
        pts[1] = (pts[1][0], c * L - s0 - 0.08, 0.0)
        pts.append((2 * thigh_m, hip_t - thigh_c * thigh_L * 0.85, -0.12))
        pts.append((2 * shank_m, hip_t - thigh_L * 0.85 + 0.12, -0.25))
        pts.append((2 * foot_m, hip_t - 0.05, -0.35))
    return pts


def planche(pose, st=1.741, mass=1.0):
    """Ring planche: arms straight, leaning forward so the whole-body COM is over the hands.
    Returns net shoulder moment (N m per kg body mass, both shoulders together) and lean angle."""
    pts = body_points(pose, st)
    mb = sum(p[0] for p in pts)
    xb = sum(p[0] * p[1] for p in pts) / mb       # body (no arms) COM, from the shoulder
    La = arm_len(st)
    ma = sum(seg(s, st)[0] for s in ("upper_arm", "forearm", "hand")) * 2
    # hands at x = h (towards the feet, under the body), arm from shoulder (0,0) down to (h, -sqrt(La^2-h^2))
    # COM over hands: mb*xb + ma*(h*ca) = (mb+ma)*h, ca = arm COM fraction along the arm
    ca = (seg("upper_arm", st)[0] * seg("upper_arm", st)[2] * seg("upper_arm", st)[1]
          + seg("forearm", st)[0] * (seg("upper_arm", st)[1] + seg("forearm", st)[2] * seg("forearm", st)[1])
          + seg("hand", st)[0] * (seg("upper_arm", st)[1] + seg("forearm", st)[1] + seg("hand", st)[2] * seg("hand", st)[1])) \
        / (sum(seg(s, st)[0] for s in ("upper_arm", "forearm", "hand")) * La)
    h = mb * xb / (mb + ma - ma * ca)
    lean = math.degrees(math.asin(min(1.0, h / La)))
    # moment at the shoulders from the body side = body weight * horizontal distance to its COM
    tau = mb * G * xb
    return tau * mass, lean, xb


def cross(angle_deg, st=1.741):
    """Cross-type hold: body vertical (or for Maltese/Victorian horizontal: the same arm geometry),
    arms abducted `angle_deg` from hanging straight down/up in support (90 = horizontal).
    Each hand carries half of the body weight (vertical); net shoulder moment per shoulder =
    (W_body/2) * L_arm * sin(angle) + arm's own weight moment. Returns N m per kg, both shoulders."""
    La = arm_len(st)
    ma1 = sum(seg(s, st)[0] for s in ("upper_arm", "forearm", "hand"))
    s = math.sin(math.radians(angle_deg))
    # the ring holds the arm up at the hand: moment of the (body minus arms) half-weight at the hand
    mb_half = (1 - 2 * ma1) / 2
    arm_com = 0.47 * La  # approx; refined by the segment sum below
    arm_com = (seg("upper_arm", st)[0] * seg("upper_arm", st)[2] * seg("upper_arm", st)[1]
               + seg("forearm", st)[0] * (seg("upper_arm", st)[1] + seg("forearm", st)[2] * seg("forearm", st)[1])
               + seg("hand", st)[0] * (seg("upper_arm", st)[1] + seg("forearm", st)[1] + seg("hand", st)[2] * seg("hand", st)[1])) / ma1
    # hand force = whole half body incl. the arm: shoulder moment = F_hand*La*s - arm weight*arm_com*s
    F = (mb_half + ma1) * G
    tau1 = F * La * s - ma1 * G * arm_com * s
    return 2 * tau1


def plank(hand_back, st=1.741, feet_height=0.0, hand_height=0.0):
    """Push-up top position on hands and toes: a straight body from the shoulder to the toes, arms
    perpendicular to the body (as a push-up is done), plus `hand_back` m of extra hand placement
    towards the feet (pseudo-planche ~0.15-0.25 m). Hand and toe forces vertical (no friction
    modelled). Returns (share of body weight on the hands, net shoulder moment N m/kg).
    Cross-check: Ebben et al. 2011 measured ~64% on the hands for a standard push-up top."""
    pts = body_points(("line", 0), st)
    La = arm_len(st)
    ma = sum(seg(s, st)[0] for s in ("upper_arm", "forearm", "hand")) * 2
    mb = sum(p[0] for p in pts)
    xb = sum(p[0] * p[1] for p in pts) / mb                    # along the body from the shoulder
    hip = seg("trunk", st)[1] - SHOULDER_ALONG * st / STATURE_REF
    toe = hip + seg("thigh", st)[1] + seg("shank", st)[1] + seg("foot", st)[1] * 0.6
    # tilt (shoulder above toes): shoulder height = La*cos(t) + hand_height, toes at feet_height
    t = 0.0
    for _ in range(50):
        t = math.asin(max(-1.0, min(1.0, (La + hand_height - feet_height) / toe)))
    # horizontal positions measured from the toes (towards the head = +)
    x_sh = toe * math.cos(t)
    x_com_body = (toe - xb) * math.cos(t)
    # the shoulder angle stays at its flat push-up value (arms vertical when the feet are on the floor);
    # raising the feet tips the body head-down, which swings the hands towards the feet
    t0 = t
    if feet_height != 0.0 or hand_height != 0.0:
        t0 = 0.0
        for _ in range(50):
            t0 = math.asin(max(-1.0, min(1.0, La * math.cos(t0) / toe)))
    arm_dir_x = -math.sin(t0 - t)
    x_hand = x_sh + La * arm_dir_x - hand_back
    x_arm = x_sh + 0.5 * (x_hand - x_sh)
    x_com = (mb * x_com_body + ma * x_arm) / (mb + ma)
    share = x_com / x_hand
    tau = abs(share * G * (x_sh - x_hand))   # the hand force's lever about the shoulder (minus arm weight, small)
    return share, tau


def lever(pose, st=1.741):
    """Front or back lever (hanging from the rings, body horizontal, straight arms). The statics are
    the planche's mirrored: the strap force is vertical, the hands sit over the whole-body COM, and the
    net shoulder moment is body (no arms) weight x the horizontal shoulder-COM distance. Front lever:
    shoulder extension moment; back lever: shoulder flexion with the arm behind the trunk."""
    return planche(pose, st)


def table(st=1.741):
    rows = []
    for name, pose in [("Planche (Tuck)", ("tuck", 0)), ("Planche (Advanced Tuck)", ("adv_tuck", 0)),
                       ("Planche (Half-Lay)", ("half_lay", 0)), ("Planche (Straddle, 45 deg each leg)", ("straddle", 45)),
                       ("Planche (Straddle, 30 deg each leg)", ("straddle", 30)), ("Planche (Full)", ("line", 0))]:
        tau, lean, xb = planche(pose, st)
        rows.append({"hold": name, "shoulder_moment_Nm_per_kg": round(tau, 2), "lean_deg": round(lean, 1)})
    for name, pose in [("Front/back lever (Tuck)", ("tuck", 0)), ("Front/back lever (Advanced Tuck)", ("adv_tuck", 0)),
                       ("Front/back lever (Open Tuck)", ("open_tuck", 0)), ("Front/back lever (One Leg)", ("one_leg", 0)),
                       ("Front/back lever (Straddle, 45 deg each leg)", ("straddle", 45)), ("Front/back lever (Half-Lay)", ("half_lay", 0)),
                       ("Front/back lever (Full)", ("line", 0))]:
        rows.append({"hold": name, "shoulder_moment_Nm_per_kg": round(lever(pose, st)[0], 2)})
    for a in (45, 60, 75, 90):
        rows.append({"hold": "Iron Cross (arms %d deg)" % a, "shoulder_moment_Nm_per_kg": round(cross(a, st), 2)})
    rows.append({"hold": "Maltese / Victorian (arms horizontal)", "shoulder_moment_Nm_per_kg": round(cross(90, st), 2),
                 "note": "same net moment as a full cross in this model; the difference is the moment's direction (Maltese: horizontal flexion/adduction with the body horizontal; Victorian: extension) and the muscles that can make it"})
    for name, xh, fh in [("Push-up top (hands under shoulders)", 0.0, 0.0), ("Push-up, feet raised 0.3 m", 0.0, 0.3),
                         ("Push-up, feet raised 0.6 m", 0.0, 0.6), ("Pseudo-planche push-up top (hands 0.2 m back)", 0.2, 0.0)]:
        share, tau = plank(xh, st, feet_height=fh)
        rows.append({"hold": name, "hands_share_of_bw": round(share, 2), "shoulder_moment_Nm_per_kg": round(tau, 2)})
    return rows


if __name__ == "__main__":
    rows = table()
    for r in rows:
        print("%-48s %s" % (r["hold"], {k: v for k, v in r.items() if k != "hold"}))
    if "--json" in sys.argv:
        json.dump({"model": __doc__.strip().splitlines()[0], "segments": "de Leva 1996 Table 4, male", "rows": rows},
                  open("docs/audit/lever_model.json", "w"), indent=1)
