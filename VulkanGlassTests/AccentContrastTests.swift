import AppKit
import SwiftUI
import XCTest
@testable import VulkanGlass

/// Link and tag text must stay readable in light mode, keep #2ED4BF in dark mode, and the
/// reading view must use the editor's heading scale.
@MainActor
final class AccentContrastTests: XCTestCase {
    private let sample = "[[Note]] and #tag and [site](https://example.com)\n"

    // MARK: - Token

    func testDarkTextTealIsUnchangedBrightTeal() {
        XCTAssertEqual(hex(VGTheme.textAccentNS(dark: true)), "#2ED4BF")
        XCTAssertEqual(hex(NSColor(VGTheme.accentBright)), "#2ED4BF")
    }

    func testLightTextTealIsTheDeepTextToken() {
        XCTAssertEqual(hex(VGTheme.textAccentNS(dark: false)), "#0B665E")
        XCTAssertEqual(hex(NSColor(VGTheme.textAccent(dark: false))), "#0B665E")
        XCTAssertEqual(hex(NSColor(VGTheme.textAccent(dark: true))), "#2ED4BF")
    }

    func testLightTextTealReachesAAOnEveryLightSurface() {
        let teal = VGTheme.textAccentNS(dark: false)
        let accent = NSColor(VGTheme.accent)
        let surfaces: [(String, NSColor)] = [
            ("primary", NSColor(VGTheme.backgroundPrimary(dark: false))),
            ("secondary", NSColor(VGTheme.backgroundSecondary(dark: false))),
            ("tertiary", NSColor(VGTheme.backgroundTertiary(dark: false))),
        ]
        for (name, surface) in surfaces {
            XCTAssertGreaterThanOrEqual(contrast(teal, surface), 4.5, name)
            // Tag pills and active chrome tint the surface with the accent at up to 22%.
            let pill = composite(accent, alpha: 0.22, over: surface)
            XCTAssertGreaterThanOrEqual(contrast(teal, pill), 4.5, "\(name) with tag tint")
        }
        XCTAssertLessThan(
            contrast(VGTheme.textAccentNS(dark: true), .white),
            4.5,
            "The bright teal is the reason light mode needs its own text teal"
        )
    }

    // MARK: - Editor

    func testEditorLinkAndTagTextFollowTheAppearance() throws {
        let storage = NSTextStorage(string: sample)
        let end = (sample as NSString).length

        LivePreview.apply(to: storage, caret: end, selection: NSRange(location: end, length: 0), dark: false)
        let lightBackground = NSColor(VGTheme.backgroundPrimary(dark: false))
        for word in ["Note", "#tag", "site"] {
            let color = try textColor(of: word, in: storage)
            XCTAssertEqual(hex(color), "#0B665E", word)
            XCTAssertGreaterThanOrEqual(contrast(color, lightBackground), 4.5, word)
        }

        // Switching appearance restyles the same storage; the note is not reopened.
        LivePreview.apply(to: storage, caret: end, selection: NSRange(location: end, length: 0), dark: true)
        for word in ["Note", "#tag", "site"] {
            XCTAssertEqual(hex(try textColor(of: word, in: storage)), "#2ED4BF", word)
        }

        LivePreview.apply(to: storage, caret: end, selection: NSRange(location: end, length: 0), dark: false)
        XCTAssertEqual(hex(try textColor(of: "#tag", in: storage)), "#0B665E")
    }

    // MARK: - Reading view

    func testReadingTagTextFollowsTheAppearance() throws {
        let light = reading(dark: false)
        let lightTag = try textColor(of: "#tag", in: light)
        XCTAssertEqual(hex(lightTag), "#0B665E")
        XCTAssertGreaterThanOrEqual(
            contrast(lightTag, NSColor(VGTheme.backgroundPrimary(dark: false))),
            4.5
        )
        XCTAssertEqual(hex(try textColor(of: "#tag", in: reading(dark: true))), "#2ED4BF")
    }

    func testReadingLinkTextFollowsTheAppearance() throws {
        let light = try XCTUnwrap(
            UnifiedReadingTextView.Coordinator.linkTextAttributes(dark: false)[.foregroundColor] as? NSColor
        )
        XCTAssertEqual(hex(light), "#0B665E")
        XCTAssertGreaterThanOrEqual(contrast(light, NSColor(VGTheme.backgroundPrimary(dark: false))), 4.5)
        let dark = try XCTUnwrap(
            UnifiedReadingTextView.Coordinator.linkTextAttributes(dark: true)[.foregroundColor] as? NSColor
        )
        XCTAssertEqual(hex(dark), "#2ED4BF")
    }

    func testOpenSourceNoteRecoloursThroughAppearanceSettings() async throws {
        try await assertOpenNoteRecolours(in: .source, viewType: SourceTextView.self) { _, storage in
            try self.textColor(of: "Note", in: storage)
        }
    }

    func testOpenReadingNoteRecoloursThroughAppearanceSettings() async throws {
        try await assertOpenNoteRecolours(in: .preview, viewType: ReadingNSTextView.self) { view, _ in
            try XCTUnwrap(view.linkTextAttributes?[.foregroundColor] as? NSColor)
        }
    }

    func testUnknownReadingWikiLinkIsReadableInLightModeAndKeepsDarkOpacity() throws {
        let source = "[[Missing|Lost guide]] and [[Existing|Known guide]]"
        for dark in [false, true] {
            let reading = ReadingAttributedDocument.make(
                blocks: MDBlock.parse(source), noteTitles: ["existing"], baseURL: nil, dark: dark
            )
            let missing = try textColor(of: "Lost guide", in: reading)
            let known = try textColor(of: "Known guide", in: reading)
            XCTAssertEqual(known.alphaComponent, 1)
            XCTAssertLessThan(missing.alphaComponent, known.alphaComponent)
            let url: URL = try attribute(.link, of: "Lost guide", in: reading)
            XCTAssertEqual(url.scheme, "wiki")

            if dark {
                XCTAssertEqual(missing.alphaComponent, 0.55, accuracy: 0.001)
                XCTAssertEqual(hex(missing), "#2ED4BF")
            } else {
                for surface in [
                    VGTheme.backgroundPrimary(dark: false),
                    VGTheme.backgroundSecondary(dark: false),
                    VGTheme.backgroundTertiary(dark: false),
                ].map(NSColor.init) {
                    let rendered = composite(missing, alpha: missing.alphaComponent, over: surface)
                    XCTAssertGreaterThanOrEqual(contrast(rendered, surface), 4.5)
                }
            }
        }
    }

    func testCollapsedSourceTipTitleIsReadableInLightModeAndKeepsDarkColor() throws {
        let source = "> [!TIP]\n> A tip.\n\nOutside the tip"
        let storage = NSTextStorage(string: source)
        for dark in [false, true] {
            let decoration = try XCTUnwrap(LivePreview.apply(
                to: storage, caret: storage.length,
                selection: NSRange(location: storage.length, length: 0), dark: dark
            ).bars.first)
            XCTAssertTrue(decoration.collapsed)
            guard case .alert(let kind) = decoration.kind else {
                XCTFail("Expected a collapsed Tip alert")
                return
            }
            XCTAssertEqual(kind, .tip)
            let color = SourceTextView.collapsedAlertTitleColor(kind, dark: decoration.dark)
            XCTAssertEqual(hex(color), dark ? "#14B8A6" : "#0B665E")
            if !dark {
                let page = NSColor(VGTheme.backgroundPrimary(dark: false))
                let fill = composite(NSColor(VGTheme.accent), alpha: 0.12, over: page)
                XCTAssertGreaterThanOrEqual(contrast(color, fill), 4.5)
            }
        }
    }

    func testReadingTipTitleIsReadableInLightModeOnly() {
        XCTAssertEqual(hex(ReadingAttributedDocument.alertTitleColor(.tip, dark: false)), "#0B665E")
        XCTAssertEqual(
            hex(ReadingAttributedDocument.alertTitleColor(.tip, dark: true)),
            hex(NSColor(VGTheme.accent))
        )
    }

    func testLatestCommitBadgeIsReadableInLightModeAndUnchangedInDark() {
        let light = NSColor(CommitHistoryRow.latestBadgeText(dark: false))
        XCTAssertEqual(hex(light), "#0B665E")
        let chip = composite(NSColor(VGTheme.accent), alpha: 0.2, over: .white)
        XCTAssertGreaterThanOrEqual(contrast(light, chip), 4.5)
        XCTAssertEqual(hex(NSColor(CommitHistoryRow.latestBadgeText(dark: true))), "#0D9487")
    }

    // MARK: - Heading scale

    func testReadingHeadingsMatchTheEditorScale() throws {
        let source = """
        # One

        ## Two [[Guide]] [Website](https://example.com) #topic **Strong** *Slanted* ***Both***

        ### Three

        #### Four

        Body [[Ordinary]] #bodytag
        """
        let attributed = ReadingAttributedDocument.make(
            blocks: MDBlock.parse(source),
            noteTitles: ["guide", "ordinary"],
            baseURL: nil,
            dark: false
        )
        let storage = NSTextStorage(string: source)
        LivePreview.apply(to: storage, caret: 0, selection: NSRange(location: 0, length: 0), dark: false)

        let expected: [(String, CGFloat)] = [
            ("One", 34), ("Two", 26), ("Guide", 26), ("Website", 26), ("#topic", 26),
            ("Strong", 26), ("Slanted", 26), ("Both", 26), ("Three", 22), ("Four", 18),
        ]
        for (word, size) in expected {
            let readingFont = try font(of: word, in: attributed)
            let editorFont = try font(of: word, in: storage)
            XCTAssertEqual(readingFont.pointSize, size, word)
            XCTAssertEqual(editorFont.pointSize, size, word)
            XCTAssertTrue(readingFont.fontDescriptor.symbolicTraits.contains(.bold), word)
            XCTAssertTrue(editorFont.fontDescriptor.symbolicTraits.contains(.bold), word)
        }
        let underline: Int = try attribute(.underlineStyle, of: "Guide", in: storage)
        let obliqueness: Double = try attribute(.obliqueness, of: "Slanted", in: storage)
        let tagFill: NSColor = try attribute(.backgroundColor, of: "#topic", in: storage)
        XCTAssertEqual(underline, NSUnderlineStyle.single.rawValue)
        XCTAssertGreaterThan(obliqueness, 0)
        XCTAssertEqual(tagFill.alphaComponent, 0.22, accuracy: 0.001)
        for word in ["Ordinary", "#bodytag"] {
            XCTAssertEqual(try font(of: word, in: storage).pointSize, 16)
        }
        let guide = (source as NSString).range(of: "Guide")
        let typing = LivePreview.typingAttributes(at: guide.location + 1, in: source, dark: false)
        XCTAssertEqual((typing[.font] as? NSFont)?.pointSize, 26)
    }

    func testMissingTextStopsAttributeLookupWithAnXCTestFailure() throws {
        let storage = NSAttributedString(string: "Present")
        let options = XCTExpectedFailure.Options()
        options.issueMatcher = { $0.compactDescription.contains("Missing text: Absent") }
        try XCTExpectFailure("Missing text should produce a regular XCTest failure", options: options) {
            XCTAssertThrowsError(try textColor(of: "Absent", in: storage))
        }
    }

    // MARK: - Helpers

    private func assertOpenNoteRecolours<ViewType: NSTextView>(
        in mode: EditorMode,
        viewType: ViewType.Type,
        linkColor: (ViewType, NSTextStorage) throws -> NSColor
    ) async throws {
        var settings = AppSettings.default()
        settings.appearanceMode = .light
        let model = AppModel(settings: settings, systemDarkMode: true, bootstrapOnLaunch: false)
        let path = "/tmp/VulkanGlass-appearance-test.md"
        model.tabs = [
            NoteTab(path: path, title: "Appearance", content: sample, originalContent: sample, isStandalone: true)
        ]
        model.activeTabID = path
        model.editorMode = mode

        let frame = NSRect(x: 0, y: 0, width: 600, height: 400)
        let host = NSHostingView(rootView: NoteEditorView().environment(model))
        host.frame = frame
        var originalView: ViewType?
        let transitions: [(AppearanceMode, Bool, String)] = [
            (.light, true, "#0B665E"),
            (.dark, false, "#2ED4BF"),
            (.inherit, false, "#0B665E"),
            (.inherit, true, "#2ED4BF"),
            (.inherit, false, "#0B665E"),
        ]
        for (appearance, systemDark, expected) in transitions {
            model.settings.appearanceMode = appearance
            model.updateSystemDarkMode(systemDark)

            let deadline = ContinuousClock.now + .seconds(2)
            repeat {
                host.layoutSubtreeIfNeeded()
                if let storage = firstSubview(of: viewType, in: host)?.textStorage,
                   let index = textIndex(of: "#tag", in: storage),
                   let color = storage.attribute(.foregroundColor, at: index, effectiveRange: nil) as? NSColor,
                   hex(color) == expected {
                    break
                }
                try await Task.sleep(for: .milliseconds(10))
            } while ContinuousClock.now < deadline

            let view = try XCTUnwrap(firstSubview(of: viewType, in: host))
            if let originalView {
                XCTAssertIdentical(view, originalView, "Appearance changes must update the open note in place")
            } else {
                originalView = view
            }
            let storage = try XCTUnwrap(view.textStorage)
            let transition = "\(mode), \(appearance), system dark = \(systemDark)"
            XCTAssertEqual(hex(try linkColor(view, storage)), expected, transition)
            XCTAssertEqual(hex(try textColor(of: "#tag", in: storage)), expected, transition)
        }
    }

    private func firstSubview<ViewType: NSView>(of type: ViewType.Type, in root: NSView) -> ViewType? {
        for child in root.subviews {
            if let match = child as? ViewType ?? firstSubview(of: type, in: child) {
                return match
            }
        }
        return nil
    }

    private func reading(dark: Bool) -> NSAttributedString {
        ReadingAttributedDocument.make(
            blocks: MDBlock.parse(sample),
            noteTitles: ["note"],
            baseURL: nil,
            dark: dark
        )
    }

    private func textColor(of word: String, in text: NSAttributedString) throws -> NSColor {
        try attribute(.foregroundColor, of: word, in: text)
    }

    private func font(of word: String, in text: NSAttributedString) throws -> NSFont {
        try attribute(.font, of: word, in: text)
    }

    private func attribute<Value>(
        _ key: NSAttributedString.Key, of word: String, in text: NSAttributedString
    ) throws -> Value {
        let index = try XCTUnwrap(textIndex(of: word, in: text), "Missing text: \(word)")
        return try XCTUnwrap(text.attribute(key, at: index, effectiveRange: nil) as? Value, word)
    }

    private func textIndex(of word: String, in text: NSAttributedString) -> Int? {
        let location = (text.string as NSString).range(of: word).location
        return location < text.length ? location : nil
    }

    private func srgb(_ color: NSColor) -> (Double, Double, Double) {
        let converted = color.usingColorSpace(.sRGB) ?? color
        return (
            Double(converted.redComponent),
            Double(converted.greenComponent),
            Double(converted.blueComponent)
        )
    }

    private func hex(_ color: NSColor) -> String {
        let (r, g, b) = srgb(color)
        return String(
            format: "#%02X%02X%02X",
            Int((r * 255).rounded()),
            Int((g * 255).rounded()),
            Int((b * 255).rounded())
        )
    }

    private func composite(_ color: NSColor, alpha: Double, over surface: NSColor) -> NSColor {
        let (fr, fg, fb) = srgb(color)
        let (br, bg, bb) = srgb(surface)
        return NSColor(
            srgbRed: fr * alpha + br * (1 - alpha),
            green: fg * alpha + bg * (1 - alpha),
            blue: fb * alpha + bb * (1 - alpha),
            alpha: 1
        )
    }

    /// WCAG 2.x contrast ratio between two opaque colours.
    private func contrast(_ lhs: NSColor, _ rhs: NSColor) -> Double {
        func luminance(_ color: NSColor) -> Double {
            func linear(_ c: Double) -> Double {
                c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
            }
            let (r, g, b) = srgb(color)
            return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
        }
        let a = luminance(lhs)
        let b = luminance(rhs)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }
}
