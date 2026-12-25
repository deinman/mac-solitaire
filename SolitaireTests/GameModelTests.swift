import AppKit
import KlondikeEngine
import Testing
@testable import Solitaire

/// A save folder and settings of their own, so tests never touch a real game.
private final class Sandbox {
    let folder = URL.temporaryDirectory.appending(path: "SolitaireTests-\(UUID().uuidString)")
    let defaults: UserDefaults
    private let suiteName = "SolitaireTests-\(UUID().uuidString)"

    var store: GameStore { GameStore(url: folder.appending(path: "Current Game.json")) }

    init() throws {
        defaults = try #require(UserDefaults(suiteName: suiteName))
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    isolated deinit {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: folder)
    }

    func launch() -> GameModel { GameModel(store: store, defaults: defaults) }

    func write(_ text: String) throws {
        try text.write(to: store.url, atomically: true, encoding: .utf8)
    }

    func read(_ name: String) throws -> String {
        try String(contentsOf: folder.appending(path: name), encoding: .utf8)
    }
}

/// Every model saves when these are posted, as when the player switches apps or quits.
private func post(_ name: Notification.Name) {
    NotificationCenter.default.post(name: name, object: nil)
}

@Suite struct SaveTests {
    private let sandbox: Sandbox

    init() throws { sandbox = try Sandbox() }

    @Test func resumesAfterQuitting() {
        let model = sandbox.launch()
        model.perform(.draw)
        model.perform(.draw)
        model.undo()
        model.tick()
        post(NSApplication.willTerminateNotification)

        let resumed = sandbox.launch()
        #expect(resumed.game == model.game)
        #expect(resumed.game.canUndo)
        #expect(resumed.game.canRedo)
    }

    @Test func savesMovesWithoutQuitting() async throws {
        let model = sandbox.launch()
        model.perform(.draw)
        let deadline = ContinuousClock.now + .seconds(10)
        while sandbox.store.load() != model.game, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(sandbox.store.load() == model.game)
    }

    @Test func keepsSavesItCannotRead() throws {
        // One that isn't a game at all, and one that has been damaged.
        let intact = try #require(String(data: JSONEncoder().encode(Game(seed: 1)), encoding: .utf8))
        let damaged = intact.replacing("\"wasteFanCount\":0", with: "\"wasteFanCount\":9")
        #expect(damaged != intact)

        for text in ["from the future", damaged] {
            try sandbox.write(text)
            let model = sandbox.launch()
            #expect(model.game.isIntact)
            post(NSApplication.didResignActiveNotification)
            #expect(sandbox.store.load() == model.game)
        }
        #expect(try sandbox.read("Unreadable Game.json") == "from the future")
        #expect(try sandbox.read("Unreadable Game 2.json") == damaged)
    }
}

@Suite struct SettingsTests {
    private let sandbox: Sandbox

    init() throws { sandbox = try Sandbox() }

    @Test func settingsPersist() {
        let model = sandbox.launch()
        let options = Options(draw: .one, scoring: .vegas, isTimed: false)
        model.options = options
        model.keepsVegasTotal = true
        model.cardBack = .island

        let relaunched = sandbox.launch()
        #expect(relaunched.options == options)
        #expect(relaunched.keepsVegasTotal)
        #expect(relaunched.cardBack == .island)
    }

    @Test func rulesChangeRightAwayOnlyBeforeTheFirstMove() {
        let model = sandbox.launch()
        let seed = model.game.seed
        model.options.draw = .one
        #expect(model.game.options.draw == .one)
        #expect(model.game.seed == seed)

        model.perform(.draw)
        let game = model.game
        model.options.draw = .three
        #expect(model.game == game)
        #expect(model.hasPendingOptions)

        model.newGame()
        #expect(model.game.options.draw == .three)
    }
}

@Suite struct VegasTotalTests {
    private let sandbox: Sandbox

    init() throws { sandbox = try Sandbox() }

    /// Launches with Vegas scoring and $300 already won. Dealing costs $52.
    private func launch(keepingTotal: Bool) -> GameModel {
        sandbox.defaults.set("vegas", forKey: "scoring")
        sandbox.defaults.set(keepingTotal, forKey: "keepVegasTotal")
        sandbox.defaults.set(300, forKey: "vegasTotal")
        return sandbox.launch()
    }

    private var savedTotal: Int { sandbox.defaults.integer(forKey: "vegasTotal") }

    @Test func carriesOverOnlyFromGamesThatWerePlayed() {
        let model = launch(keepingTotal: true)
        #expect(model.game.score == 248)
        model.newGame()
        #expect(model.game.score == 248)
        model.perform(.draw)
        model.newGame()
        #expect(savedTotal == 248)
        #expect(model.game.score == 196)
    }

    @Test(arguments: [false, true])
    func survivesTurningTheSettingOff(midGame: Bool) {
        let model = launch(keepingTotal: true)
        if midGame { model.perform(.draw) }
        model.keepsVegasTotal = false
        model.newGame()
        #expect(model.game.score == -52)
        #expect(savedTotal == 300)

        model.keepsVegasTotal = true
        #expect(model.game.score == 248)
    }

    @Test func turningTheSettingOnMidGameAddsJustThatGame() {
        let model = launch(keepingTotal: false)
        model.perform(.draw)
        model.keepsVegasTotal = true
        model.newGame()
        #expect(savedTotal == 248)
    }

    @Test func settingWaitsForTheNextGameOnceStarted() {
        let model = launch(keepingTotal: false)
        model.keepsVegasTotal = true
        #expect(!model.hasPendingOptions)

        model.perform(.draw)
        model.keepsVegasTotal = false
        #expect(model.hasPendingOptions)
        model.keepsVegasTotal = true
        #expect(!model.hasPendingOptions)

        model.keepsVegasTotal = false
        model.newGame()
        #expect(!model.hasPendingOptions)
    }

    @Test func resetsBeforeTheFirstMove() {
        let model = launch(keepingTotal: true)
        model.resetVegasTotal()
        #expect(savedTotal == 0)
        #expect(model.game.score == -52)
    }

    @Test func gameInProgressCountsAfterAReset() {
        let model = launch(keepingTotal: true)
        model.perform(.draw)
        let game = model.game
        model.resetVegasTotal()
        #expect(model.game == game)
        #expect(savedTotal == 0)

        model.newGame()
        #expect(savedTotal == -52)
    }

    @Test func gameIsNotCountedTwiceAfterACrash() {
        let model = launch(keepingTotal: true)
        model.perform(.draw)
        model.newGame()
        // Launch again without the usual save on quitting.
        #expect(sandbox.launch().game == model.game)
        #expect(savedTotal == 248)
    }

    @Test func gameWonBeforeQuittingCountsOnce() throws {
        let suits = Suit.allCases.map { suit in Rank.allCases.map { Card($0, suit) } }
        var game = Game(
            board: Board(waste: [Card(.king, .spades)], foundations: suits.dropLast() + [suits[3].dropLast()]),
            options: Options(scoring: .vegas),
            bankroll: 300
        )
        game.perform(try #require(game.foundationMove(from: .waste)))
        #expect(game.isWon)
        sandbox.store.save(game)

        // It cost $52 and made one $5 move.
        #expect(!launch(keepingTotal: true).game.isWon)
        #expect(savedTotal == 253)
        _ = sandbox.launch()
        #expect(savedTotal == 253)
    }
}
