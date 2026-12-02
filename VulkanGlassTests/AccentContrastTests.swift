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

    func testOpenReadingViewRecoloursLinksWhenTheAppearanceChanges() throws {
        let coordinator = UnifiedReadingTextView.Coordinator(onWiki: { _ in }, imageLoader: { _ in nil })
        let textView = ReadingNSTextView()
        func configuration(dark: Bool) -> ReadingRenderConfiguration {
            ReadingRenderConfiguration(
                blocks: MDBlock.parse(sample),
                noteTitles: ["note"],
                baseURL: nil,
                dark: dark,
                loadLocalImages: false,
                loadRemoteImages: false
            )
        }
        func linkColor() throws -> String {
            hex(try XCTUnwrap(textView.linkTextAttributes?[.foregroundColor] as? NSColor))
        }
        func tagColor() throws -> String {
            hex(try textColor(of: "#tag", in: try XCTUnwrap(textView.textStorage)))
        }

        coordinator.render(configuration(dark: false), in: textView)
        XCTAssertEqual(try linkColor(), "#0B665E")
        XCTAssertEqual(try tagColor(), "#0B665E")

        coordinator.render(configuration(dark: true), in: textView)
        XCTAssertEqual(try linkColor(), "#2ED4BF")
        XCTAssertEqual(try tagColor(), "#2ED4BF")
        coordinator.stop()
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
        let source = "# One\n\n## Two\n\n### Three\n\n#### Four\n"
        let attributed = ReadingAttributedDocument.make(
            blocks: MDBlock.parse(source),
            noteTitles: [],
            baseURL: nil,
            dark: false
        )
        let storage = NSTextStorage(string: source)
        LivePreview.apply(to: storage, caret: 0, selection: NSRange(location: 0, length: 0), dark: false)

        let expected: [(String, CGFloat)] = [("One", 34), ("Two", 26), ("Three", 22), ("Four", 18)]
        for (word, size) in expected {
            let readingFont = try font(of: word, in: attributed)
            let editorFont = try font(of: word, in: storage)
            XCTAssertEqual(readingFont.pointSize, size, word)
            XCTAssertEqual(editorFont.pointSize, size, word)
            XCTAssertTrue(readingFont.fontDescriptor.symbolicTraits.contains(.bold), word)
            XCTAssertTrue(editorFont.fontDescriptor.symbolicTraits.contains(.bold), word)
        }
    }

    // MARK: - Helpers

    private func reading(dark: Bool) -> NSAttributedString {
        ReadingAttributedDocument.make(
            blocks: MDBlock.parse(sample),
            noteTitles: ["note"],
            baseURL: nil,
            dark: dark
        )
    }

    private func textColor(of word: String, in text: NSAttributedString) throws -> NSColor {
        let location = (text.string as NSString).range(of: word).location
        XCTAssertNotEqual(location, NSNotFound, word)
        return try XCTUnwrap(
            text.attribute(.foregroundColor, at: location, effectiveRange: nil) as? NSColor,
            word
        )
    }

    private func font(of word: String, in text: NSAttributedString) throws -> NSFont {
        let location = (text.string as NSString).range(of: word).location
        XCTAssertNotEqual(location, NSNotFound, word)
        return try XCTUnwrap(text.attribute(.font, at: location, effectiveRange: nil) as? NSFont, word)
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
