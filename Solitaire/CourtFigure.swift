import KlondikeEngine
import SwiftUI

/// The upper half of a jack, queen, or king, drawn in a 100 × 100 space.
/// The card shows it twice, once upside down.
struct CourtFigure {
    static let size = CGSize(width: 100, height: 100)

    var card: Card

    private let line: CGFloat = 1.3

    private var robe: Color { card.suit.isRed ? CardPalette.red : CardPalette.blue }
    private var trim: Color { card.suit.isRed ? CardPalette.blue : CardPalette.red }
    private var hair: Color {
        switch card.suit {
        case .hearts, .diamonds: Color(red: 0.85, green: 0.58, blue: 0.22)
        case .clubs, .spades: Color(red: 0.36, green: 0.22, blue: 0.14)
        }
    }

    func draw(in context: GraphicsContext) {
        switch card.rank {
        case .king:
            drawSword(in: context)
            drawHair(in: context, bottom: 57, flare: 5)
            drawRobe(in: context)
            drawErmine(in: context)
            drawHead(in: context)
            drawBeard(in: context)
            drawKingCrown(in: context)
        case .queen:
            drawHair(in: context, bottom: 72, flare: 9)
            drawRobe(in: context)
            drawNecklace(in: context)
            drawHead(in: context)
            drawFringe(in: context)
            drawQueenCrown(in: context)
            drawFlower(in: context)
        default:
            drawStaff(in: context)
            drawHair(in: context, bottom: 60, flare: 7)
            drawRobe(in: context)
            drawCollar(in: context)
            drawHead(in: context)
            drawFringe(in: context)
            drawCap(in: context)
        }
        let pip = card.suit.path(in: CGRect(x: 5, y: 6, width: 21, height: 21))
        context.fill(pip, with: .color(card.suit.color))
    }

    // MARK: Head

    private func drawHead(in context: GraphicsContext) {
        shape(in: context, fill: CardPalette.skin) { path in
            path.addRect(CGRect(x: 44, y: 54, width: 12, height: 13))
        }
        shape(in: context, fill: CardPalette.skin) { path in
            path.move(to: CGPoint(x: 37, y: 36))
            path.addCurve(to: CGPoint(x: 50, y: 62), control1: CGPoint(x: 37, y: 51), control2: CGPoint(x: 43, y: 62))
            path.addCurve(to: CGPoint(x: 63, y: 36), control1: CGPoint(x: 57, y: 62), control2: CGPoint(x: 63, y: 51))
            path.addLine(to: CGPoint(x: 61, y: 26))
            path.addLine(to: CGPoint(x: 39, y: 26))
            path.closeSubpath()
        }

        for x in [44.0, 56.0] {
            context.fill(Path(ellipseIn: CGRect(x: x - 1.5, y: 41, width: 3, height: 3.4)), with: .color(CardPalette.ink))
            stroke(in: context, width: 1.1) { path in
                path.move(to: CGPoint(x: x - 3.5, y: 38.5))
                path.addQuadCurve(to: CGPoint(x: x + 3.5, y: 38.5), control: CGPoint(x: x, y: 35.8))
            }
        }
        stroke(in: context, width: 0.9) { path in
            path.move(to: CGPoint(x: 50, y: 42))
            path.addLine(to: CGPoint(x: 48.4, y: 48.5))
            path.addLine(to: CGPoint(x: 51, y: 48.8))
        }
        let mouth = Path { path in
            path.move(to: CGPoint(x: 46, y: 53.5))
            path.addQuadCurve(to: CGPoint(x: 54, y: 53.5), control: CGPoint(x: 50, y: 57.5))
            path.closeSubpath()
        }
        context.fill(mouth, with: .color(CardPalette.red))
    }

    private func drawHair(in context: GraphicsContext, bottom: CGFloat, flare: CGFloat) {
        shape(in: context, fill: hair) { path in
            path.move(to: CGPoint(x: 36, y: 25))
            path.addCurve(
                to: CGPoint(x: 34 - flare, y: bottom),
                control1: CGPoint(x: 28, y: 34), control2: CGPoint(x: 35, y: bottom - 14)
            )
            path.addQuadCurve(to: CGPoint(x: 42, y: bottom), control: CGPoint(x: 36, y: bottom + 7))
            path.addLine(to: CGPoint(x: 58, y: bottom))
            path.addQuadCurve(to: CGPoint(x: 66 + flare, y: bottom), control: CGPoint(x: 64, y: bottom + 7))
            path.addCurve(
                to: CGPoint(x: 64, y: 25),
                control1: CGPoint(x: 65, y: bottom - 14), control2: CGPoint(x: 72, y: 34)
            )
            path.closeSubpath()
        }
    }

    /// Hair parted over the forehead.
    private func drawFringe(in context: GraphicsContext) {
        shape(in: context, fill: hair) { path in
            path.move(to: CGPoint(x: 36, y: 40))
            path.addQuadCurve(to: CGPoint(x: 50, y: 28), control: CGPoint(x: 41, y: 33))
            path.addQuadCurve(to: CGPoint(x: 64, y: 40), control: CGPoint(x: 59, y: 33))
            path.addLine(to: CGPoint(x: 63, y: 24))
            path.addLine(to: CGPoint(x: 37, y: 24))
            path.closeSubpath()
        }
    }

    private func drawBeard(in context: GraphicsContext) {
        shape(in: context, fill: hair) { path in
            path.move(to: CGPoint(x: 37, y: 41))
            path.addCurve(to: CGPoint(x: 50, y: 74), control1: CGPoint(x: 35, y: 60), control2: CGPoint(x: 43, y: 70))
            path.addCurve(to: CGPoint(x: 63, y: 41), control1: CGPoint(x: 57, y: 70), control2: CGPoint(x: 65, y: 60))
            path.addQuadCurve(to: CGPoint(x: 50, y: 50.5), control: CGPoint(x: 59, y: 51))
            path.addQuadCurve(to: CGPoint(x: 37, y: 41), control: CGPoint(x: 41, y: 51))
            path.closeSubpath()
        }
        let mouth = Path(ellipseIn: CGRect(x: 46, y: 53.5, width: 8, height: 3))
        context.fill(mouth, with: .color(CardPalette.red))
    }

    // MARK: Clothes

    private func drawRobe(in context: GraphicsContext) {
        shape(in: context, fill: robe) { path in
            path.move(to: CGPoint(x: 40, y: 64))
            path.addCurve(to: CGPoint(x: 6, y: 101), control1: CGPoint(x: 20, y: 67), control2: CGPoint(x: 9, y: 76))
            // Run past the bottom edge so the outline there is clipped away.
            path.addLine(to: CGPoint(x: 6, y: 110))
            path.addLine(to: CGPoint(x: 94, y: 110))
            path.addLine(to: CGPoint(x: 94, y: 101))
            path.addCurve(to: CGPoint(x: 60, y: 64), control1: CGPoint(x: 91, y: 76), control2: CGPoint(x: 80, y: 67))
            path.closeSubpath()
        }
        // Gold bands down each sleeve.
        for side in [-1.0, 1.0] {
            shape(in: context, fill: CardPalette.gold) { path in
                path.move(to: CGPoint(x: 50 + side * 24, y: 68.5))
                path.addLine(to: CGPoint(x: 50 + side * 30, y: 72))
                path.addQuadCurve(
                    to: CGPoint(x: 50 + side * 29, y: 101), control: CGPoint(x: 50 + side * 32, y: 86)
                )
                path.addLine(to: CGPoint(x: 50 + side * 29, y: 110))
                path.addLine(to: CGPoint(x: 50 + side * 22, y: 110))
                path.addLine(to: CGPoint(x: 50 + side * 22, y: 101))
                path.addQuadCurve(
                    to: CGPoint(x: 50 + side * 24, y: 68.5), control: CGPoint(x: 50 + side * 25, y: 86)
                )
            }
        }
        // Front panel with a row of diamonds.
        shape(in: context, fill: trim) { path in
            path.addRect(CGRect(x: 41, y: 66, width: 18, height: 44))
        }
        for y in [80.0, 93.0] {
            let gem = Suit.diamonds.path(in: CGRect(x: 44, y: y - 6, width: 12, height: 12))
            context.fill(gem, with: .color(CardPalette.gold))
        }
    }

    private func drawErmine(in context: GraphicsContext) {
        shape(in: context, fill: CardPalette.paper) { path in
            path.move(to: CGPoint(x: 37, y: 60))
            path.addQuadCurve(to: CGPoint(x: 20, y: 73), control: CGPoint(x: 25, y: 64))
            path.addQuadCurve(to: CGPoint(x: 50, y: 85), control: CGPoint(x: 32, y: 85))
            path.addQuadCurve(to: CGPoint(x: 80, y: 73), control: CGPoint(x: 68, y: 85))
            path.addQuadCurve(to: CGPoint(x: 63, y: 60), control: CGPoint(x: 75, y: 64))
            path.closeSubpath()
        }
        for spot in [(27, 72), (35, 77), (50, 80), (65, 77), (73, 72), (34, 68), (66, 68)] {
            let rect = CGRect(x: Double(spot.0) - 1, y: Double(spot.1) - 1.8, width: 2, height: 3.6)
            context.fill(Path(ellipseIn: rect), with: .color(CardPalette.ink))
        }
    }

    private func drawNecklace(in context: GraphicsContext) {
        shape(in: context, fill: CardPalette.skin) { path in
            path.move(to: CGPoint(x: 38, y: 64))
            path.addQuadCurve(to: CGPoint(x: 50, y: 82), control: CGPoint(x: 40, y: 78))
            path.addQuadCurve(to: CGPoint(x: 62, y: 64), control: CGPoint(x: 60, y: 78))
            path.closeSubpath()
        }
        for (x, y) in [(43.0, 68.5), (46.0, 71.5), (50.0, 73.0), (54.0, 71.5), (57.0, 68.5)] {
            shape(in: context, fill: CardPalette.gold, line: 0.6) { path in
                path.addEllipse(in: CGRect(x: x - 1.8, y: y - 1.8, width: 3.6, height: 3.6))
            }
        }
    }

    private func drawCollar(in context: GraphicsContext) {
        for side in [-1.0, 1.0] {
            shape(in: context, fill: CardPalette.paper) { path in
                path.move(to: CGPoint(x: 50, y: 68))
                path.addLine(to: CGPoint(x: 50 + side * 9, y: 61))
                path.addLine(to: CGPoint(x: 50 + side * 21, y: 67))
                path.addLine(to: CGPoint(x: 50 + side * 13, y: 78))
                path.closeSubpath()
            }
        }
    }

    // MARK: Headgear

    private func drawKingCrown(in context: GraphicsContext) {
        shape(in: context, fill: CardPalette.gold) { path in
            path.move(to: CGPoint(x: 36, y: 31))
            path.addLine(to: CGPoint(x: 31, y: 11))
            path.addLine(to: CGPoint(x: 41, y: 20))
            path.addLine(to: CGPoint(x: 50, y: 7))
            path.addLine(to: CGPoint(x: 59, y: 20))
            path.addLine(to: CGPoint(x: 69, y: 11))
            path.addLine(to: CGPoint(x: 64, y: 31))
            path.closeSubpath()
        }
        drawCrownBand(in: context, y: 26, halfWidth: 15)
        for (x, y) in [(31.0, 10.5), (50.0, 6.5), (69.0, 10.5)] {
            shape(in: context, fill: trim, line: 0.8) { path in
                path.addEllipse(in: CGRect(x: x - 2.6, y: y - 2.6, width: 5.2, height: 5.2))
            }
        }
    }

    private func drawQueenCrown(in context: GraphicsContext) {
        shape(in: context, fill: CardPalette.gold) { path in
            path.move(to: CGPoint(x: 37, y: 27))
            path.addLine(to: CGPoint(x: 33, y: 14))
            path.addQuadCurve(to: CGPoint(x: 44, y: 11), control: CGPoint(x: 41, y: 21))
            path.addQuadCurve(to: CGPoint(x: 56, y: 11), control: CGPoint(x: 50, y: 21))
            path.addQuadCurve(to: CGPoint(x: 67, y: 14), control: CGPoint(x: 59, y: 21))
            path.addLine(to: CGPoint(x: 63, y: 27))
            path.closeSubpath()
        }
        drawCrownBand(in: context, y: 23, halfWidth: 14)
        for (x, y) in [(33.0, 13.0), (44.0, 10.0), (56.0, 10.0), (67.0, 13.0)] {
            shape(in: context, fill: CardPalette.paper, line: 0.8) { path in
                path.addEllipse(in: CGRect(x: x - 2.2, y: y - 2.2, width: 4.4, height: 4.4))
            }
        }
    }

    private func drawCrownBand(in context: GraphicsContext, y: CGFloat, halfWidth: CGFloat) {
        shape(in: context, fill: trim, line: 0.9) { path in
            path.addRoundedRect(
                in: CGRect(x: 50 - halfWidth, y: y, width: halfWidth * 2, height: 5.5),
                cornerSize: CGSize(width: 1.5, height: 1.5)
            )
        }
    }

    private func drawCap(in context: GraphicsContext) {
        // Feather, tucked behind the cap.
        shape(in: context, fill: CardPalette.paper) { path in
            path.move(to: CGPoint(x: 60, y: 25))
            path.addCurve(to: CGPoint(x: 85, y: 9), control1: CGPoint(x: 63, y: 10), control2: CGPoint(x: 74, y: 3))
            path.addCurve(to: CGPoint(x: 60, y: 25), control1: CGPoint(x: 80, y: 17), control2: CGPoint(x: 72, y: 24))
        }
        shape(in: context, fill: robe) { path in
            path.move(to: CGPoint(x: 33, y: 27))
            path.addCurve(to: CGPoint(x: 55, y: 10), control1: CGPoint(x: 31, y: 13), control2: CGPoint(x: 43, y: 8))
            path.addCurve(to: CGPoint(x: 67, y: 27), control1: CGPoint(x: 65, y: 12), control2: CGPoint(x: 68, y: 19))
            path.closeSubpath()
        }
        shape(in: context, fill: CardPalette.gold) { path in
            path.addRoundedRect(
                in: CGRect(x: 32, y: 24.5, width: 36, height: 5.5), cornerSize: CGSize(width: 2.5, height: 2.5)
            )
        }
    }

    // MARK: Props

    private func drawSword(in context: GraphicsContext) {
        shape(in: context, fill: Color(white: 0.88)) { path in
            path.move(to: CGPoint(x: 84, y: 5))
            path.addLine(to: CGPoint(x: 88, y: 13))
            path.addLine(to: CGPoint(x: 88, y: 62))
            path.addLine(to: CGPoint(x: 80, y: 62))
            path.addLine(to: CGPoint(x: 80, y: 13))
            path.closeSubpath()
        }
        stroke(in: context, width: 0.8) { path in
            path.move(to: CGPoint(x: 84, y: 12))
            path.addLine(to: CGPoint(x: 84, y: 62))
        }
        shape(in: context, fill: CardPalette.gold) { path in
            path.addRoundedRect(
                in: CGRect(x: 73, y: 61, width: 22, height: 5), cornerSize: CGSize(width: 2, height: 2)
            )
        }
        shape(in: context, fill: trim) { path in
            path.addRect(CGRect(x: 81.5, y: 66, width: 5, height: 16))
        }
    }

    private func drawStaff(in context: GraphicsContext) {
        shape(in: context, fill: CardPalette.gold) { path in
            path.addRect(CGRect(x: 82.5, y: 24, width: 4, height: 86))
        }
        shape(in: context, fill: Color(white: 0.88)) { path in
            path.move(to: CGPoint(x: 84.5, y: 16))
            path.addQuadCurve(to: CGPoint(x: 91, y: 33), control: CGPoint(x: 92, y: 25))
            path.addLine(to: CGPoint(x: 84.5, y: 40))
            path.addLine(to: CGPoint(x: 78, y: 33))
            path.addQuadCurve(to: CGPoint(x: 84.5, y: 16), control: CGPoint(x: 77, y: 25))
        }
    }

    private func drawFlower(in context: GraphicsContext) {
        let center = CGPoint(x: 83, y: 42)
        stroke(in: context, width: 2, color: Color(red: 0.13, green: 0.45, blue: 0.22)) { path in
            path.move(to: center)
            path.addQuadCurve(to: CGPoint(x: 80, y: 84), control: CGPoint(x: 87, y: 64))
        }
        for petal in 0..<5 {
            let angle = Angle.degrees(Double(petal) * 72 - 90).radians
            let x = center.x + cos(angle) * 5.2
            let y = center.y + sin(angle) * 5.2
            shape(in: context, fill: trim, line: 0.9) { path in
                path.addEllipse(in: CGRect(x: x - 4, y: y - 4, width: 8, height: 8))
            }
        }
        shape(in: context, fill: CardPalette.gold, line: 0.9) { path in
            path.addEllipse(in: CGRect(x: center.x - 3, y: center.y - 3, width: 6, height: 6))
        }
        // The hand holding the stem.
        shape(in: context, fill: CardPalette.skin) { path in
            path.addEllipse(in: CGRect(x: 75, y: 77, width: 12, height: 9))
        }
    }

    // MARK: Drawing helpers

    /// Fills and outlines a shape.
    private func shape(
        in context: GraphicsContext, fill: Color, line: CGFloat? = nil, _ build: (inout Path) -> Void
    ) {
        let path = Path(build)
        context.fill(path, with: .color(fill))
        context.stroke(
            path, with: .color(CardPalette.ink), style: StrokeStyle(lineWidth: line ?? self.line, lineJoin: .round)
        )
    }

    private func stroke(
        in context: GraphicsContext, width: CGFloat, color: Color = CardPalette.ink, _ build: (inout Path) -> Void
    ) {
        context.stroke(Path(build), with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
}
