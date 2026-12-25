import KlondikeEngine
import SwiftUI

/// The game in progress, plus what the table needs to animate it.
@Observable
final class GameModel {
    private(set) var game: Game

    /// Cards in flight, which draw above the rest until they land. Later moves go on top.
    private(set) var flightOrder: [Card.ID: Int] = [:]
    private var moveCount = 0

    private let store: GameStore?
    private let defaults: UserDefaults
    private var pendingSave: Task<Void, Never>?

    /// Picks up where the player left off, or deals a new game.
    init(store: GameStore = .standard, defaults: UserDefaults = .standard) {
        self.store = store
        self.defaults = defaults
        options = Options(defaults: defaults)
        let keepsVegasTotal = defaults.bool(forKey: DefaultsKey.keepsVegasTotal)
        self.keepsVegasTotal = keepsVegasTotal
        dealtKeepingVegasTotal = keepsVegasTotal
        vegasTotal = defaults.integer(forKey: DefaultsKey.vegasTotal)
        cardBack = defaults.string(forKey: DefaultsKey.cardBack).flatMap(CardBackStyle.init) ?? .lattice
        game = Game()
        if let saved = store.load() {
            game = saved
            // Nothing is left to play, but a Vegas win still counts toward the total.
            if saved.isWon {
                game = nextGame()
                save()
            }
        } else {
            game = nextGame()
        }

        // Moves are saved as they happen. These catch the clock, and moves made just before quitting.
        for name in [NSApplication.willTerminateNotification, NSApplication.didResignActiveNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in
                MainActor.assumeIsolated { self?.save() }
            }
        }
    }

    /// Shows a specific game without saving anything, for previews and tests.
    init(game: Game) {
        store = nil
        defaults = UserDefaults()
        options = game.options
        keepsVegasTotal = false
        dealtKeepingVegasTotal = false
        vegasTotal = 0
        cardBack = .lattice
        self.game = game
    }

    // MARK: Settings

    /// The rules for new games. The current game keeps the rules it started with.
    var options: Options {
        didSet {
            guard options != oldValue, store != nil else { return }
            options.save(to: defaults)
            // If nothing has been played yet, switch this deal over right away.
            if !game.hasStarted { animate { $0 = nextGame(seed: $0.seed) } }
        }
    }

    /// Whether Vegas winnings and losses carry over from game to game.
    var keepsVegasTotal: Bool {
        didSet {
            guard keepsVegasTotal != oldValue, store != nil else { return }
            defaults.set(keepsVegasTotal, forKey: DefaultsKey.keepsVegasTotal)
            if !game.hasStarted { animate { $0 = nextGame(seed: $0.seed) } }
        }
    }

    /// Vegas winnings and losses from finished games. Turning off the running total leaves this alone.
    private(set) var vegasTotal: Int {
        didSet {
            if store != nil { defaults.set(vegasTotal, forKey: DefaultsKey.vegasTotal) }
        }
    }

    /// Clears the running total. A game in progress still counts toward the new one.
    func resetVegasTotal() {
        vegasTotal = 0
        if !game.hasStarted { animate { $0 = nextGame(seed: $0.seed) } }
    }

    var cardBack: CardBackStyle {
        didSet {
            if store != nil { defaults.set(cardBack.rawValue, forKey: DefaultsKey.cardBack) }
        }
    }

    /// The running total setting when the current game was dealt, or when the app launched if that was later.
    private var dealtKeepingVegasTotal: Bool

    /// Whether some settings won't take effect until the next game.
    var hasPendingOptions: Bool {
        options != game.options || (options.scoring == .vegas && keepsVegasTotal != dealtKeepingVegasTotal)
    }

    // MARK: Playing

    func newGame() {
        animate { $0 = nextGame() }
        // Save right away, so the game just left can't be counted toward the Vegas total twice.
        save()
    }

    /// Deals with the current settings, adding the game being left to the Vegas total.
    private func nextGame(seed: UInt64? = nil) -> Game {
        if keepsVegasTotal, game.options.scoring == .vegas, game.hasStarted { vegasTotal += game.winnings }
        dealtKeepingVegasTotal = keepsVegasTotal
        return Game(
            seed: seed ?? .random(in: .min ... .max),
            options: options,
            bankroll: keepsVegasTotal ? vegasTotal : 0
        )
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
        saveSoon()
    }
}

#if DEBUG
extension GameModel {
    /// Replaces the current game with a finished one, to see the win animation.
    func winNow() {
        let foundations = Suit.allCases.map { suit in Rank.allCases.map { Card($0, suit) } }
        animate { $0 = Game(board: Board(foundations: foundations), options: $0.options) }
    }
}
#endif

// MARK: - Saving

private extension GameModel {
    /// Saves after a pause in play, so quick moves don't each write a file.
    func saveSoon() {
        guard store != nil else { return }
        pendingSave?.cancel()
        pendingSave = Task {
            do { try await Task.sleep(for: .seconds(0.5)) } catch { return }
            save()
        }
    }

    func save() {
        pendingSave?.cancel()
        store?.save(game)
    }
}

private enum DefaultsKey {
    static let draw = "draw"
    static let scoring = "scoring"
    static let isTimed = "timed"
    static let keepsVegasTotal = "keepVegasTotal"
    static let vegasTotal = "vegasTotal"
    static let cardBack = "cardBack"
}

private extension Options {
    init(defaults: UserDefaults) {
        self.init()
        if let draw = DrawMode(rawValue: defaults.integer(forKey: DefaultsKey.draw)) { self.draw = draw }
        if let scoring = defaults.string(forKey: DefaultsKey.scoring).flatMap(Scoring.init) { self.scoring = scoring }
        if defaults.object(forKey: DefaultsKey.isTimed) != nil { isTimed = defaults.bool(forKey: DefaultsKey.isTimed) }
    }

    func save(to defaults: UserDefaults) {
        defaults.set(draw.rawValue, forKey: DefaultsKey.draw)
        defaults.set(scoring.rawValue, forKey: DefaultsKey.scoring)
        defaults.set(isTimed, forKey: DefaultsKey.isTimed)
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
