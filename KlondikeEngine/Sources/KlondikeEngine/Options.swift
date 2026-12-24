public enum DrawMode: Int, CaseIterable, Codable, Hashable, Sendable {
    case one = 1
    case three = 3
}

public enum Scoring: String, CaseIterable, Codable, Hashable, Sendable {
    case standard, vegas, none
}

/// Rules fixed for the duration of a game.
public struct Options: Codable, Hashable, Sendable {
    public var draw: DrawMode
    public var scoring: Scoring
    public var isTimed: Bool

    public init(draw: DrawMode = .three, scoring: Scoring = .standard, isTimed: Bool = true) {
        self.draw = draw
        self.scoring = scoring
        self.isTimed = isTimed
    }

    /// Vegas allows one pass through the stock when drawing one, three when drawing three.
    var maximumRecycles: Int? {
        scoring == .vegas ? draw.rawValue - 1 : nil
    }
}
