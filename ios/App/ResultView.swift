import SwiftUI

struct ResultView: View {
    @ObservedObject var model: AppModel
    let report: SavedReport
    @AppStorage("compactReport") private var compact = false
    @State private var pdf: PDFItem?
    @State private var pdfError = ""
    var r: Decision { report.result }
    var color: Color { kindColor(r.kind) }
    var extraExplain: [ExplainItem] {
        let all = r.details.explain ?? []
        guard let fix = r.details.fix, !fix.isEmpty else { return all }
        let labels = Set(fix.map(\.label))
        return all.filter { !labels.contains($0.item) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            header
            StatusBanner(kind: r.kind, title: r.details.summary.classification, detail: r.details.summary.classificationReason)
            if let trigger = r.details.trigger {
                Label(trigger, systemImage: "bolt.trianglebadge.exclamationmark.fill").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.coral)
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Brand.coral.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            if let fix = r.details.fix, !fix.isEmpty {
                FixPanel(model: model, items: fix, title: r.details.fixTitle ?? L("Questions that could change this result"), editable: model.result?.id == report.id, onUpdate: { model.updateResult() })
            }
            keyFacts
            if !extraExplain.isEmpty {
                let items = extraExplain
                Panel(title: r.details.explainTitle ?? L("Questions that could change this result"), icon: "questionmark.bubble", tint: Brand.amber) {
                    ForEach(items, id: \.self) { x in
                        VStack(alignment: .leading, spacing: 3) {
                            Label(x.item, systemImage: "circle.dashed").font(.subheadline.weight(.semibold))
                            Text(x.why).font(.caption).foregroundStyle(.secondary).padding(.leading, 28)
                        }
                    }
                }
            }
            if let up = r.details.upgrade, !up.isEmpty {
                Panel(title: r.details.upgradeTitle ?? L("This result would change if"), icon: "arrow.triangle.branch", tint: Brand.sky) {
                    ForEach(up, id: \.self) { Label($0, systemImage: "arrow.up.right.circle").font(.subheadline) }
                }
            }
            Panel(title: L("Recommended next action"), icon: "arrow.turn.down.right") {
                Text(r.details.summary.action)
                Text(r.details.summary.scope).font(.caption).foregroundStyle(.secondary)
            }
            Button { makePDF() } label: { Label(L("View & share clinical PDF"), systemImage: "doc.richtext").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6) }
                .buttonStyle(.borderedProminent)
            if !pdfError.isEmpty { Text(pdfError).foregroundStyle(.red).font(.caption) }
            if let branches = r.details.stroke { strokeBranches(branches) }
            if let s = r.details.perioperative {
                Panel(title: L("Stress imaging (separate decision)"), icon: "figure.run") {
                    Text(s.stress).font(.headline)
                    Text(s.stressWhy).font(.subheadline)
                    ForEach(s.stressMissing, id: \.self) { Text("• " + $0).font(.caption).foregroundStyle(.secondary) }
                }
            }
            Panel(title: L("Clinical justification"), icon: "checkmark.seal") {
                Text(r.rationale)
                Text(r.details.priorityReason).font(.subheadline).foregroundStyle(.secondary)
            }
            Panel(title: L("Missing information"), icon: "questionmark.circle", tint: r.details.adaptive.critical.isEmpty ? Brand.ocean : Brand.amber) {
                Text(r.details.adaptive.completeness).font(.subheadline.weight(.semibold)).foregroundStyle(color)
                if r.details.adaptive.critical.isEmpty { Text(L("No main-decision blocker flagged by this narrow rule.")).font(.subheadline) }
                ForEach(r.details.adaptive.critical, id: \.self) { Label($0, systemImage: "exclamationmark.circle").font(.subheadline) }
                ForEach(r.details.adaptive.additional, id: \.self) { Text("Additional: " + $0).font(.caption).foregroundStyle(.secondary) }
            }
            Panel(title: L("Suggested site of care"), icon: "calendar") {
                Text(r.details.venue.status).font(.headline)
                Text(r.details.venue.why).font(.subheadline)
                ForEach(r.details.venue.missing, id: \.self) { Text("• " + $0).font(.subheadline) }
                Text(r.details.venue.policy).font(.caption).foregroundStyle(.secondary)
            }
            if !compact {
                Panel(title: L("Prior or parallel investigations"), icon: "list.bullet.clipboard") {
                    Text(r.details.pre).font(.subheadline)
                    Text(r.details.sequence).font(.subheadline)
                    Text(r.details.override).font(.caption).foregroundStyle(.secondary)
                }
                if !r.details.confirmed.isEmpty {
                    Panel(title: L("Verified findings"), icon: "checklist") { ForEach(r.details.confirmed, id: \.self) { Label($0, systemImage: "checkmark").font(.subheadline) } }
                }
            }
            references
            Panel(title: L("Governance"), icon: "shield", tint: .secondary) {
                Text(L(medicalNotice)).font(.caption)
                Text("Report ID: " + report.id).font(.caption2.monospaced()).textSelection(.enabled)
            }
            HStack {
                ShareLink(item: report.shareText) { Label(L("Share text"), systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
                ShareLink(item: report.json) { Label(L("JSON"), systemImage: "curlybraces").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
            }
        }
        .sheet(item: $pdf) { item in PDFReportPreview(url: item.url) }
    }

    var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(report.title.uppercased()).font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(.secondary)
            Text(r.details.summary.headline).font(.system(.title2, design: .rounded).bold()).foregroundStyle(color).fixedSize(horizontal: false, vertical: true)
            Text(report.date.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(.secondary)
        }
    }
    var keyFacts: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
            row("Study", r.modality, "waveform.path.ecg")
            row("Adjunct", r.adjunct, "plus.circle")
            row("Priority", r.priority, "clock")
            row("Site", r.details.summary.site, "building.2")
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Brand.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
    func row(_ label: String, _ value: String, _ icon: String) -> some View {
        GridRow {
            Label(label, systemImage: icon).font(.subheadline).foregroundStyle(.secondary).gridColumnAlignment(.leading)
            Text(value).font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
        }
    }
    func strokeBranches(_ branches: [String: Branch]) -> some View {
        Panel(title: L("Independent imaging decisions"), icon: "square.stack") {
            ForEach(["TTE", "Bubble study", "TEE"], id: \.self) { key in
                if let b = branches[key] {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack { Text(key).font(.headline); Spacer(); Chip(text: b.statusLabel ?? L(b.status), color: branchColor(b.status)) }
                        Text(b.why).font(.subheadline)
                        ForEach(b.missing, id: \.self) { Text("• " + $0).font(.caption).foregroundStyle(.secondary) }
                    }
                    Divider()
                }
            }
        }
    }
    func branchColor(_ s: String) -> Color {
        s == "Indicated" ? Brand.mint : s == "Not routinely indicated" ? .secondary : s.contains("Defer") ? Brand.coral : Brand.amber
    }
    var references: some View {
        Panel(title: L("Scientific references"), icon: "books.vertical") {
            ForEach(r.refs, id: \.self) { k in
                if let ref = model.catalog?.references[k], let url = URL(string: ref.url) {
                    Link(destination: url) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ref.title).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                            Text(ref.year).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Text(L("Supporting references; exact rule mapping is not fully clinically validated.")).font(.caption).foregroundStyle(.secondary)
        }
    }
    func makePDF() {
        do { let url = try ClinicalPDF.make(report); pdf = PDFItem(url: url); pdfError = "" }
        catch { pdfError = "PDF could not be created: " + error.localizedDescription }
    }
}

struct PDFItem: Identifiable { let id = UUID(); let url: URL }

// Missing questions answered in place, then the assessment is re-run.
struct FixPanel: View {
    @ObservedObject var model: AppModel
    let items: [FixItem]
    let title: String
    var editable = true
    var onUpdate: (() -> Void)?
    var required: [FixItem] { items.filter { $0.optional != true } }
    var others: [FixItem] { items.filter { $0.optional == true } }
    var body: some View {
        Panel(title: title, icon: "questionmark.bubble", tint: Brand.amber) {
            if editable {
                ForEach(required, id: \.self) { row($0) }
                if !others.isEmpty {
                    DisclosureGroup(L("Other unanswered questions") + " (\(others.count))") {
                        ForEach(others, id: \.self) { row($0) }
                    }.font(.subheadline)
                }
                if let onUpdate {
                    Button { onUpdate() } label: { Label(L("Update result"), systemImage: "arrow.clockwise").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 4) }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                ForEach(items, id: \.self) { f in
                    VStack(alignment: .leading, spacing: 3) {
                        Label(f.label, systemImage: "circle.dashed").font(.subheadline.weight(.semibold))
                        if !f.why.isEmpty { Text(f.why).font(.caption).foregroundStyle(.secondary).padding(.leading, 28) }
                    }
                }
            }
        }
    }
    func row(_ f: FixItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(f.label).font(.subheadline.weight(.semibold))
            if !f.why.isEmpty { Text(f.why).font(.caption).foregroundStyle(.secondary) }
            control(f)
        }
        .padding(.vertical, 4)
    }
    @ViewBuilder func control(_ f: FixItem) -> some View {
        switch f.type {
        case "number":
            TextField(L("Adult age, 18–120"), text: Binding(get: { model.age }, set: { model.age = $0 }))
                .keyboardType(.numberPad).padding(8).background(Brand.field, in: RoundedRectangle(cornerRadius: 10))
        case "fact":
            Toggle(L("Verified"), isOn: Binding(get: { model.fixValue(f) == "yes" }, set: { model.setFix(f, $0 ? "yes" : "") }))
        case "pathway":
            Button { model.step = 2 } label: { Label(L("Choose clinical pathway"), systemImage: "list.bullet") }.buttonStyle(.bordered)
        default:
            Picker(f.label, selection: Binding(get: { model.fixValue(f) }, set: { model.setFix(f, $0) })) {
                Text(L("Not established")).tag("")
                ForEach((f.options ?? [:]).keys.sorted { (f.options?[$0] ?? $0) < (f.options?[$1] ?? $1) }, id: \.self) { k in
                    Text(f.options?[k] ?? k).tag(k)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(Brand.field, in: RoundedRectangle(cornerRadius: 10))
        }
    }
}
