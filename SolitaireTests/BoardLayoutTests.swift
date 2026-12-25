import CoreGraphics
import KlondikeEngine
import Testing
@testable import Solitaire

@Suite struct DropTargetTests {
    private let layout = BoardLayout(size: CGSize(width: 960, height: 760))

    /// The red seven in column 0 fits on the black eights in columns 1 and 2, but not on column 3.
    private let game = Game(board: Board(tableau: [
        Column(faceUp: [Card(.seven, .hearts)]),
        Column(faceUp: [Card(.eight, .spades)]),
        Column(faceUp: [Card(.eight, .clubs)]),
        Column(faceUp: [Card(.eight, .diamonds)]),
        Column(faceUp: [Card(.king, .spades), Card(.queen, .hearts)]),
        Column(faceUp: [Card(.ace, .clubs)]),
        Column(),
    ]))

    /// Drops cards partway between two piles: 0 is right on the first, 1 is right on the second.
    private func drop(
        from source: Pile, count: Int = 1, between first: Pile, and second: Pile, at fraction: CGFloat
    ) -> Pile? {
        let start = layout.origin(of: first), end = layout.origin(of: second)
        let point = CGPoint(x: start.x + (end.x - start.x) * fraction, y: start.y + (end.y - start.y) * fraction)
        return layout.dropTarget(
            for: CGRect(origin: point, size: layout.cardSize), from: source, count: count, in: game
        )
    }

    @Test func picksTheLegalPileCoveredMost() {
        #expect(drop(from: .tableau(0), between: .tableau(1), and: .tableau(2), at: 0.4) == .tableau(1))
        #expect(drop(from: .tableau(0), between: .tableau(1), and: .tableau(2), at: 0.6) == .tableau(2))
    }

    @Test func skipsIllegalPiles() {
        #expect(drop(from: .tableau(0), between: .tableau(2), and: .tableau(3), at: 0.7) == .tableau(2))
        #expect(drop(from: .tableau(0), between: .tableau(2), and: .tableau(3), at: 1) == nil)
    }

    @Test func staysPutAfterABarelyMovedDrag() {
        #expect(drop(from: .tableau(0), between: .tableau(0), and: .tableau(1), at: 0.3) == nil)
        #expect(drop(from: .tableau(0), between: .tableau(0), and: .tableau(1), at: 0.7) == .tableau(1))
    }

    @Test func acceptsEmptyPiles() {
        #expect(drop(from: .tableau(4), count: 2, between: .tableau(5), and: .tableau(6), at: 1) == .tableau(6))
        #expect(drop(from: .tableau(5), between: .tableau(5), and: .foundation(2), at: 1) == .foundation(2))
    }

    @Test func ignoresDropsOnTheOpenTable() {
        let corner = CGRect(origin: CGPoint(x: 700, y: 700), size: layout.cardSize)
        #expect(layout.dropTarget(for: corner, from: .tableau(0), count: 1, in: game) == nil)
    }
}
