public enum Pile: Codable, Hashable, Sendable {
    case stock
    case waste
    case foundation(Int)
    case tableau(Int)
}

/// A tableau column. Cards run from the back of the column to the front.
public struct Column: Codable, Hashable, Sendable {
    public internal(set) var faceDown: [Card]
    public internal(set) var faceUp: [Card]

    public init(faceDown: [Card] = [], faceUp: [Card] = []) {
        self.faceDown = faceDown
        self.faceUp = faceUp
    }

    public var isEmpty: Bool { faceDown.isEmpty && faceUp.isEmpty }
}

/// The position of every card. The last card in each array is the top of its pile.
public struct Board: Codable, Hashable, Sendable {
    public internal(set) var stock: [Card]
    public internal(set) var waste: [Card]
    /// How many waste cards are fanned out. Playing from the fan shrinks it
    /// until only the top of the pile shows, as in the original.
    public internal(set) var wasteFanCount: Int
    /// Foundations aren't tied to a suit: any empty one accepts any ace.
    public internal(set) var foundations: [[Card]]
    public internal(set) var tableau: [Column]

    public init(
        stock: [Card] = [],
        waste: [Card] = [],
        foundations: [[Card]] = Array(repeating: [], count: 4),
        tableau: [Column] = Array(repeating: Column(), count: 7)
    ) {
        precondition(foundations.count == 4 && tableau.count == 7)
        self.stock = stock
        self.waste = waste
        self.wasteFanCount = min(1, waste.count)
        self.foundations = foundations
        self.tableau = tableau
    }

    static func deal(seed: UInt64) -> Board {
        var stock = Card.shuffledDeck(seed: seed)
        var tableau = Array(repeating: Column(), count: 7)
        for row in 0..<7 {
            for column in row..<7 {
                let card = stock.removeLast()
                if column == row {
                    tableau[column].faceUp.append(card)
                } else {
                    tableau[column].faceDown.append(card)
                }
            }
        }
        return Board(stock: stock, tableau: tableau)
    }

    /// Whether every card is present exactly once and the piles are well formed.
    /// Always true in a dealt game, but a saved one could have been damaged.
    public var isIntact: Bool {
        guard foundations.count == 4, tableau.count == 7, (0...waste.count).contains(wasteFanCount) else { return false }
        let cards = stock + waste + foundations.joined() + tableau.flatMap { $0.faceDown + $0.faceUp }
        return cards.count == Card.deck.count
            && Set(cards).count == cards.count
            && tableau.allSatisfy { column in
                (!column.faceUp.isEmpty || column.faceDown.isEmpty)
                    && zip(column.faceUp, column.faceUp.dropFirst()).allSatisfy { $1.stacks(on: $0) }
            }
            && foundations.allSatisfy { cards in
                cards.enumerated().allSatisfy { $1.rank.rawValue == $0 + 1 && $1.suit == cards[0].suit }
            }
    }

    public var isWon: Bool { foundations.allSatisfy { $0.count == 13 } }

    /// The top `count` cards of a pile if they can be picked up together.
    public func movableCards(from pile: Pile, count: Int = 1) -> [Card]? {
        guard count > 0 else { return nil }
        switch pile {
        case .stock:
            return nil
        case .waste:
            return count == 1 ? waste.last.map { [$0] } : nil
        case .foundation(let index):
            guard foundations.indices.contains(index), count == 1 else { return nil }
            return foundations[index].last.map { [$0] }
        case .tableau(let index):
            // Face-up cards always form a valid run, so any suffix can move.
            guard tableau.indices.contains(index), count <= tableau[index].faceUp.count else { return nil }
            return Array(tableau[index].faceUp.suffix(count))
        }
    }

    public func canMove(from source: Pile, count: Int = 1, to destination: Pile) -> Bool {
        guard source != destination, let cards = movableCards(from: source, count: count) else { return false }
        switch destination {
        case .stock, .waste:
            return false
        case .foundation(let index):
            guard foundations.indices.contains(index), cards.count == 1 else { return false }
            if case .foundation = source { return false }
            guard let top = foundations[index].last else { return cards[0].rank == .ace }
            return cards[0].suit == top.suit && cards[0].rank.rawValue == top.rank.rawValue + 1
        case .tableau(let index):
            guard tableau.indices.contains(index) else { return false }
            if tableau[index].isEmpty { return cards[0].rank == .king }
            guard let top = tableau[index].faceUp.last else { return false }
            return cards[0].stacks(on: top)
        }
    }

    /// Moves cards already checked by `canMove`. Returns whether a face-down card was turned over.
    mutating func move(from source: Pile, count: Int, to destination: Pile) -> Bool {
        guard let cards = movableCards(from: source, count: count) else { return false }
        var turnedCard = false

        switch source {
        case .stock:
            return false
        case .waste:
            waste.removeLast()
            wasteFanCount = min(max(wasteFanCount - 1, 1), waste.count)
        case .foundation(let index):
            foundations[index].removeLast()
        case .tableau(let index):
            tableau[index].faceUp.removeLast(count)
            if tableau[index].faceUp.isEmpty, let card = tableau[index].faceDown.popLast() {
                tableau[index].faceUp = [card]
                turnedCard = true
            }
        }

        switch destination {
        case .stock, .waste: break
        case .foundation(let index): foundations[index] += cards
        case .tableau(let index): tableau[index].faceUp += cards
        }
        return turnedCard
    }

    mutating func draw(_ count: Int) {
        let drawn = min(count, stock.count)
        waste += stock.suffix(drawn).reversed()
        stock.removeLast(drawn)
        wasteFanCount = drawn
    }

    mutating func recycleWaste() {
        stock = waste.reversed()
        waste = []
        wasteFanCount = 0
    }
}
