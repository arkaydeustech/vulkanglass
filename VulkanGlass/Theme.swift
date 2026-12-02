import SwiftUI

/// Obsidian-like palette with teal in place of purple.
enum VGTheme {
    static let accent = Color(red: 0.08, green: 0.72, blue: 0.65)
    static let accentHover = Color(red: 0.05, green: 0.58, blue: 0.53)
    /// `lagoon-teal-bright` (#2ED4BF) as artwork: the logo's lit facet and the glowing split
    /// hairline. Text and glyphs use `textAccent(dark:)`, which only matches it in dark mode.
    static let accentBright = Color(red: 0.18, green: 0.83, blue: 0.75)
    /// `lagoon-teal-bright` (#2ED4BF): teal text on dark backgrounds (8.9:1 on #1E1E1E).
    static let textAccentDarkNS = NSColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 1)
    /// `lagoon-teal-text-light` (#0B665E): teal text on light backgrounds. It reaches 6.8:1 on
    /// white and stays above 4.5:1 on the light greys and on a 22% tag-pill tint.
    static let textAccentLightNS = NSColor(red: 11 / 255, green: 102 / 255, blue: 94 / 255, alpha: 1)
    /// Blue that marks where a dragged tab will land.
    static let dropTarget = Color(red: 0.23, green: 0.51, blue: 0.96)

    /// Teal for link, tag and other accent text and glyphs in the given appearance.
    static func textAccentNS(dark: Bool) -> NSColor {
        dark ? textAccentDarkNS : textAccentLightNS
    }

    static func textAccent(dark: Bool) -> Color {
        Color(nsColor: textAccentNS(dark: dark))
    }

    /// Heading sizes for H1, H2, H3 and H4 or deeper. The editor's scale is the source of
    /// truth; the reading view uses the same sizes so switching modes does not resize headings.
    static func headingFontSize(level: Int) -> CGFloat {
        switch level {
        case 1: 34
        case 2: 26
        case 3: 22
        default: 18
        }
    }

    static func headingFont(level: Int) -> NSFont {
        .systemFont(ofSize: headingFontSize(level: level), weight: .bold)
    }

    static func backgroundPrimary(dark: Bool) -> Color {
        dark ? Color(red: 0.118, green: 0.118, blue: 0.118) : Color.white
    }

    static func backgroundSecondary(dark: Bool) -> Color {
        dark ? Color(red: 0.086, green: 0.086, blue: 0.086) : Color(red: 0.95, green: 0.95, blue: 0.95)
    }

    static func backgroundTertiary(dark: Bool) -> Color {
        dark ? Color(red: 0.067, green: 0.067, blue: 0.067) : Color(red: 0.92, green: 0.92, blue: 0.92)
    }

    static func textNormal(dark: Bool) -> Color {
        dark ? Color(red: 0.863, green: 0.867, blue: 0.871) : Color(red: 0.13, green: 0.13, blue: 0.13)
    }

    static func textMuted(dark: Bool) -> Color {
        dark ? Color(red: 0.60, green: 0.60, blue: 0.60) : Color(red: 0.40, green: 0.40, blue: 0.40)
    }

    static func textFaint(dark: Bool) -> Color {
        dark ? Color(red: 0.40, green: 0.40, blue: 0.40) : Color(red: 0.60, green: 0.60, blue: 0.60)
    }

    static func divider(dark: Bool) -> Color {
        dark ? Color(red: 0.17, green: 0.17, blue: 0.17) : Color(red: 0.89, green: 0.89, blue: 0.89)
    }

    static func hover(dark: Bool) -> Color {
        dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06)
    }

    static let ribbonWidth: CGFloat = 44
    static let titleBarIconSize: CGFloat = 28
    static let titleBarIconFont: CGFloat = 15
    static let titleBarVerticalPadding: CGFloat = 8
    static let titleBarHeight = titleBarIconSize + titleBarVerticalPadding * 2
    static let titleBarTrailingInset: CGFloat = 16
    static let paneDividerInset: CGFloat = 16
    static let statusBarHeight: CGFloat = 24
    static let sidebarWidth: CGFloat = 260
    static let sidebarMinWidth: CGFloat = 180
    static let sidebarMaxWidth: CGFloat = 560
    static let sidebarMaxWindowFraction: CGFloat = 0.8
    static let trafficLightsInset: CGFloat = 96
    static let splitLineWidth: CGFloat = 1
    static let splitHandleWidth: CGFloat = 10
    static let splitGlowDuration: TimeInterval = 0.18
    static let editorMinWidth: CGFloat = 320
    /// Smallest width or height a tab group pane can be dragged down to.
    static let tabGroupMinLength: CGFloat = 160
    static let readingColumnMaxWidth: CGFloat = 780
    static let documentHorizontalPadding: CGFloat = 56
    static let readingBottomPadding: CGFloat = 96
    /// Extra leading between lines of note text in both the editor and reading view.
    static let documentLineSpacing: CGFloat = 3

    static var documentParagraphStyle: NSParagraphStyle {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = documentLineSpacing
        return paragraph
    }
    static let collapsedLeftTitleBarInset = max(0, trafficLightsInset - ribbonWidth)

    /// Keeps prose readable in a wide pane without overflowing a narrow one.
    static func readingColumnWidth(paneWidth: CGFloat) -> CGFloat {
        min(readingColumnMaxWidth, max(0, paneWidth))
    }

    /// Leading (and trailing) inset of note text in a pane. A pane wider than the reading
    /// column centres the column; its text still starts at the column's own padding.
    static func documentHorizontalInset(paneWidth: CGFloat) -> CGFloat {
        documentHorizontalPadding + (max(0, paneWidth) - readingColumnWidth(paneWidth: paneWidth)) / 2
    }

    /// Preferred sidebar width, never more than 80% of the window.
    static func cappedSidebarWidth(windowWidth: CGFloat) -> CGFloat {
        min(sidebarWidth, max(0, windowWidth * sidebarMaxWindowFraction))
    }

    /// Clamps a sidebar while reserving chrome, the other pane, and a usable editor.
    static func clampedSidebarWidth(
        _ preferred: CGFloat,
        windowWidth: CGFloat,
        otherSidebarWidth: CGFloat
    ) -> CGFloat {
        let available = max(
            0,
            windowWidth - ribbonWidth - splitLineWidth - otherSidebarWidth - editorMinWidth
        )
        let upper = min(sidebarMaxWidth, available)
        let lower = min(sidebarMinWidth, upper)
        return min(max(preferred, lower), upper)
    }

    /// Clamps the left sidebar while reserving fixed chrome and a usable editor.
    static func clampedLeftSidebarWidth(
        _ preferred: CGFloat,
        windowWidth: CGFloat,
        rightSidebarVisible: Bool,
        rightSidebarWidth: CGFloat = sidebarWidth
    ) -> CGFloat {
        let rightWidth = rightSidebarVisible ? rightSidebarWidth + splitLineWidth : 0
        return clampedSidebarWidth(preferred, windowWidth: windowWidth, otherSidebarWidth: rightWidth)
    }

    /// Clamps the right sidebar. Dragging its divider right shrinks it.
    static func clampedRightSidebarWidth(
        _ preferred: CGFloat,
        windowWidth: CGFloat,
        leftSidebarVisible: Bool,
        leftSidebarWidth: CGFloat = sidebarWidth
    ) -> CGFloat {
        let leftWidth = leftSidebarVisible ? leftSidebarWidth + splitLineWidth : 0
        return clampedSidebarWidth(preferred, windowWidth: windowWidth, otherSidebarWidth: leftWidth)
    }
}
