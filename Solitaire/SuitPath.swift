import KlondikeEngine
import SwiftUI

extension Suit {
    /// The suit symbol, scaled to fill `rect`.
    func path(in rect: CGRect) -> Path {
        unitPath.applying(
            CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: rect.width, y: rect.height)
        )
    }

    /// The symbol in a unit square.
    private var unitPath: Path {
        switch self {
        case .hearts: Self.heart
        case .diamonds: Self.diamond
        case .clubs: Self.club
        case .spades: Self.spade
        }
    }

    private static let heart = Path { path in
        path.move(to: CGPoint(x: 0.5, y: 0.97))
        path.addCurve(
            to: CGPoint(x: 0.03, y: 0.31),
            control1: CGPoint(x: 0.40, y: 0.77), control2: CGPoint(x: 0.03, y: 0.58)
        )
        path.addCurve(
            to: CGPoint(x: 0.5, y: 0.25),
            control1: CGPoint(x: 0.03, y: -0.03), control2: CGPoint(x: 0.43, y: -0.03)
        )
        path.addCurve(
            to: CGPoint(x: 0.97, y: 0.31),
            control1: CGPoint(x: 0.57, y: -0.03), control2: CGPoint(x: 0.97, y: -0.03)
        )
        path.addCurve(
            to: CGPoint(x: 0.5, y: 0.97),
            control1: CGPoint(x: 0.97, y: 0.58), control2: CGPoint(x: 0.60, y: 0.77)
        )
        path.closeSubpath()
    }

    private static let diamond = Path { path in
        let center = CGPoint(x: 0.5, y: 0.5)
        let corners = [CGPoint(x: 0.5, y: 0), CGPoint(x: 0.9, y: 0.5), CGPoint(x: 0.5, y: 1), CGPoint(x: 0.1, y: 0.5)]
        path.move(to: corners[0])
        for index in corners.indices {
            let start = corners[index]
            let end = corners[(index + 1) % 4]
            // Pull each side slightly toward the middle.
            let control = CGPoint(
                x: (start.x + end.x) / 2 * 0.86 + center.x * 0.14,
                y: (start.y + end.y) / 2 * 0.86 + center.y * 0.14
            )
            path.addQuadCurve(to: end, control: control)
        }
        path.closeSubpath()
    }

    private static let spade: Path = {
        // An upside-down heart on a stem.
        let flip = CGAffineTransform(translationX: 0, y: 0.84).scaledBy(x: 1, y: -0.86)
        return heart.applying(flip).union(stem(from: 0.5))
    }()

    private static let club: Path = {
        let lobes = [CGPoint(x: 0.5, y: 0.24), CGPoint(x: 0.25, y: 0.59), CGPoint(x: 0.75, y: 0.59)]
        let middle = Path(ellipseIn: CGRect(x: 0.38, y: 0.36, width: 0.24, height: 0.28))
        return lobes.reduce(middle) { path, lobe in
            path.union(Path(ellipseIn: CGRect(x: lobe.x - 0.235, y: lobe.y - 0.235, width: 0.47, height: 0.47)))
        }
        .union(stem(from: 0.5))
    }()

    private static func stem(from top: CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 0.5, y: top))
            path.addQuadCurve(to: CGPoint(x: 0.73, y: 1), control: CGPoint(x: 0.53, y: 0.94))
            path.addLine(to: CGPoint(x: 0.27, y: 1))
            path.addQuadCurve(to: CGPoint(x: 0.5, y: top), control: CGPoint(x: 0.47, y: 0.94))
            path.closeSubpath()
        }
    }
}
