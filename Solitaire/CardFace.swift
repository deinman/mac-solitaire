import KlondikeEngine
import SwiftUI

/// Draws the front of a card: corner indices plus pips, an ace, or a court figure.
struct CardFace {
    var card: Card
    var size: CGSize

    private var width: CGFloat { size.width }

    func draw(in context: GraphicsContext) {
        drawTwoWay(in: context, drawIndex)
        switch card.rank {
        case .ace: drawAce(in: context)
        case .jack, .queen, .king: drawCourt(in: context)
        default: drawPips(in: context)
        }
    }

    /// Draws something twice, the second time rotated 180° about the middle of the card.
    private func drawTwoWay(in context: GraphicsContext, _ drawing: (GraphicsContext) -> Void) {
        drawing(context)
        drawing(context.rotatedHalfTurn(in: size))
    }

    private func drawIndex(in context: GraphicsContext) {
        let centerX = width * 0.112
        let text = context.resolve(
            Text(card.rank.symbol)
                .font(.system(size: width * 0.215, weight: .bold, design: .serif))
                .foregroundStyle(card.suit.color)
        )
        let textSize = text.measure(in: size)
        // Narrow the widest ranks, mainly the ten, so they all fit the same column.
        let squeeze = min(1, width * 0.155 / textSize.width)
        var textContext = context
        textContext.translateBy(x: centerX, y: width * 0.13)
        textContext.scaleBy(x: squeeze, y: 1)
        textContext.draw(text, at: .zero, anchor: .center)

        drawPip(at: CGPoint(x: centerX, y: width * 0.325), size: width * 0.125, in: context)
    }

    private func drawPip(at center: CGPoint, size: CGFloat, in context: GraphicsContext) {
        let rect = CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)
        context.fill(card.suit.path(in: rect), with: .color(card.suit.color))
    }

    private func drawAce(in context: GraphicsContext) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        guard card.suit == .spades else {
            drawPip(at: center, size: width * 0.4, in: context)
            return
        }
        // The ace of spades is traditionally the ornate one.
        let pipSize = width * 0.62
        drawPip(at: center, size: pipSize, in: context)
        let inner = CGRect(
            x: center.x - pipSize * 0.19, y: center.y - pipSize * 0.17,
            width: pipSize * 0.38, height: pipSize * 0.38
        )
        context.fill(card.suit.path(in: inner), with: .color(CardPalette.paper))
    }

    // MARK: Pips

    private func drawPips(in context: GraphicsContext) {
        let flipped = context.rotatedHalfTurn(in: size)
        for pip in Self.pips[card.rank] ?? [] {
            // Pips below the middle are drawn upside down, by drawing their mirror image in a turned context.
            let isUpright = pip.y <= 0.5
            let point = isUpright ? pip : CGPoint(x: 1 - pip.x, y: 1 - pip.y)
            drawPip(
                at: CGPoint(x: point.x * size.width, y: point.y * size.height),
                size: width * 0.19,
                in: isUpright ? context : flipped
            )
        }
    }

    /// Pip positions as fractions of the card.
    private static let pips: [Rank: [CGPoint]] = {
        let left: CGFloat = 0.33, middle: CGFloat = 0.5, right: CGFloat = 0.67
        let top: CGFloat = 0.17, bottom: CGFloat = 0.83
        let upper: CGFloat = 0.39, lower: CGFloat = 0.61

        func column(_ x: CGFloat, _ ys: CGFloat...) -> [CGPoint] { ys.map { CGPoint(x: x, y: $0) } }
        func sides(_ ys: CGFloat...) -> [CGPoint] {
            ys.flatMap { [CGPoint(x: left, y: $0), CGPoint(x: right, y: $0)] }
        }

        return [
            .two: column(middle, top, bottom),
            .three: column(middle, top, 0.5, bottom),
            .four: sides(top, bottom),
            .five: sides(top, bottom) + column(middle, 0.5),
            .six: sides(top, 0.5, bottom),
            .seven: sides(top, 0.5, bottom) + column(middle, 0.335),
            .eight: sides(top, 0.5, bottom) + column(middle, 0.335, 0.665),
            .nine: sides(top, upper, lower, bottom) + column(middle, 0.5),
            .ten: sides(top, upper, lower, bottom) + column(middle, 0.28, 0.72),
        ]
    }()

    // MARK: Court cards

    private func drawCourt(in context: GraphicsContext) {
        let panel = CGRect(
            x: width * 0.215, y: size.height * 0.08,
            width: width * 0.57, height: size.height * 0.84
        )
        var clipped = context
        clipped.clip(to: Path(panel))
        clipped.fill(Path(panel), with: .color(CardPalette.gold.opacity(0.13)))
        drawTwoWay(in: clipped) { context in
            var half = context
            // The halves overlap slightly so no seam shows between them.
            half.clip(to: Path(CGRect(x: 0, y: 0, width: size.width, height: size.height / 2 + 0.5)))
            half.translateBy(x: panel.minX, y: panel.minY)
            half.scaleBy(x: panel.width / CourtFigure.size.width, y: panel.height / 2 / CourtFigure.size.height)
            CourtFigure(card: card).draw(in: half)
        }
        context.stroke(Path(panel), with: .color(CardPalette.blue), lineWidth: max(0.5, width * 0.009))
    }
}

extension GraphicsContext {
    /// A copy of this context turned 180° about the middle of `size`.
    func rotatedHalfTurn(in size: CGSize) -> GraphicsContext {
        var context = self
        context.translateBy(x: size.width, y: size.height)
        context.scaleBy(x: -1, y: -1)
        return context
    }
}
