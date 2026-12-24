import KlondikeEngine
import SwiftUI

/// The designs available for the backs of the cards.
enum CardBackStyle: String, CaseIterable, Identifiable {
    case lattice, weave, blossom, fish, castle, island

    var id: Self { self }

    var name: String {
        switch self {
        case .lattice: "Lattice"
        case .weave: "Weave"
        case .blossom: "Blossom"
        case .fish: "Fish"
        case .castle: "Castle"
        case .island: "Island"
        }
    }
}

extension EnvironmentValues {
    @Entry var cardBackStyle = CardBackStyle.lattice
}

/// Draws the back of a card: a design inside a white border.
struct CardBack {
    var style: CardBackStyle
    var size: CGSize

    /// Designs are drawn 100 units wide, and this tall to match the shape inside the border.
    private static let height: CGFloat = 148
    private static let area = CGRect(x: 0, y: 0, width: 100, height: height)

    func draw(in context: GraphicsContext) {
        let border = size.width * 0.055
        let panel = CGRect(origin: .zero, size: size).insetBy(dx: border, dy: border)
        var context = context
        context.clip(to: Path(roundedRect: panel, cornerRadius: size.width * 0.035))
        context.translateBy(x: panel.minX, y: panel.minY)
        context.scaleBy(x: panel.width / 100, y: panel.height / Self.height)

        switch style {
        case .lattice: drawLattice(in: context)
        case .weave: drawWeave(in: context)
        case .blossom: drawBlossom(in: context)
        case .fish: drawFish(in: context)
        case .castle: drawCastle(in: context)
        case .island: drawIsland(in: context)
        }
    }

    // MARK: Patterns

    private func drawLattice(in context: GraphicsContext) {
        context.fill(Path(Self.area), with: .color(CardPalette.blue))
        // Whole cells across and down keep the pattern symmetric.
        let columns = 7, rows = 10
        let cell = CGSize(width: 100 / CGFloat(columns), height: Self.height / CGFloat(rows))
        let lines = Path { path in
            for index in -rows...(columns + rows) {
                let x = CGFloat(index) * cell.width
                let run = CGFloat(rows) * cell.width
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x + run, y: Self.height))
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x - run, y: Self.height))
            }
        }
        context.stroke(lines, with: .color(.white.opacity(0.55)), lineWidth: 1.2)
        let dots = Path { path in
            for row in 0..<rows {
                for column in 0...columns {
                    path.addCircle(x: CGFloat(column) * cell.width, y: (CGFloat(row) + 0.5) * cell.height, radius: 1.8)
                }
            }
        }
        context.fill(dots, with: .color(.white.opacity(0.8)))
        drawFrame(in: context)
    }

    private func drawWeave(in context: GraphicsContext) {
        context.fill(Path(Self.area), with: .color(Color(red: 0.45, green: 0.04, blue: 0.08)))
        let columns = 8, rows = 12
        let cell = CGSize(width: 100 / CGFloat(columns), height: Self.height / CGFloat(rows))
        for row in 0..<rows {
            for column in 0..<columns {
                let rect = CGRect(
                    x: CGFloat(column) * cell.width, y: CGFloat(row) * cell.height,
                    width: cell.width, height: cell.height
                )
                // Strips pass over and under each other in alternate cells.
                let isHorizontal = (row + column).isMultiple(of: 2)
                let strips = Path { path in
                    for index in 0..<3 {
                        let offset = CGFloat(index) / 3
                        path.addRoundedRect(
                            in: isHorizontal
                                ? CGRect(x: rect.minX + 0.4, y: rect.minY + (offset + 0.05) * rect.height,
                                         width: rect.width - 0.8, height: rect.height * 0.24)
                                : CGRect(x: rect.minX + (offset + 0.05) * rect.width, y: rect.minY + 0.4,
                                         width: rect.width * 0.24, height: rect.height - 0.8),
                            cornerSize: CGSize(width: 1, height: 1)
                        )
                    }
                }
                let color = isHorizontal
                    ? Color(red: 0.87, green: 0.22, blue: 0.22) : Color(red: 0.96, green: 0.70, blue: 0.58)
                context.fill(strips, with: .color(color))
            }
        }
    }

    private func drawBlossom(in context: GraphicsContext) {
        context.fill(Path(Self.area), with: .color(Color(red: 0.16, green: 0.12, blue: 0.27)))
        let leaf = Color(red: 0.30, green: 0.62, blue: 0.47)
        let petals = [Color(red: 0.97, green: 0.62, blue: 0.72), Color(red: 0.99, green: 0.88, blue: 0.80)]
        for row in 0...6 {
            let isOffset = !row.isMultiple(of: 2)
            for column in 0..<(isOffset ? 3 : 4) {
                let center = CGPoint(
                    x: (CGFloat(column) + (isOffset ? 0.5 : 0)) * 100 / 3,
                    y: CGFloat(row) * Self.height / 6
                )
                for angle in stride(from: 45.0, to: 360, by: 90) {
                    var turned = context
                    turned.translateBy(x: center.x, y: center.y)
                    turned.rotate(by: .degrees(angle))
                    turned.fill(Path { path in
                        path.move(to: CGPoint(x: 0, y: -7))
                        path.addQuadCurve(to: CGPoint(x: 0, y: -17), control: CGPoint(x: 5, y: -12))
                        path.addQuadCurve(to: CGPoint(x: 0, y: -7), control: CGPoint(x: -5, y: -12))
                    }, with: .color(leaf))
                }
                for petal in 0..<5 {
                    let angle = (Double(petal) * 72 - 90) * .pi / 180
                    context.fill(
                        Path { $0.addCircle(x: center.x + cos(angle) * 5.2, y: center.y + sin(angle) * 5.2, radius: 4.4) },
                        with: .color(petals[row % 2])
                    )
                }
                context.fill(Path { $0.addCircle(x: center.x, y: center.y, radius: 2.8) }, with: .color(CardPalette.gold))
            }
        }
        drawFrame(in: context)
    }

    private func drawFish(in context: GraphicsContext) {
        context.fill(Path(Self.area), with: .linearGradient(
            Gradient(colors: [Color(red: 0.20, green: 0.68, blue: 0.76), Color(red: 0.04, green: 0.32, blue: 0.50)]),
            startPoint: .zero, endPoint: CGPoint(x: 0, y: Self.height)
        ))
        let colors = [Color(red: 0.98, green: 0.55, blue: 0.22), CardPalette.gold, Color(red: 0.95, green: 0.38, blue: 0.40)]
        for row in 0..<6 {
            let facesLeft = row.isMultiple(of: 2)
            for column in 0..<3 {
                var fish = context
                fish.translateBy(
                    x: CGFloat(column) * 40 + (facesLeft ? 4 : 18), y: (CGFloat(row) + 0.5) * Self.height / 6
                )
                fish.scaleBy(x: facesLeft ? 1 : -1, y: 1)
                drawOneFish(in: fish, color: colors[(row + column) % 3])
            }
            for bubble in 0..<3 {
                let x = CGFloat((row * 37 + bubble * 41 + 24) % 100)
                let y = (CGFloat(row) + 0.05 + CGFloat(bubble) * 0.06) * Self.height / 6
                context.stroke(
                    Path { $0.addCircle(x: x, y: y, radius: 1.2 + CGFloat(bubble) * 0.5) },
                    with: .color(.white.opacity(0.6)), lineWidth: 0.6
                )
            }
        }
    }

    /// A fish about 30 units long, facing left and centered on the origin.
    private func drawOneFish(in context: GraphicsContext, color: Color) {
        context.fill(Path { path in
            path.move(to: CGPoint(x: 7, y: 0))
            path.addLine(to: CGPoint(x: 16, y: -7))
            path.addQuadCurve(to: CGPoint(x: 16, y: 7), control: CGPoint(x: 12, y: 0))
            path.closeSubpath()
        }, with: .color(color))
        let body = Path { path in
            path.move(to: CGPoint(x: -14, y: 0))
            path.addQuadCurve(to: CGPoint(x: 10, y: 0), control: CGPoint(x: -3, y: -15))
            path.addQuadCurve(to: CGPoint(x: -14, y: 0), control: CGPoint(x: -3, y: 15))
        }
        context.fill(body, with: .color(color))
        var stripes = context
        stripes.clip(to: body)
        for x in [-4.0, 2.0] {
            stripes.fill(Path(CGRect(x: x, y: -10, width: 2.6, height: 20)), with: .color(.white.opacity(0.85)))
        }
        context.fill(Path { $0.addCircle(x: -9, y: -1.5, radius: 1.7) }, with: .color(.white))
        context.fill(Path { $0.addCircle(x: -9.3, y: -1.5, radius: 0.9) }, with: .color(CardPalette.ink))
    }

    /// The thin white line just inside the edge of the patterned designs.
    private func drawFrame(in context: GraphicsContext) {
        context.stroke(
            Path(roundedRect: Self.area.insetBy(dx: 3.4, dy: 3.4), cornerRadius: 2.2),
            with: .color(CardPalette.paper), lineWidth: 1.6
        )
    }

    // MARK: Scenes

    private func drawCastle(in context: GraphicsContext) {
        context.fill(Path(Self.area), with: .linearGradient(
            Gradient(colors: [
                Color(red: 0.05, green: 0.06, blue: 0.20), Color(red: 0.24, green: 0.18, blue: 0.45),
                Color(red: 0.55, green: 0.32, blue: 0.55),
            ]),
            startPoint: .zero, endPoint: CGPoint(x: 0, y: 125)
        ))
        for (x, y, radius) in [
            (10.0, 14.0, 0.8), (22, 34, 0.6), (31, 10, 1), (42, 26, 0.6), (12, 52, 0.8), (50, 9, 0.7), (92, 12, 0.8),
            (88, 58, 0.7), (35, 46, 0.7), (58, 50, 0.5), (6, 74, 0.6), (95, 78, 0.7),
        ] {
            context.fill(Path { $0.addCircle(x: x, y: y, radius: radius) }, with: .color(.white.opacity(0.9)))
        }
        context.fill(Path { $0.addCircle(x: 70, y: 32, radius: 22) }, with: .color(.white.opacity(0.08)))
        context.fill(
            Path { $0.addCircle(x: 70, y: 32, radius: 16) }, with: .color(Color(red: 0.99, green: 0.95, blue: 0.80))
        )
        for (x, y, radius) in [(64.0, 27.0, 3.0), (75.0, 36.0, 4.0), (73.0, 23.0, 1.8)] {
            context.fill(Path { $0.addCircle(x: x, y: y, radius: radius) }, with: .color(.black.opacity(0.07)))
        }
        for (x, y, scale) in [(60.0, 36.0, 1.0), (76.0, 26.0, 0.7), (24.0, 48.0, 0.8)] {
            var bat = context
            bat.translateBy(x: x, y: y)
            bat.scaleBy(x: scale, y: scale)
            bat.fill(Path { path in
                path.move(to: CGPoint(x: 0, y: 2))
                path.addQuadCurve(to: CGPoint(x: -9, y: -3), control: CGPoint(x: -4, y: -5))
                path.addQuadCurve(to: CGPoint(x: 0, y: 4), control: CGPoint(x: -4, y: 0))
                path.addQuadCurve(to: CGPoint(x: 9, y: -3), control: CGPoint(x: 4, y: 0))
                path.addQuadCurve(to: CGPoint(x: 0, y: 2), control: CGPoint(x: 4, y: -5))
            }, with: .color(CardPalette.ink))
        }

        context.fill(hill(from: 112, peak: 92, to: 118), with: .color(Color(red: 0.23, green: 0.15, blue: 0.36)))

        let stone = Color(red: 0.11, green: 0.09, blue: 0.20)
        let castle = Path { path in
            path.addRect(CGRect(x: 28, y: 84, width: 44, height: 34))
            for (x, top, width) in [(22.0, 72.0, 13.0), (65.0, 72.0, 13.0), (42.0, 60.0, 16.0)] {
                path.addRect(CGRect(x: x, y: top, width: width, height: 118 - top))
                path.addLines([
                    CGPoint(x: x - 2.5, y: top), CGPoint(x: x + width / 2, y: top - width * 1.25),
                    CGPoint(x: x + width + 2.5, y: top),
                ])
                path.closeSubpath()
            }
            for x in stride(from: 36.0, to: 64, by: 5) { path.addRect(CGRect(x: x, y: 81, width: 3, height: 4)) }
        }
        context.fill(castle, with: .color(stone), style: FillStyle(eoFill: false))
        let windows = Path { path in
            for (x, y) in [(28.5, 82.0), (71.5, 82.0), (50, 70), (50, 80), (38.5, 95), (61.5, 95), (28.5, 98), (71.5, 98)] {
                path.addRoundedRect(
                    in: CGRect(x: x - 1.5, y: y - 3, width: 3, height: 6), cornerSize: CGSize(width: 1.5, height: 1.5)
                )
            }
            path.addRoundedRect(in: CGRect(x: 45, y: 100, width: 10, height: 22), cornerSize: CGSize(width: 5, height: 5))
        }
        context.fill(windows, with: .color(CardPalette.gold))
        context.fill(hill(from: 124, peak: 104, to: 126), with: .color(Color(red: 0.06, green: 0.05, blue: 0.13)))
        // A path winding down from the door.
        context.fill(Path { path in
            path.move(to: CGPoint(x: 46, y: 116))
            path.addCurve(to: CGPoint(x: 30, y: 148), control1: CGPoint(x: 42, y: 128), control2: CGPoint(x: 62, y: 132))
            path.addLine(to: CGPoint(x: 52, y: 148))
            path.addCurve(to: CGPoint(x: 54, y: 116), control1: CGPoint(x: 72, y: 132), control2: CGPoint(x: 54, y: 126))
        }, with: .color(Color(red: 0.40, green: 0.30, blue: 0.38)))
    }

    private func hill(from left: CGFloat, peak: CGFloat, to right: CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 0, y: left))
            path.addQuadCurve(to: CGPoint(x: 100, y: right), control: CGPoint(x: 50, y: peak))
            path.addLine(to: CGPoint(x: 100, y: Self.height))
            path.addLine(to: CGPoint(x: 0, y: Self.height))
            path.closeSubpath()
        }
    }

    private func drawIsland(in context: GraphicsContext) {
        context.fill(Path(Self.area), with: .linearGradient(
            Gradient(colors: [
                Color(red: 0.36, green: 0.24, blue: 0.56), Color(red: 0.93, green: 0.40, blue: 0.45),
                Color(red: 1.0, green: 0.76, blue: 0.40),
            ]),
            startPoint: .zero, endPoint: CGPoint(x: 0, y: 96)
        ))
        context.fill(Path { $0.addCircle(x: 36, y: 88, radius: 19) }, with: .color(Color(red: 1, green: 0.93, blue: 0.62)))

        context.fill(Path(CGRect(x: 0, y: 94, width: 100, height: 54)), with: .linearGradient(
            Gradient(colors: [Color(red: 0.12, green: 0.50, blue: 0.62), Color(red: 0.05, green: 0.24, blue: 0.42)]),
            startPoint: CGPoint(x: 0, y: 94), endPoint: CGPoint(x: 0, y: 148)
        ))
        let glints = Path { path in
            for (index, width) in [30.0, 24, 27, 18, 21, 12].enumerated() {
                let y = 97 + Double(index) * 5.5
                let x = 36 - width / 2 + (index.isMultiple(of: 2) ? 2 : -2)
                path.addRoundedRect(in: CGRect(x: x, y: y, width: width, height: 1.5), cornerSize: CGSize(width: 0.75, height: 0.75))
            }
        }
        context.fill(glints, with: .color(Color(red: 1, green: 0.86, blue: 0.55).opacity(0.8)))

        // Sand
        context.fill(Path { path in
            path.move(to: CGPoint(x: 30, y: 148))
            path.addQuadCurve(to: CGPoint(x: 100, y: 117), control: CGPoint(x: 62, y: 114))
            path.addLine(to: CGPoint(x: 100, y: 148))
            path.closeSubpath()
        }, with: .color(Color(red: 0.95, green: 0.80, blue: 0.55)))

        // Palm
        let trunk = Path { path in
            path.move(to: CGPoint(x: 78, y: 126))
            path.addQuadCurve(to: CGPoint(x: 61, y: 52), control: CGPoint(x: 80, y: 82))
            path.addLine(to: CGPoint(x: 64, y: 51))
            path.addQuadCurve(to: CGPoint(x: 85, y: 126), control: CGPoint(x: 86, y: 82))
            path.closeSubpath()
        }
        context.fill(trunk, with: .color(Color(red: 0.30, green: 0.17, blue: 0.15)))
        let crown = CGPoint(x: 62, y: 52)
        for (dx, dy, lift) in [
            (-36.0, 12.0, -20.0), (-27.0, 28.0, -10.0), (-20.0, -14.0, -16.0), (12.0, -22.0, -10.0),
            (32.0, -4.0, -20.0), (34.0, 18.0, -14.0), (16.0, 32.0, 0.0),
        ] {
            let tip = CGPoint(x: crown.x + dx, y: crown.y + dy)
            let middle = CGPoint(x: crown.x + dx * 0.55, y: crown.y + dy * 0.3 + lift)
            context.fill(Path { path in
                path.move(to: crown)
                path.addQuadCurve(to: tip, control: middle)
                path.addQuadCurve(to: crown, control: CGPoint(x: middle.x - dx * 0.06, y: middle.y + 11))
            }, with: .color(Color(red: 0.07, green: 0.30, blue: 0.25)))
        }
        for (x, y) in [(60.0, 55.0), (65.0, 55.5)] {
            context.fill(Path { $0.addCircle(x: x, y: y, radius: 2.6) }, with: .color(Color(red: 0.36, green: 0.20, blue: 0.15)))
        }
    }
}

private extension Path {
    mutating func addCircle(x: CGFloat, y: CGFloat, radius: CGFloat) {
        addEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }
}

#Preview("Card backs") {
    HStack {
        ForEach(CardBackStyle.allCases) { style in
            CardView(card: Card(.ace, .spades), isFaceUp: false)
                .frame(width: 140, height: 200)
                .environment(\.cardBackStyle, style)
        }
    }
    .padding()
    .background(Felt())
}
