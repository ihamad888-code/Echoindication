// EchoIndication 2.0 clinical module — synthetic software assertions only; not clinical validation.
const fs=require('node:fs'),assert=require('node:assert/strict'),path=require('node:path');
const e=fs.readFileSync(path.join(__dirname,'../ios/App/Engine.js'),'utf8');
const run=new Function(e+'\nreturn {catalog:JSON.parse(nativeCatalog()),assess:nativeAssess,surv:s=>JSON.parse(nativeSurveillance(JSON.stringify(s))),ref:JSON.parse(nativeReference()),ct:s=>JSON.parse(nativeCTRCD(JSON.stringify(s)))};')();
let n=0;const ok=(c,m)=>{assert.ok(c,m);n++;},eq=(a,b,m)=>{assert.equal(a,b,m);n++;};
const meta=JSON.stringify({id:'t',time:'2026-12-06T00:00:00Z'});
const base={age:60,setting:'Outpatient',stability:'stable',prior:'unknown',stroke:{},periop:{},venue:{},ecg:''};
const A=(c)=>JSON.parse(run.assess(JSON.stringify({...base,...c}),meta));
eq(run.catalog.version,'2.1.0','catalog version');
const ids=new Set(run.catalog.pathways.map(p=>p.id));
for(const c of run.catalog.categories)for(const i of c.ids)ok(ids.has(i),'category id exists '+i);
eq([...ids].filter(i=>i!=='repeat'&&!run.catalog.categories.some(c=>c.ids.includes(i))).length,0,'every pathway categorised (legacy repeat routed to follow-up)');
for(const id of ['post_mi','amyloid','device_ef','onco_surv','valve_surv','pregnancy']){
 const p=run.catalog.pathways.find(x=>x.id===id);ok(p&&p.facts.length===2,id+' has facts');
 eq(A({scenario:id,facts:p.facts.map(f=>f.id)}).result.status,'Indicated',id+' full');
 eq(A({scenario:id,facts:[p.facts[0].id]}).result.status,'Insufficient information',id+' partial is not negative');
 eq(A({scenario:id,facts:p.facts.map(f=>f.id),stability:'unstable'}).result.kind,'danger',id+' instability overrides');
 eq(A({scenario:id,facts:p.facts.map(f=>f.id),age:16}).result.details.summary.classification,'Outside scope',id+' paediatric outside scope');
 const r=A({scenario:id,facts:p.facts.map(f=>f.id)});eq(r.report.app_version,'2.1.0');for(const k of r.result.refs)ok(run.catalog.references[k],'ref exists '+k);
}
// Surveillance planner
let s=run.surv({lesion:'AS',severity:'moderate',lastEcho:'2025-10-31'});eq(s.interval,'1–2 years');eq(s.dueFrom,'2026-10-31');eq(s.dueTo,'2027-10-31');
s=run.surv({lesion:'MR',severity:'mild',lastEcho:'2024-02-29'});eq(s.interval,'3–5 years');eq(s.dueFrom,'2027-02-28','leap-day clamp');
s=run.surv({lesion:'AS',severity:'severe'});eq(s.interval,'6–12 months');ok(s.flags.length>=2,'severe AS flags');
s=run.surv({lesion:'MS',severity:'severe'});eq(s.interval,'1 year');
s=run.surv({lesion:'AR',severity:'moderate',lvChange:true});eq(s.interval,'6 months','LV change shortens');
s=run.surv({lesion:'AS',severity:'mild',symptoms:true});eq(s.kind,'danger','symptoms override');
s=run.surv({lesion:'AS'});eq(s.status,'Insufficient information');
s=run.surv({prosthesis:'mechanical'});eq(s.interval,'No routine annual TTE');
s=run.surv({prosthesis:'TAVI',lastEcho:'2026-01-15'});eq(s.dueFrom,'2027-01-15');
s=run.surv({prosthesis:'bioSAVR',yearsSince:12,lastEcho:'2026-03-01'});eq(s.interval,'Annually');
// Reference cards
ok(run.ref.length>=10,'reference cards');for(const c of run.ref){ok(c.rows.every(r=>r.length===c.columns.length),c.id+' row width');ok(run.catalog.references[c.ref],c.id+' ref');}
// CTRCD
eq(run.ct({currentEF:35}).grade,'Severe CTRCD');
eq(run.ct({baselineEF:62,currentEF:47}).grade,'Moderate CTRCD');
eq(run.ct({baselineEF:52,currentEF:47,biomarkerRise:true}).grade,'Moderate CTRCD');
eq(run.ct({baselineEF:52,currentEF:47}).grade,'Reduced LVEF — review');
eq(run.ct({baselineEF:60,currentEF:58,baselineGLS:-21,currentGLS:-16.5}).grade,'Mild CTRCD');
eq(run.ct({baselineEF:60,currentEF:58,baselineGLS:-21,currentGLS:-19}).grade,'No CTRCD criteria met');
eq(run.ct({}).grade,'Insufficient information');
console.log(n+' EchoIndication 2.0 synthetic software assertions passed; no clinical validation implied.');
