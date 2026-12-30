import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The body editor: a TextKit 2 text view that grows to fit its text, so the
/// fields and the body scroll together as one page. SwiftUI's TextEditor
/// stays at its first height when scrolling is off and clips the rest.
///
/// SwiftUI alone sizes the view. The text view never resizes itself, and its
/// height is measured on a copy of the text, never by laying out the live
/// view: either one can make AppKit and SwiftUI resize each other in a loop.
struct BodyTextView: NSViewRepresentable {
    @Binding var text: String
    var mode: BodyMode = .markdown
    /// The site's markdown extras to style, from canteiro.json.
    var syntax: Set<SiteConfig.Syntax> = []
    /// The site's type and colors for Read, from canteiro.json.
    var look: ReadLook = .standard
    var minHeight: CGFloat = 320
    /// Turns a dropped photo into the markdown to insert (`![](https://…)`).
    var uploadPhoto: (@MainActor (URL) async throws -> String)?
    var onError: (@MainActor (String) -> Void)?

    func makeNSView(context: Context) -> BodyNSTextView {
        let view = BodyNSTextView(usingTextLayoutManager: true)
        view.isRichText = false
        view.allowsUndo = true
        view.drawsBackground = false
        view.textContainerInset = .zero
        view.textContainer?.lineFragmentPadding = 0
        view.textContainer?.widthTracksTextView = true
        view.textContainer?.heightTracksTextView = false
        view.textContainer?.size = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)
        view.isVerticallyResizable = false
        view.isHorizontallyResizable = false
        // Markdown is typed as typed: no curly quotes or dashes swapped in.
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        view.isContinuousSpellCheckingEnabled = true
        view.string = text
        view.syntax = syntax
        view.delegate = context.coordinator
        view.onImageFiles = { [weak coordinator = context.coordinator] files, index in
            coordinator?.insertPhotos(files, at: index) ?? false
        }
        context.coordinator.view = view
        context.coordinator.restyle()
        return view
    }

    func updateNSView(_ view: BodyNSTextView, context: Context) {
        let coordinator = context.coordinator
        let modeChanged = coordinator.parent.mode != mode || coordinator.parent.syntax != syntax
            || coordinator.parent.look != look
        coordinator.parent = self
        view.syntax = syntax
        if view.string != text {
            view.string = text
            coordinator.restyle()
        } else if modeChanged {
            coordinator.restyle()
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView view: BodyNSTextView, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite, width > 0, let storage = view.textStorage else { return nil }
        let height = context.coordinator.height(of: storage, width: width)
        return CGSize(width: width, height: max(height, minHeight))
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: BodyTextView
        weak var view: BodyNSTextView?
        /// The last measurement. SwiftUI asks for the same size many times.
        private var measured: (text: String, mode: BodyMode, width: CGFloat, height: CGFloat)?

        init(_ parent: BodyTextView) {
            self.parent = parent
            super.init()
            NotificationCenter.default.addObserver(self, selector: #selector(imageLoaded), name: InlineImages.loaded, object: nil)
        }

        /// A photo arrived: make room for it, and have SwiftUI measure again.
        @objc private func imageLoaded(_ note: Notification) {
            guard parent.mode == .read, let url = note.object as? String, view?.string.contains(url) == true else { return }
            restyle()
            view?.invalidateIntrinsicContentSize()
        }

        func restyle() {
            guard let view, let storage = view.textStorage else { return }
            let images = parent.mode == .read ? InlineImages.shared.sizes(MarkdownStyler.imageURLs(in: storage.string)) : [:]
            MarkdownStyler.style(storage, mode: parent.mode, syntax: parent.syntax, look: parent.look, images: images)
            view.fitPhotos()
            view.typingAttributes = MarkdownStyler.baseAttributes(parent.mode, parent.look)
            measured = nil
            // Grids, photos, bars and bullets move with their text, and TextKit
            // only redraws the text.
            view.needsDisplay = true
        }

        func height(of storage: NSTextStorage, width: CGFloat) -> CGFloat {
            if let measured, measured.width == width, measured.mode == parent.mode, measured.text == storage.string {
                return measured.height
            }
            let copy = NSMutableAttributedString(attributedString: storage)
            MarkdownStyler.fitPhotos(in: copy, width: width)
            let box = copy.boundingRect(with: NSSize(width: width, height: .greatestFiniteMagnitude),
                                        options: [.usesLineFragmentOrigin, .usesFontLeading])
            // One spare line, so a trailing newline has room and the caret
            // never sits on the bottom edge.
            let line = MarkdownStyler.baseFont(parent.mode, parent.look).boundingRectForFont.height
            let height = ceil(box.height + line + 8)
            measured = (storage.string, parent.mode, width, height)
            return height
        }

        func textDidChange(_ notification: Notification) {
            guard let view else { return }
            parent.text = view.string
            restyle()
        }

        /// Puts a placeholder where each photo was dropped, then swaps in its
        /// markdown once it's processed and uploaded.
        func insertPhotos(_ files: [URL], at index: Int) -> Bool {
            guard let view, let upload = parent.uploadPhoto else { return false }
            var at = index
            for file in files {
                let token = "![Uploading \(file.lastPathComponent)…](canteiro-upload-\(UUID().uuidString.prefix(8)))"
                let text = view.string as NSString
                // A photo sits in its own paragraph, so it can take a caption.
                let before = at > 0 && text.character(at: at - 1) != 10 ? "\n\n" : ""
                let after = at < text.length && text.character(at: at) != 10 ? "\n\n" : ""
                let inserted = before + token + after
                replace(NSRange(location: at, length: 0), with: inserted)
                at += (inserted as NSString).length
                Task { @MainActor in
                    do {
                        let markdown = try await upload(file)
                        self.swap(token, for: markdown)
                    } catch {
                        self.swap(token, for: "")
                        self.parent.onError?("\(file.lastPathComponent): \(error.localizedDescription)")
                    }
                }
            }
            return true
        }

        private func swap(_ token: String, for replacement: String) {
            guard let view else { return }
            let range = (view.string as NSString).range(of: token)
            guard range.location != NSNotFound else { return }
            replace(range, with: replacement)
        }

        /// An undoable edit that SwiftUI hears about.
        private func replace(_ range: NSRange, with string: String) {
            guard let view, view.shouldChangeText(in: range, replacementString: string) else { return }
            view.textStorage?.replaceCharacters(in: range, with: string)
            view.didChangeText()
        }
    }
}

/// An NSTextView that hands dropped photos to the app instead of inserting
/// their file paths, and draws Read's photos, table grids, quote bars and bullets.
final class BodyNSTextView: NSTextView {
    var onImageFiles: (([URL], Int) -> Bool)?
    /// The site's markdown extras, so Highlight and Footnote only write
    /// marks the site renders.
    var syntax: Set<SiteConfig.Syntax> = []

    override func setFrameSize(_ newSize: NSSize) {
        let widthChanged = newSize.width != frame.width
        super.setFrameSize(newSize)
        if widthChanged { fitPhotos() }
    }

    /// Room for the photos at the view's own width.
    func fitPhotos() {
        guard let textStorage else { return }
        MarkdownStyler.fitPhotos(in: textStorage, width: frame.width)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        drawTableGrids(in: dirtyRect)
        drawImages(in: dirtyRect)
        drawQuoteBars(in: dirtyRect)
        drawBullets(in: dirtyRect)
    }

    private func drawBullets(in dirtyRect: NSRect) {
        guard let storage = textStorage, let layout = textLayoutManager, let content = layout.textContentManager else { return }
        let origin = textContainerOrigin
        storage.enumerateAttribute(.listBullet, in: NSRange(location: 0, length: storage.length)) { value, range, _ in
            guard let bullet = value as? ListBullet,
                  let start = content.location(content.documentRange.location, offsetBy: range.location),
                  let fragment = layout.textLayoutFragment(for: start),
                  let line = fragment.textLineFragments.first else { return }
            let baseline = fragment.layoutFragmentFrame.minY + line.typographicBounds.minY + line.glyphOrigin.y
            let rect = bullet.rect(baseline: baseline).offsetBy(dx: origin.x, dy: origin.y)
            guard rect.intersects(dirtyRect) else { return }
            bullet.color.setFill()
            NSBezierPath(ovalIn: rect).fill()
        }
    }

    private func drawQuoteBars(in dirtyRect: NSRect) {
        guard let storage = textStorage, let layout = textLayoutManager, let content = layout.textContentManager else { return }
        let origin = textContainerOrigin
        storage.enumerateAttribute(.quoteBars, in: NSRange(location: 0, length: storage.length)) { value, range, _ in
            guard let quote = value as? QuoteBars,
                  let start = content.location(content.documentRange.location, offsetBy: range.location),
                  let end = content.location(start, offsetBy: range.length) else { return }
            var top = CGFloat.infinity, bottom = -CGFloat.infinity
            layout.enumerateTextLayoutFragments(from: start) { fragment in
                guard fragment.rangeInElement.location.compare(end) == .orderedAscending else { return false }
                // Not the empty line after a last newline, which isn't quoted.
                for line in fragment.textLineFragments where line.characterRange.length > 0 {
                    top = min(top, fragment.layoutFragmentFrame.minY + line.typographicBounds.minY)
                    bottom = max(bottom, fragment.layoutFragmentFrame.minY + line.typographicBounds.maxY)
                }
                return true
            }
            guard top < bottom else { return }
            // A quote at another level right below: close the line spacing.
            if NSMaxRange(range) < storage.length, storage.attribute(.quoteBars, at: NSMaxRange(range), effectiveRange: nil) != nil,
               let style = storage.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle {
                bottom += style.lineSpacing
            }
            NSColor.secondaryLabelColor.setFill()
            for left in quote.lefts {
                let bar = NSRect(x: origin.x + left, y: origin.y + top, width: QuoteBars.width, height: bottom - top)
                if bar.intersects(dirtyRect) { bar.fill() }
            }
        }
    }

    /// Each loaded photo in the room MarkdownStyler left above its line,
    /// narrower if the column is.
    private func drawImages(in dirtyRect: NSRect) {
        guard let storage = textStorage, let layout = textLayoutManager,
              let content = layout.textContentManager, let container = textContainer else { return }
        let origin = textContainerOrigin
        storage.enumerateAttribute(.inlineImage, in: NSRange(location: 0, length: storage.length)) { value, range, _ in
            guard let photo = value as? InlineImage, let image = InlineImages.shared.image(photo.url),
                  let start = content.location(content.documentRange.location, offsetBy: range.location),
                  let fragment = layout.textLayoutFragment(for: start),
                  let line = fragment.textLineFragments.first else { return }
            let size = photo.fitted(to: container.size.width)
            // Just above the hidden line.
            let bottom = fragment.layoutFragmentFrame.minY + line.typographicBounds.maxY - MarkdownStyler.imageLine
            let rect = NSRect(x: origin.x, y: origin.y + bottom - size.height, width: size.width, height: size.height)
            guard rect.intersects(dirtyRect) else { return }
            image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high])
        }
    }

    /// Hairlines around and between the cells of each row MarkdownStyler
    /// tagged, a darker one under the header.
    private func drawTableGrids(in dirtyRect: NSRect) {
        guard let storage = textStorage, let layout = textLayoutManager,
              let content = layout.textContentManager, let container = textContainer else { return }
        let hairline = 1 / (window?.backingScaleFactor ?? 2)
        let origin = textContainerOrigin
        storage.enumerateAttribute(.tableGrid, in: NSRange(location: 0, length: storage.length)) { value, range, _ in
            guard let grid = value as? TableGrid,
                  let start = content.location(content.documentRange.location, offsetBy: range.location),
                  let end = content.location(start, offsetBy: range.length) else { return }
            // The row's frame, with the divider folded into the header's.
            var frame = NSRect.null
            layout.enumerateTextLayoutFragments(from: start) { fragment in
                guard fragment.rangeInElement.location.compare(end) == .orderedAscending else { return false }
                frame = frame.union(fragment.layoutFragmentFrame)
                return true
            }
            guard !frame.isNull else { return }
            frame = frame.offsetBy(dx: origin.x, dy: origin.y)
            guard frame.intersects(dirtyRect.insetBy(dx: -2, dy: -2)) else { return }
            let left = origin.x, right = origin.x + min(grid.right, container.size.width)

            NSColor.separatorColor.setFill()
            for x in [0] + grid.lines + [right - left] {
                NSRect(x: left + x - hairline / 2, y: frame.minY, width: hairline, height: frame.height).fill()
            }
            if grid.header {
                NSRect(x: left, y: frame.minY, width: right - left, height: hairline).fill()
                NSColor.tertiaryLabelColor.setFill()
            }
            NSRect(x: left, y: frame.maxY - hairline, width: right - left, height: hairline).fill()
        }
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self],
                                                         options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        let photos = urls.filter { UTType(filenameExtension: $0.pathExtension)?.conforms(to: .image) == true }
        if !photos.isEmpty, let onImageFiles {
            let index = characterIndexForInsertion(at: convert(sender.draggingLocation, from: nil))
            if onImageFiles(photos, index) { return true }
        }
        return super.performDragOperation(sender)
    }
}

/// The Format menu's actions. The menu sends them to whatever has focus, so
/// they only act in the body editor.
extension BodyNSTextView {
    @objc func formatBold(_ sender: Any?) { wrap("**", "Bold") }
    @objc func formatItalic(_ sender: Any?) { wrap("*", "Italic") }
    @objc func formatStrikethrough(_ sender: Any?) { wrap("~~", "Strikethrough") }
    @objc func formatCode(_ sender: Any?) { wrap("`", "Code") }

    @objc func formatHighlight(_ sender: Any?) {
        guard syntax.contains(.highlight) else { return NSSound.beep() }
        wrap("==", "Highlight")
    }

    @objc func formatLink(_ sender: Any?) {
        apply(MarkdownFormat.link(string, selectedRange(), clipboard: clipboard), "Link")
    }

    @objc func formatImage(_ sender: Any?) {
        apply(MarkdownFormat.link(string, selectedRange(), clipboard: clipboard, image: true), "Image")
    }

    @objc func formatFootnote(_ sender: Any?) {
        guard syntax.contains(.inlineFootnotes) else { return NSSound.beep() }
        apply(MarkdownFormat.footnote(string, selectedRange()), "Footnote")
    }

    @objc func formatCodeBlock(_ sender: Any?) {
        apply(MarkdownFormat.codeBlock(string, selectedRange()), "Code Block")
    }

    @objc func formatHeading1(_ sender: Any?) { heading(1) }
    @objc func formatHeading2(_ sender: Any?) { heading(2) }
    @objc func formatHeading3(_ sender: Any?) { heading(3) }
    @objc func formatHeading4(_ sender: Any?) { heading(4) }
    @objc func formatHeading5(_ sender: Any?) { heading(5) }
    @objc func formatHeading6(_ sender: Any?) { heading(6) }

    @objc func formatOrderedList(_ sender: Any?) {
        apply(MarkdownFormat.line(string, selectedRange(), .orderedList), "Ordered List")
    }

    @objc func formatTaskList(_ sender: Any?) {
        apply(MarkdownFormat.line(string, selectedRange(), .taskList), "Task List")
    }

    @objc func formatOrderedTaskList(_ sender: Any?) {
        apply(MarkdownFormat.line(string, selectedRange(), .orderedTaskList), "Ordered Task List")
    }

    @objc func formatToggleTask(_ sender: Any?) {
        apply(MarkdownFormat.toggleTask(string, selectedRange()), "Mark Task")
    }

    @objc func formatMoveLineUp(_ sender: Any?) {
        apply(MarkdownFormat.moveLines(string, selectedRange(), up: true), "Move Line")
    }

    @objc func formatMoveLineDown(_ sender: Any?) {
        apply(MarkdownFormat.moveLines(string, selectedRange(), up: false), "Move Line")
    }

    private var clipboard: String? { NSPasteboard.general.string(forType: .string) }

    private func heading(_ level: Int) {
        apply(MarkdownFormat.line(string, selectedRange(), .heading(level)), "Heading")
    }

    private func wrap(_ mark: String, _ name: String) {
        apply(MarkdownFormat.wrap(string, selectedRange(), with: mark), name)
    }

    /// An undoable edit that SwiftUI hears about, then the new selection.
    private func apply(_ edit: MarkdownFormat.Edit?, _ name: String) {
        guard let edit else { return NSSound.beep() }
        guard shouldChangeText(in: edit.range, replacementString: edit.text) else { return }
        textStorage?.replaceCharacters(in: edit.range, with: edit.text)
        didChangeText()
        undoManager?.setActionName(name)
        setSelectedRange(edit.selection)
        scrollRangeToVisible(edit.selection)
    }
}
