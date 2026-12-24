import KlondikeEngine
import SwiftUI

/// Where one card sits on the table.
struct CardPlacement: Identifiable {
    var card: Card
    var isFaceUp: Bool
    var pile: Pile
    /// How many cards come along when this one is picked up: itself and everything on top of it.
    var runLength: Int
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

    // MARK: Hit testing

    func frame(of placement: CardPlacement) -> CGRect {
        CGRect(origin: placement.origin, size: cardSize)
    }

    /// The frontmost card at a point.
    func card(at point: CGPoint, on board: Board) -> CardPlacement? {
        placements(for: board).last { frame(of: $0).contains(point) }
    }

    func isStock(at point: CGPoint) -> Bool {
        CGRect(origin: origin(of: .stock), size: cardSize).contains(point)
    }

    /// Where cards dropped with the first one at `rect` should go: the legal pile it covers most.
    /// Returns nil if it covers its own pile more, as when a drag barely moves.
    func dropTarget(for rect: CGRect, from source: Pile, count: Int, in game: Game) -> Pile? {
        func overlap(with pile: Pile) -> CGFloat {
            let shared = rect.intersection(area(of: pile, on: game.board))
            return shared.isNull ? 0 : shared.width * shared.height
        }
        let target = Pile.dropTargets
            .filter { game.isLegal(.cards(from: source, count: count, to: $0)) }
            .max { overlap(with: $0) < overlap(with: $1) }
        guard let target, overlap(with: target) > overlap(with: source) else { return nil }
        return target
    }

    /// The area covered by a pile, or its empty slot.
    private func area(of pile: Pile, on board: Board) -> CGRect {
        placements(for: board)
            .filter { $0.pile == pile }
            .map(frame(of:))
            .reduce(CGRect(origin: origin(of: pile), size: cardSize)) { $0.union($1) }
    }

    // MARK: Cards

    func placements(for board: Board) -> [CardPlacement] {
        var placements = stack(board.stock, in: .stock, isFaceUp: false)
        placements += waste(board)
        for (index, cards) in board.foundations.enumerated() {
            placements += stack(cards, in: .foundation(index), isFaceUp: true)
        }
        for (index, column) in board.tableau.enumerated() {
            placements += tableau(column, in: .tableau(index))
        }
        return placements
    }

    /// A squared-off pile that looks slightly thicker the more cards it holds.
    private func stack(_ cards: [Card], in pile: Pile, isFaceUp: Bool) -> [CardPlacement] {
        let origin = origin(of: pile)
        return cards.enumerated().map { index, card in
            let lift = CGFloat(index / 8) * cardSize.width * 0.016
            return CardPlacement(
                card: card,
                isFaceUp: isFaceUp,
                pile: pile,
                runLength: cards.count - index,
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
                pile: .waste,
                runLength: board.waste.count - index,
                origin: CGPoint(x: origin.x + CGFloat(fanIndex) * cardSize.width * 0.24, y: origin.y),
                zIndex: Double(index),
                castsShadow: index == 0 || index >= firstFanned
            )
        }
    }

    private func tableau(_ column: Column, in pile: Pile) -> [CardPlacement] {
        let origin = origin(of: pile)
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
                pile: pile,
                runLength: cards.count - index,
                origin: CGPoint(x: origin.x, y: y),
                zIndex: Double(index),
                castsShadow: true
            )
        }
    }
}

extension Pile {
    static let dropTargets: [Pile] = (0..<4).map(Pile.foundation) + (0..<7).map(Pile.tableau)
}
