import SwiftUI

struct HomeView: View {
    @ObservedObject var model: AppModel
    @AppStorage("clinicianName") private var clinicianName = ""
    @AppStorage("institution") private var institution = ""
    @State private var showSettings = false
    private let grid = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Hero(eyebrow: institution.isEmpty ? "Research edition · \(appVersion)" : institution,
                     title: greeting,
                     subtitle: L("Evidence-linked echocardiography referral review — with the reasoning shown."),
                     symbol: "waveform.path.ecg")
                if model.catalog == nil { StatusBanner(kind: "danger", title: L("Engine unavailable"), detail: model.problem) }
                stats
                Text(L("Start")).font(.title3.bold())
                LazyVGrid(columns: grid, spacing: 12) {
                    Button { model.start() } label: { ActionTile(title: L("New assessment"), subtitle: L("Guided referral review"), icon: "stethoscope") }
                    Button { model.start(scan: true) } label: { ActionTile(title: L("Scan a referral"), subtitle: L("On-device text recognition"), icon: "doc.viewfinder", tint: Brand.sky) }
                    Button { open(.surveillance) } label: { ActionTile(title: L("Valve surveillance"), subtitle: L("Next-echo interval planner"), icon: "calendar.badge.clock", tint: Brand.mint) }
                    Button { open(.reference) } label: { ActionTile(title: L("Severity cards"), subtitle: L("AS · MR · AR · TR · LV · PH"), icon: "tablecells", tint: Brand.ocean) }
                    Button { open(.ctrcd) } label: { ActionTile(title: L("CTRCD classifier"), subtitle: L("Cardio-oncology LVEF / GLS"), icon: "waveform.path", tint: Brand.amber) }
                    Button { model.tab = 3 } label: { ActionTile(title: L("Library"), subtitle: L("Glossary & evidence"), icon: "books.vertical", tint: Brand.sky) }
                }.buttonStyle(.plain)
                Text(L("Clinical pathways")).font(.title3.bold())
                VStack(spacing: 0) {
                    ForEach(model.categories) { cat in
                        NavigationLink { CategoryView(model: model, category: cat) } label: {
                            HStack {
                                Image(systemName: icon(for: cat.name)).foregroundStyle(Brand.ocean).frame(width: 28)
                                Text(L(cat.name)).foregroundStyle(.primary)
                                Spacer()
                                Text(L("\(cat.ids.count)")).font(.subheadline).foregroundStyle(.secondary)
                                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
                            }.padding(.vertical, 13).padding(.horizontal, 15)
                        }
                        if cat.id != model.categories.last?.id { Divider().padding(.leading, 56) }
                    }
                }.background(Brand.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                if let last = model.reports.first {
                    Text(L("Recent")).font(.title3.bold())
                    Button { model.tab = 4 } label: { ReportRow(report: last).padding(15).background(Brand.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous)) }.buttonStyle(.plain)
                }
                Label(L("Supports — never replaces — physician judgment. Synthetic cases only."), systemImage: "shield.lefthalf.filled")
                    .font(.footnote).foregroundStyle(.secondary).padding(.top, 4)
            }.padding(18)
        }
        .background(Brand.canvas)
        .navigationTitle(L("EchoIndication"))
        .toolbar { Button { showSettings = true } label: { Image(systemName: "gearshape.fill") }.accessibilityLabel("Settings") }
        .sheet(isPresented: $showSettings) { NavigationStack { SettingsView(model: model) } }
    }

    var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        let part = h < 12 ? L("Good morning") : h < 18 ? L("Good afternoon") : L("Good evening")
        return clinicianName.isEmpty ? "\(part)." : "\(part),\n\(clinicianName)."
    }
    var stats: some View {
        HStack(spacing: 10) {
            StatCard(value: "\(model.catalog?.pathways.count ?? 0)", label: L("Pathways"))
            StatCard(value: "\(model.catalog?.references.count ?? 0)", label: L("References"))
            StatCard(value: "\(model.reports.count)", label: L("Reports"))
        }
    }
    func open(_ route: ToolRoute) { model.toolsPath = [route]; model.tab = 2 }
    func icon(for name: String) -> String {
        switch name {
        case "Valve disease": return "heart.circle"
        case "Heart failure & cardiomyopathy": return "bolt.heart"
        case "Stroke & embolism": return "brain.head.profile"
        case "Rhythm & syncope": return "waveform.path.ecg"
        case "Perioperative": return "cross.case"
        case "Special populations": return "person.2"
        case "Right heart, aorta & pericardium": return "lungs"
        default: return "square.stack.3d.up"
        }
    }
}

struct CategoryView: View {
    @ObservedObject var model: AppModel
    let category: PathwayCategory
    var body: some View {
        List {
            ForEach(category.ids, id: \.self) { id in
                if let p = model.pathway(id) {
                    NavigationLink { PathwayDetailView(model: model, pathway: p) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(p.label).font(.body.weight(.medium))
                            Text(p.facts.isEmpty ? L("Structured specialist form") : "\(p.facts.count) " + L("required findings")).font(.caption).foregroundStyle(.secondary)
                        }.padding(.vertical, 3)
                    }
                }
            }
        }.navigationTitle(L(category.name)).navigationBarTitleDisplayMode(.inline)
    }
}

struct PathwayDetailView: View {
    @ObservedObject var model: AppModel
    let pathway: Pathway
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Hero(eyebrow: L("Clinical pathway"), title: pathway.label, subtitle: L("Every listed finding must be verified. Unchecked findings are unknown — never negative."), symbol: "list.clipboard")
                if pathway.facts.isEmpty {
                    Panel(title: L("Specialist form"), icon: "square.stack") { Text(L("This pathway uses a dedicated structured form with independent decisions for each imaging modality.")).font(.subheadline) }
                } else {
                    Panel(title: L("Required findings"), icon: "checklist") {
                        ForEach(pathway.facts) { f in
                            VStack(alignment: .leading, spacing: 3) { Text(f.label).font(.subheadline.weight(.semibold)); Text(f.help).font(.caption).foregroundStyle(.secondary) }
                            if f.id != pathway.facts.last?.id { Divider() }
                        }
                    }
                }
                Button { model.start(pathway: pathway.id) } label: { Label(L("Start assessment"), systemImage: "stethoscope").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6) }
                    .buttonStyle(.borderedProminent)
            }.padding(18)
        }.background(Brand.canvas).navigationBarTitleDisplayMode(.inline)
    }
}
