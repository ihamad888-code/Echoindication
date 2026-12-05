// v0.4 synthetic software regression suite; not clinical validation.
const fs=require('node:fs'),assert=require('node:assert/strict');
const s=fs.readFileSync(require('node:path').join(__dirname,'../index.html'),'utf8');
const extract=(a,b)=>{const x=s.indexOf(a),y=s.indexOf(b,x);assert.ok(x>=0&&y>x);return s.slice(x,y)};
const catalog=s.match(/const detailedPathways=(\[[^\n]+\]);/)[1];
const notes=s.match(/const pathwayNotes=([^\n]+);/)[1];
const evaluate=new Function(extract('const qs=','\nconst demos')+'\n'+extract('qs.hf=','demos.hf=')+'\n'+extract('function evaluate(c){',"\n$('assess').onclick")+'\n'+extract('const baseEvaluate=evaluate;','\nfunction renderEvidence')+'\nconst detailedPathways='+catalog+';\nconst pathwayNotes='+notes+';\nfor(const p of detailedPathways)qs[p.id]=p.facts;\n'+extract('const priorityExplanation=','\nrenderEvidence();')+'\nreturn evaluate;')();
const cases=[
  {
    "name": "stroke full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "stroke",
      "facts": [
        "stroke_event",
        "stroke_source",
        "stroke_impact"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "stroke missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "stroke",
      "facts": [
        "stroke_source",
        "stroke_impact"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "stroke unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "stroke",
      "facts": [
        "stroke_event",
        "stroke_source",
        "stroke_impact"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "pfo full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "pfo",
      "facts": [
        "pfo_stroke",
        "pfo_workup",
        "pfo_question"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "pfo missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "pfo",
      "facts": [
        "pfo_workup",
        "pfo_question"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "pfo unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "pfo",
      "facts": [
        "pfo_stroke",
        "pfo_workup",
        "pfo_question"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "stroke_low full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "stroke_low",
      "facts": [
        "sl_known",
        "sl_no",
        "sl_impact"
      ]
    },
    "status": "Not routinely indicated"
  },
  {
    "name": "stroke_low missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "stroke_low",
      "facts": [
        "sl_no",
        "sl_impact"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "stroke_low unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "stroke_low",
      "facts": [
        "sl_known",
        "sl_no",
        "sl_impact"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "preop full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "preop",
      "facts": [
        "po_stable",
        "po_only",
        "po_no"
      ]
    },
    "status": "Not routinely indicated"
  },
  {
    "name": "preop missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "preop",
      "facts": [
        "po_only",
        "po_no"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "preop unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "preop",
      "facts": [
        "po_stable",
        "po_only",
        "po_no"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "preop_sym full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "preop_sym",
      "facts": [
        "ps_new",
        "ps_change"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "preop_sym missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "preop_sym",
      "facts": [
        "ps_change"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "preop_sym unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "preop_sym",
      "facts": [
        "ps_new",
        "ps_change"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "syncope full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "syncope",
      "facts": [
        "sy_event",
        "sy_cardiac"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "syncope missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "syncope",
      "facts": [
        "sy_cardiac"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "syncope unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "syncope",
      "facts": [
        "sy_event",
        "sy_cardiac"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "syncope_low full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "syncope_low",
      "facts": [
        "syl_reflex",
        "syl_no"
      ]
    },
    "status": "Not routinely indicated"
  },
  {
    "name": "syncope_low missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "syncope_low",
      "facts": [
        "syl_no"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "syncope_low unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "syncope_low",
      "facts": [
        "syl_reflex",
        "syl_no"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "palpitations full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "palpitations",
      "facts": [
        "pal_ecg",
        "pal_no"
      ]
    },
    "status": "Not routinely indicated"
  },
  {
    "name": "palpitations missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "palpitations",
      "facts": [
        "pal_no"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "palpitations unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "palpitations",
      "facts": [
        "pal_ecg",
        "pal_no"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "oncology full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "oncology",
      "facts": [
        "on_regimen",
        "on_baseline"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "oncology missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "oncology",
      "facts": [
        "on_baseline"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "oncology unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "oncology",
      "facts": [
        "on_regimen",
        "on_baseline"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "ph full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "ph",
      "facts": [
        "ph_susp",
        "ph_value"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "ph missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "ph",
      "facts": [
        "ph_value"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "ph unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "ph",
      "facts": [
        "ph_susp",
        "ph_value"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "pericardial full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "pericardial",
      "facts": [
        "per_susp",
        "per_stable"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "pericardial missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "pericardial",
      "facts": [
        "per_stable"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "pericardial unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "pericardial",
      "facts": [
        "per_susp",
        "per_stable"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "stress full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "stress",
      "facts": [
        "st_risk",
        "st_choice",
        "st_safe"
      ]
    },
    "status": "Imaging pathway may be appropriate"
  },
  {
    "name": "stress missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "stress",
      "facts": [
        "st_choice",
        "st_safe"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "stress unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "stress",
      "facts": [
        "st_risk",
        "st_choice",
        "st_safe"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "htn full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "htn",
      "facts": [
        "htn_bp",
        "htn_value"
      ]
    },
    "status": "Imaging pathway may be appropriate"
  },
  {
    "name": "htn missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "htn",
      "facts": [
        "htn_value"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "htn unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "htn",
      "facts": [
        "htn_bp",
        "htn_value"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "htn_low full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "htn_low",
      "facts": [
        "htnl_stable",
        "htnl_no"
      ]
    },
    "status": "Not routinely indicated"
  },
  {
    "name": "htn_low missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "htn_low",
      "facts": [
        "htnl_no"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "htn_low unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "htn_low",
      "facts": [
        "htnl_stable",
        "htnl_no"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "hcm full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "hcm",
      "facts": [
        "hc_reason",
        "hc_due"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "hcm missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "hcm",
      "facts": [
        "hc_due"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "hcm unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "hcm",
      "facts": [
        "hc_reason",
        "hc_due"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "prosthetic full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "prosthetic",
      "facts": [
        "pv_type",
        "pv_susp"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "prosthetic missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "prosthetic",
      "facts": [
        "pv_susp"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "prosthetic unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "prosthetic",
      "facts": [
        "pv_type",
        "pv_susp"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "aorta full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "aorta",
      "facts": [
        "ao_known",
        "ao_due"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "aorta missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "aorta",
      "facts": [
        "ao_due"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "aorta unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "aorta",
      "facts": [
        "ao_known",
        "ao_due"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "pe full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "pe",
      "facts": [
        "pe_confirm",
        "pe_rv"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "pe missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "pe",
      "facts": [
        "pe_rv"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "pe unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "pe",
      "facts": [
        "pe_confirm",
        "pe_rv"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "myocarditis full",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "myocarditis",
      "facts": [
        "my_susp",
        "my_value"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "myocarditis missing",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "myocarditis",
      "facts": [
        "my_value"
      ]
    },
    "status": "Insufficient information"
  },
  {
    "name": "myocarditis unstable",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "unstable",
      "prior": "normal",
      "scenario": "myocarditis",
      "facts": [
        "my_susp",
        "my_value"
      ]
    },
    "status": "Emergency review required"
  },
  {
    "name": "valve",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "valve",
      "facts": [
        "murmur"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "ie",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "ie",
      "facts": [
        "suspicion"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "repeat",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "repeat",
      "facts": [
        "stable",
        "surveillance"
      ]
    },
    "status": "Not routinely indicated"
  },
  {
    "name": "bubble",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "bubble",
      "facts": [
        "shunt"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "af",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "af",
      "facts": [
        "duration",
        "anticoag"
      ]
    },
    "status": "Imaging pathway may be appropriate"
  },
  {
    "name": "hf",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "hf",
      "facts": [
        "hfnew",
        "hfpath"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "murmur",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "murmur",
      "facts": [
        "symptomatic"
      ]
    },
    "status": "Indicated"
  },
  {
    "name": "contrast",
    "input": {
      "age": 62,
      "setting": "Outpatient",
      "stability": "stable",
      "prior": "normal",
      "scenario": "contrast",
      "facts": [
        "poor",
        "impact"
      ]
    },
    "status": "Enhancement may be appropriate"
  }
];
for(const c of cases){const r=evaluate(c.input);assert.equal(r.status,c.status,c.name);assert.ok(r.details.priorityReason,c.name);if(c.status==='Insufficient information')assert.ok(r.details.missing.length,c.name)}
console.log(cases.length+' synthetic software cases passed.');
