import Foundation
import Testing
@testable import Canteiro

@Suite struct SidebarTests {
    private func schema(_ navigation: String = "null") throws -> SiteSchema {
        func item(_ key: String, _ kind: String, _ label: String) -> String {
            #"{"key":"\#(key)","kind":"\#(kind)","label":"\#(label)","path":"src/\#(key)","format":"yaml","fields":[]}"#
        }
        let items = [
            item("fiction", "collection", "Recipes"), item("works", "collection", "Works"),
            item("tales", "singleton", "Recipes settings"), item("eps", "collection", "Kitchen Table episodes"),
            item("show", "singleton", "Kitchen Table Settings"), item("site", "singleton", "Site settings"),
            item("notes", "collection", "Garden episodes"),
        ]
        return try JSONDecoder().decode(SiteSchema.self, from: Data(#"{"navigation":\#(navigation),"items":[\#(items.joined(separator: ","))]}"#.utf8))
    }

    @Test func settingsJoinTheirCollection() throws {
        let schema = try schema()
        #expect(schema.settings(for: schema.item("fiction")!)?.key == "tales")
        #expect(schema.settings(for: schema.item("eps")!)?.key == "show")
        #expect(schema.settings(for: schema.item("works")!) == nil)
        #expect(schema.groups.flatMap(\.items).map(\.key) == ["fiction", "works", "eps", "site", "notes"])
        #expect(schema.name(of: schema.item("eps")!) == "Kitchen Table")
        #expect(schema.name(of: schema.item("notes")!) == "Garden episodes")
    }

    @Test func aGroupOfOnlyMergedSettingsGoes() throws {
        let schema = try schema(#"[{"name":"All","keys":["fiction","works","eps","site","notes"]},{"name":"Settings","keys":["tales","show"]}]"#)
        #expect(schema.groups.map(\.name) == ["All"])
    }
}
