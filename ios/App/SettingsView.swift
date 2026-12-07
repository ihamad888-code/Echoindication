import SwiftUI
import LocalAuthentication

struct ReportRow: View {
    let report: SavedReport
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: kindSymbol(report.result.kind)).font(.title3).foregroundStyle(kindColor(report.result.kind)).frame(width: 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(report.title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary).lineLimit(2)
                Text(report.result.details.summary.classification).font(.caption).foregroundStyle(kindColor(report.result.kind))
                Text(report.date.formatted(date: .abbreviated, time: .shortened)).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }
}

struct ReportsView: View {
    @ObservedObject var model: AppModel
    @AppStorage("keepReports") private var keepReports = false
    @State private var search = ""
    var filtered: [SavedReport] {
        model.reports.filter { search.isEmpty || ($0.title + " " + $0.result.status + " " + $0.result.details.summary.classification).localizedCaseInsensitiveContains(search) }
    }
    var body: some View {
        List {
            if model.reports.isEmpty {
                ContentUnavailableView(L("No assessments yet"), systemImage: "doc.text", description: Text(keepReports ? "Completed assessments are kept on this device." : "Completed assessments appear here until the app closes."))
            }
            Section {
                ForEach(filtered) { r in
                    NavigationLink {
                        ScrollView { ResultView(model: model, report: r).padding(18) }.background(Brand.canvas).navigationTitle(L("Research report")).navigationBarTitleDisplayMode(.inline)
                    } label: { ReportRow(report: r) }
                    .swipeActions { Button(role: .destructive) { model.delete(r) } label: { Label(L("Delete"), systemImage: "trash") } }
                }
            } header: {
                if !model.reports.isEmpty { Text(keepReports ? "Saved on this device — synthetic only" : "This session — synthetic only") }
            }
        }
        .searchable(text: $search, prompt: L("Search reports"))
        .navigationTitle(L("Reports"))
    }
}

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("appearance") private var appearance = "System"
    @AppStorage("largeText") private var largeText = false
    @AppStorage("compactReport") private var compact = false
    @AppStorage("scanEnabled") private var scanEnabled = true
    @AppStorage("haptics") private var haptics = true
    @AppStorage("language") private var language = "en"
    @AppStorage("defaultSetting") private var defaultSetting = ""
    @AppStorage("keepReports") private var keepReports = false
    @AppStorage("requireBiometric") private var requireBiometric = false
    @AppStorage("clinicianName") private var clinicianName = ""
    @AppStorage("clinicianRole") private var clinicianRole = ""
    @AppStorage("clinicianID") private var clinicianID = ""
    @AppStorage("institution") private var institution = ""
    @State private var clear = false
    @State private var lockMessage = ""

    var body: some View {
        Form {
            Section {
                TextField(L("Name (e.g. Dr. A. Clinician)"), text: $clinicianName)
                TextField(L("Role / title"), text: $clinicianRole)
                TextField(L("Professional ID (optional)"), text: $clinicianID)
                TextField(L("Institution / department"), text: $institution)
            } header: { Text(L("Clinician profile")) } footer: { Text(L("Shown on the home screen and pre-filled in the reviewer block of research PDFs. Stored only on this device.")) }

            Section(L("Assessment defaults")) {
                Picker(L("Default care setting"), selection: $defaultSetting) {
                    Text(L("None")).tag(""); Text(L("Inpatient")).tag("Inpatient"); Text(L("Outpatient")).tag("Outpatient"); Text(L("Emergency department")).tag("Emergency department"); Text(L("ICU / CCU")).tag("ICU / CCU")
                }
                Toggle(L("Concise result screen"), isOn: $compact)
                Toggle(L("Camera and photo capture"), isOn: $scanEnabled)
            }

            Section(L("Appearance & feedback")) {
                Picker(L("Theme"), selection: $appearance) { ForEach(["System", "Light", "Dark"], id: \.self) { Text(L($0)).tag($0) } }
                Picker(L("Language"), selection: $language) { Text("English").tag("en"); Text("العربية").tag("ar") }
                Toggle(L("Larger text"), isOn: $largeText)
                Toggle(L("Haptic feedback"), isOn: $haptics)
            }

            Section {
                Toggle(L("Require Face ID / passcode"), isOn: Binding(get: { requireBiometric }, set: { setLock($0) }))
                Toggle(L("Keep reports on this device"), isOn: $keepReports).onChange(of: keepReports) { _, _ in model.storagePreferenceChanged() }
                if !lockMessage.isEmpty { Text(lockMessage).font(.footnote).foregroundStyle(.red) }
            } header: { Text(L("Privacy & security")) } footer: {
                Text(L("Saved reports are encrypted with iOS Data Protection (complete). Turning storage off deletes the saved file. Use synthetic cases only."))
            }

            Section(L("Legal & safety")) {
                NavigationLink(L("Medical disclaimer")) { ScrollView { Text(L(medicalNotice)).padding() }.navigationTitle(L("Medical notice")) }
                NavigationLink(L("Data handling")) { ScrollView { Text(L(dataHandling)).padding() }.navigationTitle(L("Data handling")) }
                NavigationLink(L("Regulatory status")) { ScrollView { Text(L(regulatory)).padding() }.navigationTitle(L("Regulatory status")) }
                Button(L("Clear reports and current case"), role: .destructive) { clear = true }
            }

            Section(L("About")) {
                LabeledContent(L("App version"), value: appVersion)
                LabeledContent(L("Clinical ruleset"), value: model.catalog?.ruleset ?? "—")
                LabeledContent(L("Pathways"), value: "\(model.catalog?.pathways.count ?? 0)")
                LabeledContent(L("Validation"), value: "Research only")
                Link(L("Project & support"), destination: URL(string: "https://github.com/ihamad888-code/Echoindication")!)
            }
        }
        .navigationTitle(L("Settings"))
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button(L("Done")) { dismiss() } } }
        .confirmationDialog(L("Clear all reports and the current case?"), isPresented: $clear, titleVisibility: .visible) {
            Button(L("Clear"), role: .destructive) { model.reports = []; model.start(); model.tab = 0 }
        }
    }

    func setLock(_ on: Bool) {
        guard on else { requireBiometric = false; lockMessage = ""; return }
        let context = LAContext()
        var error: NSError?
        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) { requireBiometric = true; lockMessage = "" }
        else { lockMessage = "Set a device passcode to enable the app lock." }
    }

    var dataHandling: String {
        "Use synthetic documents only. Image text is recognised locally with Apple Vision; nothing is uploaded by the app. Reports are kept in memory unless you enable on-device storage, in which case they are written with iOS complete file protection. Generated PDF files are stored temporarily for preview and sharing. Shared exports leave the app at your direction. No authenticated clinical record or certified audit log is provided."
    }
    var regulatory: String {
        "EchoIndication is an open-source research prototype. It has not been cleared or authorised as Software as a Medical Device. Before any clinical deployment in Saudi Arabia, seek SFDA classification and applicable authorisation, institutional clinical governance approval, independent clinical validation, and a privacy / security assessment under the PDPL."
    }
}
