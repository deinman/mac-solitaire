import SwiftUI

/// Draws the back of a card: a blue lattice with a framed border.
struct CardBack {
    var size: CGSize

    func draw(in context: GraphicsContext) {
        let width = size.width
        let panel = CGRect(origin: .zero, size: size).insetBy(dx: width * 0.055, dy: width * 0.055)
        let panelPath = Path(roundedRect: panel, cornerRadius: width * 0.035)
        context.fill(panelPath, with: .color(CardPalette.blue))

        var lattice = context
        lattice.clip(to: panelPath)
        // Whole cells across and down keep the pattern symmetric.
        let columns = 7, rows = 10
        let cell = CGSize(width: panel.width / CGFloat(columns), height: panel.height / CGFloat(rows))
        let lines = Path { path in
            for index in -rows...(columns + rows) {
                let x = panel.minX + CGFloat(index) * cell.width
                let run = CGFloat(rows) * cell.width
                path.move(to: CGPoint(x: x, y: panel.minY))
                path.addLine(to: CGPoint(x: x + run, y: panel.maxY))
                path.move(to: CGPoint(x: x, y: panel.minY))
                path.addLine(to: CGPoint(x: x - run, y: panel.maxY))
            }
        }
        lattice.stroke(lines, with: .color(.white.opacity(0.55)), lineWidth: width * 0.011)

        let dots = Path { path in
            let radius = width * 0.016
            for row in 0..<rows {
                for column in 0...columns {
                    let center = CGPoint(
                        x: panel.minX + CGFloat(column) * cell.width,
                        y: panel.minY + (CGFloat(row) + 0.5) * cell.height
                    )
                    path.addEllipse(in: CGRect(
                        x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2
                    ))
                }
            }
        }
        lattice.fill(dots, with: .color(.white.opacity(0.8)))

        let frame = panel.insetBy(dx: width * 0.03, dy: width * 0.03)
        context.stroke(
            Path(roundedRect: frame, cornerRadius: width * 0.02),
            with: .color(CardPalette.paper), lineWidth: width * 0.014
        )
    }
}
