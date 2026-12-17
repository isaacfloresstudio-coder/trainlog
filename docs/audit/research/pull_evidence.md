# TrainLog: pull family and ring strength evidence audit

Compiled 2026-12-17. Scope: calisthenics pull family (rows, pull-ups, muscle-ups, levers, ring pulling elements). Companion file: `push_evidence.md` (same folder). Same conventions apply.

**Evidence grades**
- **MEASURED**: number comes straight from a force plate, load cell, dynamometer, EMG recording, motion capture or imaging.
- **MODEL**: number comes from inverse dynamics, a musculoskeletal model (OpenSim, UK National Shoulder Model, AnyBody), a regression, or statics applied to measured inputs.
- **INFERENCE**: my own reasoning or mapping. No study reports it.

**Access labels**
- "full text": I read the full article (usually NCBI PMC efetch, publisher HTML or PDF).
- "abstract only": I read only the abstract (usually PubMed efetch: `https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pubmed&rettype=abstract&retmode=text&id=<PMID>`).
- "secondary": the number comes from another document quoting the primary paper.

**EMG units are not interchangeable.** %MVIC (with different MVIC tests), peak-of-trial and raw mV are used across studies. Do not compare across studies unless normalisation and electrode sites match. Values >100 %MVIC (common in pull-ups) mean the reference MVIC test was submaximal for that muscle, not that the muscle exceeded its maximum.

Body-segment parameters: **not repeated here** — use de Leva (1996), *J Biomech* 29(9):1223–1230, doi:10.1016/0021-9290(95)00178-6, tables 8a/8b in `push_evidence.md` §8.

---

## 1. Inverted / ring / suspension rows: hand load vs body angle, and EMG

### Sources
**[1.1] Melrose D, Dawes J (2015).** Resistance characteristics of the TRX™ Suspension Training System at different angles and distances from the hanging point. *J Athl Enhancement* 4(1). doi:10.4172/2324-9080.1000184.
- Access: abstract read at https://doi.org/10.4172/2324-9080.1000184 (publisher page). Table values (kg, prediction equations) read from the full-text PDF text indexed at https://www.researchgate.net/publication/279202852 (text shown via search tool; I did not open the PDF myself) → treat table values as **secondary**.
- Conditions: n = 40 college students (19 F: 64.5 ± 17.1 kg; 21 M: 82.4 ± 11.1 kg). **Static** lean-back with straight arms (row start position), feet under the hanging point (hanging point 2.26 m), body angle set with a goniometer **from vertical**. Force = handheld analog dynamometer (Takei) in series with the strap, read visually.
- Caveat: low-precision instrument (visual dial reading); straight-arm position only; angle is from vertical (opposite convention to "body angle to floor").

**[1.2] Vural F, Erman B, Ranisavljev I, Yuzbasioglu Y, Ćopić N, Aksit T, Dopsaj M, Ozkol MZ (2023).** Can different variations of suspension exercises provide adequate loads and muscle activations for upper body training? *PLoS One* 18(9):e0291608. doi:10.1371/journal.pone.0291608.
- Access: full text (PMC10516423 via NCBI efetch).
- Conditions: n = 12 M track-and-field athletes, ≥1 y resistance training; 83.1 ± 6.8 kg. TRX straps set vertical (90° to ceiling); body held straight and **parallel to the floor** at the elbow-flexed position; S-type load cells on each strap at 1000 Hz. FG = feet on ground; FD = feet in a second suspension device. Isometric = 10 s hold at 90° elbow flexion (middle 3 s averaged); isotonic = 5 reps at 60 bpm (middle 3 averaged). Shoulder-width pronated grip. EMG %MVIC.
- Caveat: "transverse trapezius" = middle trapezius site; BB MVIC at 90° elbow; 1RM estimated (Brzycki-type formula), not tested.

**[1.3] Giancotti GF, Fusco A, Varalda C, Capelli G, Cortis C (2021).** Evaluation of training load during suspension exercise. *J Strength Cond Res* 35(8):2151–2157. doi:10.1519/JSC.0000000000003100.
- Access: abstract only (PMID 30893278).
- Conditions: n = 30 (16 M, 14 F; 63.9 ± 13.3 kg); static suspension back-row at 7 strap lengths × 2 elbow positions; force plate under feet. Abstract gives directions and regression structure only (ICC 0.31 / 0.37), **no %BW numbers**.

**[1.4] Snarr RL, Esco MR (2013).** Comparison of electromyographic activity when performing an inverted row with and without a suspension device. *J Exerc Physiol online* 16(6):51–58.
- Access: full text PDF https://asep.org/asep/asep/JEPonlineDecember2013_Snarr_Esco.pdf
- Conditions: n = 15 (11 M, 4 F; 25.4 ± 4.1 y; 78.3 ± 9.9 kg). Smith bar vs TRX handles at ~hip height, **knees bent 90°, feet flat** (bent-knee row), pronated grip, 4 reps; %MVC (Konrad protocols).
- Caveat: very large SDs (±50 %MVC); bent-knee position = low load.

**[1.5] Snarr RL, Nickerson BS, Esco MR (2014).** Effects of hand-grip during the inverted row with and without a suspension device: an electromyographical investigation. *Eur J Sports Exerc Sci* 3(3):1–5.
- Access: abstract only (https://scholarsresearchlibrary.com/articles/effects-of-handgrip-during-the-inverted-row-with-and-without-a-suspension-device-an-electromyographical-investigation.pdf, text via search tool). n = 20. Directional results only.

**[1.6] Youdas JW, Keith JM, Nonn DE, Squires AC, Hollman JH (2016).** Activation of spinal stabilizers and shoulder complex muscles during an inverted row using a portable pull-up device and body weight resistance. *J Strength Cond Res* 30(7):1933–1941. doi:10.1519/JSC.0000000000001210.
- Access: abstract only (PMID 26422610). n = 26 (13 M, 13 F); peak EMG %MVIC.

**[1.7] Youdas JW, Hubble JW, Johnson PG, McCarthy MM, Saenz MM, Hollman JH (2020).** Scapular muscle balance and spinal stabilizer recruitment during an inverted row. *Physiother Theory Pract* 36(3):432–443. doi:10.1080/09593985.2018.1486491.
- Access: abstract only (PMID 29944029). n = 26 healthy; stable vs unstable support.

**[1.8] Youdas JW, Kleis M, Krueger ET, Thompson S, Walker WA, Hollman JH (2021).** Recruitment of shoulder complex and torso stabilizer muscles with rowing exercises using a suspension strap training system. *Sports Health* 13(1):85–90. doi:10.1177/1941738120945986.
- Access: abstract only (PMID 32940548; PMC7734360 returned only the abstract). n = 28 (14 M, 14 F).

**[1.9] Harris S, Ruffin E, Brewer W, Ortiz A (2017).** Muscle activation patterns during suspension training exercises. *Int J Sports Phys Ther* 12(1):42–52. PMID 28217415, PMC5294946.
- Access: abstract only. n = 25 (16 M, 9 F). EMG normalised to reference isometric exercises (not MVIC).

**[1.10] Fenwick CM, Brown SH, McGill SM (2009).** Comparison of different rowing exercises: trunk muscle activation and lumbar spine motion, load, and stiffness. *J Strength Cond Res* 23(5):1408–1417. doi:10.1519/JSC.0b013e3181b07334.
- Access: abstract only (PMID 19620925). n = 7 M.

**[1.11] Park SY, Yoo WG, An DH, Oh JS, Lee JH, Choi BR (2015).** Comparison of isometric exercises for activating latissimus dorsi against the upper body weight. *J Electromyogr Kinesiol* 25(1):47–52. doi:10.1016/j.jelekin.2014.09.001.
- Access: abstract only (PMID 25282576). n = 16 M.

**[1.12] McGill SM, Cannon J, Andersen JT (2014).** Muscle activity and spine load during pulling exercises: influence of stable and labile contact surfaces and technique coaching. *J Electromyogr Kinesiol* 24(5):652–665. doi:10.1016/j.jelekin.2014.06.002.
- Access: abstract only (PMID 25066518). n = 14 M; EMG-driven 3D model (MODEL for spine load).

**[1.13] Aguilera-Castells J, Buscà B, Fort-Vanmeerhaeghe A, Montalvo AM, Peña J (2020).** Muscle activation in suspension training: a systematic review. *Sports Biomech* 19(1):55–75. doi:10.1080/14763141.2018.1472293.
- Access: abstract only (PMID 29902124). 18 studies.

### Table 1a. Hand (strap) load as % body weight in rows
| Condition | Value | Conditions | Source | Grade |
|---|---|---|---|---|
| Straight-arm lean-back, 30° from vertical | 37.44 ± 1.45 % body mass (27.67 kg) | n = 40 M+F, static, feet under anchor | [1.1] abstract | MEASURED |
| … 45° from vertical | 52.88 ± 0.59 % (39.08 kg) | same | [1.1] abstract | MEASURED |
| … 60° from vertical | 68.08 ± 1.95 % (50.31 kg) | same | [1.1] abstract | MEASURED |
| … 75° from vertical | 79.38 ± 2.14 % (58.66 kg) | same | [1.1] abstract | MEASURED |
| Prediction (kg, x = body mass kg) at hanging point | 30°: y = 0.3879x + 0.7127; 45°: 0.52x + 0.7262; 60°: 0.6516x + 0.6773; 75°: 0.7368x + 2.520 | same; only valid for 2.26 m anchor | [1.1] secondary | MODEL (regression) |
| Moving feet 2 × 30.5 cm away from anchor | 30°: −5.7 %; 45°: −0.69 %; 60°: +3.91 %; 75°: +5.41 % change in strap force | same | [1.1] secondary | MEASURED |
| TRX row, body horizontal, feet on ground (FG), isometric @ 90° elbow | arms 69.49 ± 2.97 %BW (legs 30.50 ± 2.97) | n = 12 M | [1.2] full text | MEASURED |
| TRX row FG, isotonic | arms 73.38 ± 1.85 %BW | same | [1.2] | MEASURED |
| TRX row, feet suspended (FD), isometric | arms 73.33 ± 2.85 %BW | same | [1.2] | MEASURED |
| TRX row FD, isotonic | arms 75.69 ± 3.04 %BW | same | [1.2] | MEASURED |
| Strap force as % lying-barbell-row 1RM | FG isom 66.5 ± 5.3; FG isot 70.5 ± 5.9; FD isom 70.19 ± 4.6; FD isot 72.64 ± 3.8 %1RM | 1RM 88.75 ± 13.28 kg (estimated) | [1.2] | MEASURED / 1RM estimated |
| Suspension back-row: strap length ↑ → GRF ↓, body inclination ↓; elbow flexed > extended GRF | direction only | n = 30 | [1.3] abstract | MEASURED (qualitative) |
| Horizontal body, feet on floor, statics | hand load ≈ (CM distance from feet)/(hand distance from feet) × BW; ≈ 0.6–0.7 BW with hands over the chest | rigid body, de Leva CM | — | INFERENCE (statics; consistent with [1.2] 69–73 %BW) |

### Table 1b. Row EMG (and row vs pull-up)
| Comparison | Value | Conditions | Source | Grade |
|---|---|---|---|---|
| Bent-knee inverted row, Smith bar vs TRX: LD | 99.3 ± 53.3 vs 101.6 ± 46.5 %MVC (ns) | n = 15, feet flat, knees 90° | [1.4] full text | MEASURED |
| … middle trapezius | 98.6 ± 35.6 vs 98.4 ± 54.2 %MVC (ns) | same | [1.4] | MEASURED |
| … posterior deltoid | 98.6 ± 26.8 vs 103.4 ± 35.7 %MVC (ns) | same | [1.4] | MEASURED |
| … biceps brachii | 76.7 ± 19.1 vs 67.9 ± 20.1 %MVC (TRX lower, p < 0.05) | same | [1.4] | MEASURED |
| TRX row (body horizontal) middle trapezius, isometric FG / FD / lying barbell row | 67.14 ± 8.57 / 53.22 ± 12.1 / 48.14 ± 13.8 %MVIC | n = 12 M | [1.2] | MEASURED |
| … biceps isometric FG / FD / barbell | 24.54 ± 9.7 / 27.75 ± 15.34 / 28.29 ± 16.56 %MVIC | same | [1.2] | MEASURED |
| … isotonic MT FG / FD / barbell | 67.64 ± 19.97 / 61.13 ± 8.5 / 59.88 ± 20.7 %MVIC | same | [1.2] | MEASURED |
| … isotonic BB FG / FD / barbell | 33.27 ± 8.7 / 28.86 ± 10.06 / 30.51 ± 11.41 %MVIC | same | [1.2] | MEASURED |
| Inverted row (portable pull-up device), 4 grip/leg conditions | BB, LD, lower trap, PD "very high" (>61 %MVIC peak) in all; UT, MT, multifidus 41–60 %; RA, longissimus 21–40 %; supinated vs pronated changed LD (p = 0.001); single vs double leg: no difference | n = 26 | [1.6] abstract | MEASURED |
| Inverted row: trunk stabilisers | RA & EO 34–40 %MVIC; longissimus & multifidus 54–66 %MVIC; UT/LT ratio 1.6–2.2 | n = 26 | [1.7] abstract | MEASURED |
| Suspension low row | 40–60 %MVIC only in MT, LD, PD | n = 28 | [1.8] abstract | MEASURED |
| Suspension high row / horizontal-abduction row | UT, MT, LT, PD > 60 %MVIC | same | [1.8] abstract | MEASURED |
| Grip: supinated vs pronated (TRX and bar) | supinated ↓ PD and MT, ↑ BB (SR-sup highest BB); LD lowest in bar-supinated | n = 20 | [1.5] abstract | MEASURED (qualitative) |
| Suspension vs floor/bar row | ST row ↑ middle deltoid (p = 0.016), obliques (p = 0.027) | n = 25 | [1.9] abstract | MEASURED (qualitative) |
| Systematic review | suspension > traditional for push-up, bridge, hamstring curl, **except the inverted row** | 18 studies | [1.13] abstract | MEASURED (review) |
| Inverted row vs bent-over row vs 1-arm cable row | inverted row: highest LD, upper back, hip-extensor activation and lowest lumbar load | n = 7 M | [1.10] abstract | MEASURED + MODEL (spine load) |
| Isometric inverted row vs body lifting / trunk extension | inverted row highest medial-LD %MVIC | n = 16 M | [1.11] abstract | MEASURED |
| Pull-up / chin-up vs other pulling tasks | chin-up and pull-up "created the highest spine load as they required the highest muscle activation"; suspension straps altered pulling EMG less than in pushing | n = 14 M | [1.12] abstract | MODEL (EMG-driven) |
| Direct row-vs-pull-up EMG in the same subjects with %MVIC numbers | — | **Not found** (McGill 2014 has it but abstract gives no numbers) | — | gap |

Caveats:
- The only true load-vs-angle curve for straight-arm rows is [1.1] (dial dynamometer, angle from vertical). [1.2] gives one angle (horizontal) with load cells. No study maps **feet-elevated** rows (feet higher than hands) to %BW; [1.2] FD (feet in straps at hand height) is the closest.
- INFERENCE: for a rigid body pivoting at the feet with a near-vertical strap, hand load ≈ k · sin(angle from vertical) · BW. Fitting [1.1] gives k ≈ 0.75 (30°) to 0.82 (75°), i.e. roughly the CM-height / hand-height ratio. Consistent with statics, not proof of it.

---

## 2. Pull-up vs chin-up vs neutral grip; bar vs straps/rings; wide vs narrow; kipping

### Sources
**[2.1] Youdas JW, Amundson CL, Cicero KS, Hahn JJ, Harezlak DT, Hollman JH (2010).** Surface electromyographic activation patterns and elbow joint motion during a pull-up, chin-up, or Perfect-Pullup™ rotational exercise. *J Strength Cond Res* 24(12):3404–3414. doi:10.1519/JSC.0b013e3181f1598c.
- Access: abstract only (PMID 21068680). n = 25 (21 M 24.9 ± 2.4 y; 4 F); EMG normalised to peak of MVIC trial; Vicon elbow kinematics.

**[2.2] Dickie JA, Faulkner JA, Barnes MJ, Lark SD (2017).** Electromyographic analysis of muscle activation during pull-up variations. *J Electromyogr Kinesiol* 32:30–36. doi:10.1016/j.jelekin.2016.11.004.
- Access: abstract only (PMID 28011412). n = 19 strength-trained M (81.3 ± 11.3 kg); 8 muscles; %MVIC; supinated / pronated / neutral / rope.

**[2.3] Snarr RL, Hallmark AV, Casey JC, Esco MR (2017).** Electromyographical comparison of a traditional, suspension device, and towel pull-up. *J Hum Kinet* 58:5–13. doi:10.1515/hukin-2017-0068.
- Access: full text (PMC5548150 via NCBI efetch).
- Conditions: n = 15 resistance-trained (13 M, 80.4 ± 10.4 kg; 2 F); pronated grip at 1.5 × biacromial width; 3 reps; %MVC (Konrad protocols). "Suspension device" = strap handles (closest available proxy for rings).

**[2.4] Urbanczyk CA, Prinold JAI, Reilly P, Bull AMJ (2020).** Avoiding high-risk rotator cuff loading: muscle force during three pull-up techniques. *Scand J Med Sci Sports* 30(11):2205–2214. doi:10.1111/sms.13780.
- Access: full text (open-access PDF from Imperial Spiral: https://spiral.imperial.ac.uk/bitstreams/58384617-4549-4b9c-afdd-62abc1b0006e/download).
- Conditions: n = 11 M, >3 y pull-up training, 26.8 ± 2.4 y, 1.80 ± 0.06 m; force platform under a free-standing frame (1000 Hz) + Vicon 200 Hz; knees flexed 90°; concentric phase only; UK National Shoulder Model, sum-of-squared-stress optimisation with **no upper bound on muscle strength** (model would not converge otherwise). Hand forces assumed perpendicular to bar and equal L/R.
- Caveat: muscle-force magnitudes are only in figures (not tabulated); model outputs, not measurements.

**[2.5] Prinold JA, Bull AM (2016).** Scapula kinematics of pull-up techniques: avoiding impingement risk with training changes. *J Sci Med Sport* 19(8):629–635. doi:10.1016/j.jsams.2015.08.002.
- Access: full text (PMC4916995). Same lab set-up, n = 11 (26.8 ± 2.4 y), >3 y pull-up training; scapula tracker; hand force from force plate (half of vertical force per hand, normalised to BW). Peak hand-force values shown only in a figure.

**[2.6] Pouly T, Garcia A, Valgalier A, Herbaut A, Vigouroux L (2026).** Effects of grip width and angle on sEMG, joint kinematics and moments during pull-ups. *Sports Biomech* (online ahead of print 28 Oct 2026), 1–19. doi:10.1080/14763141.2026.2743113.
- Access: abstract only (PMID 42950064). n = 21 M; 3 hand angles (0°, 15°, 30°) × widths (shoulder width; 40/45/50 % of "metacarpal span"); bar force + whole-body kinematics; OpenSim shoulder moments.

**[2.7] Emerson T, Frerichs H, Dansby A, Bruenger AJ (2014).** Measurement of peak force experienced by males during assisted and unassisted pull-ups. *ISBS Conference Proceedings Archive*, 32nd Int. Conf. Biomechanics in Sports (2014), pp. 633–636.
- Access: full text. https://ojs.ub.uni-konstanz.de/cpa/article/view/6016 (PDF https://ojs.ub.uni-konstanz.de/cpa/article/download/6016/5497).
- Conditions: n = 25 recreationally active M (88 ± 14 kg); 13 could do 10 unassisted reps, 12 used feet-on-spotter assistance; 10 reps pronated + 10 supinated, self-selected width and tempo (~1.9 s/rep), no kipping; bar mounted on a force plate, 2000 Hz, 20 Hz low-pass; **peak** force per rep / BW.
- Caveat: conference paper; peak includes inertial (acceleration) force; assistance not quantified.

**[2.8] Hong D-M (1984).** Fatigue related changes in the body motion and force application during the performance of consecutive chin-ups. MSc thesis, North Texas State University. https://digital.library.unt.edu/ark:/67531/metadc501167
- Access: secondary — text of the thesis shown via search tool (UNT digital library page); I did not open the scan myself.
- Conditions: n = 20 untrained M (147.96 ± 16.12 lb); strain-gauged split bar measuring each hand; chin-ups to exhaustion; values for 2nd and last rep, lb per lb BW.

**[2.9] Dinunzio C, Porter N, Van Scoy J, Cordice D, McCulloch RS (2019).** Alterations in kinematics and muscle activation patterns with the addition of a kipping action during a pull-up activity. *Sports Biomech* 18(6):622–635. doi:10.1080/14763141.2018.1452971.
- Access: abstract only (PMID 29768093). n = 11 athletes.

**[2.10] Doma K, Deakin GB, Ness KF (2013).** Kinematic and electromyographic comparisons between chin-ups and lat-pull down exercises. *Sports Biomech* 12(3):302–313. doi:10.1080/14763141.2012.760204.
- Access: abstract only (PMID 24245055). n not stated in abstract.

**[2.11] Ortega-Rodríguez R, Feriche B, Almeida F, Bonitch-Góngora J, Padial P (2021).** Effect of the pronated pull-up grip width on performance and power-force-velocity profile. *Res Q Exerc Sport* 92(4):651–658. doi:10.1080/02701367.2020.1762835.
- Access: abstract only (PMID 32669057). n = 14 trained M.

**[2.12] Muñoz-López M, Marchante D, Cano-Ruiz MA, Chicharro JL, Balsalobre-Fernández C (2017).** Load-, force-, and power-velocity relationships in the prone pull-up exercise. *Int J Sports Physiol Perform* 12(9):1249–1255. doi:10.1123/ijspp.2016-0657.
- Access: abstract only (PMID 28253041). n = 82 resistance-trained M; linear transducer.

**[2.13] Vigouroux L, Devise M, Cartier T, Aubert C, Berton E (2019).** Performing pull-ups with small climbing holds influences grip and biomechanical arm action. *J Sports Sci* 37(8):886–894. doi:10.1080/02640414.2018.1532546.
- Access: abstract only (PMID 30326778). Force platform; climbers.

### Table 2a. External load (hand/bar force) in pull-ups
| Item | Value | Conditions | Source | Grade |
|---|---|---|---|---|
| Peak bar force, unassisted, pronated / supinated | 148 % / 154 % BW (mean 151 %); grip difference ns (p = 0.158); rep 1 (from dead hang) lower than reps 2–10 (p < .001) | n = 13 M, 10-rep sets, self-paced | [2.7] full text | MEASURED |
| Peak bar force, feet-assisted (spotter) | 114 % (pronated) / 115 % (supinated) BW | n = 12 M | [2.7] | MEASURED |
| Static dead hang / slow constant-velocity pull | = 100 % BW total, ≈ 50 % BW per hand if symmetric | statics | — | INFERENCE |
| Chin-up per-hand max vertical force, 2nd rep | dominant 0.753, non-dominant 0.677 lb/lb BW; average 0.630 / 0.564 | n = 20 untrained M, split instrumented bar | [2.8] secondary | MEASURED |
| … last rep before failure | dominant 0.689, non-dominant 0.651 (max); dominant > non-dominant p = .016 | same | [2.8] secondary | MEASURED |
| Within-subject SD of per-hand force | < 5 % BW (front, wide, reverse grips) | n = 11 M | [2.5] full text | MEASURED |
| Lateral (horizontal) hand forces on an instrumented bar | "on average only 0.06 % of body weight" (as cited by Urbanczyk from their ref 17) | — | [2.4] secondary | MEASURED (cited) |
| Pull-up 1RM (body + added load) | 1.5 ± 0.34 × body mass | n = 82 resistance-trained M | [2.12] abstract | MEASURED |
| Load maximising mean propulsive power | 71.0 ± 6.6 % 1RM | same | [2.12] | MEASURED |
| Grip width biacromial vs self-selected (+20.04 %) | no difference in 1RM (p = .954), reps to failure (p = .117) or F-v profile | n = 14 trained M | [2.11] abstract | MEASURED |
| Wide grip (50 % metacarpal span) vs shoulder width | shoulder net joint moment +7 % | n = 21 M | [2.6] abstract | MODEL (OpenSim) |
| Small climbing holds (22→10 mm) vs bar | reps, max power, mechanical work fall with hold size; large hold ≈ bar | climbers | [2.13] abstract | MEASURED (qualitative) |

### Table 2b. Pull-up family EMG and model muscle loads
| Comparison | Value | Conditions | Source | Grade |
|---|---|---|---|---|
| Pull-up / chin-up / rotating handles: mean EMG ranges | LD 117–130; BB 78–96; infraspinatus 71–79; lower trap 45–56; pec major 44–57; erector spinae 39–41; ext. oblique 31–35 %MVIC | n = 25 | [2.1] abstract | MEASURED |
| Chin-up vs pull-up | chin-up ↑ pec major and BB; pull-up ↑ lower trapezius (p < .05) | same | [2.1] | MEASURED |
| Elbow ROM pull-up / chin-up / rotating | 93.4 ± 14.6° / 100.6 ± 14.5° / 99.8 ± 11.7° | same | [2.1] | MEASURED |
| Activation order | lower trap & pec major initiate; BB & LD complete | same | [2.1] | MEASURED |
| Pronated vs neutral: middle trapezius | peak 60.1 ± 22.5 vs 37.1 ± 13.1 %MVIC (p = .004, d = 1.19); ARV 48.0 ± 21.2 vs 27.4 ± 10.7 (p = .001) | n = 19 trained M | [2.2] abstract | MEASURED |
| Supinated / pronated / neutral / rope overall | "similar" shoulder-arm-forearm EMG across grips; concentric > eccentric ARV for brachioradialis, BB, pec major (p < .01) | same | [2.2] | MEASURED |
| Bar vs strap (suspension) vs towel pull-up: LD | 79.82 ± 21.95 / 83.76 ± 18.14 / 85.34 ± 19.78 %MVC (ns) | n = 15, pronated 1.5 × biacromial | [2.3] full text | MEASURED |
| … BB | 43.93 ± 13.94 / 45.80 ± 16.33 / 41.42 ± 17.40 (ns) | same | [2.3] | MEASURED |
| … middle trapezius | 60.52 ± 18.06 / 55.21 ± 15.13 / 51.00 ± 14.22 (towel < bar, p < .05) | same | [2.3] | MEASURED |
| … posterior deltoid | 106.09 ± 69.64 / 102.48 ± 61.44 / 100.94 ± 61.04 (ns) | same | [2.3] | MEASURED |
| Rotator-cuff share of total GH muscle stress | reverse (supinated) 30 %, front (pronated) 25 %, wide 20 % (p < .05 / < .01) | n = 11 M, concentric phase | [2.4] full text | MODEL (UKNSM) |
| Wide vs others | higher share of stress in trapezius + LD + rhomboid major (p < .01); LD relatively more active | same | [2.4] | MODEL |
| Front (pronated, narrower) | favours biceps and brachialis (p < .02) | same | [2.4] | MODEL |
| Reverse (supinated) | mean muscle force higher for all muscles except subscapularis, brachialis, triceps; biceps force **lower** than front/wide (p < .005); peak pec major higher (p < .0003) | same | [2.4] | MODEL |
| Impingement-risk posture (120° elevation, 90° abduction, 45° ER) | occurs ≈ 20–60 % of the pull-up, when supraspinatus is most active | same | [2.4] (citing ref 38) | MODEL / INFERENCE by authors |
| Kinematics by grip | reverse: extreme GH internal–external rotation, large deviation from scapular plane; wide: reduced pro/retraction range | n = 11 | [2.5] full text | MEASURED |
| Grip width & hand angle | wide (50 %) + 30° angle: pec major and rectus abdominis +14 / +15 %MVIC; 0° angle: infraspinatus, lower trap, LD up to 60 %MVIC | n = 21 M | [2.6] abstract | MEASURED |
| Chin-up vs lat pull-down | chin-up ↑ BB and erector spinae EMG in concentric phase (p < .05) | — | [2.10] abstract | MEASURED |
| Kipping vs strict pull-up | max hip angle +48.8 ± 6.8°, knee +56.5 ± 11.3°; RA +28.7 ± 4.7, EO +21.8 ± 4.1, iliopsoas +26.1 ± 5.5, TFL +13.5 ± 2.3 %MVIC; biceps −26.7 ± 0.6 %MVIC | n = 11 | [2.9] abstract | MEASURED |
| Rings vs bar pull-up (true gymnastic rings) | — | **No study found**; strap-handle data [2.3] is the proxy | — | gap |
| False-grip pull-up | — | **No study found** | — | gap |

Caveats:
- Bar-force data are few and simple: one conference paper (peak force, n = 13) and a 1984 thesis (secondary). No peer-reviewed study tabulates per-hand force-time curves or elbow/shoulder net joint moments **with numbers** for pull-ups; Pouly 2026 [2.6] and Urbanczyk 2020 [2.4] have them but only in figures or behind a paywall.
- The >100 %MVIC LD values in [2.1] show the MVIC reference was submaximal for LD.

---

## 3. Muscle-up (bar and rings)

### Sources
**[3.1] Walker CW, Bruenger AJ, Tucker WS, Lee HR (2023).** Comparison of muscle activity during a ring muscle up and a bar muscle up. *Int J Exerc Sci* 16(1):1451–1460. doi:10.70252/FJQL7859.
- Access: full text (PMC10824315; Table 2 numbers read from the journal PDF https://intjexersci.com/files/ijes/vol16/iss1/12.pdf).
- Conditions: n = 10 active M (27.6 ± 7.9 y); 5 reps each, randomised; middle 3 reps averaged; split into pull and push phases. EMG **normalised to the mean of a manual-muscle-test isometric effort** (authors say they could not guarantee it was a true MVIC) → values are ratios, not %MVIC; several ratios > 1. Both variants used a **kip** (authors flag this as a confounder). Rings performed with a false grip.
- Caveat: huge SDs (e.g., lower trap 4.32 ± 7.04), suggesting the MMT reference was unreliable for some muscles; do not compare these ratios with %MVIC elsewhere.

**[3.2] dos Santos Rocha JA, Pereira G, Kilipper R, Pereira J, Barsanulfo S, Castro FB, Passos RS, Oliveira AA, Pereira R (2020).** Influence of key-points of ring muscle-up execution on movement performance: a descriptive analysis. *Cent Eur J Sport Sci Med* 29(1):41–51. doi:10.18276/cej.2020.1-05.
- Access: full text PDF https://wnus.usz.edu.pl/cejssm/file/article/view/17635.pdf
- Conditions: **n = 1** former gymnast (26 y, 167 cm, 80 kg), 3 trials each of a gymnastics-style ("front uprise") vs CrossFit-style kipping RMU; 2D high-speed video, hip and ankle markers.

**[3.3] Matal MA, Barez F, Lee J, Wagner D (2013).** Factors contributing to spiral humerus fracture during muscle-up exercise. *Proc ASME IMECE2013*, Vol 3A: Biomedical and Biotechnology Engineering. doi:10.1115/IMECE2013-62643.
- Access: secondary — bibliographic data via Crossref API; numbers from the proceedings text shown via search tool (ASME page not openable, returned a stub). Treat as unverified.
- Conditions: single-case (first author's own humerus fracture); static postures of the ring muscle-up transition; analytical linkage model + AnyBody musculoskeletal simulation; inertia excluded.

### Table 3. Muscle-up
| Item | Value | Conditions | Source | Grade |
|---|---|---|---|---|
| Pull phase, bar vs ring (EMG / MMT ratio): upper trapezius | 0.45 ± 0.45 vs 0.63 ± 0.48 (ring > bar, p = .007) | n = 10 M, kipping | [3.1] | MEASURED |
| … biceps brachii | 0.30 ± 0.17 vs 0.55 ± 0.25 (main effect ring > bar, p < .001) | same | [3.1] | MEASURED |
| … forearm flexors | 0.77 ± 0.52 vs 1.05 ± 0.58 (p = .001) | same | [3.1] | MEASURED |
| … latissimus dorsi | 1.33 ± 1.46 vs 1.61 ± 1.28 (ns) | same | [3.1] | MEASURED |
| … pectoralis major | 3.37 ± 2.78 vs 3.75 ± 3.28 (ns) | same | [3.1] | MEASURED |
| … serratus anterior / lower trapezius | 0.41 ± 0.33 vs 0.64 ± 0.67 / 4.32 ± 7.04 vs 5.48 ± 8.17 (ns) | same | [3.1] | MEASURED |
| … triceps | 1.00 ± 0.55 vs 1.10 ± 0.46 | same | [3.1] | MEASURED |
| Push phase, bar vs ring: triceps | 1.12 ± 0.64 vs 1.7 ± 0.94 (ring > bar, p = .025) | same | [3.1] | MEASURED |
| … biceps | 0.12 ± 0.11 vs 0.39 ± 0.23 | same | [3.1] | MEASURED |
| … LD / pec major / serratus / upper trap / forearm flexors | 1.13 vs 1.23 / 3.72 vs 3.59 / 0.38 vs 0.67 / 0.31 vs 0.27 / 0.34 vs 0.34 (ns) | same | [3.1] | MEASURED |
| Gymnastics-style vs kipping-style RMU: time | gymnastics style 268.7 ms quicker | n = 1, 3 trials each | [3.2] | MEASURED |
| … hip path / ankle path | 309.2 ± 6.9 vs 308.8 ± 19.7 cm / 744.0 ± 6.6 vs 1040.1 ± 37.4 cm | same | [3.2] | MEASURED |
| … vertical hip amplitude | gymnastics style +14.7 cm | same | [3.2] | MEASURED |
| … hip peak velocity / mean velocity | 7.0 ± 1.0 vs 7.1 ± 0.6 m/s / 2.4 ± 0.1 vs 1.9 ± 0.2 m/s | same | [3.2] | MEASURED |
| … peak hip / ankle acceleration | hip 39.3 ± 2.6 vs 42.5 ± 9.7; ankle 49.2 ± 3.6 vs 58.6 ± 5.4 m/s² | same | [3.2] | MEASURED (a reported ankle mean velocity of 0.5 m/s for gymnastic style looks like a typo in the paper) |
| Humeral axial torque in transition postures | analytical 12.0–29.3 N·m; AnyBody joint reaction moments 13–38 N·m; net axial humeral torque 29.1–69.1 N·m vs ≈ 53 N·m minimum fracture torque cited from literature | 1 subject, static postures | [3.3] secondary | MODEL |
| Hand / ring-cable force-time curve, elbow and shoulder net joint moments through the transition | — | **No study found** | — | gap |

Caveats:
- Everything measured on the muscle-up is EMG (n = 10, non-standard normalisation) or kinematics of one athlete. Joint loading in the transition exists only as a single-case conference model of a fracture.
- INFERENCE: in the transition the shoulder sits at end-range extension with the elbow deeply flexed while supporting ≈ BW, the same posture family as the bottom of a dip / German hang; no study quantifies this.

---

## 4. Front lever (and front-lever rows)

### Sources
**[4.1] Montenegro Landeta FD (2026).** Biomecánica de la ejecución del front lever en deportistas amateurs avanzados de calistenia [Biomechanics of front lever execution in advanced amateur calisthenics athletes]. *Esprint Investigación* 5(2):712–728. doi:10.61347/ei.v5i2.432.
- Access: abstract only (via Crossref API record). **Narrative review, no new data.** Its own conclusion: the literature "did not allow determining the specific risk of the front lever" and kinematic, EMG and longitudinal studies are still needed. Useful only as confirmation that the gap is real.

**[4.2] Milosis DC, Dallas C, Patikas DA, Dallas G, Siatras T (2025).** Neuromuscular assessment of maximal shoulder flexion/extension torque development in male gymnasts. *Biomechanics* 5(3):49. doi:10.3390/biomechanics5030049.
- Access: full text (https://www.mdpi.com/2673-7078/5/3/49).
- Conditions: 13 competitive M gymnasts (19.6 ± 1.9 y; 66.54 ± 6.10 kg; 169.4 ± 6.3 cm) vs 13 M PE students (74.0 ± 8.7 kg). **Bilateral** isometric shoulder extension/flexion on a Humac Norm dynamometer, supine, elbows straight, overhand grip, shoulders at **45° flexion**; gravity-corrected; best of 3 × 6 s.
- Caveat: 45° flexion is not the front-lever shoulder angle (~90° flexion with arms vertical, body horizontal — INFERENCE); torque is the sum of both arms.

**[4.3] Milosis DC (2023).** Validity of gymnastics-specific assessment of neuromuscular function of shoulder flexor and extensor muscles to predict performance in gymnastics skills. *J Strength Cond Res* 37(3):652–660. doi:10.1519/JSC.0000000000004302.
- Access: abstract only (PMID 36165978). 15 competitive M gymnasts + 18 M students; isometric (45/90/135°) and isokinetic shoulder flexion-extension. The abstract does not name the skills tested.

**[4.4] de Leva P (1996)** — segment parameters (see `push_evidence.md` §8) used for the statics below.

### Table 4. Front lever
| Item | Value | Conditions | Source | Grade |
|---|---|---|---|---|
| Front-lever EMG (any muscle, any normalisation) | — | **No peer-reviewed study found** (PubMed, Europe PMC, Crossref title search, web search, Dec 2026) | — | gap |
| Front-lever hand/bar force or joint torque (measured or inverse dynamics) | — | **No study found** | — | gap |
| Bilateral isometric shoulder **extension** peak torque, gymnasts vs students | 272.60 ± 31.62 vs 211.89 ± 46.92 N·m; 4.11 ± 0.43 vs 2.84 ± 0.50 N·m/kg (p = .001) | 45° flexion, elbows straight | [4.2] full text | MEASURED |
| … shoulder **flexion** peak torque | 202.37 ± 38.74 vs 166.72 ± 38.22 N·m; 3.05 ± 0.59 vs 2.24 ± 0.44 N·m/kg | same | [4.2] | MEASURED |
| … extension RTD | 2683.56 ± 562.61 vs 2129.51 ± 758.57 N·m/s | same | [4.2] | MEASURED |
| Shoulder peak torque correlation with gymnastics skill score | r = 0.798 (p < .001); PT, NME and coactivation explained 64.4 % of variance | skills unspecified in abstract | [4.3] abstract | MEASURED |
| Static shoulder-extension moment required, **full** front lever | M ≈ 0.420 m × body weight (both shoulders) → 288.6 N·m for 70 kg; 274.3 N·m for the 66.54 kg gymnasts of [4.2] | rigid straight body horizontal, arms vertical (moment ≈ 0), CERV taken at shoulder level, foot CM 60 mm beyond ankle; de Leva male segments (stature 1.741 m), scale moment arm ∝ stature | [4.4] + statics | MODEL (statics on de Leva; my calculation) |
| … **tuck** front lever (thighs to chest, knees fully flexed) | M ≈ 0.226 m × BW = 0.54 × full lever (155 N·m for 70 kg) | same assumptions | [4.4] + statics | MODEL (my calculation) |
| Required full-lever moment vs measured gymnast extension PT | 274 N·m needed vs 272.6 N·m measured at 45° flexion (bilateral) — i.e. close to 100 % of isometric capacity at that angle | angle mismatch; gymnasts in [4.2] were not tested on the lever | [4.2] + [4.4] | INFERENCE |
| Back lever: required moment magnitude | same CM moment arm as front lever (mirror posture) but resisted by shoulder **flexors** at end-range extension; flexor PT in [4.2] is ~26 % lower than extensor PT | — | [4.2] + statics | INFERENCE |
| Front-lever rows / front-lever pull-ups | — | **No study found** | — | gap |

Caveats:
- No measured front-lever data of any kind exist in the indexed literature I could reach. All numbers above are statics on de Leva segment data (MODEL) or dynamometry at a different joint angle.
- **Warning — fabricated citation in the wild:** a fitness site (theworkoutmag.com front-lever guide) claims front-lever shoulder-extension demand ">80 % MVC" citing "Calatayud et al., 2015", PubMed 27942099. I checked PMID 27942099: it is a pentoxifylline sperm-motility study (*Niger Med J* 2016). Do not use that figure.

---

## 5. Back lever, German hang, skin-the-cat; end-range shoulder extension and biceps loading; ring injury epidemiology

### Sources — mechanics
**[5.1] Gramstad GG, Sears BW, Marra G (2010).** Variation of tension in the long head of the biceps tendon as a function of limb position with simulated biceps contraction. *Int J Shoulder Surg* 4(1):8–14. doi:10.4103/0973-6042.68411.
- Access: full text (PMC2940169). 6 fresh-frozen cadaver shoulders (49–76 y); force probe in the intra-articular long-head biceps tendon (LHBT); 30 passive positions, then 18 positions with 55 N applied to the LHBT. "Extension" = 60° horizontal abduction from scapular-plane elevation (not the sagittal hyperextension of a German hang). Tension magnitudes only in figures.

**[5.2] Phornphutkul C, Sripongsai R (2021).** Impact of shoulder, elbow and forearm position on biceps tendon excursion: a cadaveric study. *J Orthop Surg (Hong Kong)* 29(2):23094990211022675. doi:10.1177/23094990211022675.
- Access: abstract only (PMID 34121510). 12 cadaver forequarters; 55 N on distal biceps.

**[5.3] de Oliveira Silva A, Albuquerque Brandão MC, da Matta TT, de Oliveira LF (2026).** Biceps brachii regional shear modulus following elbow flexion exercises at different muscle lengths. *J Biomech* 195:113104. doi:10.1016/j.jbiomech.2025.113104.
- Access: abstract only (PMID 41385870). n = 18 resistance-trained M; shear-wave elastography; curls with shoulder at +45° / 0° / −45° (extension); 3 × 10 at 80 % 1RM.

**[5.4] Jukes C, Dirckx M, Bellringer S, Chaundy W, Phadnis J (2022).** Challenging the mechanism of distal biceps tendon rupture using a video analysis study. *Bone Jt Open* 3(10):826–831. doi:10.1302/2633-1462.310.BJO-2022-0123.R1.
- Access: full text (PMC9626872). 57 videos of distal biceps tendon rupture (DBTR) + 22 prospective patients.

**[5.5] Caraffa A, Cerulli G, Rizzo A, Buompadre V, Appoggetti S, Fortuna M (1996).** An arthroscopic and electromyographic study of painful shoulders in elite gymnasts. *Knee Surg Sports Traumatol Arthrosc* 4(1):39–42. doi:10.1007/BF01565996.
- Access: abstract only (PMID 8819062). EMG on 3 elite gymnasts on rings and parallel bars; club survey n = 13.

**[5.6] Brewin MA, Yeadon MR, Kerwin DG (2000).** Minimising peak forces at the shoulders during backward longswings on rings. *Hum Mov Sci* 19(5):717–736. doi:10.1016/S0167-9457(00)00033-6.
- Access: **secondary** — value quoted in Malíř et al. 2023 systematic review (*Sports* 11(3):50, PMC10059656, full text; see `push_evidence.md` [7.10]). Swing element, included only as an upper bound on ring shoulder loads.

**[5.7] Brewin MA, Kerwin DG (2003).** Indirect estimation of cable tension during gymnastic movements on rings. *Sports Eng* 6(3):177–185. doi:10.1007/BF02859894.
- Access: not read (bibliographic data via Crossref; described in Malíř 2023 as including a static "1/2 lever" and swings, 2 elite gymnasts). No numbers extracted.

### Sources — epidemiology
**[5.8] Gendre P, Boileau P (2021).** The injured shoulder in high-level male gymnasts, part 1: epidemiology and pathoanatomy of surgically treated lesions. *Orthop J Sports Med* 9(10):23259671211043449. doi:10.1177/23259671211043449.
- Access: full text (PMC8493315). 26 high-level M gymnasts, 30 operated shoulders, 1994–2014, single surgical centre (case series, level 4; no exposure denominator).

**[5.9] Takeuchi Y, Sugaya H, Takahashi N, Matsuki K, Tokai M, Morioka T, Ueda Y, Hoshika S (2020).** Superior labral injuries in elite gymnasts: symptoms, pathology, and outcomes after surgical repair. *Orthop J Sports Med* 8(7):2325967120935001. doi:10.1177/2325967120935001.
- Access: full text (PMC7361489). 27 shoulders (20 M, 3 F; 20 ± 2.5 y) with surgically treated SLAP lesions.

**[5.10] Trikha R, Greig DE, Shi BY, Schroeder GG, Chernoff DJ, Jones KJ, Kremen TJ Jr (2023).** Multicenter analysis of the epidemiology of injury patterns and return to sport in collegiate gymnasts. *Orthop J Sports Med* 11(2):23259671231154618. doi:10.1177/23259671231154618.
- Access: full text (PMC9969444). NCAA D-I Pac-12, 2017–2020, 673 gymnasts (145 M). No apparatus-level data.

**[5.11] Westermann RW, Giblin M, Vaske A, Grosso K, Wolf BR (2015).** Evaluation of men's and women's gymnastics injuries: a 10-year observational study. *Sports Health* 7(2):161–165. doi:10.1177/1941738114559705.
- Access: abstract only (PMID 25984262; apparatus limitation taken from the PMC4332645 text shown via search tool — secondary). Single NCAA institution, 2001–2011; authors state they could not determine the apparatus.

**[5.12] Ngo JK, Solis-Urra P, Sanchez-Martinez J (2021).** Injury profile among street workout practitioners. *Orthop J Sports Med* 9(6):2325967121990926. doi:10.1177/2325967121990926.
- Access: full text (PMC8209839). Online survey, n = 93; self-report.

**[5.13] Mohammad YS, Mehrab M, Weir A (2025).** Injury incidence and patterns among Dutch calisthenics athletes: a cross-sectional observational study. *J Sports Med Phys Fitness* 65(4):539–545. doi:10.23736/S0022-4707.24.16122-1.
- Access: abstract only (PMID 39652047). Online survey, n = 181 eligible.

**[5.14] Case reports of biceps rupture in gymnasts:** Del Pizzo W, Norwood LA, Jobe FW, Blazina ME, Fox JM (1978). Rupture of the biceps tendon in gymnastics: a case report. *Am J Sports Med* 6(5):283–286. doi:10.1177/036354657800600511 (no abstract; not read). Ferran NA, Sher D (2016). Bilateral primary repair of simultaneous bilateral distal biceps rupture. *Bull Hosp Jt Dis* 74(3):234–236, PMID 27620548 (abstract only; recreational gymnast; mechanism not in abstract).

**[5.15] Gerhardt C, Doyscher R, Boschert HP, Scheibel M (2014).** [The gymnastics shoulder]. *Orthopade* 43(3):230–235. doi:10.1007/s00132-013-2145-6. Access: abstract only (PMID 24604156; German article, English abstract). Narrative review.

### Table 5a. End-range extension / biceps mechanics
| Item | Value | Conditions | Source | Grade |
|---|---|---|---|---|
| Back-lever, German-hang, skin-the-cat EMG, hand force or joint moments | — | **No study found** | — | gap |
| Back-lever static moment | same CM moment arm as front lever (≈ 0.42 m × BW full, ≈ 0.23 m × BW tuck; Table 4), resisted by shoulder flexors in extension | statics on de Leva | Table 4 | MODEL (my calculation) |
| German hang static load on shoulders | ≈ 100 % BW through the hands (static hang), shoulder in maximal extension; moment depends on how far the CM lies from the vertical through the hands — not measured | — | — | INFERENCE |
| LHBT passive tension vs position | highest with glenohumeral extension + internal rotation, elbow extended, forearm pronated (p < .0001); external rotation raises tension in forward flexion; under a 55 N simulated contraction, tension did not differ by position (p = .1468) | 6 cadavers | [5.1] full text | MEASURED (cadaver) |
| LHBT excursion | greater with 30° abduction, elbow extension and pronation (p < .001) | 12 cadavers, 55 N | [5.2] abstract | MEASURED (cadaver) |
| Biceps passive stiffness vs shoulder angle | shear modulus rises from shoulder flexion → extension (−45°); after heavy curls in extension, distal long-head stiffness fell in 78.6 % of subjects (read by authors as possible damage) | n = 18 trained M | [5.3] abstract | MEASURED |
| Distal biceps rupture posture | 98 % forearm supinated; 89 % at 0–10° elbow flexion; 88 % isometric, 7 % eccentric, 5 % concentric; prospective patients 82 % supinated, 95 % near-extension | 57 videos (all M) + 22 patients | [5.4] full text | MEASURED (video) |
| … activity at rupture | deadlift 38 (67 %), curls 5 (9 %), calisthenics "planching" 5 (9 %), arm wrestling 4 (7 %), heavy objects 3 (5 %), boxing 2 (3 %) | same | [5.4] | MEASURED |
| Straight-arm supinated isometric holds (German hang with supinated grip, RTO, planche) share the rupture posture in [5.4] | — | — | INFERENCE |
| Rings suspension EMG | a "critical phase" with very low shoulder muscle activity during ring swings in suspension "leading to great articular stresses" (authors' interpretation) | n = 3 elite gymnasts | [5.5] abstract | MEASURED (qualitative) |
| Peak shoulder force, backward longswing on rings | 8.5 × BW (combined, both shoulders) | 1 elite gymnast, simulation + kinematics | [5.6] secondary | MODEL |

### Table 5b. Injury epidemiology relevant to rings / pulling
| Item | Value | Conditions | Source | Grade |
|---|---|---|---|---|
| Surgical shoulders by apparatus (traction in forced flexion-rotation, 27/30 = 90 %) | rings 12, horizontal bar 9, parallel bars 6; 16 forced flexion–internal rotation, 11 flexion–external rotation | 30 shoulders, 26 elite M | [5.8] full text | MEASURED (case series) |
| … static strength holds on rings | the remaining 3/30 shoulders: isometric contraction in strength-and-hold elements on rings (example pictured: iron cross) | same | [5.8] | MEASURED |
| … chronic overuse share | 18/30 (60 %); painful (cuff/biceps-anchor) 13 vs unstable (inferior capsulolabral) 17; LHB subluxation 1; type 2 SLAP 4, type 4 SLAP 1 in the unstable group | same | [5.8] | MEASURED |
| SLAP lesions: apparatus at symptom onset | rings 10/27 (37 %), horizontal/uneven bars 8 (30 %), parallel bars 3 (11 %), pommel 1 (4 %), floor/beam 1 (4 %), vault 0, chronic/other 4 (15 %) | 27 operated shoulders | [5.9] full text | MEASURED (case series) |
| … SLAP location | centre at 11:40 clockface in gymnasts vs 10:40 in baseball players (p < .001) — more anterior; apprehension in 48 % | 27 vs 65 shoulders | [5.9] | MEASURED |
| Elite club survey | 6/13 (46 %) gymnasts with shoulder pain; 4 of them acute onset during ring exercises in suspension | n = 13 | [5.5] abstract | MEASURED (survey) |
| NCAA D-I men: shoulder | 58/224 injury events (25.89 %); 29/145 men affected (20 %); RR vs women 1.99 (1.32–3.01) | 2017–2020, Pac-12 | [5.10] full text | MEASURED |
| NCAA D-I men: elbow/arm | 14/224 events (6.25 %); 12/145 men (8.28 %); RR 2.08 (1.05–4.13) | same | [5.10] | MEASURED |
| NCAA single institution, men | 8.78 injuries / 1000 athlete-exposures (64 M, 240 injuries); hand/wrist most common (24 %); apparatus not recorded | 2001–2011 | [5.11] | MEASURED |
| Street workout | 62.4 % injured in 12 months; shoulder 23.0 %; tendinopathy 31.0 % of injured; injured while doing muscle-ups 12.1 %, planche 12.1 %, front lever 10.3 %; on bar 50.0 %, rings 5.2 % | n = 93, survey | [5.12] full text | MEASURED (self-report) |
| Dutch calisthenics | 12-month injury incidence 59 %; shoulder 32 %, wrist 15 %, elbow 10 %, back 10 % | n = 181, survey | [5.13] abstract | MEASURED (self-report) |
| Gymnastics shoulder (review) | in "almost 30 %" of patients, shoulder pain or surgery prevents reaching national/international level; lesions mainly biceps anchor, LHB tendon, supraspinatus; rings singled out | narrative review | [5.15] abstract | secondary (review) |
| Distal biceps rupture incidence in gymnasts / on rings | — | **No rate found**; only 2 case reports [5.14] | — | gap |

Caveats:
- Gymnastics shoulder data come from surgical case series without exposure denominators; they show that rings and bars dominate the **operated** shoulders, not injury rates per hour on rings.
- Calisthenics/street-workout data are online self-report surveys.

---

## 6. Iron cross pull-outs / hang-to-cross / swing-to-cross

Static cross data (Dunlavy 2007, Lecocq 2025, Schärer 2021, Carrara 2016, Bernasconi 2004, Hübner & Schärer 2015) are already in `push_evidence.md` §7 / Table 7 and are **not repeated**; cite them from there (refs [7.1]–[7.15]). Only pulling-specific additions are listed here.

### Sources
**[6.1] Merz C, Aarts M, Lehmann T, Seemann-Sinn A, Pluk A, Naundorf F (2025; epub 2023).** Force requirement profiles for swing to strength hold elements on still rings in men's artistic gymnastics. *Sports Biomech* 24(4):938–952. doi:10.1080/14763141.2023.2185162 (= push_evidence [7.11]).
- Access: abstract only (PMID 36854680). Two force sensors on the cables of each ring, synchronised video. Eight elements including **kip to cross**, **uprise backward to cross**, **Honma to cross**. Medians reported in the abstract only for Honma-to-cross and back-kip-to-swallow.

**[6.2] Fujihara T (2023).** Real-time video and force analysis feedback system for learning strength skills on rings in men's artistic gymnastics. *Sports Biomech* 22(2):186–194. doi:10.1080/14763141.2021.2024873.
- Access: abstract only (PMID 35000554). Cable force transducers used to quantify spotting assistance; no numbers in abstract.

**[6.3] Bango B, Navandar A, Grande Rodríguez I, Quintana M (2017).** Evaluation of isometric force production in L-sit cross in still rings among elite male artistic gymnasts. *J Hum Sport Exerc* 12(2):257–266. doi:10.14198/jhse.2017.122.02.
- Access: secondary (summary in Malíř 2023, PMC10059656). n = 20 elite M (68.53 ± 6.99 kg); force platforms.

### Table 6. Pulling into the cross
| Item | Value | Conditions | Source | Grade |
|---|---|---|---|---|
| Honma (swing) to cross: cable force | median Fmax 120.4 % BW, Fmin 109.8 % BW, time over hold force 882 ms, RFD 143.93 % BW/s, impulse 9.85 % BW·s | elite M, cable sensors | [6.1] abstract | MEASURED |
| Back kip to swallow | Fmax 102.3 % BW, RFD 34.99 % BW/s, impulse 0.84 % BW·s (lowest of 8) | same | [6.1] abstract | MEASURED |
| Kip to cross; uprise backward to cross | measured but **values not in abstract** | same | [6.1] | gap (paywall) |
| L-sit cross isometric force, performers vs non-performers | large difference, p < .001, d = 1.6 (normalised max and mean force; values not quoted in the review) | n = 20 elite M | [6.3] secondary | MEASURED |
| Static cross hold (for reference) | total arm force ≈ BW in performers (Dunlavy); maximal isometric cross force 67.9 ± 14.2 % BW across 52 gymnasts (Lecocq); cable forces ≈ 356 / 326 N in one Olympic champion (Carrara) | see push_evidence Table 7 | push [7.4], [7.6], [7.9] | MEASURED |
| Slow pull from hang (straight arms) up into cross / cross pull-outs; ring force or shoulder adduction moment vs angle | — | **No study found** | — | gap |
| Shoulder adduction moment in the cross | statics: each hand carries ≈ BW/2 vertically; with the arm horizontal the moment about each shoulder ≈ (BW/2) × hand-to-shoulder distance (≈ arm length) | rigid, symmetric, no horizontal ring force | — | INFERENCE (statics) |

Caveat: the only dynamic data on entering the cross are swing entries (Merz), where peak cable force exceeds BW by ~20 %. Strength-only "pull to cross" from a hang has no published kinetics.

---

## 7. One-arm chin-up / one-arm pull-up and weighted pull-ups

### Sources
**[7.1] Sas-Nowosielski K, Kandzia K (2022).** Acute effects of post-activation performance enhancement of 5RM weighted pull-ups and one arm pull-ups on specific upper body climbing performance. *J Hum Kinet* 84:206–215. doi:10.2478/hukin-2022-0097.
- Access: full text (PMC9679189). 24 advanced climbers (30.9 ± 7.2 y; 65.0 ± 9.6 kg; IRCRA red-point 22.0 ± 4.0). One-arm pull-ups as a conditioning stimulus; **only 2 participants could do 4–5 unassisted one-arm reps**; the rest used an elastic band set for 3–5RM per arm. Outcome = Power Slap test, not pull-up force.

**[7.2] Kozin S, Safronov D, Kozina Z, Kniaz H, Proskurnia O, Prontenko K, Lahno O, Goncharenko V, Kholodniy A (2020).** Comparative biomechanical characteristics of one-arm hang in climbing for beginners and qualified athletes. *Acta Bioeng Biomech* 22(1):57–66 (journal PDF pages 57–67). doi:10.37190/ABB-01440-2019-03.
- Access: abstract only (PMID 32307465). 20 elite + 20 beginner M climbers; 2D video (Kinovea). A **hang**, not a pull.
- Related angle values (secondary, from Kozin SV 2019, *Health Sport Rehabil* 5(1):25–35, doi:10.34142/HSR.2019.05.01.03, abstract text seen via search tool): shoulder–shoulder-girdle angle 146° (beginner model) vs 97° (qualified); lumbar spine to vertical 11° vs 28°.

**[7.3] Muñoz-López et al. (2017)** — see [2.12]: pull-up 1RM 1.5 ± 0.34 × body mass (n = 82 resistance-trained M).

**[7.4] Lawson ED, Cottrell GT (2026).** Factors related to weighted pull-up performance in Canadian recreational to competitive calisthenics athletes. *SportRxiv* preprint. doi:10.51224/SportRxiv.902.
- Access: full text PDF (https://sportrxiv.org/index.php/server/preprint/download/902/2213). **Not peer reviewed.** n = 30 M calisthenics athletes (26 ± 5.2 y; 75.5 ± 10.85 kg; 4.3 ± 2.7 y training); 1RM weighted pull-up + mean velocity (linear transducer).

### Table 7. One-arm and weighted pulling
| Item | Value | Conditions | Source | Grade |
|---|---|---|---|---|
| One-arm pull-up / chin-up hand force, EMG or joint moments | — | **No study found** | — | gap |
| Relationship between weighted pull-up 1RM and one-arm chin-up ability | — | **No study found** (searched PubMed, Europe PMC, Crossref, web) | — | gap |
| Prevalence of unassisted one-arm pull-ups among advanced climbers | 2 / 24 could perform 4–5 reps | convenience sample | [7.1] | MEASURED (descriptive) |
| PAPE: 5RM weighted pull-up vs one-arm (assisted) pull-up | Power Slap force 823.9 ± 114.4 → 896.7 ± 135.4 N after 5RM weighted (p < .001, moderate ES); one-arm condition: distance 86.9 ± 6.8 → 89.8 ± 7.3 cm (p = .001, small), power 577.0 → 587.7 W (ns) | n = 18 (5RM) / 14 (one-arm) | [7.1] full text | MEASURED |
| One-arm hang posture, beginners vs qualified climbers | significant differences (p < .001) in shoulder–clavicle angle and spine-to-vertical angle; beginners "hang on ligaments" (authors' interpretation) | 20 + 20 M | [7.2] abstract | MEASURED (2D video) |
| Pull-up 1RM, resistance-trained men | 1.5 ± 0.34 × body mass (total system) | n = 82 | [2.12] abstract | MEASURED |
| Weighted pull-up 1RM, calisthenics athletes | added load 48.63 ± 12.9 kg (32.5–70); total (BW + load) 124.2 ± 16.7 kg (96.6–152.4) | n = 30 M, 75.5 kg | [7.4] preprint | MEASURED |
| … ratio of mean total 1RM to mean BW | ≈ 1.65 | ratio of means, not mean of ratios | [7.4] | INFERENCE (arithmetic) |
| … mean velocity at 1RM / 80 % 1RM / bodyweight | 0.35 ± 0.11 / 0.67 ± 0.09 / 0.91 ± 0.15 m/s | same | [7.4] | MEASURED |
| Static one-arm hang or slow one-arm pull | hand force ≈ 100 % BW on one hand (vs ≈ 50 % per hand in two-arm); requires total-system pull ≥ 2 × the per-arm load of a bodyweight pull-up | statics | — | INFERENCE |
| "Weighted pull-up +X % BW predicts one-arm chin-up" thresholds seen in coaching sources | — | not supported by any study found; do not encode as evidence | — | INFERENCE / opinion only |

Caveat: one-arm work in the literature is limited to a climbing PAPE study and one-arm **hang** kinematics. The weighted-pull-up dataset in calisthenics athletes is a non-peer-reviewed preprint.

---

## 8. Body-segment inertial parameters

Use de Leva P (1996). Adjustments to Zatsiorsky-Seluyanov's segment inertia parameters. *J Biomech* 29(9):1223–1230. doi:10.1016/0021-9290(95)00178-6 — Tables 8a/8b and caveats in `push_evidence.md` §8. Not redone here. The front-lever / back-lever moments in Table 4 were computed from the male columns of those tables.

---

## Gaps (no evidence found in this audit)

**Rows**
1. No force-plate/load-cell curve of hand load vs body angle for **bar or ring** inverted rows; only TRX straps ([1.1] dial dynamometer, straight-arm; [1.2] one angle). No data for **feet-elevated** rows (feet above hands).
2. No same-subject %MVIC comparison of inverted row vs pull-up with numbers (McGill 2014 abstract gives none).

**Pull-ups**
3. No peer-reviewed tabulated per-hand force-time curve or elbow/shoulder net joint moments for pull-ups; Urbanczyk 2020 and Pouly 2026 have model outputs only in figures / behind a paywall. Peak bar force rests on one conference paper (151 % BW) and a 1984 thesis (secondary).
4. No EMG or kinetics for pull-ups on **gymnastic rings** (strap handles are the only proxy), no **false-grip** study, no ring **neutral vs supinated vs pronated** comparison.
5. Kipping: EMG/kinematics only (Dinunzio 2019); no hand-force or shoulder-load data for kipping or butterfly pull-ups.

**Muscle-up**
6. No hand/cable force, no joint moments, no strict (non-kipping) muscle-up EMG; EMG study used a non-MVIC normalisation and kipping in both variants. Joint loading in the transition exists only as a single-case ASME conference model (secondary).

**Levers**
7. Front lever: no EMG, no force, no inverse dynamics, no injury rate. Back lever, German hang, skin-the-cat: nothing measured. All lever moments in this file are statics on de Leva (MODEL, my calculation).
8. No shoulder extension/flexion torque-angle curves measured at the **lever angles** (~90° flexion for front lever, maximal extension for back lever/German hang) in calisthenics athletes; Milosis 2025 tested 45° flexion only.
9. No measured strain/tension for the biceps long head or anterior capsule in **sagittal hyperextension under body-weight load**; cadaver work (Gramstad 2010) uses horizontal-abduction "extension" and 55 N loads.

**Rings injury**
10. No exposure-based injury **rate** for rings (per 1000 h or per AE): data are surgical case series (Gendre 2021, Takeuchi 2020) and NCAA databases without apparatus coding.
11. No incidence of distal biceps rupture in gymnasts or calisthenics athletes; only two case reports and a video series (5/57 ruptures during a calisthenics planche).

**Cross / one-arm**
12. No kinetics for strength-only pulls from hang into the iron cross or cross pull-outs; kip-to-cross and uprise-to-cross values exist (Merz) but are not in the abstract.
13. One-arm chin-up / pull-up: no force, EMG or joint-moment data; **no study relating weighted pull-up 1RM to one-arm chin-up ability** (as expected).

**Population**
14. Almost all samples are young men; women appear only as minorities in a few EMG studies (Youdas, Snarr, Melrose). No data on tendon adaptation (imaging) specific to ring or lever training were found in this pass.

**Integrity notes**
- A widely copied front-lever figure (">80 % MVC", "Calatayud et al. 2015", PMID 27942099) is a fabricated/misattributed citation — PMID 27942099 is a sperm-motility study.
- Items marked "secondary" (Melrose & Dawes table values, Hong 1984 thesis, Matal 2013 ASME model, Brewin 2000 8.5 BW, Bango 2017, Kozin 2019 angles) should be re-verified against the primary PDF before shipping as app constants.
