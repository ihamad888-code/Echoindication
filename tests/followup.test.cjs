// 2.1 Smart repeat / follow-up reasoning — synthetic software assertions only; not clinical validation.
const fs=require('node:fs'),assert=require('node:assert/strict'),path=require('node:path');
const e=fs.readFileSync(path.join(__dirname,'../ios/App/Engine.js'),'utf8');
const run=new Function(e+'\nreturn {a:nativeAssess,cat:l=>JSON.parse(nativeCatalog(l)),k:v=>JSON.parse(nativeConstraints(JSON.stringify({form:"followup",values:v})))};')();
let n=0;const eq=(a,b,m)=>{assert.equal(a,b,m);n++;},ok=(c,m)=>{assert.ok(c,m);n++;};
const meta=JSON.stringify({id:'t',time:'2026-12-07T00:00:00Z'});
const go=(form,x={})=>JSON.parse(run.a(JSON.stringify({age:58,setting:'Inpatient',stability:'stable',prior:'normal',scenario:'followup',facts:[],stroke:{},periop:{},venue:{},ecg:'',form,...x}),meta)).result;
// Doctor scenario 1: LV thrombus on anticoagulation, repeat after 1 week
let r=go({reason:'planned',finding:'lvthrombus',interval:'lt1w'});
eq(r.status,'Not routinely indicated','early LV thrombus repeat not routine');ok(/3 months/.test(r.priority),'usual interval shown');ok(r.details.upgrade.length>=2,'explains what would change it');ok(r.details.explain.some(x=>/new event/i.test(x.item)),'asks about new events');
eq(go({reason:'planned',finding:'lvthrombus',interval:'lt1w',trigger:'yes'}).status,'Indicated','embolism / bleeding justifies early repeat');
eq(go({reason:'planned',finding:'lvthrombus',interval:'lt1w',impact:'yes'}).status,'Indicated','pending decision justifies early repeat');
eq(go({reason:'planned',finding:'lvthrombus',interval:'m3to12'}).status,'Indicated','due at 3 months');
// Doctor scenario 2: normal echo 2 days ago, new hypotension
r=go({reason:'change',change:'shock',interval:'lt1w'});
eq(r.status,'Indicated','clinical change overrides recent normal study');ok(/same day/i.test(r.priority),'urgent priority');ok(/regardless of the interval/.test(r.rationale),'explains interval irrelevance');ok(/URGENT/.test(r.details.summary.headline),'urgent headline');
eq(go({reason:'change'}).status,'Insufficient information','change must be specified');
eq(go({}).details.explain.length,1,'explains the missing reason');
eq(go({reason:'routine'}).status,'Not routinely indicated');eq(go({reason:'routine',impact:'yes'}).status,'Imaging pathway may be appropriate');
eq(go({reason:'inadequate'}).status,'Indicated','limited prior study');
eq(go({reason:'change',change:'shock'},{stability:'unstable'}).kind,'danger','instability still overrides');
// Arabic output keeps English clinical terms
r=go({reason:'change',change:'shock',interval:'lt1w'},{lang:'ar'});ok(/عاجل/.test(r.details.summary.headline),'Arabic headline');ok(/hemodynamic|Hypotension/.test(r.rationale),'English terms preserved');
ok(run.cat('ar').forms.followup.names.reason.includes('الإيكو'),'Arabic form');eq(run.cat('en').categories[0].name,'Repeat & follow-up','follow-up first');
ok(run.k({reason:'change'}).inactive.finding,'finding locked for change');ok(run.k({reason:'planned'}).inactive.change,'change locked for planned');
// Generic explanations and global change flag
const g=(sc,f,x={})=>JSON.parse(run.a(JSON.stringify({age:58,setting:'Inpatient',stability:'stable',prior:'normal',scenario:sc,facts:f,stroke:{},periop:{},venue:{},ecg:'',...x}),meta)).result;
r=g('hf',[]);ok(r.details.explain.length===2&&r.details.explain.every(x=>x.why.length>10),'every missing item has a reason');ok(/2 items/.test(r.details.explainTitle),'explain title');
r=g('repeat',['stable','surveillance']);eq(r.status,'Not routinely indicated');ok(r.details.upgrade.length===4,'generic upgrade list');
eq(g('repeat',['stable','surveillance'],{change:'yes'}).status,'Imaging pathway may be appropriate','reported clinical change upgrades a low-yield repeat');
console.log(n+' smart follow-up assertions passed; no clinical validation implied.');
// 2.2 defects and Arabic
{const A=c=>JSON.parse(run.a(JSON.stringify({age:58,setting:'Inpatient',stability:'stable',prior:'unknown',facts:[],stroke:{},periop:{},venue:{},ecg:'',...c}),meta)).result;
let x=A({scenario:'hf',venue:{impact:'yes'}});assert.equal(x.details.venue.status,'Clarification required','no false priority conflict');assert.ok(!/conflict/i.test(x.details.summary.headline));
x=A({scenario:'repeat',facts:['stable']});assert.equal(x.details.pathway,'Repeat / follow-up echo','legacy repeat routed');
x=A({scenario:'hf',facts:['hfnew','hfpath'],prior:'normal',priorWhen:'w1to4'});assert.ok(x.details.explain.some(e=>/Recent previous echo/.test(e.item)),'recent prior flagged');
x=A({scenario:'hf',venue:{impact:'yes'},lang:'ar'});assert.ok(/[؀-ۿ]/.test(x.rationale)&&/[؀-ۿ]/.test(x.details.venue.status)&&/[؀-ۿ]/.test(x.details.summary.headline),'Arabic result text');assert.equal(x.status,'Insufficient information','status key kept for app logic');
x=A({scenario:'pfo',stroke:{event:'ischemic',phase:'workup'},lang:'ar'});assert.ok(Object.values(x.details.stroke).every(b=>b.statusLabel&&b.status),'branch labels localized');
console.log('6 defect / Arabic assertions passed.');}
// 2.3 answer-in-place
{const A=c=>JSON.parse(run.a(JSON.stringify({age:58,setting:'Inpatient',stability:'stable',prior:'unknown',facts:[],stroke:{},periop:{},venue:{},ecg:'',...c}),meta)).result;
let x=A({scenario:'followup',form:{reason:'planned'},stability:'unknown'});
assert.deepEqual(x.details.fix.filter(f=>!f.optional).map(f=>f.field),['stability','finding','interval'],'all decision-critical questions at once');
assert.ok(x.details.fix.every(f=>f.type==='number'||f.type==='fact'||f.type==='pathway'||(f.options&&Object.keys(f.options).length)),'every choice has options');
x=A({scenario:'hf'});assert.deepEqual(x.details.fix.map(f=>f.type),['fact','fact'],'facts answerable in place');
x=A({scenario:'pfo',stroke:{event:'suspected'}});assert.equal(x.details.fix.length,0,'no questions during emergency override');
x=A({scenario:'pfo',stroke:{event:'ischemic'}});assert.ok(x.details.fix.some(f=>f.field==='phase'&&!f.optional)&&x.details.fix.some(f=>f.optional),'stroke: required plus remaining');
x=A({scenario:'followup',form:{reason:'planned'},stability:'unknown',lang:'ar'});assert.ok(/أجب على/.test(x.details.fixTitle)&&x.details.fix[0].form==='context','Arabic title, structural keys kept');
console.log('6 answer-in-place assertions passed.');}
