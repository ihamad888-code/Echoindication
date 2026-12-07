import SwiftUI
import PhotosUI
import UIKit

struct AssessView: View {
    @ObservedObject var model: AppModel
    @State private var photos: [PhotosPickerItem] = []
    @State private var camera = false
    @State private var picker = false
    @AppStorage("scanEnabled") private var scanEnabled = true
    let steps = ["Context", "Capture", "Clinical details", "Review"]

    var body: some View {
        Group {
            if model.step == 4, let report = model.result {
                ScrollView { ResultView(model: model, report: report).padding(18) }.background(Brand.canvas)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        stepper
                        switch model.step {
                        case 0: context
                        case 1: captureView
                        case 2: detailsView
                        default: review
                        }
                        if !model.problem.isEmpty { StatusBanner(kind: "danger", title: L("Check input"), detail: model.problem) }
                    }.padding(18)
                }
                .background(Brand.canvas)
                .safeAreaInset(edge: .bottom) { footer }
            }
        }
        .navigationTitle(model.step == 4 ? L("Assessment result") : L("Assessment")).navigationBarTitleDisplayMode(.inline)
        .toolbar { Button { model.start() } label: { Label(L("New"), systemImage: "plus.circle") } }
        .onChange(of: model.input.scenario) { _, _ in model.invalidate() }
        .onChange(of: model.input.setting) { _, _ in model.input.venue = [:]; model.invalidate() }
        .sheet(isPresented: $camera) { CameraPicker { data in camera = false; if let data { Task { await model.recognize([data]) } } }.ignoresSafeArea() }
        .sheet(isPresented: $picker) { PathwayPicker(model: model) }
        .onChange(of: photos) { _, items in
            let token = model.captureToken
            Task {
                var data: [Data] = []
                for item in items { if let d = try? await item.loadTransferable(type: Data.self) { data.append(d) } }
                if token == model.captureToken && !data.isEmpty { await model.recognize(data) }
                photos = []
            }
        }
    }

    // Step indicator
    var stepper: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { i in
                    Button { model.step = i } label: {
                        VStack(spacing: 6) {
                            Capsule().fill(i <= model.step ? Brand.ocean : Color.secondary.opacity(0.25)).frame(height: 5)
                            Text(L(steps[i])).font(.caption2.weight(i == model.step ? .bold : .regular)).foregroundStyle(i == model.step ? Brand.ocean : .secondary).lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }.buttonStyle(.plain)
                }
            }
            Text(L(steps[min(model.step, 3)])).font(.system(.title2, design: .rounded).bold())
            Text(L("Confirm the clinical question. Unknown is not a negative finding.")).font(.subheadline).foregroundStyle(.secondary)
        }
    }
    var footer: some View {
        HStack {
            if model.step > 0 { Button(L("Back")) { model.step -= 1 }.buttonStyle(.bordered) }
            Spacer()
            Button(model.step == 3 ? L("Generate assessment") : L("Continue")) {
                if model.step == 3 { model.assess() } else { model.step += 1 }
            }
            .buttonStyle(.borderedProminent)
            .disabled(model.busy || (model.step == 3 && (!model.approved || model.catalog == nil)))
        }.padding().background(.regularMaterial)
    }

    // Step 1 — context
    var context: some View {
        Panel(title: L("Patient context"), icon: "person.crop.circle") {
            VStack(alignment: .leading, spacing: 5) {
                Text(L("Age (years)")).font(.subheadline.weight(.semibold))
                TextField(L("Adult age, 18–120"), text: $model.age).keyboardType(.numberPad).padding(10).background(Brand.field, in: RoundedRectangle(cornerRadius: 10))
                    .onChange(of: model.age) { _, _ in model.invalidate() }
            }
            choice("Care setting", selection: $model.input.setting, options: ["": "Not established", "Inpatient": "Inpatient", "Outpatient": "Outpatient", "Emergency department": "Emergency department", "ICU / CCU": "ICU / CCU"])
            choice("Clinical stability", selection: $model.input.stability, options: ["unknown": "Unknown", "stable": "Confirmed stable", "unstable": "Unstable / acute red flags"])
            choice("Previous echo", selection: $model.input.prior, options: ["unknown": "Unknown", "none": "No previous study", "normal": "Normal / adequate", "abnormal": "Abnormal", "limited": "Limited"])
            if ["normal", "abnormal", "limited"].contains(model.input.prior) {
                choice("When was the previous echo?", selection: $model.input.priorWhen, options: ["": "Not established", "lt1w": "Less than 1 week", "w1to4": "1–4 weeks", "m1to3": "1–3 months", "m3to12": "3–12 months", "gt1y": "More than 1 year"])
            }
            choice("Change in clinical status since the last echo?", selection: $model.input.change, options: ["": "Not established", "yes": "Yes — new symptoms, signs or haemodynamic change", "no": "No — clinician verified"])
            choice("ECG interpretation", selection: $model.input.ecg, options: ["": "Not documented", "normal": "Normal ECG reported", "af": "AF documented", "abnormal": "Abnormal ECG reported"])
            if model.input.stability == "unstable" {
                StatusBanner(kind: "danger", title: L("Emergency override"), detail: L("Do not delay emergency clinical evaluation. Routine triage rules are suspended."))
            }
        }
    }

    // Step 2 — capture
    var captureView: some View {
        VStack(spacing: 15) {
            Panel(title: L("Referral capture"), icon: "doc.viewfinder") {
                Toggle(L("Synthetic documents only"), isOn: $model.consent)
                    .onChange(of: model.consent) { _, v in if !v { model.captureToken = UUID(); model.busy = false; model.capture = nil }; model.invalidate() }
                Text(L("Apple Vision reads printed English text on the device. Every candidate field requires verification.")).font(.footnote).foregroundStyle(.secondary)
                if scanEnabled {
                    HStack {
                        PhotosPicker(selection: $photos, maxSelectionCount: 5, matching: .images) { Label(L("Images"), systemImage: "photo.on.rectangle") }
                            .buttonStyle(.bordered).disabled(!model.consent || model.busy)
                        if UIImagePickerController.isSourceTypeAvailable(.camera) {
                            Button { camera = true } label: { Label(L("Camera"), systemImage: "camera") }.buttonStyle(.bordered).disabled(!model.consent || model.busy)
                        }
                    }
                }
                if model.busy { ProgressView(L("Reading images…")) }
                TextEditor(text: $model.note).frame(minHeight: 150).padding(6).background(Brand.field, in: RoundedRectangle(cornerRadius: 10))
                    .onChange(of: model.note) { _, _ in model.invalidate() }
                HStack {
                    Button(L("Extract fields")) { model.prefill() }.buttonStyle(.borderedProminent).disabled(!model.consent || model.busy)
                    Spacer()
                    Button(L("Synthetic example")) { model.sample() }
                }
            }
            if let capture = model.capture {
                Panel(title: L("Verify extracted information"), icon: "checklist") {
                    if capture.candidates.isEmpty { Text(L("No supported fields recognised. Enter details manually.")).font(.subheadline).foregroundStyle(.secondary) }
                    ForEach(capture.candidates) { c in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack { Chip(text: c.field); Image(systemName: "arrow.right").font(.caption); Text(c.value).font(.subheadline.bold()) }
                            Text(L("“\(c.quote)”")).font(.caption).foregroundStyle(.secondary)
                        }
                        Divider()
                    }
                    ForEach(capture.conflicts, id: \.self) { Text("Conflicting entries: " + $0).foregroundStyle(Brand.amber) }
                    Text(L("Existing answers are kept. Unknown and conflicting entries require manual review.")).font(.footnote)
                    Button(L("Apply candidate values")) { model.applyCandidates() }.buttonStyle(.borderedProminent)
                }
            }
        }
    }

    // Step 3 — clinical details
    var detailsView: some View {
        VStack(spacing: 15) {
            Panel(title: L("Referral question"), icon: "heart.text.square") {
                Button { picker = true } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(model.pathway?.label ?? "Select a clinical pathway").font(.body.weight(.semibold)).foregroundStyle(model.pathway == nil ? Brand.ocean : .primary).multilineTextAlignment(.leading)
                            if let cat = model.categories.first(where: { $0.ids.contains(model.input.scenario) }) { Text(L(cat.name)).font(.caption).foregroundStyle(.secondary) }
                        }
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down").foregroundStyle(.secondary)
                    }.padding(12).background(Brand.field, in: RoundedRectangle(cornerRadius: 12))
                }.buttonStyle(.plain)
                if model.smartForm != nil { Text(L("Clinical change justifies repeat echo regardless of the interval; planned follow-up uses finding-specific intervals.")).font(.footnote).foregroundStyle(.secondary) }
                if model.isStroke { Text(L("TTE, bubble study and TEE are assessed independently.")).font(.footnote).foregroundStyle(.secondary) }
                if model.isPreop { Text(L("Resting TTE and stress imaging are assessed separately.")).font(.footnote).foregroundStyle(.secondary) }
                if !model.isStroke && !model.isPreop && model.smartForm == nil {
                    ForEach(model.pathway?.facts ?? []) { f in
                        Toggle(isOn: Binding(get: { model.input.facts.contains(f.id) }, set: { model.toggleFact(f.id, $0) })) {
                            VStack(alignment: .leading, spacing: 2) { Text(f.label).font(.subheadline); Text(f.help).font(.caption).foregroundStyle(.secondary) }
                        }
                    }
                }
                if model.input.scenario == "valve_surv" {
                    Button { model.toolsPath = [.surveillance]; model.tab = 2 } label: { Label(L("Open valve surveillance planner"), systemImage: "calendar.badge.clock") }.font(.subheadline)
                }
                if model.input.scenario == "onco_surv" {
                    Button { model.toolsPath = [.ctrcd]; model.tab = 2 } label: { Label(L("Open CTRCD classifier"), systemImage: "waveform.path") }.font(.subheadline)
                }
            }
            if model.isStroke { specialized("Stroke & TIA", form: "stroke", fields: model.catalog?.stroke ?? [:], order: ["event", "phase", "mechanism", "brain", "rhythm", "cardiac", "impact", "shunt", "pfoimpact", "prior", "bubblePrior", "tee"], values: $model.input.stroke) }
            if let sf = model.smartForm { specialized(sf.title, form: model.input.scenario, fields: sf.labels, order: sf.order, values: $model.input.form, names: sf.names, help: sf.help ?? [:]) }
            if model.isPreop { specialized("Perioperative review", form: "periop", fields: model.catalog?.periop ?? [:], order: ["operation", "timing", "risk", "cardiac", "prior", "independent", "capacity", "overall", "ischemia", "stresssafe"], values: $model.input.periop) }
            let terms = model.contextualTerms
            if !terms.isEmpty {
                Panel(title: L("Terms in this case"), icon: "book") {
                    ForEach(terms) { t in
                        DisclosureGroup(t.term + " — " + t.full) {
                            VStack(alignment: .leading, spacing: 8) { Text(t.definition); Text(t.relevance).font(.subheadline).foregroundStyle(.secondary) }.padding(.vertical, 6)
                        }
                    }
                }
            }
            if model.inpatient { siteOfCare }
        }
    }
    var siteOfCare: some View {
        Panel(title: L("Site of care"), icon: "building.2") {
            ForEach(["impact", "discharge", "followup", "risk"], id: \.self) { k in
                choice(venueLabel(k), selection: venueBinding(k), options: ["": "Not established", "yes": "Yes — verified", "no": "No — verified"])
            }
            if model.isStroke || model.isPreop || ["af", "oncology", "onco_surv"].contains(model.input.scenario) {
                choice("Specialist confirms safe outpatient deferral without delaying treatment or secondary prevention?", selection: venueBinding("specialty"), options: ["": "Not established", "yes": "Yes — specialist verified", "no": "No"])
            }
            choice("Clinician-confirmed timing", selection: venueBinding("timing"), options: ["": "Not established", "early": "Early follow-up", "routine": "Routine", "urgent": "Urgent / before discharge"])
        }
    }
    func venueLabel(_ k: String) -> String {
        L(["impact": "Imaging needed during this admission?", "discharge": "Treating team confirms discharge otherwise appropriate?", "followup": "Reliable outpatient follow-up arranged?", "risk": "Time-critical concerns excluded?"][k] ?? k)
    }
    func venueBinding(_ k: String) -> Binding<String> {
        Binding(get: { model.input.venue[k, default: ""] }, set: { model.input.venue[k] = $0; model.invalidate() })
    }

    // Step 4 — review
    var review: some View {
        VStack(spacing: 15) {
            Panel(title: L("Verify before assessment"), icon: "shield.checkered") {
                Text(model.pathway?.label ?? "Clinical question not established").font(.headline)
                HStack(spacing: 6) {
                    Chip(text: model.age.isEmpty ? "Age unknown" : "\(model.age) y")
                    Chip(text: model.input.setting.isEmpty ? "Setting unknown" : model.input.setting)
                    Chip(text: model.input.stability.capitalized, color: model.input.stability == "unstable" ? Brand.coral : Brand.ocean)
                }
                if !model.isStroke && !model.isPreop && model.smartForm == nil, let p = model.pathway {
                    Text(L("\(model.input.facts.count) of \(p.facts.count) required findings verified")).font(.subheadline).foregroundStyle(model.input.facts.count == p.facts.count ? Brand.mint : Brand.amber)
                }
                Text(L("Indication, modality, timing and scope are independent. Missing information is reported, never assumed negative.")).font(.subheadline)
                Toggle(L("I have verified the selected information and this is a synthetic case."), isOn: $model.approved)
            }
            if let preview = model.previewDecision(), let fix = preview.details.fix, !fix.isEmpty, preview.status == "Insufficient information" {
                FixPanel(model: model, items: fix, title: L("Before generating — answer the missing questions"))
            }
            Text(L(medicalNotice)).font(.caption).foregroundStyle(.secondary)
        }
    }

    // Helpers
    func specialized(_ title: String, form: String, fields: [String: [String: String]], order: [String], values: Binding<[String: String]>, names: [String: String] = [:], help: [String: String] = [:]) -> some View {
        let k = model.constraints(form, values.wrappedValue)
        return Panel(title: title, icon: "list.bullet.clipboard") {
            ForEach(order.filter { fields[$0] != nil }, id: \.self) { key in
                if let reason = k?.inactive[key] {
                    lockedField(names[key] ?? fieldName(key), reason: L(reason))
                } else {
                    let blocked = Set(k?.disabled[key] ?? [])
                    let allowed = (fields[key] ?? [:]).filter { $0.key.isEmpty || !blocked.contains($0.key) }
                    choice(names[key] ?? fieldName(key), selection: Binding(get: { values.wrappedValue[key, default: ""] }, set: { values.wrappedValue[key] = $0; model.enforceConstraints(); model.invalidate() }), options: allowed)
                    if let h = help[key] { Text(h).font(.caption).foregroundStyle(.secondary) }
                }
            }
            if let notes = k?.notes, !notes.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(notes, id: \.self) { Label($0, systemImage: "link.badge.plus").font(.caption).foregroundStyle(.secondary) }
                }.padding(.top, 4)
            }
        }
    }
    func lockedField(_ label: String, reason: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lock.fill").font(.footnote).foregroundStyle(.secondary).padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(L(label)).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                Text(reason).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(Brand.field.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
    }
    func fieldName(_ key: String) -> String {
        let map = ["event": "Neurological event", "phase": "Clinical phase", "mechanism": "Stroke mechanism", "brain": "Brain and vascular imaging reviewed?", "rhythm": "Rhythm assessment", "cardiac": "Cardiovascular findings / question", "impact": "Would cardiac imaging change management?", "shunt": "Actionable shunt question?", "pfoimpact": "Would PFO detection change management?", "prior": "Prior imaging relevance", "bubblePrior": "Prior bubble study", "tee": "Actionable unresolved TEE target?", "operation": "Planned surgery", "timing": "Surgical timing", "risk": "Procedure risk", "independent": "Independent echo indication?", "capacity": "Functional capacity", "overall": "Overall cardiovascular risk", "ischemia": "Would ischemia testing change management?", "stresssafe": "Stress test suitability"]
        return L(map[key] ?? key)
    }
    func sortedKeys(_ options: [String: String]) -> [String] {
        options.keys.sorted { a, b in
            if a == "" { return b != "" }
            if b == "" { return false }
            return (options[a] ?? a) < (options[b] ?? b)
        }
    }
    func choice(_ label: String, selection: Binding<String>, options: [String: String]) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(L(label)).font(.subheadline.weight(.semibold))
            Picker(L(label), selection: selection) {
                ForEach(sortedKeys(options), id: \.self) { k in Text(L(options[k] ?? k)).tag(k) }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(Brand.field, in: RoundedRectangle(cornerRadius: 10))
            .onChange(of: selection.wrappedValue) { _, _ in model.invalidate() }
        }
    }
}

// Searchable, categorised pathway picker.
struct PathwayPicker: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    var body: some View {
        NavigationStack {
            List {
                ForEach(model.categories) { cat in
                    let items = cat.ids.compactMap { model.pathway($0) }.filter { search.isEmpty || $0.label.localizedCaseInsensitiveContains(search) }
                    if !items.isEmpty {
                        Section(L(cat.name)) {
                            ForEach(items) { p in
                                Button {
                                    model.setPath(p.id); Haptics.tap(); dismiss()
                                } label: {
                                    HStack {
                                        Text(p.label).foregroundStyle(.primary)
                                        Spacer()
                                        if model.input.scenario == p.id { Image(systemName: "checkmark").foregroundStyle(Brand.ocean) }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: L("Search pathways"))
            .navigationTitle(L("Clinical pathway")).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L("Close")) { dismiss() } } }
        }
    }
}
