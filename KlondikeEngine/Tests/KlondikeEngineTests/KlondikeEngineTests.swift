import Foundation
import Testing
@testable import KlondikeEngine

private func allCards(_ board: Board) -> [Card] {
    board.stock + board.waste + board.foundations.flatMap(\.self)
        + board.tableau.flatMap { $0.faceDown + $0.faceUp }
}

private func columns(_ columns: Column...) -> [Column] {
    columns + Array(repeating: Column(), count: 7 - columns.count)
}

private func suitRun(_ suit: Suit, through rank: Rank = .king) -> [Card] {
    Rank.allCases.filter { $0.rawValue <= rank.rawValue }.map { Card($0, suit) }
}

private let untimed = Options(draw: .one, isTimed: false)

@Suite struct DealTests {
    @Test func dealsClassicLayout() {
        let board = Game(seed: 1).board
        #expect(board.stock.count == 24)
        #expect(board.tableau.map(\.faceDown.count) == Array(0...6))
        #expect(board.tableau.allSatisfy { $0.faceUp.count == 1 })
        #expect(Set(allCards(board)) == Set(Card.deck))
    }

    @Test func seedsAreReproducible() {
        #expect(Game(seed: 42).board == Game(seed: 42).board)
        #expect(Game(seed: 42).board != Game(seed: 43).board)
    }

    /// Fails if the shuffle ever changes, which would change what existing seeds deal.
    @Test func generatorMatchesReferenceValue() {
        var generator = SeededGenerator(seed: 0)
        #expect(generator.next() == 0xE220_A839_7B1D_CDAF)
    }
}

@Suite struct MoveTests {
    @Test func tableauNeedsAlternatingDescendingCards() {
        let board = Board(tableau: columns(
            Column(faceUp: [Card(.seven, .hearts)]),
            Column(faceUp: [Card(.eight, .spades)]),
            Column(faceUp: [Card(.eight, .diamonds)]),
            Column(faceUp: [Card(.nine, .clubs)])
        ))
        #expect(board.canMove(from: .tableau(0), to: .tableau(1)))
        #expect(!board.canMove(from: .tableau(0), to: .tableau(2)))
        #expect(!board.canMove(from: .tableau(0), to: .tableau(3)))
        #expect(!board.canMove(from: .tableau(1), to: .tableau(0)))
    }

    @Test func onlyKingsFillEmptyColumns() {
        let board = Board(tableau: columns(
            Column(faceUp: [Card(.king, .hearts), Card(.queen, .spades)])
        ))
        #expect(board.canMove(from: .tableau(0), count: 2, to: .tableau(1)))
        #expect(!board.canMove(from: .tableau(0), count: 1, to: .tableau(1)))
    }

    @Test func movingARunTurnsOverTheNextCard() {
        var game = Game(board: Board(tableau: columns(
            Column(faceDown: [Card(.two, .clubs)], faceUp: [Card(.seven, .hearts), Card(.six, .spades)]),
            Column(faceUp: [Card(.eight, .spades)])
        )), options: untimed)
        let didMove = game.perform(.cards(from: .tableau(0), count: 2, to: .tableau(1)))
        #expect(didMove)
        #expect(game.board.tableau[0] == Column(faceUp: [Card(.two, .clubs)]))
        #expect(game.board.tableau[1].faceUp == [Card(.eight, .spades), Card(.seven, .hearts), Card(.six, .spades)])
        #expect(game.score == 5)
    }

    @Test func foundationsBuildUpBySuit() {
        var game = Game(board: Board(
            waste: [Card(.two, .hearts), Card(.two, .spades), Card(.ace, .spades)]
        ), options: untimed)
        let playedAce = game.perform(.cards(from: .waste, to: .foundation(2)))
        #expect(playedAce)
        #expect(!game.isLegal(.cards(from: .waste, to: .foundation(0))))
        #expect(game.foundationMove(from: .waste) == .cards(from: .waste, to: .foundation(2)))
        let playedTwo = game.perform(.cards(from: .waste, to: .foundation(2)))
        #expect(playedTwo)
        #expect(game.foundationMove(from: .waste) == nil)
        #expect(!game.isLegal(.cards(from: .foundation(2), to: .foundation(0))))
    }

    @Test func rejectsInvalidPilesAndCounts() {
        let game = Game(seed: 1)
        for count in [-1, 0, 2, 99] {
            #expect(!game.isLegal(.cards(from: .tableau(0), count: count, to: .tableau(1))))
        }
        #expect(!game.isLegal(.cards(from: .tableau(7), to: .tableau(-1))))
        #expect(!game.isLegal(.cards(from: .foundation(4), to: .tableau(0))))
        #expect(!game.isLegal(.cards(from: .stock, to: .tableau(0))))
    }
}

@Suite struct StockTests {
    @Test func drawThreeFansAndShrinks() {
        var game = Game(board: Board(
            stock: [Card(.ace, .clubs), Card(.nine, .clubs), Card(.ten, .clubs), Card(.jack, .clubs)],
            waste: [Card(.king, .clubs)]
        ), options: Options(isTimed: false))
        game.perform(.draw)
        #expect(game.board.waste.map(\.rank) == [.king, .jack, .ten, .nine])
        #expect(game.board.wasteFanCount == 3)
        game.perform(.draw)
        #expect(game.board.wasteFanCount == 1)
        game.undo()
        #expect(game.board.wasteFanCount == 3)
    }

    @Test func playingFromFanLeavesTopCardShowing() {
        var game = Game(board: Board(
            stock: [Card(.three, .clubs), Card(.two, .clubs), Card(.ace, .clubs)].reversed(),
            waste: [Card(.king, .clubs)]
        ), options: Options(isTimed: false))
        // Drawn in the order 3, 2, A so the ace is on top.
        game.perform(.draw)
        var fans: [Int] = []
        while let move = game.foundationMove(from: .waste) {
            game.perform(move)
            fans.append(game.board.wasteFanCount)
        }
        #expect(fans == [2, 1, 1])
        #expect(game.board.waste == [Card(.king, .clubs)])
    }

    @Test func recyclingRestoresStockOrder() {
        var game = Game(seed: 5)
        let original = game.board.stock
        for _ in 0..<9 { game.perform(.draw) }
        #expect(game.board.stock == original)
        #expect(game.board.waste.isEmpty)
    }

    @Test func emptyStockAndWasteCannotDraw() {
        #expect(!Game(board: Board()).isLegal(.draw))
    }

    /// One pass of 24 draws, or three passes of 8 with two recycles between them.
    @Test(arguments: [(DrawMode.one, 24), (.three, 26)])
    func vegasLimitsPasses(draw: DrawMode, expected: Int) {
        var game = Game(seed: 5, options: Options(draw: draw, scoring: .vegas))
        var draws = 0
        while game.perform(.draw) { draws += 1 }
        #expect(draws == expected)
    }
}

@Suite struct ScoringTests {
    @Test func standardMoves() {
        var game = Game(board: Board(
            waste: [Card(.ace, .hearts), Card(.six, .clubs)],
            tableau: columns(Column(faceUp: [Card(.seven, .hearts)]), Column(faceUp: [Card(.two, .spades)]))
        ), options: untimed)
        game.perform(.cards(from: .waste, to: .tableau(0)))
        #expect(game.score == 5)
        game.perform(.cards(from: .waste, to: .foundation(0)))
        #expect(game.score == 15)
        game.perform(.cards(from: .foundation(0), to: .tableau(1)))
        #expect(game.score == 0)
    }

    @Test func vegasStartsInDebtAndCarriesOver() {
        let board = Board(waste: [Card(.ace, .hearts)])
        var game = Game(board: board, options: Options(scoring: .vegas), bankroll: 20)
        #expect(game.score == -32)
        #expect(game.winnings == -52)
        game.perform(.cards(from: .waste, to: .foundation(0)))
        #expect(game.score == -27)
        #expect(game.winnings == -47)
        game.undo()
        #expect(game.winnings == -52)
    }

    @Test(arguments: [(DrawMode.one, [-100, -200, -300, -390]), (.three, [0, 0, -20, -40])])
    func recyclePenalties(draw: DrawMode, expected: [Int]) {
        // Three suits, king at the back, so each plays straight to a foundation for 390 points.
        var game = Game(board: Board(
            stock: suitRun(.spades),
            tableau: columns(
                Column(faceUp: suitRun(.hearts).reversed()),
                Column(faceUp: suitRun(.clubs).reversed()),
                Column(faceUp: suitRun(.diamonds).reversed())
            )
        ), options: Options(draw: draw, isTimed: false))
        for column in 0..<3 {
            while let move = game.foundationMove(from: .tableau(column)) { game.perform(move) }
        }
        #expect(game.score == 390)

        var changes: [Int] = []
        while changes.count < 4 {
            let isRecycling = game.board.stock.isEmpty
            game.perform(.draw)
            if isRecycling { changes.append(game.score - 390) }
        }
        #expect(changes == expected)
    }
}

@Suite struct ClockTests {
    private let board = Board(waste: [Card(.king, .clubs), Card(.ace, .hearts)])

    @Test func startsOnFirstMoveAndCostsPoints() {
        var game = Game(board: board)
        game.advanceClock(by: 50)
        #expect(game.elapsedSeconds == 0)
        game.perform(.cards(from: .waste, to: .foundation(0)))
        for _ in 0..<25 { game.advanceClock() }
        #expect(game.elapsedSeconds == 25)
        #expect(game.score == 6)
    }

    @Test func undoAndRedoDoNotRefundTime() {
        var game = Game(board: board)
        game.perform(.cards(from: .waste, to: .foundation(0)))
        game.advanceClock(by: 20)
        game.undo()
        #expect(game.elapsedSeconds == 20)
        #expect(game.score == 0)
        game.advanceClock(by: 10)
        game.redo()
        #expect(game.elapsedSeconds == 30)
        #expect(game.score == 4)
    }

    @Test func untimedGamesHaveNoClock() {
        var game = Game(board: board, options: untimed)
        game.perform(.cards(from: .waste, to: .foundation(0)))
        game.advanceClock(by: 100)
        #expect(game.elapsedSeconds == 0)
        #expect(game.score == 10)
    }
}

@Suite struct WinTests {
    private var almostWon: Game {
        Game(board: Board(
            waste: [Card(.king, .spades), Card(.queen, .spades)],
            foundations: [suitRun(.clubs), suitRun(.diamonds), suitRun(.hearts), suitRun(.spades, through: .jack)]
        ))
    }

    @Test func winningAddsTimeBonusAndEndsTheGame() {
        var game = almostWon
        game.perform(.cards(from: .waste, to: .foundation(3)))
        #expect(!game.isWon)
        game.advanceClock(by: 100)
        game.perform(.cards(from: .waste, to: .foundation(3)))
        #expect(game.isWon)
        #expect(game.score == 10 + 7_000)
        #expect(!game.canUndo)
        #expect(!game.isLegal(.cards(from: .foundation(0), to: .tableau(0))))
        game.advanceClock(by: 100)
        #expect(game.elapsedSeconds == 100)
    }

    @Test func noBonusForVeryFastWins() {
        var game = almostWon
        game.perform(.cards(from: .waste, to: .foundation(3)))
        game.advanceClock(by: 30)
        game.perform(.cards(from: .waste, to: .foundation(3)))
        #expect(game.score == 14)
    }
}

@Suite struct SavingTests {
    @Test func cardsSurviveARoundTrip() throws {
        let data = try JSONEncoder().encode(Card.deck)
        #expect(try JSONDecoder().decode([Card].self, from: data) == Card.deck)
    }

    @Test(arguments: ["[52]", "[-1]"])
    func unknownCardsAreRejected(json: String) {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode([Card].self, from: Data(json.utf8))
        }
    }

    @Test func damagedBoardsAreDetected() {
        let board = Game(seed: 1).board
        #expect(board.isIntact)

        var missing = board
        missing.stock.removeLast()
        #expect(!missing.isIntact)

        var duplicated = board
        duplicated.stock[0] = duplicated.stock[1]
        #expect(!duplicated.isIntact)

        var badFan = board
        badFan.wasteFanCount = 3
        #expect(!badFan.isIntact)

        var missingColumn = board
        missingColumn.stock += missingColumn.tableau.removeFirst().faceUp
        #expect(!missingColumn.isIntact)
    }
}

@Suite struct PlaythroughTests {
    /// Plays pseudo-random legal moves, checking that no card is ever lost, duplicated,
    /// or stacked illegally, then undoes everything back to the deal.
    @Test(arguments: 0..<50 as Range<UInt64>)
    func randomPlayKeepsBoardValid(seed: UInt64) throws {
        var game = Game(seed: seed, options: Options(draw: seed.isMultiple(of: 2) ? .one : .three, isTimed: false))
        let deal = game.board
        var generator = SeededGenerator(seed: seed)
        let piles: [Pile] = [.waste] + (0..<4).map(Pile.foundation) + (0..<7).map(Pile.tableau)

        for _ in 0..<300 {
            var moves: [Move] = [.draw]
            for source in piles {
                for destination in piles {
                    for count in 1...13 { moves.append(.cards(from: source, count: count, to: destination)) }
                }
            }
            moves = moves.filter(game.isLegal)
            guard !moves.isEmpty else { break }
            let before = game
            let didMove = game.perform(moves[generator.next(below: moves.count)])
            #expect(didMove)

            let cards = allCards(game.board)
            #expect(cards.count == 52 && Set(cards).count == 52)
            #expect(game.board.isIntact)
            for column in game.board.tableau {
                #expect(!column.faceUp.isEmpty || column.faceDown.isEmpty)
                #expect(zip(column.faceUp, column.faceUp.dropFirst()).allSatisfy { $1.stacks(on: $0) })
            }
            var undone = game
            undone.undo()
            #expect(undone.board == before.board && undone.score == before.score)
        }

        let decoded = try JSONDecoder().decode(Game.self, from: JSONEncoder().encode(game))
        #expect(decoded == game)

        let final = game.board
        while game.undo() {}
        #expect(game.board == deal)
        while game.redo() {}
        #expect(game.board == final)
    }
}
