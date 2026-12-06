import SwiftUI

struct ToolsView: View {
    @ObservedObject var model: AppModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Hero(eyebrow: L("Clinical tools"), title: L("Quantify. Plan. Classify."), subtitle: L("Guideline-based helpers for the echo lab. Every result shows its source."), symbol: "slider.horizontal.3")
                NavigationLink(value: ToolRoute.surveillance) { toolRow("Valve surveillance planner", "Next TTE interval and due window for native and prosthetic valves · ACC/AHA 2020", "calendar.badge.clock", Brand.mint) }
                NavigationLink(value: ToolRoute.reference) { toolRow("Severity reference cards", "AS, MS, MR, AR, TR, LV, RV, diastolic, PH probability, effusion, CTRCD", "tablecells", Brand.ocean) }
                NavigationLink(value: ToolRoute.ctrcd) { toolRow("CTRCD classifier", "Cancer-therapy related cardiac dysfunction from LVEF, GLS and biomarkers · ESC 2022", "waveform.path", Brand.amber) }
                Label(L("Tools support, and never replace, clinical judgment and local protocols."), systemImage: "info.circle").font(.footnote).foregroundStyle(.secondary)
            }.padding(18)
        }
        .background(Brand.canvas)
        .navigationTitle(L("Tools"))
        .navigationDestination(for: ToolRoute.self) { route in
            switch route {
            case .surveillance: SurveillanceView(model: model)
            case .reference: ReferenceListView(model: model)
            case .ctrcd: CTRCDView(model: model)
            }
        }
    }
    func toolRow(_ title: String, _ sub: String, _ icon: String, _ tint: Color) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title3.weight(.semibold)).foregroundStyle(.white).frame(width: 50, height: 50)
                .background(LinearGradient(colors: [tint, Brand.ink], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(L(title)).font(.headline).foregroundStyle(.primary)
                Text(L(sub)).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
        }
        .padding(14).background(Brand.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

// MARK: - Valve surveillance planner
struct SurveillanceView: View {
    @ObservedObject var model: AppModel
    @State private var mode = "native"
    @State private var lesion = "AS"
    @State private var severity = "moderate"
    @State private var prosthesis = "bioSAVR"
    @State private var yearsSince = 1
    @State private var hasLastEcho = true
    @State private var lastEcho = Calendar.current.date(byAdding: .month, value: -12, to: Date()) ?? Date()
    @State private var symptoms = false
    @State private var lvChange = false

    var args: [String: Any] {
        var a: [String: Any] = ["symptoms": symptoms]
        if hasLastEcho { a["lastEcho"] = isoDay(lastEcho) }
        if mode == "native" { a["lesion"] = lesion; a["severity"] = severity; a["lvChange"] = lvChange }
        else { a["prosthesis"] = prosthesis; a["yearsSince"] = yearsSince }
        return a
    }
    var result: SurveillanceResult? { model.surveillance(args) }

    var body: some View {
        Form {
            Section {
                Picker(L("Valve"), selection: $mode) { Text(L("Native valve")).tag("native"); Text(L("Prosthetic valve")).tag("prosthetic") }.pickerStyle(.segmented)
            }
            if mode == "native" {
                Section(L("Lesion")) {
                    Picker(L("Lesion"), selection: $lesion) {
                        Text(L("Aortic stenosis")).tag("AS"); Text(L("Aortic regurgitation")).tag("AR"); Text(L("Primary mitral regurgitation")).tag("MR"); Text(L("Rheumatic mitral stenosis")).tag("MS")
                    }
                    Picker(L("Severity"), selection: $severity) {
                        Text(lesion == "MS" ? "Progressive (MVA >1.5 cm²)" : "Mild").tag("mild")
                        Text(lesion == "MS" ? "Severe (MVA 1.0–1.5 cm²)" : "Moderate").tag("moderate")
                        Text(lesion == "MS" ? "Very severe (MVA ≤1.0 cm²)" : "Severe").tag("severe")
                    }
                    Toggle(L("Progressive LV dilation / falling LVEF / rising PASP"), isOn: $lvChange)
                }
            } else {
                Section(L("Prosthesis")) {
                    Picker(L("Type"), selection: $prosthesis) { Text(L("Surgical bioprosthesis")).tag("bioSAVR"); Text(L("TAVI")).tag("TAVI"); Text(L("Mechanical")).tag("mechanical") }
                    if prosthesis == "bioSAVR" { Stepper(L("Years since implant: \(yearsSince)"), value: $yearsSince, in: 0...30) }
                }
            }
            Section(L("Clinical status")) {
                Toggle(L("New or worsening symptoms"), isOn: $symptoms)
                Toggle(L("Last echo date known"), isOn: $hasLastEcho)
                if hasLastEcho { DatePicker(L("Last echo"), selection: $lastEcho, in: ...Date(), displayedComponents: .date) }
            }
            if let r = result {
                Section(L("Recommendation")) {
                    StatusBanner(kind: r.kind, title: r.interval, detail: r.status).listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                    if !r.dueFrom.isEmpty { LabeledContent(L("Due window"), value: r.dueTo.isEmpty || r.dueTo == r.dueFrom ? display(r.dueFrom) : "\(display(r.dueFrom)) → \(display(r.dueTo))") }
                    if let m = r.nextInMonths { LabeledContent(L("Next milestone"), value: m == 0 ? "Due now" : "in \(m) months") }
                    Text(r.rationale).font(.subheadline)
                    ForEach(r.flags, id: \.self) { Label($0, systemImage: "flag.fill").font(.footnote).foregroundStyle(Brand.amber) }
                }
                Section(L("Evidence")) {
                    ForEach(r.refs, id: \.self) { k in if let ref = model.catalog?.references[k], let url = URL(string: ref.url) { Link(L("\(ref.title) · \(ref.year)"), destination: url).font(.footnote) } }
                    ShareLink(item: summary(r)) { Label(L("Share recommendation"), systemImage: "square.and.arrow.up") }
                }
            }
        }
        .navigationTitle(L("Valve surveillance")).navigationBarTitleDisplayMode(.inline)
    }
    func isoDay(_ d: Date) -> String {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = .current
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 2000, c.month ?? 1, c.day ?? 1)
    }
    func display(_ iso: String) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyyy-MM-dd"
        guard let d = f.date(from: iso) else { return iso }
        let out = DateFormatter(); out.dateStyle = .medium; out.timeZone = TimeZone(identifier: "UTC")
        return out.string(from: d)
    }
    func summary(_ r: SurveillanceResult) -> String {
        "EchoIndication — valve surveillance (research)\n\(r.lesion ?? "") \(r.severity ?? "")\nInterval: \(r.interval)\nDue: \(r.dueFrom) \(r.dueTo)\n\(r.rationale)\n" + r.flags.map { "• " + $0 }.joined(separator: "\n")
    }
}

// MARK: - Severity reference cards
struct ReferenceListView: View {
    @ObservedObject var model: AppModel
    @State private var search = ""
    var groups: [String] { Array(Set(model.references.map(\.group))).sorted() }
    var body: some View {
        List {
            ForEach(groups, id: \.self) { g in
                Section(g) {
                    ForEach(model.references.filter { $0.group == g && (search.isEmpty || $0.title.localizedCaseInsensitiveContains(search)) }) { card in
                        NavigationLink { ReferenceCardView(model: model, card: card) } label: { Label(card.title, systemImage: "tablecells") }
                    }
                }
            }
        }
        .searchable(text: $search, prompt: L("Search cards"))
        .navigationTitle(L("Severity cards")).navigationBarTitleDisplayMode(.inline)
    }
}

struct ReferenceCardView: View {
    @ObservedObject var model: AppModel
    let card: ReferenceCard
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(card.title).font(.system(.title2, design: .rounded).bold())
                ScrollView(.horizontal, showsIndicators: false) {
                    Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                        GridRow {
                            ForEach(card.columns.indices, id: \.self) { i in
                                Text(card.columns[i]).font(.caption.weight(.bold)).foregroundStyle(i == card.columns.count - 1 && card.columns.count > 2 ? Brand.coral : Brand.ocean)
                            }
                        }
                        Divider()
                        ForEach(card.rows.indices, id: \.self) { r in
                            GridRow {
                                ForEach(card.rows[r].indices, id: \.self) { c in
                                    Text(card.rows[r][c]).font(c == 0 ? Font.subheadline.weight(.semibold) : Font.subheadline.monospacedDigit()).fixedSize(horizontal: false, vertical: true).frame(maxWidth: c == 0 ? 170 : 150, alignment: .leading)
                                }
                            }
                            if r < card.rows.count - 1 { Divider() }
                        }
                    }
                    .padding(16)
                    .background(Brand.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                if !card.notes.isEmpty {
                    Panel(title: L("Clinical notes"), icon: "lightbulb") { ForEach(card.notes, id: \.self) { Text("• " + $0).font(.subheadline) } }
                }
                if let ref = model.catalog?.references[card.ref], let url = URL(string: ref.url) {
                    Link(destination: url) { Label(L("\(ref.title) · \(ref.year)"), systemImage: "book.closed").font(.footnote) }
                }
                Text(L("Integrate multiple parameters; no single value defines severity. Verify against the current guideline and local protocol.")).font(.caption).foregroundStyle(.secondary)
            }.padding(18)
        }
        .background(Brand.canvas).navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - CTRCD classifier
struct CTRCDView: View {
    @ObservedObject var model: AppModel
    @State private var baselineEF = ""
    @State private var currentEF = ""
    @State private var baselineGLS = ""
    @State private var currentGLS = ""
    @State private var biomarker = false
    var result: CTRCDResult? {
        func n(_ s: String) -> Any { Double(s.replacingOccurrences(of: ",", with: ".")) ?? "" }
        return model.ctrcd(["baselineEF": n(baselineEF), "currentEF": n(currentEF), "baselineGLS": n(baselineGLS), "currentGLS": n(currentGLS), "biomarkerRise": biomarker])
    }
    var body: some View {
        Form {
            Section(L("LVEF (%)")) {
                field("Baseline LVEF", $baselineEF, "e.g. 62")
                field("Current LVEF", $currentEF, "e.g. 55")
            }
            Section {
                field("Baseline GLS", $baselineGLS, "e.g. -20")
                field("Current GLS", $currentGLS, "e.g. -16.5")
            } header: { Text(L("Global longitudinal strain (%)")) } footer: { Text(L("Enter GLS as measured (negative values). Same vendor and software as baseline.")) }
            Section { Toggle(L("New rise in troponin or natriuretic peptide"), isOn: $biomarker) }
            if let r = result {
                Section(L("Classification")) {
                    StatusBanner(kind: r.kind, title: r.grade, detail: r.reason).listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                    if let d = r.efDrop { LabeledContent(L("LVEF change"), value: String(format: "%+.1f points", -d)) }
                    if let g = r.glsDecline { LabeledContent(L("Relative GLS decline"), value: String(format: "%.1f%%", g)) }
                    ForEach(r.notes, id: \.self) { Text("• " + $0).font(.footnote).foregroundStyle(.secondary) }
                }
                Section(L("Evidence")) {
                    ForEach(r.refs, id: \.self) { k in if let ref = model.catalog?.references[k], let url = URL(string: ref.url) { Link(L("\(ref.title) · \(ref.year)"), destination: url).font(.footnote) } }
                }
            }
        }
        .navigationTitle(L("CTRCD classifier")).navigationBarTitleDisplayMode(.inline)
    }
    func field(_ label: String, _ value: Binding<String>, _ hint: String) -> some View {
        HStack {
            Text(L(label))
            Spacer()
            TextField(hint, text: value).keyboardType(.numbersAndPunctuation).multilineTextAlignment(.trailing).frame(maxWidth: 120)
        }
    }
}
