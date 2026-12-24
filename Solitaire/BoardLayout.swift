import KlondikeEngine
import SwiftUI

/// Where one card sits on the table.
struct CardPlacement: Identifiable {
    var card: Card
    var isFaceUp: Bool
    var origin: CGPoint
    var zIndex: Double
    /// Cards buried in a stack don't cast shadows, which would otherwise pile up into a dark smear.
    var castsShadow: Bool

    var id: Card.ID { card.id }
}

/// Sizes and positions everything on the table for a given window size.
struct BoardLayout {
    /// Card width divided by height.
    static let cardAspect: CGFloat = 0.7

    let size: CGSize
    let cardSize: CGSize
    private let margin: CGFloat
    private let columnGap: CGFloat
    private let leading: CGFloat

    init(size: CGSize) {
        self.size = size
        // Widths and heights below are in card widths and card heights. Four card heights fit
        // the top row and a typical column; longer columns are squeezed to fit.
        let width = max(20, min(size.width / (7 + 6 * 0.16 + 2 * 0.2), size.height / 4 * Self.cardAspect))
        cardSize = CGSize(width: width, height: width / Self.cardAspect)
        margin = width * 0.2

        // Wide windows spread the columns apart, up to a point, then center them.
        let spareWidth = size.width - 2 * margin - 7 * width
        columnGap = min(spareWidth / 6, width * 0.4)
        leading = (size.width - 7 * width - 6 * columnGap) / 2
    }

    // MARK: Piles

    /// The position of a pile's first card.
    func origin(of pile: Pile) -> CGPoint {
        switch pile {
        case .stock: slot(column: 0, y: margin)
        case .waste: slot(column: 1, y: margin)
        case .foundation(let index): slot(column: 3 + index, y: margin)
        case .tableau(let index): slot(column: index, y: tableauTop)
        }
    }

    private var tableauTop: CGFloat { margin + cardSize.height * 1.16 }

    private func slot(column: Int, y: CGFloat) -> CGPoint {
        CGPoint(x: leading + CGFloat(column) * (cardSize.width + columnGap), y: y)
    }

    // MARK: Cards

    func placements(for board: Board) -> [CardPlacement] {
        var placements = stack(board.stock, at: origin(of: .stock), isFaceUp: false)
        placements += waste(board)
        for (index, cards) in board.foundations.enumerated() {
            placements += stack(cards, at: origin(of: .foundation(index)), isFaceUp: true)
        }
        for (index, column) in board.tableau.enumerated() {
            placements += tableau(column, at: origin(of: .tableau(index)))
        }
        return placements
    }

    /// A squared-off pile that looks slightly thicker the more cards it holds.
    private func stack(_ cards: [Card], at origin: CGPoint, isFaceUp: Bool) -> [CardPlacement] {
        cards.enumerated().map { index, card in
            let lift = CGFloat(index / 8) * cardSize.width * 0.016
            return CardPlacement(
                card: card,
                isFaceUp: isFaceUp,
                origin: CGPoint(x: origin.x + lift, y: origin.y + lift),
                zIndex: Double(index),
                castsShadow: index == 0 || index == cards.count - 1
            )
        }
    }

    private func waste(_ board: Board) -> [CardPlacement] {
        let origin = origin(of: .waste)
        let firstFanned = board.waste.count - board.wasteFanCount
        return board.waste.enumerated().map { index, card in
            let fanIndex = max(0, index - firstFanned)
            return CardPlacement(
                card: card,
                isFaceUp: true,
                origin: CGPoint(x: origin.x + CGFloat(fanIndex) * cardSize.width * 0.24, y: origin.y),
                zIndex: Double(index),
                castsShadow: index == 0 || index >= firstFanned
            )
        }
    }

    private func tableau(_ column: Column, at origin: CGPoint) -> [CardPlacement] {
        var faceDownStep = cardSize.height * 0.1
        var faceUpStep = cardSize.height * 0.26
        let faceDownSteps = CGFloat(column.faceDown.count)
        let faceUpSteps = CGFloat(max(0, column.faceUp.count - 1))
        let available = max(0, size.height - margin - cardSize.height - origin.y)

        // When a column is too long, tighten the face-down cards first, since they have nothing to read.
        if faceDownSteps > 0, faceDownSteps * faceDownStep + faceUpSteps * faceUpStep > available {
            let room = (available - faceUpSteps * faceUpStep) / faceDownSteps
            faceDownStep = max(cardSize.height * 0.035, room)
        }
        if faceUpSteps > 0 {
            faceUpStep = min(faceUpStep, max(0, available - faceDownSteps * faceDownStep) / faceUpSteps)
        }

        var y = origin.y
        let cards = column.faceDown.map { ($0, false) } + column.faceUp.map { ($0, true) }
        return cards.enumerated().map { index, entry in
            let (card, isFaceUp) = entry
            defer { y += isFaceUp ? faceUpStep : faceDownStep }
            return CardPlacement(
                card: card,
                isFaceUp: isFaceUp,
                origin: CGPoint(x: origin.x, y: y),
                zIndex: Double(index),
                castsShadow: true
            )
        }
    }
}
