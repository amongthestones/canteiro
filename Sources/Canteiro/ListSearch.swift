import AppKit
import SwiftUI

/// The search field over a list, there only while it's in use. AppKit's own,
/// for its clear button and Escape.
struct ListSearchField: NSViewRepresentable {
    @Binding var text: String
    let prompt: String
    /// Escape in an empty field, or leaving it empty, puts it away.
    let close: () -> Void

    func makeNSView(context: Context) -> NSSearchField {
        let field = FocusingSearchField()
        field.delegate = context.coordinator
        field.placeholderString = prompt
        field.controlSize = .large
        return field
    }

    func updateNSView(_ field: NSSearchField, context: Context) {
        context.coordinator.parent = self
        if field.stringValue != text { field.stringValue = text }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, NSSearchFieldDelegate {
        var parent: ListSearchField
        init(_ parent: ListSearchField) { self.parent = parent }

        func controlTextDidChange(_ note: Notification) {
            if let field = note.object as? NSSearchField { parent.text = field.stringValue }
        }

        func controlTextDidEndEditing(_ note: Notification) {
            if parent.text.isEmpty { parent.close() }
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            guard selector == #selector(NSResponder.cancelOperation(_:)) else { return false }
            parent.text = ""
            parent.close()
            return true
        }
    }

    /// Takes the cursor as soon as it's in the window.
    private final class FocusingSearchField: NSSearchField {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window { DispatchQueue.main.async { [weak self] in window.makeFirstResponder(self) } }
        }
    }
}

private struct SearchListKey: FocusedValueKey { typealias Value = () -> Void }

extension FocusedValues {
    var searchList: (() -> Void)? {
        get { self[SearchListKey.self] }
        set { self[SearchListKey.self] = newValue }
    }
}

/// View › Search List (⌥⌘F, as in Mail).
struct SearchCommand: View {
    @FocusedValue(\.searchList) private var searchList

    var body: some View {
        Button("Search List") { searchList?() }
            .keyboardShortcut("f", modifiers: [.command, .option])
            .disabled(searchList == nil)
    }
}
