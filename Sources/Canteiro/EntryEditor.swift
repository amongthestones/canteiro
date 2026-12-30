import SwiftUI

/// One entry, built from its schema. With a title and a body it's a page
/// with an inspector beside it (see EntryPage); else it's a form. Edits save
/// themselves (see Autosave).
struct EntryEditor: View {
    @Environment(SiteStore.self) private var store
    @AppStorage("bodyMode") private var bodyMode = BodyMode.markdown
    let item: SchemaItem
    let entry: Entry
    @State private var data: FieldValue
    @State private var text: String
    @State private var showMore = false
    /// Fields that had a value when the entry opened. State, so it outlives
    /// autosave: each save hands in a fresh `entry`, and a field filled
    /// since then must stay where it is.
    @State private var filledAtOpen: Set<String>
    /// The title the slug was last made from (see SiteStore.followTitle).
    @State private var followedTitle: String
    /// Blank lines between the frontmatter and the text. Most imported posts
    /// have one; the editor starts at the first real line, and saves put
    /// them back so the file doesn't change for it.
    private let lead: String

    /// Open or closed, once it's been chosen for this collection. Until
    /// then episodes, which are mostly fields, start with it open.
    @AppStorage private var inspectorChoice: Bool?
    @AppStorage("inspectorWidth") private var inspectorWidth = 280.0
    /// The inspector over the page, when there's no room beside it.
    @State private var inspectorOver = false
    @State private var width: CGFloat = 0

    init(item: SchemaItem, entry: Entry) {
        self.item = item
        self.entry = entry
        let parts = Self.splitLead(entry.body ?? "")
        lead = parts.lead
        _inspectorChoice = AppStorage("inspector.\(item.key)")
        _data = State(initialValue: entry.data)
        _text = State(initialValue: parts.text)
        _filledAtOpen = State(initialValue: Set(item.dataFields.map(\.key).filter { !(entry.data[$0]?.isEmpty ?? true) }))
        _followedTitle = State(initialValue: item.slugField.flatMap { entry.data[$0]?.string } ?? "")
    }

    private var title: String { item.slugField.flatMap { data[$0]?.string } ?? "" }

    private var fullBody: String? { item.bodyField == nil ? nil : lead + text }

    private func followTitle() {
        guard title != followedTitle else { return }
        store.save(item, id: entry.id, data: data, body: fullBody)
        store.followTitle(item, id: entry.id, from: followedTitle, to: title)
        followedTitle = title
    }

    /// The blank lines at the top of a body, and the rest.
    static func splitLead(_ body: String) -> (lead: String, text: String) {
        let lead = String(body.prefix { $0 == "\n" || $0 == "\r" })
        return (lead, String(body.dropFirst(lead.count)))
    }

    /// Fields worth seeing at once: required ones, ones with a value, and
    /// switches and menus. Empty optional fields fold under "More fields".
    /// Decided from the file as opened, so a field doesn't jump when it's
    /// cleared or filled.
    private var split: (main: [FieldSpec], more: [FieldSpec]) {
        let fields = item.isPage ? item.inspectorFields : item.dataFields
        guard item.kind == .collection else { return (fields, []) }
        let main = fields.filter { field in
            field.isRequired
                || ["slug", "checkbox", "select"].contains(field.type)
                || filledAtOpen.contains(field.key)
        }
        let mainKeys = Set(main.map(\.key))
        return (main, fields.filter { !mainKeys.contains($0.key) })
    }

    private var isNarrow: Bool { width > 0 && width < inspectorWidth + 380 }
    private var showsInspector: Bool {
        isNarrow ? inspectorOver : inspectorChoice ?? store.isEpisodes(item)
    }

    private func toggleInspector() {
        if isNarrow { inspectorOver.toggle() } else { inspectorChoice = !showsInspector }
    }

    private var bodyText: some View {
        BodyTextView(text: $text, mode: bodyMode, syntax: store.config.extras, look: store.readLook,
                     uploadPhoto: uploadPhoto, onError: { store.lastError = $0 })
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                EntryHeader(item: item, data: $data,
                            titleColor: bodyMode == .read ? Color(nsColor: store.readLook.headings) : .primary)
                Divider()
                bodyText
            }
            // One width for both views, so ⌘R doesn't move the text.
            .frame(maxWidth: store.readLook.width ?? 660, alignment: .leading)
            .padding(.horizontal, 36)
            .padding(.vertical, 28)
            .frame(maxWidth: .infinity)
        }
        .background(bodyMode == .read ? store.readLook.background.map(Color.init(nsColor:)) : nil)
    }

    private var inspector: some View {
        EntryInspector(main: split.main, more: split.more, data: $data, showMore: $showMore)
            .frame(width: inspectorWidth)
            .environment(\.audioField, store.isEpisodes(item) ? store.config.audioField : nil)
            .environment(\.audioDuration, data[store.config.durationField]?.string)
    }

    /// With no room beside the page, a panel over it. A click on the page
    /// puts it away.
    private var floatingInspector: some View {
        let shape = RoundedRectangle(cornerRadius: 14)
        return ZStack(alignment: .trailing) {
            Color.black.opacity(0.06)
                .contentShape(Rectangle())
                .onTapGesture { inspectorOver = false }
                .accessibilityHidden(true)
            inspector
                .clipShape(shape)
                // The shadow is the panel's alone: on the whole view, every
                // field in it got one too.
                .background { shape.fill(.background).shadow(color: .black.opacity(0.22), radius: 12, y: 3) }
                .overlay { shape.strokeBorder(.separator) }
                .padding(10)
        }
    }

    private var pageAndInspector: some View {
        HStack(spacing: 0) {
            page.frame(maxWidth: .infinity)
            if showsInspector, !isNarrow {
                ResizeHandle(width: $inspectorWidth, range: 240...400, grows: .left)
                inspector
            }
        }
        .overlay {
            if showsInspector, isNarrow { floatingInspector }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                let marked = item.inspectorFields.filter { $0.needsAttention(data[$0.key]) }
                Button(action: toggleInspector) {
                    Label("Inspector", systemImage: "sidebar.right")
                }
                .badge(marked.count)
                .help(marked.isEmpty ? "Show or hide the other fields (⌥⌘I)"
                      : "Check \(marked.map(\.title).formatted()) (⌥⌘I)")
                .disabled(item.inspectorFields.isEmpty)
            }
        }
        .focusedSceneValue(\.toggleInspector, toggleInspector)
    }

    private var form: some View {
        let split = split
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                FieldRows(fields: split.main, data: $data, slug: entry.slug)
                if !split.more.isEmpty {
                    DisclosureGroup(isExpanded: $showMore) {
                        FieldRows(fields: split.more, data: $data, slug: entry.slug)
                    } label: {
                        Text("More fields")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                    Divider()
                }
                if item.bodyField != nil {
                    bodyText
                        .frame(maxWidth: bodyMode == .read ? store.readLook.width : nil, alignment: .leading)
                        .padding(.top, 18)
                }
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 12)
            .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(bodyMode == .read ? store.readLook.background.map(Color.init(nsColor:)) : nil)
    }

    var body: some View {
        Group {
            if item.isPage { pageAndInspector } else { form }
        }
        .environment(\.guidField, store.isEpisodes(item) ? store.config.guidField : nil)
        .environment(\.entryRename, item.kind == .collection ? EntryRename(
            slug: entry.slug,
            check: { store.renameCheck(item, id: entry.id, to: $0) },
            perform: { typed in
                // Edits so far go with it.
                store.save(item, id: entry.id, data: data, body: fullBody)
                try store.rename(item, id: entry.id, to: typed)
            },
            titleDone: followTitle,
            focusTitle: store.untitled.contains(entry.id) && title.isEmpty
        ) : nil)
        .environment(\.assetPlace, store.siteURL.map { AssetPlace(site: $0, item: item, slug: entry.slug) })
        .onDisappear {
            store.save(item, id: entry.id, data: data, body: fullBody)
            followTitle()
            store.dropIfBlank(item, id: entry.id)
        }
        .autosave(item, id: entry.id, data: data, body: fullBody)
    }
}

extension EntryEditor {
    private var uploadPhoto: @MainActor (URL) async throws -> String { Self.photoUploader(store) }

    /// A dropped photo: resized, WebP, no location, onto R2, as markdown.
    static func photoUploader(_ store: SiteStore) -> @MainActor (URL) async throws -> String {
        { [store] file in
            let result = try await Task.detached { try PhotoProcessor.process(file) }.value
            defer { try? FileManager.default.removeItem(at: result.file.deletingLastPathComponent()) }
            let url = try await store.upload(result.file, key: PhotoProcessor.key(for: file, in: store.config.photoFolder(date: .now)), contentType: "image/webp",
                                             name: file.lastPathComponent)
            return "![](\(url))"
        }
    }
}

/// Label on the left, control on the right, a hairline between rows: the
/// header of a Mail message. In the inspector, each label over its control.
struct FieldRows: View {
    @Environment(\.fieldPath) private var path
    @Environment(\.entryRename) private var rename
    @Environment(\.inInspector) private var inInspector
    let fields: [FieldSpec]
    @Binding var data: FieldValue
    var slug: String?

    var body: some View {
        if inInspector { stacked } else { grid }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(fields) { field in
                let control = FieldControl(spec: field, value: $data.field(field), slug: slug)
                    .environment(\.fieldPath, path.map { $0 + [field.key] })
                let label = Text(field.title).font(.callout.weight(.medium)).help(field.description ?? "")
                if field.type == "checkbox" {
                    HStack {
                        label
                        Spacer()
                        control
                    }
                } else {
                    VStack(alignment: .leading, spacing: 5) {
                        label
                        control
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var grid: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 16, verticalSpacing: 0) {
            ForEach(fields) { field in
                GridRow {
                    Text(field.title)
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 96, alignment: .leading)
                    FieldControl(spec: field, value: $data.field(field), slug: slug)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.fieldPath, path.map { $0 + [field.key] })
                }
                .padding(.vertical, 8)
                Divider()
                // The slug gets its own row under the title it came from.
                if field.type == "slug", let rename {
                    GridRow {
                        Text(field.slug?.label ?? "Slug")
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 96, alignment: .leading)
                        SlugField(spec: field, rename: rename)
                            .id(rename.slug)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 8)
                    Divider()
                }
            }
        }
    }
}

extension Binding where Value == FieldValue {
    func child(_ key: String) -> Binding<FieldValue> {
        Binding(
            get: { wrappedValue[key] ?? .null },
            set: { wrappedValue[key] = $0 }
        )
    }

    func item(_ index: Int) -> Binding<FieldValue> {
        Binding(
            get: {
                guard let list = wrappedValue.array, list.indices.contains(index) else { return .null }
                return list[index]
            },
            set: {
                guard var list = wrappedValue.array, list.indices.contains(index) else { return }
                list[index] = $0
                wrappedValue = .array(list)
            }
        )
    }
}
