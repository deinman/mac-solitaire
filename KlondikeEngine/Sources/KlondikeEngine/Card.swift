public enum Suit: Int, CaseIterable, Codable, Hashable, Sendable {
    case clubs, diamonds, hearts, spades

    public var isRed: Bool { self == .diamonds || self == .hearts }
}

public enum Rank: Int, CaseIterable, Codable, Hashable, Sendable {
    case ace = 1, two, three, four, five, six, seven, eight, nine, ten, jack, queen, king
}

public struct Card: Codable, Hashable, Identifiable, Sendable {
    public let rank: Rank
    public let suit: Suit

    public init(_ rank: Rank, _ suit: Suit) {
        self.rank = rank
        self.suit = suit
    }

    /// Unique and stable within a deck, from 0 to 51.
    public var id: Int { suit.rawValue * 13 + rank.rawValue - 1 }

    public static let deck: [Card] = Suit.allCases.flatMap { suit in
        Rank.allCases.map { Card($0, suit) }
    }

    /// Whether this card can be placed on `other` in the tableau.
    func stacks(on other: Card) -> Bool {
        suit.isRed != other.suit.isRed && rank.rawValue + 1 == other.rank.rawValue
    }
}
