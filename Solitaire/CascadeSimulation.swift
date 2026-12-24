import CoreGraphics
import KlondikeEngine

/// The physics of the win animation: cards leave the foundations one after another,
/// fall, and bounce along the bottom until they're off the side.
struct CascadeSimulation {
    struct FlyingCard {
        var card: Card
        var origin: CGPoint
        var velocity: CGVector
    }

    /// Steps are a fixed length because each one leaves a card image behind,
    /// so the length sets the spacing of the trails.
    static let stepsPerSecond = 60.0
    private static let secondsBetweenLaunches = 0.5

    private(set) var flying: [FlyingCard] = []
    private var waiting: [Card]
    private var stepsUntilLaunch = 0

    init(board: Board) {
        // Kings first, then queens, and so on, going around the foundations.
        let tallest = board.foundations.map(\.count).max() ?? 0
        waiting = (0..<tallest).flatMap { index in
            board.foundations.compactMap { $0.indices.contains(index) ? $0[index] : nil }.reversed()
        }
    }

    var isFinished: Bool { waiting.isEmpty && flying.isEmpty }

    /// Moves everything forward one step.
    /// - Parameter launchOrigin: Where a card sits on its foundation.
    mutating func step(in size: CGSize, cardSize: CGSize, launchOrigin: (Card) -> CGPoint) {
        // Speeds are in card widths per second, so the animation looks the same at any window size.
        let unit = cardSize.width / Self.stepsPerSecond
        let gravity = 17 / Self.stepsPerSecond
        let floor = size.height - cardSize.height

        for index in flying.indices {
            flying[index].velocity.dy += gravity
            flying[index].origin.x += flying[index].velocity.dx * unit
            flying[index].origin.y += flying[index].velocity.dy * unit
            if flying[index].origin.y > floor {
                flying[index].origin.y = floor
                flying[index].velocity.dy *= -0.82
            }
        }
        flying.removeAll { $0.origin.x <= -cardSize.width || $0.origin.x >= size.width }

        if stepsUntilLaunch > 0 { stepsUntilLaunch -= 1 }
        if stepsUntilLaunch == 0, let card = waiting.popLast() {
            stepsUntilLaunch = Int(Self.secondsBetweenLaunches * Self.stepsPerSecond)
            // The foundations are on the right, so mostly head left, where there's room to bounce.
            let direction: CGFloat = Double.random(in: 0..<1) < 0.7 ? -1 : 1
            flying.append(FlyingCard(
                card: card,
                origin: launchOrigin(card),
                velocity: CGVector(dx: direction * .random(in: 1.6...5), dy: .random(in: -1.5...0))
            ))
        }
    }
}
