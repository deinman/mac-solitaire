import Foundation
import Testing
import KlondikeEngine

/// Loads games saved by earlier versions. If one of these fails, players would lose their game in an update,
/// so fix the code rather than the save.
@Suite struct SavedGameTests {
    private func load(_ name: String) throws -> Game {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Saves"))
        return try JSONDecoder().decode(Game.self, from: Data(contentsOf: url))
    }

    private func undoneToStart(_ game: Game) -> (game: Game, undos: Int) {
        var game = game
        var undos = 0
        while game.undo() { undos += 1 }
        return (game, undos)
    }

    @Test func loadsStandardGameFrom0_1() throws {
        let game = try load("0.1-standard")
        #expect(game.isIntact)
        #expect(game.options == Options(draw: .one, scoring: .standard, isTimed: true))
        #expect(game.seed == 18)
        #expect(game.hasStarted)
        #expect(game.score == 8)
        #expect(game.elapsedSeconds == 132)

        let board = game.board
        #expect(board.stock.count == 11)
        #expect(board.waste.count == 6)
        #expect(board.wasteFanCount == 1)
        #expect(board.waste.last == Card(.five, .hearts))
        #expect(board.foundations.map(\.last) == [
            Card(.three, .spades), Card(.two, .diamonds), Card(.ace, .hearts), nil,
        ])
        #expect(board.tableau.map(\.faceDown.count) == [0, 1, 1, 2, 2, 5, 6])
        #expect(board.tableau.map(\.faceUp) == [
            [Card(.four, .clubs), Card(.three, .hearts), Card(.two, .clubs)],
            [Card(.nine, .spades), Card(.eight, .diamonds)],
            [Card(.six, .hearts), Card(.five, .clubs)],
            [Card(.seven, .hearts)],
            [Card(.ten, .clubs)],
            [Card(.ten, .spades)],
            [Card(.queen, .hearts), Card(.jack, .clubs)],
        ])
    }

    @Test func loadsVegasGameFrom0_1() throws {
        var game = try load("0.1-vegas")
        #expect(game.isIntact)
        #expect(game.options == Options(draw: .three, scoring: .vegas, isTimed: false))
        #expect(game.seed == 3)
        #expect(game.score == -69)
        #expect(game.board.wasteFanCount == 3)
        #expect(game.board.waste.last == Card(.ten, .diamonds))

        // Both trips back through the stock were already used, which the save has to remember.
        while game.redo() {}
        #expect(game.board.stock.isEmpty)
        #expect(!game.board.waste.isEmpty)
        #expect(!game.canRecycle)
    }

    @Test(arguments: [("0.1-standard", 43), ("0.1-vegas", 29)])
    func keepsUndoHistory(name: String, undos: Int) throws {
        let saved = try load(name)
        var game = saved
        var redos = 0
        while game.redo() { redos += 1 }
        #expect(redos == 2)

        let start = undoneToStart(saved)
        #expect(start.undos == undos)
        // Also fails if the shuffle changes, since the seed would no longer give the same deal.
        let seed = try #require(saved.seed)
        #expect(start.game.board == Game(seed: seed).board)
    }
}
