import AppKit

/// The standard About window, with credits added below the version.
enum AboutPanel {
    static func show() {
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
        NSApp.activate()
    }

    private static var credits: NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.paragraphSpacing = 6

        let credits = NSMutableAttributedString()
        func add(_ text: String, link: String? = nil) {
            var attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
                .foregroundColor: NSColor.labelColor,
                .paragraphStyle: paragraph,
            ]
            attributes[.link] = link.flatMap(URL.init(string:))
            credits.append(NSAttributedString(string: text, attributes: attributes))
        }

        add("Made by Daniel Inman\n")
        add("Public domain under the ")
        add("Unlicense", link: "https://unlicense.org")
        add(".\n")
        add("Source Code", link: "https://github.com/deinman/mac-solitaire")
        add("\nUpdates are handled by ")
        add("Sparkle", link: "https://sparkle-project.org")
        add(".")
        return credits
    }
}
