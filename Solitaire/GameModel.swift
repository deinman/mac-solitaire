import KlondikeEngine
import SwiftUI

/// The game in progress, plus what the table needs to animate it.
@Observable
final class GameModel {
    private(set) var game: Game

    /// Cards in flight, which draw above the rest until they land. Later moves go on top.
    private(set) var flightOrder: [Card.ID: Int] = [:]
    private var moveCount = 0

    init(game: Game = Game()) {
        self.game = game
    }

    func newGame() {
        animate { $0 = Game(options: $0.options) }
    }

    /// Makes a move if it's legal.
    /// - Parameter alongside: Other changes to include in the animation.
    func perform(_ move: Move, alongside: () -> Void = {}) {
        guard game.isLegal(move) else { return }
        animate(alongside: alongside) { $0.perform(move) }
    }

    /// Animates cards back into place after a drag that didn't move them.
    func settle(_ cards: [Card], alongside: () -> Void) {
        animate(raising: cards, alongside: alongside) { _ in }
    }

    func undo() {
        guard game.canUndo else { return }
        animate { $0.undo() }
    }

    func redo() {
        guard game.canRedo else { return }
        animate { $0.redo() }
    }

    func tick() {
        game.advanceClock()
    }

    private func animate(
        raising cards: [Card] = [],
        alongside: () -> Void = {},
        _ change: (inout Game) -> Void
    ) {
        let before = game.board.pilesByCard
        var next = game
        change(&next)

        moveCount += 1
        let move = moveCount
        for card in cards { flightOrder[card.id] = move }
        for (card, pile) in next.board.pilesByCard where before[card] != pile {
            flightOrder[card] = move
        }

        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.3), completionCriteria: .logicallyComplete) {
            game = next
            alongside()
        } completion: {
            self.flightOrder = self.flightOrder.filter { $0.value > move }
        }
    }
}

private extension Board {
    var pilesByCard: [Card.ID: Pile] {
        var piles: [Card.ID: Pile] = [:]
        for card in stock { piles[card.id] = .stock }
        for card in waste { piles[card.id] = .waste }
        for (index, cards) in foundations.enumerated() {
            for card in cards { piles[card.id] = .foundation(index) }
        }
        for (index, column) in tableau.enumerated() {
            for card in column.faceDown + column.faceUp { piles[card.id] = .tableau(index) }
        }
        return piles
    }
}
