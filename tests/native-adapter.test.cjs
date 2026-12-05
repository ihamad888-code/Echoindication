// Native UI adapter regression tests (software only).
const fs=require('node:fs'),assert=require('node:assert/strict'),path=require('node:path');
const e=fs.readFileSync(path.join(__dirname,'../ios/App/Engine.js'),'utf8');
const run=new Function(e+'\nreturn {catalog:JSON.parse(nativeCatalog()),assess:nativeAssess,prefill:nativePrefill};')();
const cases=[
  [
    "stroke",
    {
      "age": 50,
      "setting": "Inpatient",
      "stability": "stable",
      "prior": "none",
      "scenario": "stroke",
      "facts": [],
      "stroke": {
        "event": "ischemic",
        "phase": "workup",
        "mechanism": "embolic",
        "brain": "yes",
        "rhythm": "noaf",
        "cardiac": "general",
        "impact": "yes",
        "shunt": "yes",
        "pfoimpact": "yes",
        "prior": "none",
        "bubblePrior": "none",
        "tee": "no"
      },
      "periop": {},
      "venue": {},
      "ecg": "normal"
    },
    "Indicated"
  ],
  [
    "stroke unclear",
    {
      "age": 50,
      "setting": "Inpatient",
      "stability": "stable",
      "prior": "none",
      "scenario": "stroke",
      "facts": [],
      "stroke": {},
      "periop": {},
      "venue": {},
      "ecg": "normal"
    },
    "Insufficient information"
  ],
  [
    "stroke emergency",
    {
      "age": 50,
      "setting": "Inpatient",
      "stability": "unstable",
      "prior": "none",
      "scenario": "stroke",
      "facts": [],
      "stroke": {
        "event": "ischemic",
        "phase": "workup",
        "mechanism": "embolic",
        "brain": "yes",
        "rhythm": "noaf",
        "cardiac": "general",
        "impact": "yes",
        "shunt": "yes",
        "pfoimpact": "yes",
        "prior": "none",
        "bubblePrior": "none",
        "tee": "no"
      },
      "periop": {},
      "venue": {},
      "ecg": "normal"
    },
    "Emergency review required"
  ],
  [
    "preop routine",
    {
      "age": 50,
      "setting": "Inpatient",
      "stability": "stable",
      "prior": "none",
      "scenario": "preop",
      "facts": [],
      "stroke": {
        "event": "ischemic",
        "phase": "workup",
        "mechanism": "embolic",
        "brain": "yes",
        "rhythm": "noaf",
        "cardiac": "general",
        "impact": "yes",
        "shunt": "yes",
        "pfoimpact": "yes",
        "prior": "none",
        "bubblePrior": "none",
        "tee": "no"
      },
      "periop": {
        "operation": "eye",
        "timing": "elective",
        "risk": "low",
        "cardiac": "stable",
        "prior": "none",
        "independent": "no",
        "capacity": "good",
        "overall": "low",
        "ischemia": "no",
        "stresssafe": ""
      },
      "venue": {},
      "ecg": "normal"
    },
    "Not routinely indicated"
  ],
  [
    "preop dyspnea",
    {
      "age": 50,
      "setting": "Inpatient",
      "stability": "stable",
      "prior": "none",
      "scenario": "preop",
      "facts": [],
      "stroke": {
        "event": "ischemic",
        "phase": "workup",
        "mechanism": "embolic",
        "brain": "yes",
        "rhythm": "noaf",
        "cardiac": "general",
        "impact": "yes",
        "shunt": "yes",
        "pfoimpact": "yes",
        "prior": "none",
        "bubblePrior": "none",
        "tee": "no"
      },
      "periop": {
        "operation": "eye",
        "timing": "elective",
        "risk": "low",
        "cardiac": "lv",
        "prior": "none",
        "independent": "no",
        "capacity": "good",
        "overall": "low",
        "ischemia": "no",
        "stresssafe": ""
      },
      "venue": {},
      "ecg": "normal"
    },
    "Indicated"
  ],
  [
    "hypertension outpatient",
    {
      "age": 50,
      "setting": "Inpatient",
      "stability": "stable",
      "prior": "none",
      "scenario": "htn",
      "facts": [
        "htn_bp",
        "htn_value"
      ],
      "stroke": {
        "event": "ischemic",
        "phase": "workup",
        "mechanism": "embolic",
        "brain": "yes",
        "rhythm": "noaf",
        "cardiac": "general",
        "impact": "yes",
        "shunt": "yes",
        "pfoimpact": "yes",
        "prior": "none",
        "bubblePrior": "none",
        "tee": "no"
      },
      "periop": {},
      "venue": {
        "impact": "no",
        "discharge": "yes",
        "followup": "yes",
        "risk": "yes",
        "timing": "routine"
      },
      "ecg": "normal"
    },
    "Imaging pathway may be appropriate"
  ],
  [
    "murmur",
    {
      "age": 50,
      "setting": "Inpatient",
      "stability": "stable",
      "prior": "none",
      "scenario": "murmur",
      "facts": [
        "symptomatic"
      ],
      "stroke": {
        "event": "ischemic",
        "phase": "workup",
        "mechanism": "embolic",
        "brain": "yes",
        "rhythm": "noaf",
        "cardiac": "general",
        "impact": "yes",
        "shunt": "yes",
        "pfoimpact": "yes",
        "prior": "none",
        "bubblePrior": "none",
        "tee": "no"
      },
      "periop": {},
      "venue": {},
      "ecg": "normal"
    },
    "Indicated"
  ],
  [
    "other",
    {
      "age": 50,
      "setting": "Inpatient",
      "stability": "stable",
      "prior": "none",
      "scenario": "other",
      "facts": [],
      "stroke": {
        "event": "ischemic",
        "phase": "workup",
        "mechanism": "embolic",
        "brain": "yes",
        "rhythm": "noaf",
        "cardiac": "general",
        "impact": "yes",
        "shunt": "yes",
        "pfoimpact": "yes",
        "prior": "none",
        "bubblePrior": "none",
        "tee": "no"
      },
      "periop": {},
      "venue": {},
      "ecg": "normal"
    },
    "Insufficient information"
  ]
];
for(const [name,input,status] of cases){const {result:r,report}=JSON.parse(run.assess(JSON.stringify(input),JSON.stringify({"id":"test","time":"2026-12-06T00:00:00Z"})));assert.equal(r.status,status,name);for(const k of ['status','kind','priority','modality','adjunct','rationale'])assert.equal(typeof r[k],'string');for(const k of ['reason','priorityReason','pre','sequence','override'])assert.equal(typeof r.details[k],'string');assert.ok(r.details.venue.status&&r.details.adaptive.completeness&&report.report_id);}
assert.equal(run.catalog.glossary.length,74);assert.equal(run.catalog.pathways.length,28);
console.log('Native adapter checks passed');

const base={age:60,setting:"Inpatient",stability:"stable",prior:"none",scenario:"htn",facts:["htn_bp","htn_value"],venue:{impact:"no",discharge:"yes",followup:"yes",risk:"yes",timing:"routine"},stroke:{},periop:{}};
const stroke={...base,scenario:"stroke",facts:[],stroke:{event:"ischemic",phase:"workup",mechanism:"embolic",brain:"yes",rhythm:"noaf",cardiac:"general",impact:"yes",shunt:"yes",pfoimpact:"yes",prior:"none",bubblePrior:"none",tee:"no"}};
const triageCases=[
 ["stable inpatient",base,"Consider routine outpatient echo"],
 ["early",{...base,venue:{...base.venue,timing:"early"}},"Consider early outpatient echo"],
 ["missing followup",{...base,venue:{...base.venue,followup:""}},"Inpatient vs outpatient — review required"],
 ["dependency",{...base,venue:{...base.venue,impact:"yes"}},"Inpatient — before decision / discharge"],
 ["unstable",{...base,stability:"unstable"},"Immediate / acute team review"],
 ["urgent IE",{...base,scenario:"ie",facts:["suspicion"]},"Inpatient / urgent team review"],
 ["negative",{...base,scenario:"htn_low",facts:["htnl_stable","htnl_no"]},"No routine echo appointment proposed"],
 ["conflict",{...base,scenario:"htn_low",facts:["htnl_stable","htnl_no"],venue:{...base.venue,impact:"yes"}},"Priority conflict — clinician review"],
 ["ICU",{...base,setting:"ICU / CCU"},"Acute-care team determines timing"],
 ["missing facts",{...base,facts:[]},"Clarification required"],
 ["stroke no approval",stroke,"Inpatient vs outpatient — review required"],
 ["stroke approved",{...stroke,venue:{...stroke.venue,specialty:"yes"}},"Consider routine outpatient echo"],
 ["stroke unresolved",{...stroke,stroke:{...stroke.stroke,tee:""},venue:{...stroke.venue,specialty:"yes"}},"Inpatient vs outpatient — review required"],
 ["separate stress",{...base,scenario:"preop",periop:{operation:"vascular",timing:"elective",risk:"high",cardiac:"stable",prior:"none",independent:"no",capacity:"poor",overall:"elevated",ischemia:"yes",stresssafe:"yes"}},"Separate ischemia pathway review"]
];
for(const [name,c,want] of triageCases){const {result:r,report}=JSON.parse(run.assess(JSON.stringify(c),JSON.stringify({id:"test",time:"2026-12-06T00:00:00Z"})));assert.equal(r.details.venue.status,want,name);assert.ok(r.details.summary.action,name);assert.equal(report.assessment.action_summary.action,r.details.summary.action);}
console.log(triageCases.length+" site-of-care and report summary checks passed");

const classificationCases=[
 ["may",base,"May be appropriate"],
 ["unknown",{...base,facts:[]},"Not detailed"],
 ["pediatric",{...base,age:12},"Outside scope"],
 ["pediatric emergency",{...base,age:12,stability:"unstable"},"Immediate clinical review"],
 ["cardiac surgery",{...base,scenario:"preop",periop:{operation:"cardiac"}},"Not applicable"],
 ["cardiac urgent",{...base,scenario:"preop",periop:{operation:"cardiac",timing:"emergency"}},"Immediate clinical review"],
 ["negative",{...base,scenario:"htn_low",facts:["htnl_stable","htnl_no"]},"Not routinely indicated"],
 ["repeat",{...base,scenario:"repeat",prior:"normal",facts:["stable","surveillance"]},"No routine repeat required"]
];
for(const [name,c,want] of classificationCases){const {result:r,report}=JSON.parse(run.assess(JSON.stringify(c),JSON.stringify({id:"test",time:"2026-12-06T00:00:00Z"})));assert.equal(r.details.summary.classification,want,name);assert.equal(report.assessment.action_summary.classification,want);assert.ok(r.details.summary.classificationReason);if(["Not applicable","Outside scope"].includes(want)){assert.equal(r.details.venue.status,"Specialty pathway review");assert.equal(r.refs.length,0);}}
console.log(classificationCases.length+" decision classification checks passed");
