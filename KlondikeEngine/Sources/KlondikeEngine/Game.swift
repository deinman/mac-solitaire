public enum Move: Codable, Hashable, Sendable {
    /// Turns cards from the stock, or recycles the waste when the stock is empty.
    case draw
    case cards(from: Pile, count: Int = 1, to: Pile)
}

/// A game of Klondike. All changes go through `perform`, `undo`, `redo`, and `advanceClock`.
public struct Game: Codable, Hashable, Sendable {
    struct Snapshot: Codable, Hashable, Sendable {
        var board: Board
        var score: Int
        var recycles: Int
        var elapsedSeconds: Int
    }

    public let options: Options
    /// The seed that produced this deal, if it was dealt from one.
    public let seed: UInt64?
    private var current: Snapshot
    private var past: [Snapshot] = []
    private var future: [Snapshot] = []
    /// The clock starts with the first move.
    public private(set) var hasStarted = false

    /// - Parameter bankroll: Vegas winnings carried over from earlier games.
    public init(seed: UInt64 = .random(in: .min ... .max), options: Options = Options(), bankroll: Int = 0) {
        self.init(board: .deal(seed: seed), seed: seed, options: options, bankroll: bankroll)
    }

    /// Starts from a specific position, for tests and previews.
    public init(board: Board, options: Options = Options(), bankroll: Int = 0) {
        self.init(board: board, seed: nil, options: options, bankroll: bankroll)
    }

    private init(board: Board, seed: UInt64?, options: Options, bankroll: Int) {
        self.options = options
        self.seed = seed
        let score = options.scoring == .vegas ? bankroll - 52 : 0
        current = Snapshot(board: board, score: score, recycles: 0, elapsedSeconds: 0)
    }

    public var board: Board { current.board }
    public var score: Int { current.score }
    /// What the score has changed by since before the deal. In Vegas, that's the money won or lost
    /// in this game alone, without the bankroll.
    public var winnings: Int {
        let start = (past.first ?? current).score
        return score - start - (options.scoring == .vegas ? 52 : 0)
    }
    public var elapsedSeconds: Int { current.elapsedSeconds }
    public var isWon: Bool { board.isWon }
    public var canUndo: Bool { !past.isEmpty && !isWon }
    public var canRedo: Bool { !future.isEmpty }

    /// Whether every position, including the undo history, is well formed.
    public var isIntact: Bool {
        ([current] + past + future).allSatisfy(\.board.isIntact)
    }

    // MARK: Moves

    public func isLegal(_ move: Move) -> Bool {
        guard !isWon else { return false }
        switch move {
        case .draw:
            return !board.stock.isEmpty || canRecycle
        case .cards(let source, let count, let destination):
            return board.canMove(from: source, count: count, to: destination)
        }
    }

    public var canRecycle: Bool {
        guard board.stock.isEmpty, !board.waste.isEmpty else { return false }
        return options.maximumRecycles.map { current.recycles < $0 } ?? true
    }

    /// The move that sends a pile's top card to a foundation, if there is one.
    public func foundationMove(from source: Pile) -> Move? {
        board.foundations.indices
            .map { Move.cards(from: source, to: .foundation($0)) }
            .first(where: isLegal)
    }

    /// Makes a move if it's legal. Returns whether anything changed.
    @discardableResult
    public mutating func perform(_ move: Move) -> Bool {
        guard isLegal(move) else { return false }
        past.append(current)
        future.removeAll()
        hasStarted = true

        switch move {
        case .draw where board.stock.isEmpty:
            current.board.recycleWaste()
            current.recycles += 1
            addScore(standard: recyclePenalty)
        case .draw:
            current.board.draw(options.draw.rawValue)
        case .cards(let source, let count, let destination):
            let turnedCard = current.board.move(from: source, count: count, to: destination)
            scoreMove(from: source, to: destination)
            if turnedCard { addScore(standard: 5) }
        }

        if isWon { addScore(standard: timeBonus) }
        return true
    }

    // MARK: Undo

    @discardableResult
    public mutating func undo() -> Bool {
        guard canUndo, let previous = past.popLast() else { return false }
        future.append(current)
        restore(previous)
        return true
    }

    @discardableResult
    public mutating func redo() -> Bool {
        guard let next = future.popLast() else { return false }
        past.append(current)
        restore(next)
        return true
    }

    /// Restores a position without giving back the time spent since it was left.
    private mutating func restore(_ snapshot: Snapshot) {
        let now = current.elapsedSeconds
        current = snapshot
        setClock(to: now)
    }

    // MARK: Clock

    /// Advances a timed game. Does nothing before the first move or after a win.
    public mutating func advanceClock(by seconds: Int = 1) {
        guard options.isTimed, hasStarted, !isWon, seconds > 0 else { return }
        setClock(to: current.elapsedSeconds + seconds)
    }

    private mutating func setClock(to seconds: Int) {
        let intervals = seconds / 10 - current.elapsedSeconds / 10
        current.elapsedSeconds = seconds
        addScore(standard: -2 * intervals)
    }

    // MARK: Scoring

    private mutating func scoreMove(from source: Pile, to destination: Pile) {
        switch (source, destination) {
        case (_, .foundation): addScore(standard: 10, vegas: 5)
        case (.foundation, .tableau): addScore(standard: -15, vegas: -5)
        case (.waste, .tableau): addScore(standard: 5)
        default: break
        }
    }

    /// Standard scores never drop below zero; Vegas scores can.
    private mutating func addScore(standard: Int, vegas: Int = 0) {
        switch options.scoring {
        case .standard: current.score = max(0, current.score + standard)
        case .vegas: current.score += vegas
        case .none: break
        }
    }

    /// Recycling is free for the first pass when drawing one, and the first three when drawing three.
    private var recyclePenalty: Int {
        switch options.draw {
        case .one: -100
        case .three: current.recycles >= 3 ? -20 : 0
        }
    }

    private var timeBonus: Int {
        options.isTimed && elapsedSeconds > 30 ? 700_000 / elapsedSeconds : 0
    }
}
