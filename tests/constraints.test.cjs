// 2.0.1 form consistency and explainability — synthetic software assertions only.
const fs=require('node:fs'),assert=require('node:assert/strict'),path=require('node:path');
const e=fs.readFileSync(path.join(__dirname,'../ios/App/Engine.js'),'utf8');
const run=new Function(e+'\nreturn {k:(f,v)=>JSON.parse(nativeConstraints(JSON.stringify({form:f,values:v}))),assess:nativeAssess};')();
let n=0;const ok=(c,m)=>{assert.ok(c,m);n++;};
const meta=JSON.stringify({id:'t',time:'2026-12-06T00:00:00Z'});
let k=run.k('stroke',{event:'suspected'});ok(k.disabled.phase.includes('workup'),'suspected locks stable phase');ok(k.inactive.mechanism&&k.inactive.tee,'suspected locks other fields');
k=run.k('stroke',{phase:'workup'});ok(k.disabled.event.includes('suspected'),'stable phase removes suspected');
k=run.k('stroke',{event:'hemorrhage'});ok(k.disabled.mechanism.includes('embolic')&&k.inactive.shunt,'hemorrhage rules');
k=run.k('stroke',{mechanism:'lacunar'});ok(k.disabled.cardiac.includes('general'),'established mechanism vs unexplained source');
k=run.k('stroke',{rhythm:'af'});ok(k.disabled.mechanism.includes('embolic'),'AF excludes ESUS');
k=run.k('stroke',{shunt:'no'});ok(k.disabled.pfoimpact.includes('yes'),'shunt no vs pfo impact');
k=run.k('stroke',{cardiac:'none'});ok(k.disabled.impact.includes('yes'),'no question vs impact');
k=run.k('periop',{timing:'emergency'});ok(k.inactive.capacity&&k.inactive.stresssafe,'emergency locks stress fields');
k=run.k('periop',{capacity:'good'});ok(k.inactive.ischemia,'good capacity locks ischemia');
k=run.k('periop',{operation:'cardiac'});ok(k.inactive.capacity&&!k.inactive.timing,'cardiac surgery locks rest but keeps urgency');
k=run.k('stroke',{event:'ischemic',phase:'workup'});ok(Object.keys(k.inactive).length===0,'consistent input leaves fields open');
const base={age:50,setting:'Inpatient',stability:'stable',prior:'none',facts:[],periop:{},venue:{},ecg:''};
let o=JSON.parse(run.assess(JSON.stringify({...base,scenario:'pfo',stroke:{event:'suspected',phase:'workup',mechanism:'embolic',impact:'no'}}),meta));
ok(o.result.kind==='danger','still emergency');ok(/Suspected/.test(o.result.details.trigger),'trigger shown');ok(!/Bubble study:/.test(o.result.rationale),'rationale de-duplicated');
o=JSON.parse(run.assess(JSON.stringify({...base,scenario:'pfo',stroke:{event:'ischemic',phase:'workup',mechanism:'embolic',brain:'yes',rhythm:'noaf',cardiac:'general',impact:'yes',shunt:'yes',pfoimpact:'yes',prior:'none',bubblePrior:'none',tee:'no'}}),meta));
ok(o.result.status==='Indicated','valid case indicated');ok(!o.result.details.trigger,'no trigger when not emergency');ok(o.result.details.confirmed.some(x=>x.startsWith('Neurological event:')),'readable finding labels');
console.log(n+' constraint and explainability assertions passed; no clinical validation implied.');
// 2.0.2 surgical urgency vs patient instability
{const b={age:60,setting:'Inpatient',stability:'stable',prior:'unknown',facts:[],stroke:{},venue:{},ecg:''};
let x=JSON.parse(run.assess(JSON.stringify({...b,scenario:'preop',periop:{operation:'hip',timing:'emergency',cardiac:'stable'}}),meta));
assert.equal(x.result.details.summary.headline,'ROUTINE TTE NOT INDICATED');assert.notEqual(x.result.kind,'danger');assert.ok(/Surgery: emergency/.test(x.result.priority));assert.equal(x.report.assessment.status,'Routine TTE not indicated');
x=JSON.parse(run.assess(JSON.stringify({...b,scenario:'preop_sym',periop:{operation:'hip',timing:'emergency',cardiac:'lv'}}),meta));
assert.equal(x.result.details.summary.classification,'Team-directed focused imaging');
x=JSON.parse(run.assess(JSON.stringify({...b,scenario:'preop',periop:{operation:'hip',timing:'emergency',cardiac:'acute'}}),meta));
assert.equal(x.result.details.summary.classification,'Immediate clinical review','acute cardiac concern stays immediate');
x=JSON.parse(run.assess(JSON.stringify({...b,stability:'unstable',scenario:'preop',periop:{operation:'hip',timing:'emergency'}}),meta));
assert.equal(x.result.details.summary.classification,'Immediate clinical review','instability stays immediate');
console.log('4 surgical-urgency assertions passed.');}
// 2.0.3 routine clearance: resting TTE decision independent of stress data and of unrecorded separate indications
{const b={age:60,setting:'Outpatient',stability:'stable',prior:'unknown',facts:[],stroke:{},venue:{},ecg:''};
let x=JSON.parse(run.assess(JSON.stringify({...b,scenario:'preop',periop:{operation:'hip',timing:'elective',cardiac:'stable'}}),meta));
assert.equal(x.result.status,'Not routinely indicated');assert.equal(x.result.details.summary.headline,'RESTING TTE NOT INDICATED');assert.deepEqual(x.result.details.adaptive.critical,[]);assert.equal(x.result.details.perioperative.stress,'Insufficient information','stress branch stays separate');
x=JSON.parse(run.assess(JSON.stringify({...b,scenario:'preop',periop:{operation:'hip',timing:'elective',cardiac:'stable',independent:'yes'}}),meta));assert.equal(x.result.status,'Indicated');
x=JSON.parse(run.assess(JSON.stringify({...b,scenario:'preop_sym',periop:{operation:'hip',timing:'elective',cardiac:'stable'}}),meta));assert.equal(x.result.status,'Insufficient information','symptomatic pathway still requires the field');
console.log('3 routine-clearance assertions passed.');}
