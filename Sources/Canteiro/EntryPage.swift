import SwiftUI

/// Where an entry's fields go on its page: the title on top, a line of the
/// few that say what state it's in, and the rest in the inspector.
extension SchemaItem {
    var titleSpec: FieldSpec? {
        slugField.flatMap { key in dataFields.first { $0.key == key && $0.type == "slug" } }
    }

    /// Entries with a title and a body read as a page. Anything else (a
    /// stream of asides, a list of links) stays a form.
    var isPage: Bool { kind == .collection && bodyField != nil && titleSpec != nil }

    var draftField: FieldSpec? { dataFields.first { $0.key == "draft" && $0.type == "checkbox" } }

    /// The line under the title: draft, date, and picked lists such as tags.
    var lineFields: [FieldSpec] {
        [draftField, dateField].compactMap { $0 } + dataFields.filter { $0.type == "multiselect" }
    }

    var inspectorFields: [FieldSpec] {
        let shown = Set(lineFields.map(\.key) + [titleSpec?.key].compactMap { $0 })
        return dataFields.filter { !shown.contains($0.key) }
    }
}

extension FieldSpec {
    var isRequired: Bool { validation?.isRequired == true || (validation?.length?.min ?? 0) > 0 }

    /// Required and empty, or too long: worth a mark on a closed inspector.
    func needsAttention(_ value: FieldValue?) -> Bool {
        if value?.isEmpty ?? true { return isRequired }
        guard let maxLength, let text = value?.string else { return false }
        return text.count > maxLength
    }
}

/// The top of an entry's page: its title, its address, and the line of
/// fields under them.
struct EntryHeader: View {
    @Environment(\.entryRename) private var rename
    let item: SchemaItem
    @Binding var data: FieldValue
    let titleColor: Color
    @FocusState private var titleFocused: Bool

    /// The address up to the slug, when the collection has one.
    private var addressStart: String? {
        guard let template = item.previewUrl, let slug = template.range(of: "{slug}") else { return nil }
        return String(template[..<slug.lowerBound])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let spec = item.titleSpec {
                TextField(spec.title, text: title(spec), prompt: Text(spec.title), axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(titleColor)
                    .labelsHidden()
                    .focused($titleFocused)
                    .onSubmit { rename?.titleDone() }
                    .onChange(of: titleFocused) { if !titleFocused { rename?.titleDone() } }
                    .task { if rename?.focusTitle == true { titleFocused = true } }
                if let rename {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        if let addressStart { Text(addressStart).foregroundStyle(Color(nsColor: .secondaryLabelColor)) }
                        SlugField(spec: spec, rename: rename, quiet: true)
                            .id(rename.slug)
                    }
                    .font(.callout)
                    .padding(.top, 4)
                }
            }
            if !item.lineFields.isEmpty {
                FlowLayout(spacing: 12) {
                    ForEach(item.lineFields) { field in
                        lineField(field)
                    }
                }
                .padding(.top, 12)
            }
        }
    }

    @ViewBuilder
    private func lineField(_ field: FieldSpec) -> some View {
        let value = $data.field(field)
        if field.key == item.draftField?.key {
            DraftMenu(spec: field, value: value)
        } else if field.type == "multiselect" {
            if field.maxItems == 1 {
                SingleChoiceListField(spec: field, value: value).help(field.title)
            } else {
                MultiSelectTokens(spec: field, value: value, named: true)
            }
        } else {
            DateButton(spec: field, value: value)
        }
    }

    /// A title is one line of text, even when it wraps or is pasted in.
    private func title(_ spec: FieldSpec) -> Binding<String> {
        Binding(get: { data[spec.key]?.string ?? "" },
                set: { data[spec.key] = .string($0.replacing(/[\r\n]+/, with: " ")) })
    }
}

/// Draft or Published, as a word to click.
private struct DraftMenu: View {
    let spec: FieldSpec
    @Binding var value: FieldValue

    var body: some View {
        let isDraft = value.bool ?? false
        Menu {
            Picker(spec.title, selection: Binding(get: { isDraft }, set: { value = .bool($0) })) {
                Text("Draft").tag(true)
                Text("Published").tag(false)
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            Text(isDraft ? "Draft" : "Published")
                .fontWeight(.semibold)
                // Toward the text color, since the plain ones are pale on white.
                .foregroundStyle((isDraft ? Color.orange : .green).mix(with: .primary, by: 0.35))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .fixedSize()
        .help(spec.description ?? spec.title)
    }
}

/// A date as text, with a calendar when it's clicked.
private struct DateButton: View {
    let spec: FieldSpec
    @Binding var value: FieldValue
    @State private var picking = false

    var body: some View {
        if let date = value.date {
            Button { picking = true } label: {
                Text(date.formatted(date: .abbreviated, time: spec.type == "date" ? .omitted : .shortened))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(spec.title)
            .popover(isPresented: $picking, arrowEdge: .bottom) {
                VStack(spacing: 12) {
                    DatePicker(spec.title, selection: binding(date), displayedComponents: .date)
                        .datePickerStyle(.graphical)
                    if spec.type != "date" {
                        DatePicker("Time", selection: binding(date), displayedComponents: .hourAndMinute)
                            .datePickerStyle(.stepperField)
                    }
                }
                .labelsHidden()
                .padding(14)
            }
        } else {
            Button("Add \(spec.title)") {
                value = DateField.value(.now, spec)
                picking = true
            }
            .buttonStyle(.plain)
            .foregroundStyle(.tertiary)
        }
    }

    private func binding(_ date: Date) -> Binding<Date> {
        Binding(get: { date }, set: { value = DateField.value($0, spec) })
    }
}

/// The rest of an entry's fields, in a column beside the page.
struct EntryInspector: View {
    let main: [FieldSpec]
    let more: [FieldSpec]
    @Binding var data: FieldValue
    @Binding var showMore: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                FieldRows(fields: main, data: $data)
                if !more.isEmpty {
                    DisclosureGroup(isExpanded: $showMore) {
                        FieldRows(fields: more, data: $data).padding(.top, 14)
                    } label: {
                        Text("More fields").foregroundStyle(.secondary)
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color(nsColor: .underPageBackgroundColor).opacity(0.18))
        .environment(\.inInspector, true)
    }
}

/// A field's help text and character count, shown while you're in it, or
/// once the text is too long.
struct FocusedHelp: View {
    let spec: FieldSpec
    let focused: Bool
    var count: Int?

    var body: some View {
        let over = spec.maxLength.map { (count ?? 0) > $0 } ?? false
        if focused || over {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                if focused, let description = spec.description {
                    Text(description)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if let count, let max = spec.maxLength {
                    Text("\(count) / \(max)")
                        .monospacedDigit()
                        .foregroundStyle(over ? .red : .secondary)
                        .fixedSize()
                }
            }
            .font(.caption)
        }
    }
}

/// An episode's audio: its file name and length rather than a long address,
/// which Edit URL still shows.
struct AudioField: View {
    let spec: FieldSpec
    @Binding var text: String
    let duration: String?
    @State private var editing = false

    var body: some View {
        if text.isEmpty || editing {
            TextInput(spec: spec, text: $text)
            if editing {
                Button("Done") { editing = false }.buttonStyle(.link).font(.caption)
            }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Image(systemName: "waveform").font(.title3).foregroundStyle(.tint)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(text.split(separator: "/").last.map(String.init) ?? text)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        if let duration, !duration.isEmpty {
                            Text(duration).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(9)
                .background(.background, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.separator))
                .help(text)
                HStack(spacing: 12) {
                    Button("Edit URL") { editing = true }
                    Button("Copy URL") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(text, forType: .string)
                    }
                }
                .buttonStyle(.link)
                .font(.caption)
            }
        }
    }
}

extension EnvironmentValues {
    /// In the inspector labels sit over their controls, text fields have
    /// boxes, and help shows only for the field you're in.
    @Entry var inInspector = false
    /// An open episode's audio address field, and its length.
    @Entry var audioField: String?
    @Entry var audioDuration: String?
}

private struct ToggleInspectorKey: FocusedValueKey {
    typealias Value = () -> Void
}

extension FocusedValues {
    /// Shows or hides the open entry's inspector, for the View menu.
    var toggleInspector: (() -> Void)? {
        get { self[ToggleInspectorKey.self] }
        set { self[ToggleInspectorKey.self] = newValue }
    }
}

/// View › Show or Hide Inspector (⌥⌘I).
struct InspectorCommand: View {
    @FocusedValue(\.toggleInspector) private var toggle

    var body: some View {
        Button("Show or Hide Inspector") { toggle?() }
            .keyboardShortcut("i", modifiers: [.command, .option])
            .disabled(toggle == nil)
    }
}
