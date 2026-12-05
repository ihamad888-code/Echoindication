// Run: node tests/rules.test.cjs (Node 18+)
const fs=require('node:fs');
const assert=require('node:assert/strict');
const html=fs.readFileSync(require('node:path').join(__dirname,'../index.html'),'utf8');
const begin=html.indexOf('function evaluate(c){');
const end=html.indexOf("\n$('assess').onclick",begin);
const extStart=html.indexOf('const baseEvaluate=evaluate;');
const extEnd=html.indexOf('\nfunction renderEvidence',extStart);
assert.ok(begin>=0&&end>begin&&extStart>=0&&extEnd>extStart);
const evaluate=new Function(html.slice(begin,end)+'\n'+html.slice(extStart,extEnd)+'\nreturn evaluate;')();
const baseline={"age":60,"setting":"Outpatient","stability":"stable","prior":"normal","scenario":"other","facts":[]};
const cases=[
  [
    "critical valve",
    {
      "scenario": "valve",
      "facts": [
        "murmur"
      ]
    },
    "Indicated",
    "TTE"
  ],
  [
    "endocarditis",
    {
      "scenario": "ie",
      "facts": [
        "suspicion",
        "tee"
      ]
    },
    "Indicated",
    "TTE + TEE review"
  ],
  [
    "repeat",
    {
      "scenario": "repeat",
      "facts": [
        "stable",
        "surveillance"
      ]
    },
    "Not routinely indicated",
    "No routine repeat proposed"
  ],
  [
    "bubble",
    {
      "scenario": "bubble",
      "facts": [
        "shunt"
      ]
    },
    "Indicated",
    "TTE"
  ],
  [
    "AF",
    {
      "scenario": "af",
      "facts": [
        "duration",
        "anticoag"
      ]
    },
    "Imaging pathway may be appropriate",
    "TEE review"
  ],
  [
    "unstable",
    {
      "stability": "unstable",
      "scenario": "repeat",
      "facts": [
        "stable",
        "surveillance"
      ]
    },
    "Emergency review required",
    "Clinician-directed"
  ],
  [
    "heart failure",
    {
      "scenario": "hf",
      "facts": [
        "hfnew",
        "hfpath"
      ]
    },
    "Indicated",
    "TTE"
  ],
  [
    "murmur",
    {
      "scenario": "murmur",
      "facts": [
        "symptomatic"
      ]
    },
    "Indicated",
    "TTE"
  ],
  [
    "contrast",
    {
      "scenario": "contrast",
      "facts": [
        "poor",
        "impact"
      ]
    },
    "Enhancement may be appropriate",
    "TTE with enhancement review"
  ],
  [
    "unconfirmed HF",
    {
      "scenario": "hf",
      "facts": [
        "hfnew"
      ]
    },
    "Insufficient information",
    "Not assigned"
  ],
  [
    "unknown stability",
    {
      "stability": "unknown",
      "scenario": "hf",
      "facts": [
        "hfnew",
        "hfpath"
      ]
    },
    "Insufficient information",
    "Not assigned"
  ],
  [
    "stress fallback",
    {
      "scenario": "stress"
    },
    "Insufficient information",
    "Not assigned"
  ],
  [
    "underage",
    {
      "age": 16,
      "scenario": "murmur",
      "facts": [
        "symptomatic"
      ]
    },
    "Insufficient information",
    "Not assigned"
  ],
  [
    "unconfirmed repeat",
    {
      "scenario": "repeat",
      "facts": [
        "stable"
      ]
    },
    "Insufficient information",
    "Not assigned"
  ]
];
for(const [name,patch,status,modality] of cases){const result=evaluate({...baseline,...patch});assert.equal(result.status,status,name);assert.equal(result.modality,modality,name);console.log('PASS',name);}
console.log(cases.length+' synthetic software tests passed; no clinical validation implied.');
