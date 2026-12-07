import SwiftUI
import JavaScriptCore
import Vision
import PhotosUI
import UIKit
import ImageIO
import LocalAuthentication

// MARK: - Engine models
struct Fact: Codable, Identifiable { let id: String; let label: String; let help: String }
struct Pathway: Codable, Identifiable { let id: String; let label: String; let facts: [Fact] }
struct PathwayCategory: Codable, Identifiable { var id: String { name }; let name: String; let ids: [String] }
struct Term: Codable, Identifiable { var id: String { term }; let term: String; let full: String; let category: String; let definition: String; let relevance: String; let ref: String; let aliases: [String] }
struct Reference: Codable { let title: String; let year: String; let url: String; let note: String }
struct Catalog: Codable {
    let pathways: [Pathway]; let stroke: [String:[String:String]]; let periop: [String:[String:String]]; let glossary: [Term]; let references: [String:Reference]
    let categories: [PathwayCategory]?; let version: String?; let ruleset: String?
    let forms: [String: SmartForm]?
}
struct SmartForm: Codable { let title: String; let order: [String]; let names: [String: String]; let labels: [String: [String: String]]; let help: [String: String]? }
struct ExplainItem: Codable, Hashable { let item: String; let why: String; let field: String? }
struct FixItem: Codable, Hashable { let label: String; let why: String; let form: String; let field: String; let type: String; let options: [String: String]?; let optional: Bool? }
struct Branch: Codable { let status: String; let why: String; let missing: [String]; let statusLabel: String? }
struct Venue: Codable { let status: String; let why: String; let missing: [String]; let policy: String; let action: String }
struct ActionSummary: Codable { let headline: String; let indication: String; let site: String; let action: String; let why: String; let classification: String; let classificationReason: String; let scope: String; let formalAUC: String }
struct Adaptive: Codable { let completeness: String; let critical: [String]; let additional: [String] }
struct Stress: Codable { let stress: String; let stressWhy: String; let stressMissing: [String] }
struct Details: Codable {
    let confirmed: [String]; let missing: [String]; let reason: String; let priorityReason: String; let pre: String; let sequence: String; let override: String
    let adaptive: Adaptive; let venue: Venue; let summary: ActionSummary; let stroke: [String:Branch]?; let perioperative: Stress?
    let trigger: String?
    let explain: [ExplainItem]?; let explainTitle: String?; let upgrade: [String]?; let upgradeTitle: String?
    let fix: [FixItem]?; let fixTitle: String?
}
struct FormConstraints: Codable { let disabled: [String:[String]]; let inactive: [String:String]; let notes: [String] }
struct Decision: Codable {
    let status: String; let kind: String; let priority: String; let modality: String; let adjunct: String; let rationale: String; let questions: [String]; let refs: [String]; let details: Details
    let statusLabel: String?
}
struct Candidate: Codable, Identifiable { var id: String { field }; let field: String; let value: String; let quote: String
    enum CodingKeys: String, CodingKey { case field = "id", value, quote }
}
struct Capture: Codable { let candidates: [Candidate]; let conflicts: [String] }
struct CaseInput: Codable {
    var age = 0; var setting = ""; var stability = "unknown"; var prior = "unknown"; var scenario = ""; var facts: [String] = []; var stroke: [String:String] = [:]; var periop: [String:String] = [:]; var venue: [String:String] = [:]; var ecg = ""
    var form: [String:String] = [:]; var change = ""; var lang = "en"; var priorWhen = ""
}
struct SavedReport: Identifiable, Codable {
    let id: String; let date: Date; let title: String; let result: Decision; let json: String
    var shareText: String { "EchoIndication — UNSIGNED RESEARCH DRAFT\n\(title)\n\(date.formatted())\n\n\(result.status)\n\(result.modality)\n\(result.rationale)\n\n\(result.details.venue.status)\n\(result.details.venue.why)\n\n\(json)" }
}
// Tools
struct SurveillanceResult: Codable { let status: String; let interval: String; let dueFrom: String; let dueTo: String; let rationale: String; let kind: String; let flags: [String]; let refs: [String]; let lesion: String?; let severity: String?; let nextInMonths: Int? }
struct ReferenceCard: Codable, Identifiable { let id: String; let title: String; let group: String; let columns: [String]; let rows: [[String]]; let notes: [String]; let ref: String }
struct CTRCDResult: Codable { let grade: String; let kind: String; let reason: String; let glsDecline: Double?; let efDrop: Double?; let notes: [String]; let refs: [String] }

enum EngineFailure: LocalizedError {
    case unavailable, invalid
    var errorDescription: String? { self == .unavailable ? "Clinical engine could not load." : "Clinical engine returned an invalid response. No assessment issued." }
}
enum ToolRoute: Hashable { case surveillance, reference, ctrcd }

let appVersion = "2.3.0"
let medicalNotice = "EchoIndication is an educational and research decision-support prototype. It does not replace physician judgment, direct patient evaluation, official guidelines or institutional policy. A qualified clinician must independently review every output. Do not use it for real patient care, referral rejection, discharge authorization or urgent clinical decisions. Use synthetic data only."

// MARK: - App model
@MainActor final class AppModel: ObservableObject {
    @Published var catalog: Catalog?
    @Published var references: [ReferenceCard] = []
    @Published var problem = ""
    @Published var tab = 0
    @Published var toolsPath: [ToolRoute] = []
    @Published var step = 0
    @Published var input = CaseInput()
    @Published var age = ""
    @Published var note = ""
    @Published var consent = false
    @Published var capture: Capture?
    private var capturedNote = ""
    @Published var approved = false
    @Published var result: SavedReport?
    @Published var reports: [SavedReport] = [] { didSet { persistReports() } }
    @Published var busy = false
    @Published var captureToken = UUID()
    @Published var favorites: Set<String> = [] { didSet { UserDefaults.standard.set(Array(favorites), forKey: "favoriteTerms") } }
    private let engine = JSContext()

    init() {
        favorites = Set(UserDefaults.standard.stringArray(forKey: "favoriteTerms") ?? [])
        guard let url = Bundle.main.url(forResource: "Engine", withExtension: "js"), let code = try? String(contentsOf: url, encoding: .utf8), let engine else { problem = "Clinical engine missing. Rebuild the app."; return }
        engine.evaluateScript(code)
        do {
            catalog = try decode(Catalog.self, call("nativeCatalog", [Lang.current]))
            references = try decode([ReferenceCard].self, call("nativeReference", [Lang.current]))
        } catch { problem = error.localizedDescription }
        reports = loadReports()
    }

    private func call(_ name: String, _ args: [Any]) throws -> String {
        guard let engine else { throw EngineFailure.unavailable }
        engine.exception = nil
        guard let result = engine.objectForKeyedSubscript(name)?.call(withArguments: args), engine.exception == nil, !result.isUndefined, let text = result.toString() else { throw EngineFailure.invalid }
        return text
    }
    private func decode<T: Decodable>(_ type: T.Type, _ text: String) throws -> T { try JSONDecoder().decode(type, from: Data(text.utf8)) }
    private func json(_ object: [String: Any]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: object) else { return "{}" }
        return String(decoding: data, as: UTF8.self)
    }

    func reloadCatalog() {
        if let raw = try? call("nativeCatalog", [Lang.current]), let c = try? decode(Catalog.self, raw) { catalog = c }
        if let raw = try? call("nativeReference", [Lang.current]), let r = try? decode([ReferenceCard].self, raw) { references = r }
    }
    var smartForm: SmartForm? { catalog?.forms?[input.scenario] }

    // Catalog helpers
    var pathway: Pathway? { catalog?.pathways.first { $0.id == input.scenario } }
    func pathway(_ id: String) -> Pathway? { catalog?.pathways.first { $0.id == id } }
    var categories: [PathwayCategory] { catalog?.categories ?? [PathwayCategory(name: "All pathways", ids: catalog?.pathways.map(\.id) ?? [])] }
    var isStroke: Bool { ["stroke", "pfo", "stroke_low"].contains(input.scenario) }
    var isPreop: Bool { ["preop", "preop_sym"].contains(input.scenario) }
    var inpatient: Bool { ["Inpatient", "ICU / CCU", "Emergency department"].contains(input.setting) }

    // Assessment flow
    func invalidate() { approved = false; result = nil }
    func start(scan: Bool = false) {
        captureToken = UUID(); busy = false; input = CaseInput(); age = ""; note = ""; capture = nil; approved = false; result = nil; problem = ""
        input.setting = UserDefaults.standard.string(forKey: "defaultSetting") ?? ""
        step = scan ? 1 : 0; tab = 1
    }
    func start(pathway id: String) { start(); setPath(id) }
    func setPath(_ id: String) {
        if input.scenario != id { input.scenario = id; input.facts = []; input.stroke = [:]; input.periop = [:]; input.form = [:]; input.venue = [:]; invalidate() }
    }
    func toggleFact(_ id: String, _ on: Bool) {
        if on { if !input.facts.contains(id) { input.facts.append(id) } } else { input.facts.removeAll { $0 == id } }
        invalidate()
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
                if c.field.hasPrefix("st_"), isStroke { let k = String(c.field.dropFirst(3)); if input.stroke[k, default: ""].isEmpty { input.stroke[k] = c.value } }
                if c.field.hasPrefix("po_"), isPreop { let k = String(c.field.dropFirst(3)); if input.periop[k, default: ""].isEmpty { input.periop[k] = c.value } }
            }
        }
        enforceConstraints(); invalidate(); step = 0; Haptics.tap()
    }
    var contextualTerms: [Term] {
        let text = note + " " + (pathway?.label ?? "")
        guard let raw = try? call("nativeTerms", [text]), let items = try? decode([Term].self, raw) else { return [] }
        return Array(items.prefix(12))
    }
    func assess() {
        guard approved, catalog != nil else { return }
        input.age = Int(age) ?? 0
        input.lang = Lang.current
        do {
            let id = UUID().uuidString, now = Date()
            let raw = String(decoding: try JSONEncoder().encode(input), as: UTF8.self)
            let metadata = json(["id": id, "time": ISO8601DateFormatter().string(from: now)])
            let response = try call("nativeAssess", [raw, metadata])
            guard let root = try JSONSerialization.jsonObject(with: Data(response.utf8)) as? [String: Any], let r = root["result"], let report = root["report"] else { throw EngineFailure.invalid }
            let decision = try JSONDecoder().decode(Decision.self, from: JSONSerialization.data(withJSONObject: r))
            let text = String(decoding: try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]), as: UTF8.self)
            let saved = SavedReport(id: id, date: now, title: pathway?.label ?? "Unspecified question", result: decision, json: text)
            result = saved; reports.insert(saved, at: 0); step = 4; problem = ""
            if decision.kind == "danger" || decision.status == "Insufficient information" { Haptics.warning() } else { Haptics.success() }
        } catch { problem = error.localizedDescription; result = nil }
    }

    // Form consistency: conflicting options are removed, non-applicable fields are locked and cleared.
    func constraints(_ form: String, _ values: [String: String]) -> FormConstraints? {
        let payload: [String: Any] = ["form": form, "values": values, "lang": Lang.current]
        guard let raw = try? call("nativeConstraints", [json(payload)]) else { return nil }
        return try? decode(FormConstraints.self, raw)
    }
    private func cleaned(_ values: [String: String], _ k: FormConstraints) -> [String: String] {
        var out = values
        for f in k.inactive.keys { out[f] = nil }
        for (f, opts) in k.disabled { if let cur = out[f], opts.contains(cur) { out[f] = nil } }
        return out
    }
    func enforceConstraints() {
        for _ in 0..<3 {
            var changed = false
            if let k = constraints("stroke", input.stroke) { let c = cleaned(input.stroke, k); if c != input.stroke { input.stroke = c; changed = true } }
            if let k = constraints("periop", input.periop) { let c = cleaned(input.periop, k); if c != input.periop { input.periop = c; changed = true } }
            if smartForm != nil, let k = constraints(input.scenario, input.form) { let c = cleaned(input.form, k); if c != input.form { input.form = c; changed = true } }
            if !changed { break }
        }
    }

    // Answer missing questions in place (result and review screens).
    func fixValue(_ f: FixItem) -> String {
        switch f.form {
        case "context":
            switch f.field {
            case "age": return age
            case "setting": return input.setting
            case "stability": return input.stability == "unknown" ? "" : input.stability
            case "prior": return input.prior == "unknown" ? "" : input.prior
            default: return ""
            }
        case "stroke": return input.stroke[f.field] ?? ""
        case "periop": return input.periop[f.field] ?? ""
        case "facts": return input.facts.contains(f.field) ? "yes" : ""
        default: return input.form[f.field] ?? ""
        }
    }
    func setFix(_ f: FixItem, _ value: String) {
        switch f.form {
        case "context":
            switch f.field {
            case "age": age = value
            case "setting": input.setting = value; input.venue = [:]
            case "stability": input.stability = value.isEmpty ? "unknown" : value
            case "prior": input.prior = value.isEmpty ? "unknown" : value
            default: break
            }
        case "stroke": input.stroke[f.field] = value.isEmpty ? nil : value
        case "periop": input.periop[f.field] = value.isEmpty ? nil : value
        case "facts":
            if value == "yes" { if !input.facts.contains(f.field) { input.facts.append(f.field) } } else { input.facts.removeAll { $0 == f.field } }
        default: input.form[f.field] = value.isEmpty ? nil : value
        }
        enforceConstraints()
    }
    func previewDecision() -> Decision? {
        var c = input; c.age = Int(age) ?? 0; c.lang = Lang.current
        guard let raw = try? JSONEncoder().encode(c),
              let resp = try? call("nativeAssess", [String(decoding: raw, as: UTF8.self), json(["id": "preview", "time": ""])]),
              let root = (try? JSONSerialization.jsonObject(with: Data(resp.utf8))) as? [String: Any],
              let r = root["result"],
              let data = try? JSONSerialization.data(withJSONObject: r) else { return nil }
        return try? JSONDecoder().decode(Decision.self, from: data)
    }
    func updateResult() {
        if let old = result { reports.removeAll { $0.id == old.id } }
        approved = true
        assess()
    }

    // Tools
    func surveillance(_ args: [String: Any]) -> SurveillanceResult? {
        var args = args; args["lang"] = Lang.current
        guard let raw = try? call("nativeSurveillance", [json(args)]) else { return nil }
        return try? decode(SurveillanceResult.self, raw)
    }
    func ctrcd(_ args: [String: Any]) -> CTRCDResult? {
        var args = args; args["lang"] = Lang.current
        guard let raw = try? call("nativeCTRCD", [json(args)]) else { return nil }
        return try? decode(CTRCDResult.self, raw)
    }

    // On-device text recognition
    func recognize(_ images: [Data]) async {
        guard consent, !images.isEmpty, images.count <= 5, images.allSatisfy({ $0.count <= 8 * 1024 * 1024 }) else { problem = "Use up to five synthetic images, each under 8 MB."; return }
        let token = UUID(); captureToken = token; busy = true
        defer { if captureToken == token { busy = false } }
        do {
            let text = try await Task.detached(priority: .userInitiated) { () -> String in
                try images.map { data in
                    let req = VNRecognizeTextRequest()
                    req.recognitionLevel = .accurate; req.recognitionLanguages = ["en-US"]; req.usesLanguageCorrection = true
                    let source = CGImageSourceCreateWithData(data as CFData, nil)
                    let props = source.flatMap { CGImageSourceCopyPropertiesAtIndex($0, 0, nil) as? [CFString: Any] }
                    let orientation = CGImagePropertyOrientation(rawValue: (props?[kCGImagePropertyOrientation] as? NSNumber)?.uint32Value ?? 1) ?? .up
                    try VNImageRequestHandler(data: data, orientation: orientation, options: [:]).perform([req])
                    let text = (req.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
                    guard !text.isEmpty else { throw EngineFailure.invalid }
                    return text
                }.joined(separator: "\n\n")
            }.value
            guard captureToken == token, consent else { return }
            note = text; prefill()
        } catch { if captureToken == token { problem = "OCR could not read the image. Enter text manually." } }
    }

    // Optional on-device report storage (off by default; file protection: complete)
    private var reportsURL: URL? {
        guard let dir = try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true) else { return nil }
        return dir.appendingPathComponent("reports.json")
    }
    private func persistReports() {
        guard let url = reportsURL else { return }
        if UserDefaults.standard.bool(forKey: "keepReports") {
            if let data = try? JSONEncoder().encode(Array(reports.prefix(200))) { try? data.write(to: url, options: [.atomic, .completeFileProtection]) }
        } else {
            try? FileManager.default.removeItem(at: url)
        }
    }
    private func loadReports() -> [SavedReport] {
        guard UserDefaults.standard.bool(forKey: "keepReports"), let url = reportsURL, let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([SavedReport].self, from: data)) ?? []
    }
    func storagePreferenceChanged() { persistReports() }
    func delete(_ report: SavedReport) { reports.removeAll { $0.id == report.id } }
}

// MARK: - App entry
@main struct EchoIndicationApp: App {
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var phase
    @AppStorage("appearance") private var appearance = "System"
    @AppStorage("largeText") private var largeText = false
    @AppStorage("noticeAcceptedV2") private var accepted = false
    @AppStorage("requireBiometric") private var requireBiometric = false
    @AppStorage("language") private var language = "en"
    @State private var locked = true
    var body: some Scene {
        WindowGroup {
            Group {
                if !accepted { Welcome { accepted = true; locked = false } }
                else if requireBiometric && locked { LockView { locked = false } }
                else { RootView(model: model) }
            }
            .tint(Brand.tint)
            .environment(\.layoutDirection, language == "ar" ? .rightToLeft : .leftToRight)
            .id(language)
            .onChange(of: language) { _, _ in model.reloadCatalog() }
            .preferredColorScheme(appearance == "Dark" ? .dark : appearance == "Light" ? .light : nil)
            .dynamicTypeSize(largeText ? DynamicTypeSize.xLarge ... DynamicTypeSize.accessibility5 : DynamicTypeSize.xSmall ... DynamicTypeSize.accessibility5)
            .onChange(of: phase) { _, newPhase in if newPhase == .background { locked = true } }
        }
    }
}

struct RootView: View {
    @ObservedObject var model: AppModel
    var body: some View {
        TabView(selection: $model.tab) {
            NavigationStack { HomeView(model: model) }.tabItem { Label(L("Home"), systemImage: "house.fill") }.tag(0)
            NavigationStack { AssessView(model: model) }.tabItem { Label(L("Assess"), systemImage: "stethoscope") }.tag(1)
            NavigationStack(path: $model.toolsPath) { ToolsView(model: model) }.tabItem { Label(L("Tools"), systemImage: "slider.horizontal.3") }.tag(2)
            NavigationStack { LibraryView(model: model) }.tabItem { Label(L("Library"), systemImage: "books.vertical.fill") }.tag(3)
            NavigationStack { ReportsView(model: model) }.tabItem { Label(L("Reports"), systemImage: "doc.text.fill") }.tag(4)
        }
    }
}

// MARK: - Onboarding and lock
struct Welcome: View {
    let onContinue: () -> Void
    @State private var agree = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 14) {
                    Image(systemName: "waveform.path.ecg.rectangle.fill").font(.system(size: 46)).foregroundStyle(Brand.gradient).accessibilityHidden(true)
                    VStack(alignment: .leading) {
                        Text(L("EchoIndication")).font(.system(.largeTitle, design: .rounded).bold())
                        Text(L("Right echo. Right time. Right indication.")).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                Hero(eyebrow: L("Version \(appVersion)"), title: L("Evidence. Clarity. Judgment."), subtitle: L("Structured referral review, surveillance planning and severity references — every output explains its reasoning."))
                feature("checklist.checked", "35 evidence-linked pathways", "Valve, HF, stroke, perioperative, oncology, pregnancy and more.")
                feature("calendar.badge.clock", "Clinical tools", "Valve surveillance planner, severity cards and CTRCD classifier.")
                feature("lock.shield", "Private by design", "Text recognition runs on the device. Reports stay in memory unless you choose otherwise.")
                Panel(title: L("Important medical notice"), icon: "shield.lefthalf.filled", tint: Brand.coral) { Text(L(medicalNotice)).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
                Toggle(L("I understand the research-use limitations"), isOn: $agree).font(.subheadline)
                Button(action: onContinue) { Text(L("Enter workspace")).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8) }
                    .buttonStyle(.borderedProminent).disabled(!agree)
            }.padding(22)
        }.background(Brand.canvas)
    }
    func feature(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.title3).foregroundStyle(Brand.ocean).frame(width: 30)
            VStack(alignment: .leading, spacing: 3) { Text(L(title)).font(.headline); Text(L(text)).font(.subheadline).foregroundStyle(.secondary) }
        }
    }
}

struct LockView: View {
    let onUnlock: () -> Void
    @State private var message = ""
    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "lock.shield.fill").font(.system(size: 64)).foregroundStyle(Brand.gradient)
            Text(L("EchoIndication is locked")).font(.title2.bold())
            Text(L("Authenticate to continue.")).foregroundStyle(.secondary)
            Button { authenticate() } label: { Label(L("Unlock"), systemImage: "faceid").font(.headline).frame(maxWidth: 240).padding(.vertical, 6) }
                .buttonStyle(.borderedProminent)
            if !message.isEmpty { Text(message).font(.footnote).foregroundStyle(.red).multilineTextAlignment(.center) }
            Spacer()
        }
        .padding(30).frame(maxWidth: .infinity).background(Brand.canvas)
        .task { authenticate() }
    }
    func authenticate() {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            message = L("Device authentication is unavailable. Turn off the lock in Settings.")
            onUnlock(); return
        }
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock EchoIndication") { success, _ in
            DispatchQueue.main.async {
                if success { onUnlock() } else { message = L("Authentication failed. Try again.") }
            }
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    let completion: (Data?) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(completion) }
    func makeUIViewController(context: Context) -> UIImagePickerController { let c = UIImagePickerController(); c.sourceType = .camera; c.delegate = context.coordinator; return c }
    func updateUIViewController(_ c: UIImagePickerController, context: Context) {}
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let completion: (Data?) -> Void
        init(_ completion: @escaping (Data?) -> Void) { self.completion = completion }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { completion(nil) }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) { completion((info[.originalImage] as? UIImage)?.jpegData(compressionQuality: 0.82)) }
    }
}
