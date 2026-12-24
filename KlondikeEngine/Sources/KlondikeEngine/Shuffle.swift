/// SplitMix64. Both this and the shuffle below are implemented here, rather than
/// using the standard library's, so a seed produces the same deal forever.
struct SeededGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func next(below bound: Int) -> Int {
        Int(next().multipliedFullWidth(by: UInt64(bound)).high)
    }
}

extension Card {
    static func shuffledDeck(seed: UInt64) -> [Card] {
        var generator = SeededGenerator(seed: seed)
        var cards = deck
        for i in stride(from: cards.count - 1, to: 0, by: -1) {
            cards.swapAt(i, generator.next(below: i + 1))
        }
        return cards
    }
}
