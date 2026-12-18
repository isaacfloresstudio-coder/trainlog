"""Writes the website's TrainLog load-table page from the exported data.

    python tools/make_load_table_page.py <studio-website repo>

Copies docs/audit/history/<ver>.json and changes_<ver>.json into
public/apps/trainlog/load-table/ and writes index.html there, using the TrainLog app page's
header and footer so the page matches the site."""
import json
import pathlib
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SITE = pathlib.Path(sys.argv[1])
ver = [l for l in (ROOT / "project.godot").read_text(encoding="utf-8").splitlines() if l.startswith("config/version=")][0].split('"')[1]
hist = ROOT / "docs/audit/history"
out = SITE / "public/apps/trainlog/load-table"
out.mkdir(parents=True, exist_ok=True)
for f in hist.glob("*.json"):
    shutil.copy(f, out / ("data-" + f.name))
app = (SITE / "public/apps/trainlog/index.html").read_text(encoding="utf-8")
head = app[: app.index('<main id="main">')]
foot = app[app.index("</main>"):]
head = head.replace("<title>TrainLog — Isaac Flores Studio</title>", "<title>TrainLog exercise load table — Isaac Flores Studio</title>")
head = head.replace('content="A plain-text workout notebook. Write a session the way you would on paper, and the margins add up totals, compare with last time and mark new bests."',
                    'content="Every built-in TrainLog exercise: which muscles and tendons it loads, its progression ladder and rank, and what changed between versions, with the evidence behind each number."')

main = r'''<main id="main" class="lt">
<style>
.lt{--ink:#211810;--paper:#f0dfb5;--paper2:#fbf1d6;--walnut:#68452f;--night:#2f2124;--gold:#d2a35e;--muted:#7a6650;--line:#d9c79c}
.lt .wrap{max-width:1500px}
.lt .px{font-family:"Press Start 2P",monospace;font-size:10px;letter-spacing:.5px}
.lt .bar{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin:14px 0 10px}
.lt .chip2{background:var(--paper);border:2px solid var(--ink);padding:7px 10px;cursor:pointer;font-family:"Press Start 2P",monospace;font-size:9px;color:var(--ink)}
.lt .chip2.on{background:var(--gold)}
.lt input[type=search]{border:2px solid var(--ink);padding:7px 9px;background:var(--paper2);font:inherit;width:230px}
.lt .legend{display:flex;gap:4px;align-items:center;font-size:13px;margin-left:auto}
.lt .legend i{display:inline-block;width:22px;height:14px;border:1px solid var(--ink)}
.lt .tablebox{overflow:auto;max-height:75vh;border:2px solid var(--ink);background:var(--paper2)}
.lt table{border-collapse:separate;border-spacing:0;font-size:13px}
.lt th,.lt td{border-right:1px solid var(--line);border-bottom:1px solid var(--line);padding:0}
.lt thead th{position:sticky;top:0;background:var(--paper);z-index:2}
.lt thead tr.reg th{height:24px;font-family:"Press Start 2P",monospace;font-size:8px;text-align:center;border-bottom:2px solid var(--ink);background:var(--gold)}
.lt thead tr.col th{top:24px;height:132px;vertical-align:bottom;min-width:30px}
.lt thead tr.col th div{writing-mode:vertical-rl;transform:rotate(180deg);font-size:11.5px;padding:4px 6px;white-space:nowrap;font-weight:500}
.lt th.name,.lt td.name{position:sticky;left:0;background:var(--paper);z-index:1;min-width:250px;max-width:250px;text-align:left;padding:3px 8px;border-right:2px solid var(--ink);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.lt thead th.name{z-index:3}
.lt td.c{width:30px;height:24px;text-align:center;font-size:10.5px}
.lt tr.grp td{background:var(--walnut);color:var(--paper);font-family:"Press Start 2P",monospace;font-size:9px;padding:6px 8px;position:sticky;left:0}
.lt tbody tr[data-n]{cursor:pointer}.lt tbody tr[data-n]:hover td.name{background:var(--gold)}
.lt td.ev{font-size:11.5px;padding:0 6px;color:var(--muted);white-space:nowrap}
.lt .dot{display:inline-block;width:8px;height:8px;border:1px solid var(--ink);margin-right:4px}
.lt #drawer{position:fixed;right:0;top:0;bottom:0;width:min(400px,92vw);background:var(--paper2);border-left:3px solid var(--ink);padding:16px;overflow:auto;z-index:20;color:var(--ink);display:none}
.lt #drawer.on{display:block}
.lt input[type=search]{max-width:100%}.lt #drawer h3{margin:0 0 4px;font-family:"Press Start 2P",monospace;font-size:11px;line-height:1.6}
.lt .wrow{display:flex;align-items:center;gap:6px;font-size:12.5px;margin:2px 0}.lt .wrow span{width:160px}.lt .wrow em{display:block;height:10px;background:var(--walnut)}
.lt .card2{background:var(--paper2);border:2px solid var(--ink);box-shadow:3px 3px 0 var(--ink);padding:12px 16px;margin:16px 0;color:var(--ink)}
.lt .ladder{display:flex;flex-wrap:wrap;gap:6px;align-items:center;margin:6px 0 14px}
.lt .rung{border:2px solid var(--ink);background:var(--paper);padding:4px 8px;font-size:12.5px;cursor:pointer}
.lt .rung b{font-family:"Press Start 2P",monospace;font-size:7.5px;color:var(--walnut);margin-right:6px}
.lt .rung small{color:var(--muted);margin-left:6px}.lt .arrow{color:var(--muted)}
.lt .ch td{padding:4px 10px;border:none;border-bottom:1px solid var(--line);font-size:12.5px;vertical-align:top}
.lt .up{color:#3d6b2a;font-weight:600}.lt .down{color:#9b3b2a;font-weight:600}
.lt .hide{display:none}
</style>
  <section class="section">
    <div class="wrap">
      <p class="crumb"><a href="/#apps">Apps</a> / <a href="/apps/trainlog/">TrainLog</a> / Load table</p>
      <h1>Exercise load table</h1>
      <p class="lede">Every built-in TrainLog exercise, what it trains, where it sits on its progression ladder, and what changed between versions. This is the data the app itself uses. <span id="ver"></span></p>
      <div class="card2"><b>What the numbers are.</b> Each cell is a relative involvement weight per working set, from 0 to 1 (1 = a main mover). TrainLog's Progress book uses them to count weekly sets per muscle and tendon. They are <b>planning estimates from movement anatomy</b>, not EMG percentages or measured tendon strain. Each exercise shows its evidence: <i>measured</i> (a study), <i>lever model</i> (statics with de Leva 1996 body segments), <i>sourced rank</i> (FIG Code of Points 2025-2028, Overcoming Gravity), or <i>inference</i>. A shorter lever (tuck planche) loads the same tissues less: its <b>load factor</b> (0.31 of a full planche) scales tendon load directly. Click any exercise for its details and sources.</div>
      <div class="bar"><span class="chip2 on" data-tab="table">TABLE</span><span class="chip2" data-tab="ladders">LADDERS</span><span class="chip2" data-tab="changes">WHAT CHANGED</span></div>
      <div id="tab-table">
        <div class="bar"><span class="chip2 on" data-v="m">MUSCLES</span><span class="chip2" data-v="t">TENDONS</span><span id="groups"></span><input type="search" id="q" placeholder="Search exercises" aria-label="Search exercises">
        <span class="legend">0 <i style="background:#fbf1d6"></i><i style="background:#f1d9a0"></i><i style="background:#e2b56b"></i><i style="background:#c0853e"></i><i style="background:#8a5527"></i> 1</span></div>
        <div class="tablebox"><table id="t"></table></div>
      </div>
      <div id="tab-ladders" class="hide"></div>
      <div id="tab-changes" class="hide"></div>
    </div>
  </section>
  <div id="drawer" role="dialog" aria-label="Exercise details"></div>
<script>
(async function(){
const VER="__VER__";
const D=await (await fetch("data-"+VER+".json")).json();
let CH=null;try{CH=await (await fetch("data-changes_"+VER+".json")).json()}catch(e){}
document.getElementById("ver").textContent="Data from TrainLog "+D.version+": "+D.exercises.length+" exercises.";
const REG_M=[["Shoulder",["anterior_deltoid","lateral_deltoid","posterior_deltoid","scapular_stabilizers","serratus_anterior","upper_trapezius","lower_trapezius","rhomboids"]],["Arm",["biceps_brachii","brachialis","brachioradialis","triceps_brachii","forearm_flexors"]],["Chest / back",["pectoralis_major","latissimus_dorsi","erector_spinae"]],["Core",["rectus_abdominis","obliques","trunk_stabilizers","hip_flexors"]],["Hip / leg",["gluteus_maximus","gluteus_medius","adductors","quadriceps","hamstrings","gastrocnemius","soleus","tibialis_anterior"]]];
const REG_T=[["Shoulder",["rotator_cuff_tendons","biceps_long_head_tendon","pectoralis_tendon"]],["Elbow / wrist",["distal_biceps_tendon","distal_triceps_tendon","common_flexor_tendon"]],["Hip / leg",["gluteal_tendon","proximal_hamstring_tendon","quadriceps_tendon","patellar_tendon","achilles_tendon"]]];
const known=new Set([...REG_M,...REG_T].flatMap(r=>r[1]));
const extraM=D.muscles.filter(k=>!known.has(k)),extraT=D.tendons.filter(k=>!known.has(k));
if(extraM.length)REG_M.push(["Other",extraM]);if(extraT.length)REG_T.push(["Other",extraT]);
const GR={"M":"measured","Mo":"lever model","I":"inference","S":"sourced rank","-":"no evidence found"};
const esc=s=>String(s??"").replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/"/g,"&quot;");
const COL=w=>{const s=[[0,"#fbf1d6"],[.25,"#f1d9a0"],[.5,"#e2b56b"],[.75,"#c0853e"],[1,"#8a5527"]];let c=s[0][1];for(const[a,b]of s)if(w>=a-1e-9)c=b;return w>0?c:"transparent"};
const lab=k=>k.replace(/_/g," ").replace(/ tendons?$/," tendon").replace(/^./,c=>c.toUpperCase());
const ev=e=>{if(!e.profile)return["#d9c79c","no profile"];const g=(e.audit||{}).grade;if(g)return[{"M":"#5f7a3a","Mo":"#3f6a8a","S":"#68452f","I":"#c0853e","-":"#a89878"}[g],GR[g]];return e.sources.length?["#5f7a3a",e.sources.length+" source"+(e.sources.length>1?"s":"")]:["#d2a35e","inference"]};
let view="m",grp="all",q="";
function render(){const regs=view=="m"?REG_M:REG_T,key=view=="m"?"muscle":"tendon",cols=regs.flatMap(r=>r[1]);
let h='<thead><tr class="reg"><th class="name"></th>'+regs.map(([r,c])=>`<th colspan="${c.length}">${r.toUpperCase()}</th>`).join("")+'<th></th></tr><tr class="col"><th class="name">EXERCISE</th>'+cols.map(k=>`<th><div>${lab(k)}</div></th>`).join("")+'<th><div>EVIDENCE</div></th></tr></thead><tbody>';let last="";
D.exercises.forEach((e,i)=>{if(grp!="all"&&e.group!=grp)return;if(q&&!(e.name+" "+(e.aliases||[]).join(" ")).toLowerCase().includes(q))return;
if(e.group!=last){h+=`<tr class="grp"><td colspan="${cols.length+2}">${esc(e.group.toUpperCase())}</td></tr>`;last=e.group}
const[dc,dt]=ev(e);h+=`<tr data-n="${i}"><td class="name" title="${esc(e.name)}">${esc(e.name)}</td>`+cols.map(k=>{const w=e[key][k]||0;return`<td class="c" style="background:${COL(w)};color:${w>=.75?"#fbf1d6":"#211810"}">${w?w.toFixed(2).replace(/^0/,""):""}</td>`}).join("")+`<td class="ev"><span class="dot" style="background:${dc}"></span>${dt}</td></tr>`});
document.getElementById("t").innerHTML=h+"</tbody>";document.querySelectorAll("#t tr[data-n]").forEach(r=>r.onclick=()=>show(D.exercises[+r.dataset.n]))}
const bars=o=>Object.entries(o).sort((a,b)=>b[1]-a[1]).map(([k,w])=>`<div class="wrow"><span>${lab(k)}</span><em style="width:${w*150}px"></em>${w.toFixed(2)}</div>`).join("")||"<i>none</i>";
const rankTxt=r=>[r.og&&r.og.replace(/^OG /,"Overcoming Gravity "),r.fig].filter(Boolean).join(" · ");
function show(e){const a=e.audit||{},dr=document.getElementById("drawer");
dr.innerHTML=`<button class="chip2" style="float:right" onclick="document.getElementById('drawer').classList.remove('on')">CLOSE</button><h3>${esc(e.name)}</h3><div style="color:#7a6650">${esc(e.group)} · ${esc(e.kind||"-")}${e.ladder?" · ladder "+esc(e.ladder)+" step "+e.step:""}</div>`+
(e.ladder?`<p><b>Rank:</b> ${esc(rankTxt(e.rank||{})||"not ranked by a published source")}<br><b>Have first:</b> ${esc((e.needs||[]).join(" · ")||"-")}<br><b>Load:</b> ${esc(a.load||"-")} (${GR[a.grade]||""})${e.load_factor<1?"<br><b>Load factor:</b> "+e.load_factor.toFixed(2)+" of the ladder's top rung":""}</p>`:"")+
`<p>${esc(e.movement)}</p><b>MUSCLES</b>${bars(e.muscle)}<br><b>TENDONS</b>${bars(e.tendon)}<p><b>Evidence:</b> ${esc(e.evidence||"No profile assigned yet.")}</p>${e.adjust_note?"<p>"+esc(e.adjust_note)+"</p>":""}${e.sources.length?"<b>Sources</b><ul>"+e.sources.map(s=>`<li><a href="${esc(s)}" rel="noopener">${esc(s.replace(/^https?:\/\//,"").slice(0,48))}</a></li>`).join("")+"</ul>":""}`;dr.classList.add("on")}
const gs=[...new Set(D.exercises.map(e=>e.group))];document.getElementById("groups").innerHTML=["all",...gs].map(g=>`<span class="chip2${g=="all"?" on":""}" data-g="${esc(g)}">${esc(g.toUpperCase())}</span>`).join(" ");
document.querySelectorAll("[data-g]").forEach(c=>c.onclick=()=>{grp=c.dataset.g;document.querySelectorAll("[data-g]").forEach(x=>x.classList.toggle("on",x==c));render()});
document.querySelectorAll("[data-v]").forEach(c=>c.onclick=()=>{view=c.dataset.v;document.querySelectorAll("[data-v]").forEach(x=>x.classList.toggle("on",x==c));render()});
document.getElementById("q").oninput=e=>{q=e.target.value.toLowerCase();render()};
// ladders
const L={};D.exercises.forEach((e,i)=>{if(e.ladder)(L[e.ladder]=L[e.ladder]||[]).push(i)});
document.getElementById("tab-ladders").innerHTML=Object.entries(L).map(([n,ix])=>{ix.sort((a,b)=>D.exercises[a].step-D.exercises[b].step);
return`<div class="card2"><h2 class="px" style="font-size:11px">${esc(n.toUpperCase())}</h2><div class="ladder">`+ix.map((i,k)=>{const e=D.exercises[i],r=e.rank||{};const lv=((r.og||"").match(/L\d+(?:[-–]L?\d+)?/)||[""])[0];
return`${k?'<span class="arrow">›</span>':""}<span class="rung" data-n="${i}"><b>${esc(lv||"-")}</b>${esc(e.name)}${r.fig?`<small>${esc(r.fig.replace(/^FIG /,"FIG "))}</small>`:""}${e.load_factor<1?`<small>×${e.load_factor.toFixed(2)}</small>`:""}</span>`}).join("")+"</div></div>"}).join("")+`<p class="form-note">Levels are Overcoming Gravity (2nd ed.) chart levels; FIG values are from the 2025-2028 Code of Points; ×0.31 is the lever-model load factor. Click a rung for its prerequisites and evidence.</p>`;
document.querySelectorAll(".rung[data-n]").forEach(r=>r.onclick=()=>show(D.exercises[+r.dataset.n]));
// changes
const C=document.getElementById("tab-changes");
if(!CH)C.innerHTML="<p>No earlier version to compare with.</p>";else{
const w=CH.changes.filter(c=>["muscle","tendon","load factor","bodyweight share"].includes(c.what)),ad=CH.changes.filter(c=>c.what=="added"),pl=CH.changes.filter(c=>c.what=="placed on a ladder");
C.innerHTML=`<div class="card2"><h2 class="px" style="font-size:11px">${esc(CH.from)} → ${esc(CH.to)}</h2><p>${w.length} weight change${w.length==1?"":"s"}, ${ad.length} new exercise${ad.length==1?"":"s"}, ${pl.length} existing exercise${pl.length==1?"":"s"} placed on a progression ladder. Every change carries its reason.</p>
<h3>Weight changes</h3><table class="ch">`+w.map(c=>{const d=c.to-c.from;return`<tr><td>${esc(c.exercise)}</td><td>${esc(c.what=="load factor"||c.what=="bodyweight share"?c.what:lab(c.tissue))}</td><td>${(+c.from).toFixed(2)} → ${(+c.to).toFixed(2)}</td><td class="${d>0?"up":"down"}">${d>0?"+":"−"}${Math.abs(d).toFixed(2)}</td><td>${esc(c.reason)}</td></tr>`}).join("")+`</table>`+(ad.length?`
<h3>New exercises</h3><p>`+ad.map(c=>esc(c.exercise)+(c.ladder?` <small>(${esc(c.ladder)})</small>`:"")).join(" · ")+`</p>`:"")+`</div>`}
document.querySelectorAll("[data-tab]").forEach(c=>c.onclick=()=>{document.querySelectorAll("[data-tab]").forEach(x=>x.classList.toggle("on",x==c));for(const t of["table","ladders","changes"])document.getElementById("tab-"+t).classList.toggle("hide",t!=c.dataset.tab)});
const st=new URLSearchParams(location.search);if(st.get("tab"))document.querySelector(`[data-tab="${st.get("tab")}"]`)?.click();
render();
})();
</script>
'''
(out / "index.html").write_text(head + main.replace("__VER__", ver) + foot, encoding="utf-8")
print("wrote", out / "index.html", "for", ver)
