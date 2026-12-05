import SwiftUI
import JavaScriptCore
import Vision
import PhotosUI
import UIKit
import ImageIO

struct Fact: Codable, Identifiable { let id: String; let label: String; let help: String }
struct Pathway: Codable, Identifiable { let id: String; let label: String; let facts: [Fact] }
struct Term: Codable, Identifiable { var id: String { term }; let term: String; let full: String; let category: String; let definition: String; let relevance: String; let ref: String; let aliases: [String] }
struct Reference: Codable { let title: String; let year: String; let url: String; let note: String }
struct Catalog: Codable {
    let pathways: [Pathway]; let stroke: [String:[String:String]]; let periop: [String:[String:String]]; let glossary: [Term]; let references: [String:Reference]
}
struct Branch: Codable { let status: String; let why: String; let missing: [String] }
struct Venue: Codable { let status: String; let why: String; let missing: [String]; let policy: String; let action: String }
struct ActionSummary: Codable { let headline: String; let indication: String; let site: String; let action: String; let why: String; let classification: String; let classificationReason: String; let scope: String; let formalAUC: String }
struct Adaptive: Codable { let completeness: String; let critical: [String]; let additional: [String] }
struct Stress: Codable { let stress: String; let stressWhy: String; let stressMissing: [String] }
struct Details: Codable {
    let confirmed: [String]; let missing: [String]; let reason: String; let priorityReason: String; let pre: String; let sequence: String; let override: String
    let adaptive: Adaptive; let venue: Venue; let summary: ActionSummary; let stroke: [String:Branch]?; let perioperative: Stress?
}
struct Decision: Codable {
    let status: String; let kind: String; let priority: String; let modality: String; let adjunct: String; let rationale: String; let questions: [String]; let refs: [String]; let details: Details
}
struct Candidate: Codable, Identifiable { var id: String { field }; let field: String; let value: String; let quote: String
    enum CodingKeys: String,CodingKey { case field = "id", value, quote }
}
struct Capture: Codable { let candidates: [Candidate]; let conflicts: [String] }
struct CaseInput: Codable {
    var age = 0; var setting = ""; var stability = "unknown"; var prior = "unknown"; var scenario = ""; var facts: [String] = []; var stroke: [String:String] = [:]; var periop: [String:String] = [:]; var venue: [String:String] = [:]; var ecg = ""
}
struct SavedReport: Identifiable {
    let id: String; let date: Date; let title: String; let result: Decision; let json: String
    var shareText: String { "EchoIndication — UNSIGNED RESEARCH DRAFT\n\(title)\n\(date.formatted())\n\n\(result.status)\n\(result.modality)\n\(result.rationale)\n\n\(result.details.venue.status)\n\(result.details.venue.why)\n\n\(json)" }
}
enum EngineFailure: LocalizedError {
    case unavailable, invalid
    var errorDescription: String? { self == .unavailable ? "Clinical engine could not load." : "Clinical engine returned an invalid response. No assessment issued." }
}
@MainActor final class AppModel: ObservableObject {
    @Published var catalog: Catalog?
    @Published var problem = ""
    @Published var tab = 0
    @Published var step = 0
    @Published var input = CaseInput()
    @Published var age = ""
    @Published var note = ""
    @Published var consent = false
    @Published var capture: Capture?
    private var capturedNote = ""
    @Published var approved = false
    @Published var result: SavedReport?
    @Published var reports: [SavedReport] = []
    @Published var busy = false
    @Published var captureToken = UUID()
    @Published var favorites: Set<String> = []
    private let engine = JSContext()
    init() {
        guard let url = Bundle.main.url(forResource: "Engine", withExtension: "js"), let code = try? String(contentsOf: url, encoding: .utf8), let engine else { problem = "Clinical engine missing. Rebuild the app."; return }
        engine.evaluateScript(code)
        do { catalog = try decode(Catalog.self, call("nativeCatalog", [])) } catch { problem = error.localizedDescription }
    }
    private func call(_ name: String, _ args: [Any]) throws -> String {
        guard let engine else { throw EngineFailure.unavailable }
        engine.exception = nil
        guard let result = engine.objectForKeyedSubscript(name)?.call(withArguments: args), engine.exception == nil, let text = result.toString(), !result.isUndefined else { throw EngineFailure.invalid }
        return text
    }
    private func decode<T: Decodable>(_ type: T.Type, _ text: String) throws -> T { try JSONDecoder().decode(type, from: Data(text.utf8)) }
    var pathway: Pathway? { catalog?.pathways.first { $0.id == input.scenario } }
    var isStroke: Bool { ["stroke","pfo","stroke_low"].contains(input.scenario) }
    var isPreop: Bool { ["preop","preop_sym"].contains(input.scenario) }
    var inpatient: Bool { ["Inpatient","ICU / CCU","Emergency department"].contains(input.setting) }
    func invalidate() { approved = false; result = nil }
    func start(scan: Bool = false) {
        captureToken = UUID(); busy = false; input = CaseInput(); age = ""; note = ""; capture = nil; approved = false; result = nil; problem = ""; step = scan ? 1 : 0; tab = 1
    }
    func setPath(_ id: String) {
        if input.scenario != id { input.scenario = id; input.facts = []; input.stroke = [:]; input.periop = [:]; input.venue = [:]; invalidate() }
    }
    func sample() {
        start(scan: true); consent = true
        note = "Age: 48\nSetting: Inpatient\nHemodynamically stable\nReferral question: stroke workup\nDiagnosis: ischemic stroke\nStroke mechanism: cryptogenic embolic\nPhase: stable inpatient workup\nECG normal\nRhythm monitoring: pending\nBrain and vascular imaging reviewed: yes\nCardiac question: unexplained embolic source\nCardiac imaging would change management: yes\nActionable shunt question: yes\nPFO detection would change management: yes"
        prefill()
    }
    func prefill() {
        guard consent else { problem = "Confirm synthetic data only before importing."; return }
        do { capture = try decode(Capture.self, call("nativePrefill", [note])); capturedNote = note; invalidate(); problem = "" } catch { problem = error.localizedDescription }
    }
    func applyCandidates() {
        guard consent, capturedNote == note, let capture else { problem = "The note changed. Extract candidate fields again."; return }
        let items = capture.candidates.sorted { ($0.field == "scenario" ? 0 : 1) < ($1.field == "scenario" ? 0 : 1) }
        for c in items where !capture.conflicts.contains(c.field) {
            switch c.field {
            case "age": if age.isEmpty { age = c.value }
            case "scenario": if input.scenario.isEmpty { setPath(c.value) }
            case "setting": if input.setting.isEmpty { input.setting = c.value; input.venue = [:] }
            case "stability": if input.stability == "unknown" { input.stability = c.value }
            case "prior": if input.prior == "unknown" { input.prior = c.value }
            case "ecg8": if input.ecg.isEmpty { input.ecg = c.value }
            default:
                if c.field.hasPrefix("st_"), isStroke { let k = String(c.field.dropFirst(3)); if input.stroke[k, default:""].isEmpty { input.stroke[k] = c.value } }
                if c.field.hasPrefix("po_"), isPreop { let k = String(c.field.dropFirst(3)); if input.periop[k, default:""].isEmpty { input.periop[k] = c.value } }
            }
        }
        invalidate(); step = 0
    }
    var contextualTerms: [Term] {
        let text = note + " " + (pathway?.label ?? "")
        guard let raw = try? call("nativeTerms",[text]), let items = try? decode([Term].self,raw) else { return [] }
        return Array(items.prefix(12))
    }
    func assess() {
        guard approved, catalog != nil else { return }
        input.age = Int(age) ?? 0
        do {
            let id = UUID().uuidString, now = Date()
            let raw = String(decoding: try JSONEncoder().encode(input), as: UTF8.self)
            let metadata = String(decoding: try JSONSerialization.data(withJSONObject: ["id":id,"time":ISO8601DateFormatter().string(from:now)]), as: UTF8.self)
            let response = try call("nativeAssess",[raw,metadata])
            guard let root = try JSONSerialization.jsonObject(with: Data(response.utf8)) as? [String:Any], let r = root["result"], let report = root["report"] else { throw EngineFailure.invalid }
            let decision = try JSONDecoder().decode(Decision.self, from: JSONSerialization.data(withJSONObject:r))
            let json = String(decoding:try JSONSerialization.data(withJSONObject:report,options:[.prettyPrinted,.sortedKeys]),as:UTF8.self)
            let saved = SavedReport(id:id,date:now,title:pathway?.label ?? "Unspecified question",result:decision,json:json)
            result = saved; reports.insert(saved,at:0); step = 4; problem = ""
        } catch { problem = error.localizedDescription; result = nil }
    }
    func recognize(_ images: [Data]) async {
        guard consent, !images.isEmpty, images.count <= 5, images.allSatisfy({ $0.count <= 8*1024*1024 }) else { problem = "Use up to five synthetic images, each under 8 MB."; return }
        let token = UUID(); captureToken = token; busy = true
        defer { if captureToken == token { busy = false } }
        do {
            let text = try await Task.detached(priority:.userInitiated) { () -> String in
                try images.map { data in
                    let req = VNRecognizeTextRequest()
                    req.recognitionLevel = .accurate; req.recognitionLanguages = ["en-US"]; req.usesLanguageCorrection = true
                    let source = CGImageSourceCreateWithData(data as CFData,nil)
                    let props = source.flatMap { CGImageSourceCopyPropertiesAtIndex($0,0,nil) as? [CFString:Any] }
                    let orientation = CGImagePropertyOrientation(rawValue:(props?[kCGImagePropertyOrientation] as? NSNumber)?.uint32Value ?? 1) ?? .up
                    try VNImageRequestHandler(data:data,orientation:orientation,options:[:]).perform([req])
                    let text = (req.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator:"\n")
                    guard !text.isEmpty else { throw EngineFailure.invalid }; return text
                }.joined(separator:"\n\n")
            }.value
            guard captureToken == token, consent else { return }; note = text; prefill()
        } catch { if captureToken == token { problem = "OCR could not read the image. Enter text manually." } }
    }
}

let ink = Color(red:0.035,green:0.19,blue:0.36)
let ocean = Color(red:0.02,green:0.42,blue:0.76)
let medicalNotice = "EchoIndication is an educational and research decision-support prototype. It does not replace physician judgment, direct patient evaluation, official guidelines or institutional policy. A qualified clinician must independently review every output. Do not use it for real patient care, referral rejection, discharge authorization or urgent clinical decisions. Use synthetic data only."

@main struct EchoIndicationApp: App {
    @StateObject private var model = AppModel()
    @AppStorage("appearance") private var appearance = "System"
    @AppStorage("largeText") private var largeText = false
    @AppStorage("noticeAcceptedV1") private var accepted = false
    var body: some Scene {
        WindowGroup {
            Group {
                if accepted { RootView(model:model) }
                else { Welcome { accepted = true } }
            }
            .tint(ocean)
            .preferredColorScheme(appearance == "Dark" ? .dark : appearance == "Light" ? .light : nil)
            .dynamicTypeSize(largeText ? DynamicTypeSize.xxLarge ... DynamicTypeSize.accessibility5 : DynamicTypeSize.xSmall ... DynamicTypeSize.accessibility5)
        }
    }
}
struct Hero: View {
    let eyebrow: String; let title: String; let subtitle: String; var symbol = "heart.text.square"
    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            HStack { Text(eyebrow.uppercased()).font(.caption.weight(.semibold)).tracking(2); Spacer(); Image(systemName:symbol).font(.system(size:30,weight:.light)) }
            Text(title).font(.largeTitle.bold()).fixedSize(horizontal:false,vertical:true)
            Text(subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.88)).fixedSize(horizontal:false,vertical:true)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(23).foregroundStyle(.white)
        .background(LinearGradient(colors:[ink,ocean],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:26))
    }
}
struct Panel<Content: View>: View {
    let title: String; let icon: String; @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment:.leading,spacing:13) { Label(title,systemImage:icon).font(.headline).foregroundStyle(ocean); content }
            .frame(maxWidth:.infinity,alignment:.leading).padding(17).background(Color(uiColor:.secondarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:20))
    }
}
struct Welcome: View {
    let onContinue: () -> Void
    @State private var agree = false
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:20) {
                Image(systemName:"heart.text.square.fill").font(.system(size:55)).foregroundStyle(ocean).accessibilityHidden(true)
                Text("EchoIndication").font(.largeTitle.bold())
                Hero(eyebrow:"Clinical research workspace",title:"Evidence. Clarity. Judgment.",subtitle:"Review echo referrals, explore imaging indications and understand the reasoning behind each decision.")
                Panel(title:"Important medical notice",icon:"shield.lefthalf.filled") { Text(medicalNotice).font(.subheadline).fixedSize(horizontal:false,vertical:true) }
                Toggle("I understand the research-use limitations",isOn:$agree).font(.subheadline)
                Button(action:onContinue) { Text("Enter workspace").font(.headline).frame(maxWidth:.infinity).padding(.vertical,8) }.buttonStyle(.borderedProminent).disabled(!agree)
            }.padding(22)
        }.background(Color(uiColor:.systemGroupedBackground))
    }
}
struct RootView: View {
    @ObservedObject var model: AppModel
    var body: some View {
        TabView(selection:$model.tab) {
            NavigationStack { HomeView(model:model) }.tabItem { Label("Home",systemImage:"house") }.tag(0)
            NavigationStack { AssessView(model:model) }.tabItem { Label("Assess",systemImage:"stethoscope") }.tag(1)
            NavigationStack { GlossaryView(model:model) }.tabItem { Label("Glossary",systemImage:"book") }.tag(2)
            NavigationStack { ReportsView(model:model) }.tabItem { Label("Reports",systemImage:"doc.text") }.tag(3)
            NavigationStack { SettingsView(model:model) }.tabItem { Label("Settings",systemImage:"gearshape") }.tag(4)
        }
    }
}
struct HomeView: View {
    @ObservedObject var model: AppModel
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:18) {
                Hero(eyebrow:"Research edition · 1.2",title:"Clinical insight,\nwith a reason.",subtitle:"Structured, evidence-linked support for echocardiography referral review.")
                if model.catalog == nil { Text(model.problem).foregroundStyle(.red) }
                action("New assessment","Start a guided clinical review","stethoscope"){model.start()}
                action("Scan a referral","On-device text recognition","doc.viewfinder"){model.start(scan:true)}
                action("Clinical glossary","Scientific definitions and relevance","book"){model.tab=2}
                Panel(title:"Research use only",icon:"shield") { Text("Supports — never replaces — physician judgment. Use synthetic cases only.").font(.subheadline); Button("Medical notice"){model.tab=4} }
                if let last = model.reports.first {
                    Panel(title:"Recent assessment",icon:"clock"){Text(last.title).font(.headline);Text(last.result.status).foregroundStyle(.secondary);Button("View reports"){model.tab=3}}
                }
            }.padding(18)
        }.background(Color(uiColor:.systemGroupedBackground)).navigationTitle("EchoIndication")
    }
    func action(_ title:String,_ sub:String,_ icon:String,_ action:@escaping()->Void)->some View {
        Button(action:action){
            HStack(spacing:14){Image(systemName:icon).font(.title2).foregroundStyle(.white).frame(width:54,height:54).background(LinearGradient(colors:[ocean,ink],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:15)); VStack(alignment:.leading,spacing:5){Text(title).font(.headline).foregroundStyle(.primary);Text(sub).font(.subheadline).foregroundStyle(.secondary)};Spacer();Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(ocean)}
                .padding(15).background(Color(uiColor:.secondarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:20))
        }.buttonStyle(.plain)
    }
}
struct AssessView: View {
    @ObservedObject var model: AppModel
    @State private var photos:[PhotosPickerItem]=[]
    @State private var camera = false
    @AppStorage("scanEnabled") private var scanEnabled = true
    let steps=["Context","Capture","Clinical details","Review"]
    var body: some View {
        Group {
            if model.step == 4, let report=model.result { ScrollView { ResultView(report:report,catalog:model.catalog).padding(18) }.background(Color(uiColor:.systemGroupedBackground)) }
            else {
                ScrollView {
                    VStack(alignment:.leading,spacing:17) {
                        Hero(eyebrow:"Step \(min(model.step+1,4)) of 4",title:steps[min(model.step,3)],subtitle:"Confirm the clinical question. Unknown is not a negative finding.",symbol:"list.clipboard")
                        ProgressView(value:Double(model.step+1),total:4).tint(ocean)
                        switch model.step { case 0: context; case 1: captureView; case 2: detailsView; default: review }
                        if !model.problem.isEmpty { Text(model.problem).font(.footnote).foregroundStyle(.red) }
                    }.padding(18)
                }.background(Color(uiColor:.systemGroupedBackground))
                .safeAreaInset(edge:.bottom) { HStack { if model.step>0 { Button("Back"){model.step-=1}.buttonStyle(.bordered) }; Spacer();Button(model.step==3 ? "Generate assessment" : "Continue"){ if model.step==3 {model.assess()} else {model.step+=1} }.buttonStyle(.borderedProminent).disabled(model.busy || (model.step==3 && (!model.approved || model.catalog == nil))) }.padding().background(.regularMaterial) }
            }
        }.navigationTitle("Assessment").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("New"){model.start()} }
            .onChange(of:model.input.scenario){_,_ in model.invalidate()}
            .onChange(of:model.input.setting){_,_ in model.input.venue = [:]; model.invalidate()}
            .sheet(isPresented:$camera) { CameraPicker { data in camera=false; if let data {Task{await model.recognize([data])}} }.ignoresSafeArea() }
            .onChange(of:photos) { _,items in
                let token=model.captureToken
                Task { var data:[Data]=[];for item in items { if let d=try? await item.loadTransferable(type:Data.self){data.append(d)} }; if token==model.captureToken && !data.isEmpty {await model.recognize(data)};photos=[] }
            }
    }
    var context: some View {
        Panel(title:"Patient context",icon:"person.crop.circle") {
            TextField("Age in years (adult)",text:$model.age).keyboardType(.numberPad).textFieldStyle(.roundedBorder).onChange(of:model.age){_,_ in model.invalidate()}
            choice("Care setting",selection:$model.input.setting,options:["":"Not established","Inpatient":"Inpatient","Outpatient":"Outpatient","Emergency department":"Emergency department","ICU / CCU":"ICU / CCU"])
            choice("Clinical stability",selection:$model.input.stability,options:["unknown":"Unknown","stable":"Confirmed stable","unstable":"Unstable / acute red flags"])
            choice("Previous echo",selection:$model.input.prior,options:["unknown":"Unknown","none":"No previous study","normal":"Normal / adequate","abnormal":"Abnormal","limited":"Limited"])
            choice("ECG interpretation",selection:$model.input.ecg,options:["":"Not documented","normal":"Normal ECG reported","af":"AF documented","abnormal":"Abnormal ECG reported"])
            if model.input.stability=="unstable" { Label("Do not delay emergency clinical evaluation.",systemImage:"exclamationmark.triangle.fill").foregroundStyle(.red).font(.subheadline.bold()) }
        }
    }
    var captureView: some View {
        VStack(spacing:15){
            Panel(title:"Referral capture",icon:"doc.viewfinder"){
                Toggle("Synthetic documents only",isOn:$model.consent).onChange(of:model.consent){_,v in if !v {model.captureToken=UUID();model.busy=false;model.capture=nil};model.invalidate()}
                Text("Apple Vision OCR reads printed English text on the device. Candidate fields require verification.").font(.footnote).foregroundStyle(.secondary)
                if scanEnabled {
                    HStack {
                        PhotosPicker(selection:$photos,maxSelectionCount:5,matching:.images){Label("Choose images",systemImage:"photo.on.rectangle")}.buttonStyle(.bordered).disabled(!model.consent || model.busy)
                        if UIImagePickerController.isSourceTypeAvailable(.camera){Button{camera=true}label:{Label("Camera",systemImage:"camera")}.buttonStyle(.bordered).disabled(!model.consent || model.busy)}
                    }
                }
                if model.busy { ProgressView("Reading images…") }
                TextEditor(text:$model.note).frame(minHeight:140).padding(6).background(Color(uiColor:.tertiarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:10)).onChange(of:model.note){_,_ in model.invalidate()}
                Button("Extract candidate fields"){model.prefill()}.buttonStyle(.borderedProminent).disabled(!model.consent || model.busy)
                Button("Try synthetic example"){model.sample()}
            }
            if let capture=model.capture {
                Panel(title:"Verify extracted information",icon:"checklist"){
                    ForEach(capture.candidates){c in VStack(alignment:.leading,spacing:5){Text(c.field+" → "+c.value).font(.subheadline.bold());Text(c.quote).font(.caption).foregroundStyle(.secondary)};Divider()}
                    ForEach(capture.conflicts,id:\.self){Text("Conflicting entries: "+$0).foregroundStyle(.orange)}
                    Text("Existing answers are retained. Unknown and conflicting entries require manual review.").font(.footnote)
                    Button("Apply candidate values"){model.applyCandidates()}.buttonStyle(.borderedProminent)
                }
            }
        }
    }
    var detailsView: some View {
        VStack(spacing:15){
            Panel(title:"Referral question",icon:"heart.text.square"){
                Picker("Clinical pathway",selection:Binding(get:{model.input.scenario},set:{model.setPath($0)})){
                    Text("Select a question").tag("");ForEach(model.catalog?.pathways ?? []){Text($0.label).tag($0.id)}
                }.pickerStyle(.menu)
                if model.isStroke { Text("TTE, Bubble Study and TEE are assessed independently.").font(.footnote) }
                if model.isPreop { Text("Resting TTE and stress imaging are assessed separately.").font(.footnote) }
                if !model.isStroke && !model.isPreop {
                    ForEach(model.pathway?.facts ?? []){f in Toggle(isOn:Binding(get:{model.input.facts.contains(f.id)},set:{v in if v {model.input.facts.append(f.id)}else{model.input.facts.removeAll{$0==f.id}};model.invalidate()})){VStack(alignment:.leading){Text(f.label);Text(f.help).font(.caption).foregroundStyle(.secondary)}}}
                }
            }
            if model.isStroke { specialized("Stroke & TIA",fields:model.catalog?.stroke ?? [:],order:["event","phase","mechanism","brain","rhythm","cardiac","impact","shunt","pfoimpact","prior","bubblePrior","tee"],values:$model.input.stroke) }
            if model.isPreop { specialized("Perioperative review",fields:model.catalog?.periop ?? [:],order:["operation","timing","risk","cardiac","prior","independent","capacity","overall","ischemia","stresssafe"],values:$model.input.periop) }
            if !model.contextualTerms.isEmpty {
                Panel(title:"Terms in this case",icon:"book"){
                    ForEach(model.contextualTerms){t in
                        DisclosureGroup(t.term+" — "+t.full){VStack(alignment:.leading,spacing:8){Text(t.definition);Text(t.relevance).font(.subheadline).foregroundStyle(.secondary)}.padding(.vertical,6)}
                    }
                    Button("Open full glossary"){model.tab=2}
                }
            }
            if model.inpatient {
                Panel(title:"Site of care",icon:"building.2"){
                    ForEach(["impact","discharge","followup","risk"],id:\.self){k in choice(["impact":"Imaging needed during this admission?","discharge":"Treating team confirms discharge otherwise appropriate?","followup":"Reliable outpatient follow-up arranged?","risk":"Time-critical concerns excluded?"][k] ?? k,selection:Binding(get:{model.input.venue[k,default:""]},set:{model.input.venue[k]=$0;model.invalidate()}),options:["":"Not established","yes":"Yes — verified","no":"No — verified"])}
                    if model.isStroke || model.isPreop || ["af","oncology"].contains(model.input.scenario) {
                        choice("Specialist confirms safe outpatient deferral without delaying treatment or secondary prevention?",selection:Binding(get:{model.input.venue["specialty",default:""]},set:{model.input.venue["specialty"]=$0;model.invalidate()}),options:["":"Not established","yes":"Yes — specialist verified","no":"No"])
                    }
                    choice("Clinician-confirmed timing",selection:Binding(get:{model.input.venue["timing",default:""]},set:{model.input.venue["timing"]=$0;model.invalidate()}),options:["":"Not established","early":"Early follow-up","routine":"Routine","urgent":"Urgent / before discharge"])
                }
            }
        }
    }
    var review: some View {
        Panel(title:"Verify before assessment",icon:"shield.checkered"){
            Text(model.pathway?.label ?? "Clinical question not established").font(.headline)
            Text("Age: \(model.age.isEmpty ? "Unknown" : model.age) · \(model.input.setting.isEmpty ? "Setting unknown" : model.input.setting) · \(model.input.stability)").font(.subheadline)
            Text("Indication, modality, timing and scope are independent. The assessment can identify missing information. Do not infer a negative finding from an unchecked item.").font(.subheadline)
            Toggle("I have verified the selected information and this is a synthetic case.",isOn:$model.approved)
            Text(medicalNotice).font(.caption).foregroundStyle(.secondary)
        }
    }
    func specialized(_ title:String,fields:[String:[String:String]],order:[String],values:Binding<[String:String]>)->some View {
        Panel(title:title,icon:"list.bullet.clipboard"){
            ForEach(order.filter{fields[$0] != nil},id:\.self){k in
                choice(fieldName(k),selection:Binding(get:{values.wrappedValue[k,default:""]},set:{values.wrappedValue[k]=$0;model.invalidate()}),options:fields[k] ?? [:])
            }
        }
    }
    func fieldName(_ key:String)->String {
        let map=["event":"Neurological event","phase":"Clinical phase","mechanism":"Stroke mechanism","brain":"Brain and vascular imaging reviewed?","rhythm":"Rhythm assessment","cardiac":"Cardiovascular findings / question","impact":"Would cardiac imaging change management?","shunt":"Actionable shunt question?","pfoimpact":"Would PFO detection change management?","prior":"Prior imaging relevance","bubblePrior":"Prior bubble study","tee":"Actionable unresolved TEE target?","operation":"Planned surgery","timing":"Surgical timing","risk":"Procedure risk","independent":"Independent echo indication?","capacity":"Functional capacity","overall":"Overall cardiovascular risk","ischemia":"Would ischemia testing change management?","stresssafe":"Stress test suitability"]
        return map[key] ?? key
    }
    func choice(_ label:String,selection:Binding<String>,options:[String:String])->some View {
        VStack(alignment:.leading,spacing:5){
            Text(label).font(.subheadline.weight(.semibold))
            Picker(label,selection:selection){ForEach(options.keys.sorted{a,b in if a=="" {return b != ""};if b=="" {return false};return (options[a] ?? a)<(options[b] ?? b)},id:\.self){k in Text(options[k] ?? k).tag(k)}}.pickerStyle(.menu).frame(maxWidth:.infinity,alignment:.leading).padding(8).background(Color(uiColor:.tertiarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:10)).onChange(of:selection.wrappedValue){_,_ in model.invalidate()}
        }
    }
}
struct ResultView: View {
    let report:SavedReport; let catalog:Catalog?
    @AppStorage("compactReport") private var compact = false
    @State private var pdfURL: URL?
    @State private var showPDF = false
    @State private var pdfError = ""
    var r:Decision {report.result}
    var statusColor:Color {r.kind=="danger" ? .red : r.kind=="ok" ? .green : r.kind=="warn" ? .orange : .secondary}
    var body: some View {
        VStack(alignment:.leading,spacing:15){
            Hero(eyebrow:"Clinical recommendation · research draft",title:r.details.summary.headline,subtitle:r.details.summary.site,symbol:r.kind=="ok" ? "checkmark.seal" : "list.bullet.clipboard")
            Panel(title:"At a glance",icon:"arrow.turn.down.right"){Text(r.details.summary.classification).font(.title2.bold()).foregroundStyle(statusColor);Text(r.details.summary.classificationReason).font(.subheadline);Divider();Text("Study: "+r.modality);Text("Timing: "+r.details.summary.site);Divider();Text("Recommended next action").font(.subheadline.bold()).foregroundStyle(ocean);Text(r.details.summary.action).font(.body);Text(r.details.summary.scope).font(.caption).foregroundStyle(.secondary)}
            Button { do { pdfURL = try ClinicalPDF.make(report); showPDF = true; pdfError = "" } catch { pdfError = "PDF could not be created: "+error.localizedDescription } } label:{Label("View & share clinical PDF",systemImage:"doc.richtext").font(.headline).frame(maxWidth:.infinity).padding(.vertical,6)}.buttonStyle(.borderedProminent)
            if !pdfError.isEmpty{Text(pdfError).foregroundStyle(.red).font(.caption)}
            Text(r.details.adaptive.completeness).font(.subheadline.weight(.semibold)).foregroundStyle(statusColor)
            Panel(title:"Modality & priority",icon:"waveform.path.ecg"){Text(r.modality).font(.title3.bold());Text(r.adjunct);Text(r.priority).font(.subheadline).foregroundStyle(.secondary)}
            if let branches=r.details.stroke {Panel(title:"Independent imaging decisions",icon:"square.stack"){ForEach(["TTE","Bubble study","TEE"],id:\.self){key in if let b=branches[key]{VStack(alignment:.leading,spacing:6){Text(key).font(.headline);Text(b.status).font(.subheadline.bold());Text(b.why).font(.subheadline);ForEach(b.missing,id:\.self){Text($0).font(.caption).foregroundStyle(.secondary)}};Divider()}}}}
            if let s=r.details.perioperative {Panel(title:"Stress imaging",icon:"figure.run"){Text(s.stress).font(.headline);Text(s.stressWhy);ForEach(s.stressMissing,id:\.self){Text($0).font(.caption)}}}
            Panel(title:"Clinical justification",icon:"checkmark.seal"){Text(r.rationale);Text(r.details.priorityReason).font(.subheadline)}
            Panel(title:"Missing information",icon:"questionmark.circle"){if r.details.adaptive.critical.isEmpty {Text("No main-decision blocker flagged by this narrow rule.").font(.subheadline)};ForEach(r.details.adaptive.critical,id:\.self){Text("• "+$0)};ForEach(r.details.adaptive.additional,id:\.self){Text("Additional: "+$0).font(.subheadline).foregroundStyle(.secondary)}}
            Panel(title:"Suggested site of care",icon:"calendar"){Text(r.details.venue.status).font(.headline);Text(r.details.venue.why);ForEach(r.details.venue.missing,id:\.self){Text("• "+$0).font(.subheadline)};Text(r.details.venue.policy).font(.caption)}
            if !compact {
                Panel(title:"Prior or parallel investigations",icon:"list.bullet.clipboard"){Text(r.details.pre);Text(r.details.sequence);Text(r.details.override).font(.caption)}
                Panel(title:"Verified findings",icon:"checklist"){ForEach(r.details.confirmed,id:\.self){Text($0).font(.subheadline)}}
            }
            Panel(title:"Scientific references",icon:"books.vertical"){Text(r.details.summary.formalAUC).font(.caption).foregroundStyle(.secondary);ForEach(r.refs,id:\.self){k in if let ref=catalog?.references[k],let url=URL(string:ref.url){Link(destination:url){VStack(alignment:.leading){Text(ref.title).font(.subheadline.weight(.semibold));Text(ref.year).font(.caption).foregroundStyle(.secondary)}}}};Text("Supporting references; exact rule mapping is not fully clinically validated.").font(.caption).foregroundStyle(.secondary)}
            Panel(title:"Governance",icon:"shield"){Text(medicalNotice).font(.caption);Text("Report ID: "+report.id).font(.caption2).textSelection(.enabled)}
            ShareLink(item:report.shareText){Label("Share full research report",systemImage:"square.and.arrow.up").frame(maxWidth:.infinity)}.buttonStyle(.borderedProminent)
            ShareLink(item:report.json){Label("Share JSON",systemImage:"doc.text").frame(maxWidth:.infinity)}.buttonStyle(.bordered)
        }.sheet(isPresented:$showPDF){if let url=pdfURL{PDFReportPreview(url:url)}}
    }
}
struct GlossaryView: View {
    @ObservedObject var model:AppModel
    @State private var search=""; @State private var category="All";@State private var onlyFavorites=false
    var terms:[Term]{(model.catalog?.glossary ?? []).filter{t in (category=="All" || t.category==category) && (!onlyFavorites || model.favorites.contains(t.id)) && (search.isEmpty || ([t.term,t.full,t.definition,t.relevance]+t.aliases).joined(separator:" ").localizedCaseInsensitiveContains(search))}.sorted{$0.term<$1.term}}
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:15){
                Hero(eyebrow:"Knowledge base",title:"Clinical glossary",subtitle:"Scientific terminology and relevance to imaging decisions.",symbol:"book")
                ScrollView(.horizontal,showsIndicators:false){HStack{ForEach(["All"]+Array(Set((model.catalog?.glossary ?? []).map(\.category))).sorted(),id:\.self){c in Button(c){category=c}.buttonStyle(.bordered).tint(category==c ? ocean : .secondary)}}}
                Toggle("Favorites only",isOn:$onlyFavorites).font(.subheadline)
                Text("\(terms.count) terms").font(.caption).foregroundStyle(.secondary)
                ForEach(terms){t in
                    Panel(title:t.term,icon:"book.closed"){HStack{Text(t.full).font(.headline);Spacer();Button{if model.favorites.contains(t.id){model.favorites.remove(t.id)}else{model.favorites.insert(t.id)}}label:{Image(systemName:model.favorites.contains(t.id) ? "star.fill" : "star")}.accessibilityLabel("Toggle favorite")};Text(t.definition);Text("Clinical relevance").font(.caption.bold()).foregroundStyle(ocean);Text(t.relevance).font(.subheadline);if let r=model.catalog?.references[t.ref],let url=URL(string:r.url){Link(r.title,destination:url).font(.caption)}}
                }
                if terms.isEmpty {ContentUnavailableView("No matching terms",systemImage:"magnifyingglass")}
            }.padding(18)
        }.background(Color(uiColor:.systemGroupedBackground)).navigationTitle("Glossary").searchable(text:$search,prompt:"Search terms or abbreviations")
    }
}
struct ReportsView: View {
    @ObservedObject var model:AppModel
    var body:some View {
        List {
            Section("Session reports — synthetic only"){
                if model.reports.isEmpty {ContentUnavailableView("No assessments yet",systemImage:"doc.text",description:Text("Completed assessments appear here until the app closes."))}
                ForEach(model.reports){r in NavigationLink{ScrollView{ResultView(report:r,catalog:model.catalog).padding(18)}.background(Color(uiColor:.systemGroupedBackground)).navigationTitle("Research report").navigationBarTitleDisplayMode(.inline)}label:{VStack(alignment:.leading,spacing:5){Text(r.title).font(.headline);Text(r.result.status).font(.subheadline);Text(r.date.formatted()).font(.caption).foregroundStyle(.secondary)}}}
            }
        }.navigationTitle("Reports")
    }
}
struct SettingsView: View {
    @ObservedObject var model:AppModel
    @AppStorage("appearance") private var appearance="System"
    @AppStorage("largeText") private var largeText=false
    @AppStorage("compactReport") private var compact=false
    @AppStorage("scanEnabled") private var scanEnabled=true
    @State private var clear=false
    var body:some View {
        Form {
            Section("Appearance"){
                Picker("Theme",selection:$appearance){ForEach(["System","Light","Dark"],id:\.self){Text($0).tag($0)}}
                Toggle("Larger text",isOn:$largeText)
            }
            Section("Clinical output"){
                Toggle("Concise screen display",isOn:$compact)
                LabeledContent("Full report export",value:"Always detailed")
                LabeledContent("Independent review",value:"Required")
            }
            Section("Image capture"){Toggle("Enable camera and photos",isOn:$scanEnabled);LabeledContent("OCR",value:"Apple Vision");LabeledContent("Processing",value:"On device")}
            Section("Legal & safety"){
                NavigationLink("Medical disclaimer"){ScrollView{Text(medicalNotice).padding()}.navigationTitle("Medical notice")}
                NavigationLink("Data handling"){ScrollView{Text("Use synthetic documents only. Image text is recognized locally. Reports are kept in session memory until closure or clearing; preferences persist. Generated PDF files are temporarily stored on the device for preview and sharing. Shared exports leave the app at your direction. No authenticated clinical record or certified audit log is provided.").padding()}.navigationTitle("Data handling")}
                Button("Clear session reports and case",role:.destructive){clear=true}
            }
            Section("About"){
                LabeledContent("App version",value:"1.2.0")
                LabeledContent("Clinical ruleset",value:"0.9.0")
                LabeledContent("Validation",value:"Research only")
                Link("Project & support",destination:URL(string:"https://github.com/ihamad888-code/Echoindication")!)
            }
        }.navigationTitle("Settings").confirmationDialog("Clear all session reports and current case?",isPresented:$clear,titleVisibility:.visible){Button("Clear",role:.destructive){model.reports=[];model.start();model.tab=4}}
    }
}
struct CameraPicker:UIViewControllerRepresentable {
    let completion:(Data?)->Void
    func makeCoordinator()->Coordinator{Coordinator(completion)}
    func makeUIViewController(context:Context)->UIImagePickerController{let c=UIImagePickerController();c.sourceType = .camera;c.delegate=context.coordinator;return c}
    func updateUIViewController(_ c:UIImagePickerController,context:Context){}
    final class Coordinator:NSObject,UIImagePickerControllerDelegate,UINavigationControllerDelegate{
        let completion:(Data?)->Void
        init(_ completion:@escaping(Data?)->Void){self.completion=completion}
        func imagePickerControllerDidCancel(_ picker:UIImagePickerController){completion(nil)}
        func imagePickerController(_ picker:UIImagePickerController,didFinishPickingMediaWithInfo info:[UIImagePickerController.InfoKey:Any]){completion((info[.originalImage] as? UIImage)?.jpegData(compressionQuality:0.82))}
    }
}
