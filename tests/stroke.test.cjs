// Synthetic software tests only; not clinical validation.
const fs=require('node:fs'),assert=require('node:assert/strict');
const s=fs.readFileSync(require('node:path').join(__dirname,'../index.html'),'utf8');
const start=s.indexOf('const strokeLabels='),end=s.indexOf('\nObject.assign(refs,{',start);assert.ok(start>=0&&end>start);
const ev=new Function(s.slice(start,end)+'\nreturn strokeDecision;')();
const c={"age":50,"setting":"Inpatient","stability":"stable"},p={"event":"ischemic","phase":"workup","mechanism":"embolic","brain":"yes","rhythm":"noaf","cardiac":"general","impact":"yes","shunt":"yes","pfoimpact":"yes","prior":"none","bubblePrior":"none","tee":"no"};
const cases=[
  [
    "embolic young",
    {},
    {},
    [
      "Indicated",
      "Indicated",
      "Not routinely indicated"
    ]
  ],
  [
    "older",
    {
      "age": 75
    },
    {},
    [
      "Indicated",
      "May be appropriate",
      "Not routinely indicated"
    ]
  ],
  [
    "lacunar",
    {},
    {
      "mechanism": "lacunar",
      "cardiac": "none",
      "impact": "no",
      "shunt": "no",
      "pfoimpact": "no"
    },
    [
      "Not routinely indicated",
      "Not routinely indicated",
      "Not routinely indicated"
    ]
  ],
  [
    "large artery",
    {},
    {
      "mechanism": "large",
      "cardiac": "none",
      "impact": "no",
      "shunt": "no",
      "pfoimpact": "no"
    },
    [
      "Not routinely indicated",
      "Not routinely indicated",
      "Not routinely indicated"
    ]
  ],
  [
    "AF LV",
    {},
    {
      "mechanism": "af",
      "cardiac": "lv",
      "shunt": "no",
      "pfoimpact": "no"
    },
    [
      "Indicated",
      "Not routinely indicated",
      "Not routinely indicated"
    ]
  ],
  [
    "hemorrhage",
    {},
    {
      "event": "hemorrhage",
      "mechanism": "other",
      "cardiac": "none",
      "impact": "no",
      "shunt": "no",
      "pfoimpact": "no"
    },
    [
      "Not routinely indicated",
      "Not routinely indicated",
      "Not routinely indicated"
    ]
  ],
  [
    "IE",
    {},
    {
      "cardiac": "ie",
      "impact": "",
      "shunt": "no",
      "pfoimpact": "no"
    },
    [
      "Indicated",
      "Not routinely indicated",
      "Indicated"
    ]
  ],
  [
    "LAA",
    {},
    {
      "mechanism": "af",
      "cardiac": "laa",
      "shunt": "no",
      "pfoimpact": "no",
      "tee": "yes"
    },
    [
      "Indicated",
      "Not routinely indicated",
      "May be appropriate"
    ]
  ],
  [
    "positive shunt",
    {},
    {
      "bubblePrior": "positive"
    },
    [
      "Indicated",
      "Not routinely indicated",
      "May be appropriate"
    ]
  ],
  [
    "negative shunt",
    {},
    {
      "bubblePrior": "negative"
    },
    [
      "Indicated",
      "May be appropriate",
      "Not routinely indicated"
    ]
  ],
  [
    "no shunt impact",
    {},
    {
      "pfoimpact": "no"
    },
    [
      "Indicated",
      "Not routinely indicated",
      "Not routinely indicated"
    ]
  ],
  [
    "unknown shunt",
    {},
    {
      "shunt": "",
      "pfoimpact": ""
    },
    [
      "Indicated",
      "Insufficient information",
      "Not routinely indicated"
    ]
  ],
  [
    "missing event",
    {},
    {
      "event": ""
    },
    [
      "Insufficient information",
      "Insufficient information",
      "Insufficient information"
    ]
  ],
  [
    "acute",
    {},
    {
      "phase": "acute"
    },
    [
      "Defer to emergency team",
      "Defer to emergency team",
      "Defer to emergency team"
    ]
  ],
  [
    "unstable",
    {
      "stability": "unstable"
    },
    {},
    [
      "Defer to emergency team",
      "Defer to emergency team",
      "Defer to emergency team"
    ]
  ],
  [
    "TIA",
    {},
    {
      "event": "tia"
    },
    [
      "Indicated",
      "Indicated",
      "Not routinely indicated"
    ]
  ],
  [
    "adequate TTE",
    {},
    {
      "prior": "adequate"
    },
    [
      "Not routinely indicated",
      "Indicated",
      "Not routinely indicated"
    ]
  ],
  [
    "unknown prior",
    {},
    {
      "prior": ""
    },
    [
      "May be appropriate",
      "Indicated",
      "Not routinely indicated"
    ]
  ],
  [
    "conflicting shunt",
    {},
    {
      "shunt": "no"
    },
    [
      "Indicated",
      "Insufficient information",
      "Not routinely indicated"
    ]
  ],
  [
    "verified no shunt impact",
    {},
    {
      "shunt": "no",
      "pfoimpact": "no"
    },
    [
      "Indicated",
      "Not routinely indicated",
      "Not routinely indicated"
    ]
  ],
  [
    "cardiac question conflict",
    {},
    {
      "cardiac": "none"
    },
    [
      "Insufficient information",
      "Indicated",
      "Not routinely indicated"
    ]
  ]
];
for(const [name,a,b,want] of cases)assert.deepEqual(Object.values(ev({...c,...a},{...p,...b}).details.stroke).map(x=>x.status),want,name);
console.log(cases.length+' synthetic stroke software assertions passed.');
