import SwiftUI

struct LibraryView: View {
    @ObservedObject var model: AppModel
    @State private var section = "Glossary"
    var body: some View {
        VStack(spacing: 0) {
            Picker(L("Library"), selection: $section) { Text(L("Glossary")).tag("Glossary"); Text(L("Evidence")).tag("Evidence") }
                .pickerStyle(.segmented).padding(.horizontal, 18).padding(.vertical, 10)
            if section == "Glossary" { GlossaryList(model: model) } else { EvidenceList(model: model) }
        }
        .background(Brand.canvas)
        .navigationTitle(L("Library"))
    }
}

struct GlossaryList: View {
    @ObservedObject var model: AppModel
    @State private var search = ""
    @State private var category = "All"
    @State private var onlyFavorites = false
    var all: [Term] { model.catalog?.glossary ?? [] }
    var categories: [String] { ["All"] + Array(Set(all.map(\.category))).sorted() }
    var terms: [Term] {
        all.filter { t in
            (category == "All" || t.category == category) && (!onlyFavorites || model.favorites.contains(t.id)) &&
            (search.isEmpty || ([t.term, t.full, t.definition, t.relevance] + t.aliases).joined(separator: " ").localizedCaseInsensitiveContains(search))
        }.sorted { $0.term.localizedCaseInsensitiveCompare($1.term) == .orderedAscending }
    }
    var body: some View {
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(categories, id: \.self) { c in
                            Button { category = c } label: { Chip(text: c, color: category == c ? Brand.ocean : .secondary) }.buttonStyle(.plain)
                        }
                    }
                }
                Toggle(L("Favorites only"), isOn: $onlyFavorites)
            } footer: { Text(L("\(terms.count) terms")) }
            ForEach(terms) { t in
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(t.definition).font(.subheadline)
                        Text(L("Clinical relevance")).font(.caption.bold()).foregroundStyle(Brand.ocean)
                        Text(t.relevance).font(.subheadline)
                        if let r = model.catalog?.references[t.ref], let url = URL(string: r.url) { Link(r.title, destination: url).font(.caption) }
                    }.padding(.vertical, 4)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) { Text(t.term).font(.headline); Text(t.full).font(.caption).foregroundStyle(.secondary) }
                        Spacer()
                        Button { toggle(t) } label: { Image(systemName: model.favorites.contains(t.id) ? "star.fill" : "star").foregroundStyle(Brand.amber) }
                            .buttonStyle(.borderless).accessibilityLabel("Toggle favorite")
                    }
                }
            }
            if terms.isEmpty { ContentUnavailableView(L("No matching terms"), systemImage: "magnifyingglass") }
        }
        .searchable(text: $search, prompt: L("Search terms or abbreviations"))
    }
    func toggle(_ t: Term) {
        if model.favorites.contains(t.id) { model.favorites.remove(t.id) } else { model.favorites.insert(t.id) }
        Haptics.tap()
    }
}

struct EvidenceList: View {
    @ObservedObject var model: AppModel
    @State private var search = ""
    struct Item: Identifiable { let id: String; let value: Reference }
    var items: [Item] {
        (model.catalog?.references ?? [:]).map { Item(id: $0.key, value: $0.value) }
            .filter { search.isEmpty || ($0.value.title + " " + $0.value.note + " " + $0.value.year).localizedCaseInsensitiveContains(search) }
            .sorted { $0.value.title < $1.value.title }
    }
    var body: some View {
        List {
            Section {
                ForEach(items) { item in
                    if let url = URL(string: item.value.url) {
                        Link(destination: url) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.value.title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                                Text(item.value.year).font(.caption).foregroundStyle(Brand.ocean)
                                Text(item.value.note).font(.caption).foregroundStyle(.secondary)
                            }.padding(.vertical, 2)
                        }
                    }
                }
            } footer: {
                Text(L("Selected sources, not a comprehensive or continuously updated guideline corpus. Verify current guidance and local protocols."))
            }
        }
        .searchable(text: $search, prompt: L("Search guidelines"))
    }
}
