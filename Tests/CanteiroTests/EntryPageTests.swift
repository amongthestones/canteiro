import Foundation
import Testing
@testable import Canteiro

@Suite struct EntryPageTests {
    private func item(_ fields: String, content: String? = "content") throws -> SchemaItem {
        let format = content.map { #"{"contentField":"\#($0)"}"# } ?? #"{"data":"yaml"}"#
        return try JSONDecoder().decode(SchemaItem.self, from: Data("""
        {"key":"posts","kind":"collection","label":"Posts","path":"src/content/posts/*","format":\(format),
         "slugField":"title","fields":[\(fields)]}
        """.utf8))
    }

    private let post = #"""
    {"key":"title","type":"slug"},{"key":"cover","type":"image"},{"key":"tags","type":"multiselect"},
    {"key":"date","type":"datetime"},{"key":"draft","type":"checkbox"},{"key":"updated","type":"date"},
    {"key":"explicit","type":"checkbox"},{"key":"content","type":"markdoc"}
    """#

    @Test func everyFieldHasOnePlace() throws {
        let item = try item(post)
        #expect(item.isPage)
        #expect(item.lineFields.map(\.key) == ["draft", "date", "tags"])
        #expect(item.inspectorFields.map(\.key) == ["cover", "updated", "explicit"])
        let placed = [item.titleSpec!.key] + (item.lineFields + item.inspectorFields).map(\.key)
        #expect(Set(placed) == Set(item.dataFields.map(\.key)))
        #expect(placed.count == item.dataFields.count)
    }

    @Test func withoutABodyItStaysAForm() throws {
        #expect(try !item(#"{"key":"title","type":"slug"},{"key":"date","type":"date"}"#, content: nil).isPage)
        #expect(try !item(#"{"key":"title","type":"text"},{"key":"content","type":"markdoc"}"#).isPage)
    }

    @Test func marksWhatNeedsAttention() throws {
        let fields = try item(#"""
        {"key":"number","type":"integer","validation":{"isRequired":true}},
        {"key":"blurb","type":"text","validation":{"length":{"max":5}}}
        """#).fields
        #expect(fields[0].needsAttention(nil))
        #expect(fields[0].needsAttention(.null))
        #expect(!fields[0].needsAttention(.int(0)))
        #expect(!fields[1].needsAttention(.string("")))
        #expect(!fields[1].needsAttention(.string("12345")))
        #expect(fields[1].needsAttention(.string("123456")))
    }
}
